import os, signal, threading
import pytest
from basedpl import bpl, BplError
from basedpl.worker import Worker, fresh

def test_worker_bindings_calls_and_echo(tmp_path):
    with Worker() as w:
        a = dict(shape=[3], data=[1, 2, 3], prototype=0)
        assert w.request(dict(bindings=dict(x=a)), timeout=2) == dict(value=None, output=[], error=None)
        r = w.request(dict(code='1 ◇ ⎕←+/x ◇ x+1ₓ', echo=False), timeout=2)
        assert r['output'] == [dict(kind='explicit', data={'text/plain':'6ₓ'})] and r['value']['data'] == [2, 3, 4] and r['error'] is None
        r = w.request(dict(call='-', args=[a, a], echo=False), timeout=2)
        assert r['output'] == [] and r['value']['data'] == [0, 0, 0]
        for code in ['3ₓ', '⊂3ₓ', '⊂⊂3ₓ', "[(2ₓ*100ₓ) 0.5 1r3 1j2 'a']", '[[1 2] "ab" (0 3ρ0ₓ)]', '0ρ⊂1 2', '0ρ⊂0ρ⊂1 2', '0 2ρ""', '∞ ¯∞', '$t $f', '0ρ$f']:
            original = w.eval(code, timeout=2)
            r = w.request(dict(bindings=dict(v=original['value']), call='⊢', args=[original['value']]), timeout=2)
            assert r == original
            assert w.eval('v', timeout=2) == original
        assert w.eval('∞ ¯∞')['value']['data'] == [{'infinity': 1}, {'infinity': -1}]
        for payload in [dict(bindings={'x←99': a}), dict(bindings=dict(x=dict(shape=[1], data=[1, 2], prototype=0))),
            dict(bindings=dict(x=dict(shape=[], data=[{'rational':['1', '0']}], prototype=0))),
            dict(bindings=dict(x=dict(shape=[], data=['ab'], prototype=' '))), dict(bindings=[]),
            dict(call='+'), dict(args=[a]),
            dict(code='1', call='+', args=[a]),
            dict(bindings=dict(x=dict(shape=[], data=[{'infinity': 0}], prototype=0))),
        ]: assert w.request(payload, timeout=2)['error']['kind'] == 'REQUEST'
        r = w.request(dict(call='{⎕←ω ◇ 1÷"a"}', args=[a], echo=False), timeout=2)
        assert r['output'] == [dict(kind='explicit', data={'text/plain':'[1 2 3]ₓ'})] and r['error']['kind'] == 'DOMAIN'
        assert r['error']['calls'][-1]['source']['text'] == '{⎕←ω ◇ 1÷"a"}'
        assert w.request(dict(call='{∇ω}', args=[a]), timeout=.01)['error']['kind'] == 'TIMEOUT'
        for value in [float('inf'), float('-inf'), float('nan')]:
            with pytest.raises(ValueError): w.request(dict(bindings=dict(x=dict(shape=[], data=[value], prototype=0))))
        with pytest.raises(TypeError): w.request(dict(bindings=dict(x=0)), timeout=1, grace=None)
        assert w.eval('x', timeout=2)['value'] == a
        w.eval('•prefs ["kinds":"static"]')
        assert w.request(dict(bindings=dict(z={'complex': [1, 0]}), code='⎕←(•storage z).kind'))['output'][0]['data']['text/plain'] == '"complex128"'
    assert fresh('⎕←1 ◇ 2') == '1\n2'
    with pytest.raises(BplError) as e: fresh('1÷"a"')
    assert e.value.kind == 'DOMAIN'
    rows = fresh(['(•prefs ⍬).kinds', '1÷"a"'], prefs='•prefs ["kinds":"static"]')
    assert rows[0].output == '"static"' and rows[0].error is None and rows[1].error.kind == 'DOMAIN'
    crash = tmp_path/'crash'
    crash.write_text('#!/bin/sh\nread request\necho "thread main panicked" >&2\nexit 101\n')
    crash.chmod(0o755)
    rows = fresh(['1', '2'], build=crash)
    assert all(isinstance(r.error, EOFError) and 'panicked' in str(r.error) for r in rows)

def test_worker_keyed_arrays():
    with Worker() as w:
        v = w.eval('["b":[1 2] "a":["x":3]]', timeout=2)['value']
        assert v['shape'] == [2] and v['axis_keys'] == [['b', 'a']]
        assert v['data'][1] == dict(shape=[1], data=[3], prototype=0, axis_keys=[['x']])
        m = w.eval('["north" "south";"west" "east"]:2 2ρι4', timeout=2)['value']
        assert m['shape'] == [2, 2] and m['axis_keys'] == [['north', 'south'], ['west', 'east']]
        empty = w.eval('⍬:⍬', timeout=2)['value']
        assert empty['shape'] == [0] and empty['axis_keys'] == [[]]
        m['axis_names'] = ['row', 'col']
        for value in (v, m, empty):
            assert w.request(dict(bindings=dict(k=value), call='⊢', args=[value]), timeout=2)['value'] == value
            assert w.eval('k', timeout=2)['value'] == value
        assert w.request(dict(bindings=dict(m=m), code='+/⍠"col" m'), timeout=2)['value']['axis_names'] == ['row']
        for keys in ([], [None, None], [['a']], [['a', 'a']], [[1, 2]], ['ab']):
            bad = dict(shape=[2], data=[1, 2], prototype=0, axis_keys=keys)
            assert w.request(dict(bindings=dict(k=bad)), timeout=2)['error']['kind'] == 'REQUEST'

def test_worker_cancellation_and_reference_sessions():
    case = dict(code='a←3', expected_code='3')
    with Worker() as w:
        assert w.eval('keep←42')['value'] == 42
        result = w.eval('(+⍣({0}ˢ))1', timeout=.01)
        assert result['error']['kind'] == 'TIMEOUT'
        timer = threading.Timer(.05, w.interrupt)
        timer.start()
        try: result = w.eval('{∇ω}0', timeout=2)
        finally: timer.join()
        assert result['error']['kind'] == 'INTERRUPT'
        timer = threading.Timer(.05, lambda: os.kill(os.getpid(), signal.SIGINT))
        timer.start()
        try:
            with pytest.raises(KeyboardInterrupt): w.eval('{∇ω}0', timeout=2)
        finally: timer.join()
        assert w.eval('keep+1')['value'] == 43
        result = w.request(dict(case=dict(code='•delay3', expected_code='0')), timeout=5)
        assert result['modes'][0]['status'] == 'timeout'
        assert w.request(dict(case=case), timeout=1)['status'] == 'pass'
        assert w.request(dict(case=dict(code='a', expected_error='VALUE ERROR')), timeout=1)['status'] == 'pass'
        assert 'atom versus array' in w.request(dict(case=dict(code='1', expected=dict(shape=[1], data=[1], prototype=0))))['message']
        assert w.request(dict(case=dict(code='1', expected={})))['status'] == 'invalid'
        case = dict(code='∞', expected_code='∞', relative_tolerance=1e-14)
        assert w.request(dict(case=case))['status'] == 'pass'
        assert w.request(dict(case=dict(case, code='1e308')))['status'] == 'mismatch'
        timed, f = w.request(dict(page=dict(text='```bpl\n{ω+1}⍣1e9⁝0 ⍝ 0\n1 ⍝ 1\n```\n')), timeout=.2)['failures']
        assert (timed['line'], f['line'], f['status']) == (2, 3, 'unchecked') and 'TIMEOUT' in timed['message']
    bpl.timeout = .01
    with pytest.raises(BplError) as e: bpl('x←7 ◇ {∇ω}0', 'explicit')
    assert e.value.kind == 'TIMEOUT'
    assert bpl('x').py == 7

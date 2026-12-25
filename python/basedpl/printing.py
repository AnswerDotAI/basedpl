"Informative Python spelling of native function structure."
from fractions import Fraction
from itertools import repeat
from json import dumps
from . import _Array, _Function, _raw, _text
from .functions import Function, _builtins, _names, _operator_names, _marks

def _pick(names, dyad):
    "Choose a function name or operator property for one argument, two or both (`dyad=None`). Fall back to the default spelling for that glyph."
    return names[0 if dyad is None else 2 if dyad else 1] or names[0]

_infix = {'+': ('+', 20), '-': ('-', 20), '×': ('*', 30), '÷': ('/', 30),
    '=': ('==', 10), '≠': ('!=', 10), '<': ('<', 10), '≤': ('<=', 10), '>': ('>', 10), '≥': ('>=', 10)}

def _apl(f): return f'fn({dumps(repr(f), ensure_ascii=False)})'

def _primitive(f):
    "The glyph or system name of a builtin function, or None for a composed or user-defined function."
    match f.parts():
        case kind, []: return kind

def _atom(o):
    if isinstance(o, tuple): return repr(Fraction(*o))
    if isinstance(o, float):
        if abs(o) == float('inf'): return "float('-inf')" if o < 0 else "float('inf')"
        text = repr(o)
        return text[:-1] if text.endswith('.0') else text
    return repr(o)

def _literal(a):
    if a.is_atom:
        o = a.parts()['atom']
        return _apl(o) if isinstance(o, _Function) else _atom(o)
    if len(a.shape) == 1:
        raw = a.parts()
        if (text := _text(raw)) is not None: return repr(text)
        raw = _raw(raw)
        if raw['data'] and not any(k in raw for k in ('axis_keys', 'axis_names')):
            if all(isinstance(o, (int, float, complex, tuple)) for o in raw['data']):
                return '[' + ', '.join(_atom(o) for o in raw['data']) + ']'
            texts = [_text(o) if isinstance(o, (dict, _Array)) else None for o in raw['data']]
            if all(s is not None for s in texts): return repr(texts)
    return f'bpl({dumps(a.literal(), ensure_ascii=False)})'

class _Printer:
    def __init__(self): self.budget = repeat(True, 1000)
    def render(self, f, dyad=None, context=0):
        if isinstance(f, _Array): return _literal(f)
        if not next(self.budget, False): return '…'
        text, precedence = self.expression(f, dyad)
        return f'({text})' if precedence < context else text
    def selection(self, f):
        parts = f.selectors()
        if parts is None: return None
        def part(p):
            if isinstance(p, _Array): return self.render(p)
            if isinstance(p, slice):
                bounds = (p.start, p.stop) if p.step in (None, 1) else (p.start, p.stop, p.step)
                return ':'.join('' if b is None else repr(b) for b in bounds)
            return '...' if p is Ellipsis else repr(p)
        return ', '.join(part(p) for p in parts) or '()'

    def expression(self, f, dyad):
        if (selectors := self.selection(f)) is not None: return f'right_tack[{selectors}]', 100
        r = self.render
        match f.parts():
            case kind, []:
                if (names := _names.get(kind)) and _builtins[names[0]][0] == kind: return _pick(names, dyad), 100
            case 'fn', [a]: return f'{_literal(a)}.fn', 100
            case 'inverse', [a]: return f'{r(a, dyad, 100)}.undo', 100
            case kind, [a] if kind in _marks: return f'{r(a, dyad, 100)}.{_marks[kind]}', 100
            case kind, [_Function() as a] if kind in _operator_names:
                valence = dyad if kind == '¨' else kind not in '∂⇄'
                return f'{r(a, valence, 100)}.{_pick(_operator_names[kind], dyad)}', 100
            case 'fork', [a, b, c]:
                if infix := _infix.get(_primitive(b)):
                    op, p = infix
                    return f'{r(a, dyad, p+1)} {op} {r(c, dyad, p+1)}', p
                return f'fork({r(a, dyad)}, {r(b, True)}, {r(c, dyad)})', 100
            case '∘', [_Function() as a, b] if (selectors := self.selection(a)) is not None:
                return f'{r(b, dyad, 100)}[{selectors}]', 100
            case '⍠', [a, b]: return f'{r(a, dyad, 100)}.axis({r(b)})', 100
            case '↣', [_Array() as a, b]: return f'{r(a, context=16)} | {r(b, True, 16)}', 15
            case '↢', [a, _Array() as b]:
                if (names := _names.get(_primitive(a))) and names[2]: return f'{r(a, True, 100)}({r(b)})', 100
                return f'{r(a, True, 100)}.after({r(b)})', 100
            case '.', [a, b]: return f'{r(a, True, 31)} @ {r(b, True, 31)}', 30
            case '⍣', [a, _Function() as b]: return f'{r(a, dyad, 100)}.power({r(b, True)})', 100
            case '⍣', [a, b]:
                match b.parts():
                    case {'shape': [1], 'data': [_Function() as stop]}: return f'{r(a, dyad, 100)}.power([{r(stop, True)}])', 100
                return f'{r(a, dyad, 41)} ** {r(b)}', 40
            case kind, [_Function() as a, b]:
                valences = {'⍤': (dyad, dyad), '∘': (False, dyad), '⍥': (dyad, False), '↣': (False, True), '↢': (True, False),
                    '⊘': (False, True), '@': (dyad, False), '⌺': (True, False), '⍚': (dyad, False)}
                if kind in valences:
                    av, bv = valences[kind]
                    return f'{r(a, av, 100)}.{_pick(_operator_names[kind], dyad)}({r(b, bv)})', 100
        return _apl(f), 100

def to_python(f, dyad=False):
    "Describe a function using Python names. An ambivalent root keeps both valences, or takes its dyadic spelling with `dyad=True`."
    if not isinstance(f, Function): raise TypeError('to_python expects a Function')
    return _Printer().render(f._inner, {1: False, 2: True}.get(f._valence, True if dyad else None))

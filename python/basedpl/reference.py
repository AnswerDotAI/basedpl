'Import, capture, review and activate reference cases; search and edit their inventory.'
import base64, csv, json, re, subprocess, zlib
from collections import Counter
from fractions import Fraction
from pathlib import Path
from fastcore.basics import groupby
from fastcore.xtras import truncstr

_literal = r'"(?:""|[^"])*"' r"|'.'"
_dyalog_string = r"'(?:''|[^'])*'"


def source_definitions(text):
    "Read top-level named assignments from APL source, ignoring comments and preserving nested definitions."
    text = re.sub(_literal+r'|⍝[^\n]*', lambda m: '' if m[0].startswith('⍝') else m[0], text)+'\n'
    result, start, depth = {}, 0, 0
    for token in re.finditer(_literal+r'|[(){}\[\]⋄\n]', text):
        c = token[0]
        if c in ('⋄', '\n') and depth==0:
            code = text[start:token.start()].strip()
            if match := re.match(r'^(\w+)\s*←', code):
                result[match[1]] = '\n'.join(line.rstrip() for line in code.splitlines() if line.strip())
            start = token.end()
        elif c in ('(', '{', '['): depth += 1
        elif c in (')', '}', ']'): depth -= 1
    return result


def library_definitions(path):
    "Read named definitions from an APL library."
    return source_definitions(Path(path).read_text())


def library_dependencies(definitions, code):
    "Select transitive name references for review, ignoring strings/comments but not resolving lexical shadowing."
    selected, pending = set(), [code]
    while pending:
        clean = re.sub(_literal+r'|⍝[^\n]*', '', pending.pop())
        names = set(re.findall(r'\b[^\W\d]\w*\b', clean)) & definitions.keys() - selected
        selected.update(names)
        pending.extend(definitions[name] for name in names)
    return {name: code for name,code in definitions.items() if name in selected}


class Corpus:
    def __init__(self, directory='provenance'): self.directory = Path(directory).expanduser()

    def _rows(self, source=''):
        for path in sorted(self.directory.glob('*.jsonl')):
            if source and path.stem != source: continue
            with path.open() as f:
                for row in map(json.loads, f): yield path, row

    def find(self, pattern='', status='', source='', limit=20):
        'Search full IDs/code/reasons; return 180-character previews. Index by ID for full fields; limit=None returns all matches.'
        result = {}
        for _, row in self._rows(source):
            if limit is not None and len(result) >= limit: return result
            if status and row['status'] != status: continue
            text = f"{row['status']}: {row['code']}"
            if reason := row.get('reason'): text += f' ⍝ {reason}'
            if not re.search(pattern, row['id']+' '+text): continue
            result[row['id']] = truncstr(text.replace('\n', ' ¶ '), 180)
        return result

    def __getitem__(self, key):
        "Read corpus[id, *fields]; default to code/status/reason. '*' reads the full record; missing fields are omitted."
        id, *fields = (key,) if isinstance(key, str) else key
        return self.get_many([id], *fields)[id]

    def get_many(self, ids, *fields):
        'Read a batch with the same field selection as indexing, keyed by ID.'
        ids = set(ids)
        def select(row): return row if fields == ('*',) else {k: row[k] for k in fields or ('code', 'status', 'reason') if k in row}
        result = {row['id']: select(row) for _, row in self._rows() if row['id'] in ids}
        if missing := ids - result.keys(): raise KeyError(sorted(missing))
        return result

    def update(self, ids, remove=(), **fields):
        'Patch one ID or an iterable of IDs. None is a JSON value; use remove to delete fields.'
        return self.update_many({id: fields for id in ([ids] if isinstance(ids, str) else ids)}, remove=remove)

    def update_many(self, changes, remove=()):
        'Patch {ID: fields} against fresh files; return changed field names. Unknown IDs write nothing.'
        files = groupby(self._rows(), 0, 1)
        known = {row['id'] for rows in files.values() for row in rows}
        if missing := changes.keys() - known: raise KeyError(sorted(missing))
        if 'id' in remove or any('id' in fields for fields in changes.values()): raise ValueError('case IDs are stable')
        result = {}
        for path, rows in files.items():
            changed = False
            for row in rows:
                if row['id'] not in changes: continue
                before = row.copy()
                for key in remove: row.pop(key, None)
                row.update(changes[row['id']])
                keys = sorted(k for k in before.keys() | row.keys() if k not in before or k not in row or before[k] != row[k])
                if keys:
                    result[row['id']] = keys
                    changed = True
            if changed: path.write_text(''.join(json.dumps(row, ensure_ascii=False, allow_nan=False, separators=(',', ':'))+'\n' for row in rows))
        return result


def lisp_tokens(text):
    'Token positions, including strings and character literals; omit Lisp comments.'
    pattern = r'#\|[\s\S]*?\|#|;[^\n]*|"(?:\\[\s\S]|[^"\\])*"|#\\(?:[()\s]|[^\s()]+)|#\d+[aA]|#(?=\()|[()]|[^\s()";]+'
    return [m for m in re.finditer(pattern, text) if not m[0].startswith((';', '#|'))]


def lisp_string(token): return re.sub(r'\\([\s\S])', r'\1', token[1:-1])


def array(shape, data, prototype=None):
    if prototype is None: prototype = fill(data[0]) if data else 0
    return dict(shape=shape, data=data, prototype=prototype)


def fill(value):
    if isinstance(value, dict) and 'shape' in value:
        return array(value['shape'], [fill(x) for x in value['data']], fill(value['prototype']))
    return ' ' if isinstance(value, str) else 0


def item(value):
    if isinstance(value, dict) and value.get('shape') == [] and not (isinstance(value['data'][0], dict) and 'shape' in value['data'][0]):
        return value['data'][0]
    return value


def _lisp_array(rank, row):
    shape, data = [], [row]
    for _ in range(rank):
        shape.append(len(row))
        row = row[0] if row else []
        data = [x for r in data for x in r]
    return array(shape, [item(x) for x in data])

def lisp_expected(text):
    "Read April's literal expectations, not arbitrary Common Lisp expressions."
    return _read_lisp(lisp_tokens(text))

def _read_lisp(items):
    tokens = (m[0] for m in items)
    def read(token=None):
        token = next(tokens) if token is None else token
        if token == '(':
            values = []
            for token in tokens:
                if token == ')': return values
                values.append(read(token))
            raise ValueError('unclosed Lisp list')
        if token.startswith('"'): return array([len(s := lisp_string(token))], list(s), ' ')
        if token == '#':
            values = read()
            return array([len(values)], [item(x) for x in values])
        if token.lower() == '#c':
            real, imag = read()
            return {'complex': [real, imag]} if imag else real
        if match := re.fullmatch(r'#(\d+)[aA]', token): return _lisp_array(int(match[1]), read())
        if token.startswith('#*'): return array([len(token) - 2], [int(c) for c in token[2:]])
        if token.startswith('#\\'):
            name = token[2:]
            return dict(Space=' ', Newline='\n', Return='\r', Tab='\t').get(name, name) if len(name) > 1 else name
        if re.fullmatch(r'[+-]?\d+/\d+', token): return float(Fraction(token))
        if re.fullmatch(r'[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eEdDfF][+-]?\d+)?', token): return float(re.sub('[dDfF]', 'e', token))
        raise ValueError(f'nonliteral Lisp expectation: {token}')
    value = read()
    if next(tokens, None) is not None: raise ValueError('additional Lisp expectation forms')
    return value if isinstance(value, dict) and 'shape' in value else array([], [value])


def scope(code):
    'Only explicit exclusions; uncertain language features remain review questions.'
    clean = re.sub(_dyalog_string+r"|⍝[^\n]*", '', code)
    if '«' in clean or '»' in clean: return 'excluded', 'host-language escapes are arbitrary FFI (§5.3)'
    files = 'NGET|NPUT|NREAD|NAPPEND|NREPLACE|NINFO|NTIE|NUNTIE|NCREATE|NDELETE|NCOPY|NMOVE|NEXISTS|NPARTS|NRESIZE|NLOCK|NERASE|NRENAME|NNAMES|NNUMS|NSIZE|NXLATE|MKDIR'
    files += '|FREAD|FAPPEND|FREPLACE|FSTAC|FSTIE|FTIE|FUNTIE|FCREATE|FERASE|FCOPY|FDROP|FRENAME|FRESIZE|FPROPS|FAVAIL|FSIZE|FNAMES|FNUMS|FLOCK|FHOLD|FLIB|FHIST|FCHK'
    if re.search(r'⎕(?:NS|CS|NEW|NA|CMD|SH|SHELL|CY|SAVE|LOAD|'+files+r')\b', clean, re.I):
        return 'excluded', 'namespaces, external calls, files or workspace facilities (§5.3)'
    if re.search(r'⎕(?:IO|CT|DCT|DIV|ML)\s*←', clean, re.I):
        return 'excluded', 'configurable origin/tolerance/division/migration modes; fixed policies (§3.1, §5.3)'
    if re.search(r'^\s*[)\]]\w|⎕SE\.|⎕(?:WC|WG|WN|NQ|DQ|OFF|CLASS|THIS|TPOOL|TALLOC|TGET|TPUT|TKILL|SPAWN)\b', clean, re.I):
        return 'excluded', 'system commands, GUI or interpreter process control (§5.3)'
    if '∞' in clean: return 'excluded', 'non-finite numeric values are outside the agreed finite-number policy'
    if '⍞' in clean or re.search(r'⎕[A-Za-z]+|⍠|⍫|«|»|\$\[|\{\s*\[|⍎|⍙|⍢|→', clean):
        return 'question', 'system facilities or dialect extension: see meta/reference-questions.md'
    return 'pending', 'not yet enabled; check prerequisites and expected result'


def record(source, line, code, **extra):
    status, reason = scope(code)
    return dict(id=f'{source}:{line}', code=code, status=status, reason=reason, **extra)

_NGN = re.compile(r'(←→|!!)')
_BPL_PARTS = re.compile(_dyalog_string+r"|⍝[^\n]*|\s+|[^'⍝\s]+")


def _compact(code): return ''.join(m[0] for m in _BPL_PARTS.finditer(code) if not m[0].isspace() and not m[0].startswith('⍝'))

def source_title(row):
    "Return a reference case's title, using upstream notes only when they still describe the code."
    if title := row.get('description', '').strip(): return title
    if row['id'].startswith('ngn:'):
        original = _NGN.split(row.get('upstream', ''), maxsplit=1)[0]
        if _compact(original)!=_compact(row['code']): return ''
        parts = re.finditer(_dyalog_string+r"|#([^\n]*)", row.get('expected_apl', ''))
        return next((m[1] for m in parts if m[1] is not None), '')
    if '/examples/' not in row['id']: return ''
    comments = []
    for line in row.get('original_code', '').splitlines():
        if line.startswith('⍝'): comments.append(line[1:].strip())
        elif line.strip() and not line.startswith('#!'): break
    return ' '.join(comments)

def ngn_cases(root):
    text = (root/'t.apl').read_text()
    cases = []
    for line, raw in enumerate(text.splitlines(), 1):
        if not raw.strip(): continue
        code, separator, expected = _NGN.split(raw, maxsplit=1)
        case = record('ngn', line, code.strip(), upstream=raw, origin=0)
        if separator == '!!': case['expected_error'] = expected.strip()
        else: case['expected_apl'] = expected.strip()
        case['reason'] = 'zero-origin/prototype/dialect review; then enable' if case['status'] == 'pending' else case['reason']
        cases.append(case)
    for path in sorted((root/'examples').glob('*.apl')):
        cases.append(record(f'ngn/examples/{path.stem}', 1, path.read_text(), expected_output=path.with_suffix('.out').read_text(), origin=0))
    return cases


def _april_case(source, form):
    text, head = form[0].string, form[1][0]
    line = text.count('\n', 0, form[0].start()) + 1
    raw = text[form[0].start():form[-1].end()]
    if not form[2][0].startswith('"'):
        return dict(id=f'{source}:{line}', upstream=raw, status='question', reason='host-wrapper assertion: extract its language behavior before excluding', code='')
    program = 3 if head in ('for', 'for-printed') else 2
    if not form[program][0].startswith('"'): raise ValueError(f'non-string April program at {line}')
    code = lisp_string(form[program][0])
    case = record(source, line, code, upstream=raw)
    if head == 'provision':
        case['role'] = 'setup'
        if case['status'] != 'excluded': case.update(status='setup', reason='Upstream demo setup; retained as source material for self-contained cases.')
        return case
    if head == 'is-error':
        case.update(expected_error='', reason='upstream requires an error; classify its kind against Dyalog before enabling')
        return case
    expected = text[form[program+1].start():form[-1].start()].strip()
    case.update(description=lisp_string(form[2][0]) if program==3 else '', expected_lisp=expected)
    if head == 'for-printed':
        case['expected_output'] = lisp_string(expected)
        if case['status'] == 'pending': case.update(status='question', reason='April display/exact-number policy differs; review presentation contract')
    else:
        try: case['expected'] = _read_lisp(form[program+1:-1])
        except (ValueError, StopIteration, TypeError) as e: case['expectation_note'] = str(e)
    if '⋆' in code:
        case['code'] = re.sub(_dyalog_string+r"|⍝[^\n]*|⋆", lambda m: '*' if m[0] == '⋆' else m[0], code)
        case['adaptation'] = 'April power alias ⋆ written with standard APL *'
    return case


def april_source(text, source):
    "Parse April Lisp test forms from `text` into reference case records."
    tokens, stack, forms = lisp_tokens(text), [], []
    for i, token in enumerate(tokens):
        if token[0] == '(': stack.append(i)
        elif token[0] == ')':
            start = stack.pop()
            if tokens[start+1][0] in ('is', 'is-error', 'for', 'for-printed', 'provision'): forms.append((start, i))
    assert not stack
    return [_april_case(source, tokens[start:end+1]) for start, end in sorted(forms)]


def april_file(path, source):
    "Parse April Lisp test forms from `path` into reference case records."
    return april_source(Path(path).read_text(), source)


def april_cases(root):
    cases = april_file(root/'spec.lisp', 'april')
    for path in sorted(root.glob('**/demo.lisp')):
        extra = april_file(path, 'april/'+path.relative_to(root).as_posix())
        for case in extra:
            case['requires'] = path.relative_to(root).as_posix()
            if case['status'] == 'pending': case.update(status='question', reason='library/demo definitions and setup required; see meta/reference-questions.md')
        cases.extend(extra)
    return cases


def tio_program(url):
    "Decode TIO's offline permalink payload; do not contact or execute TIO."
    if not url.startswith('https://tio.run/##'): return None
    payload = url.split('##', 1)[1].split('#', 1)[0].replace('@', '+')
    try: parts = zlib.decompress(base64.b64decode(payload + '=' * (-len(payload) % 4)), -15).split(b'\xff')
    except (ValueError, zlib.error, UnicodeError): return None
    return '\n'.join(p.decode() for p in parts[1:4] if p) if len(parts) > 1 and parts[0].startswith(b'apl-dyalog') else None


def aplcart_cases(root):
    cases = []
    for filename in ('table.tsv', 'tt.tsv'):
        with (root/filename).open() as f:
            reader = csv.reader(f, delimiter='\t', quoting=csv.QUOTE_NONE)
            for line, row in enumerate(reader, 1):
                if not row or row[0] == 'SYNTAX': continue
                row += [''] * (9-len(row))
                syntax, description, cls, kind, group, category, keywords, tio, docs = row[:9]
                case = record(f'aplcart/{filename}', line, syntax, description=description, category=category, kind=kind)
                case.update(syntax=syntax, source_class=cls, group=group, keywords=keywords, tio=tio, docs=docs)
                program = tio_program(tio)
                if program:
                    case['example'] = program
                    status, reason = scope(program)
                    if status in ('excluded', 'question'): case['example_note'] = reason
                if case['status'] == 'pending': case['reason'] = 'supply/review concrete arguments and independent expected result'
                cases.append(case)
    return cases


def import_sources(links):
    'Return every core assertion/demo and catalogue row in the three local snapshots.'
    links = Path(links)
    return dict(ngn=ngn_cases(links/'ngn'), april=april_cases(links/'april'), aplcart=aplcart_cases(links/'aplcart'))


def bqn(src, links='links'):
    "Run BQN `src` with the JavaScript implementation in the `BQN` checkout under `links`, returning what it prints."
    res = subprocess.run(['node', Path(links)/'BQN'/'bqn.js', '-p', src], capture_output=True, text=True)
    # bqn.js exits with 0 on a BQN error, and writes the error to stderr in colour.
    if err := re.sub(r'\x1b\[[\d;]*m', '', res.stderr).strip(): raise ValueError(err)
    return res.stdout.rstrip('\n')


REFERENCE_ENCODER = r'''
RefElement←{0≠≡⍵:'array'(RefArray ⍵) ⋄ ' '=⊃0⍴⍵:'char'⍵ ⋄ 0≠11○⍵:'complex'(9 11○⊂⍵) ⋄ 'number'⍵}
RefArray←{(⍴⍵)(RefElement¨,⍵)(RefElement⊃0⍴⍵)}
'''


def dyalog_expected(apl, expression):
    'Capture a reviewed expression through REFERENCE_ENCODER installed in Dyalog.'
    def element(tagged):
        tag, value = tagged
        if tag == 'array': return decode(value)
        if tag == 'complex': return {'complex': value}
        return value
    def decode(value):
        shape, data, prototype = value
        return dict(shape=shape, data=[element(x) for x in data], prototype=element(prototype))
    return decode(apl.pyval('RefArray ('+expression+')'))


def capture_ngn_expectations(apl, cases):
    "Evaluate only ngn's closed literal expectations, never arbitrary upstream code."
    from .dyalog import AplError
    captured = 0
    for case in cases:
        expression = case.get('expected_apl', '')
        clean = re.sub(_dyalog_string, '', expression)
        if not expression or not re.fullmatch(r'[\d\s.EeJj¯⍴⊂(),⍬]*', clean): continue
        try: case['expected'] = dyalog_expected(apl, expression)
        except AplError as e:
            case['expectation_note'] = 'Dyalog rejected the upstream expectation: '+str(e)
            continue
        case['oracle'] = 'upstream RHS captured in Dyalog 20.0.53963.0; IO=1 CT=1E-14 DIV=0 ML=1'
        captured += 1
    return captured


def capture_aplcart_examples(apl, cases):
    'Capture closed, small calculator examples; leave other recipes pending for review.'
    from .dyalog import AplError
    captured = 0
    for case in cases:
        if case['status'] != 'pending' or not case.get('example'): continue
        lines = [line.strip() for line in case['example'].splitlines() if line.strip()]
        if not all(line.startswith('⎕←') for line in lines): continue
        expressions = [line[2:].strip() for line in lines]
        # Dyalog captures the expectation from its own array notation, but the case keeps a BPL list.
        dyalog_code = expressions[0] if len(expressions) == 1 else '('+' ⋄ '.join(expressions)+')'
        code = expressions[0] if len(expressions) == 1 else '['+';'.join(expressions)+']'
        clean = re.sub(_dyalog_string, '', dyalog_code)
        if not re.fullmatch(r'[\d\s.EeJj¯+\-×÷⍴,⊂⊃↑↓⌽⊖⍉≢=≠<≤>≥⍳/⌿\\⍀()⍬⋄]*', clean): continue
        if any(float(n) > 1000 for n in re.findall(r'\d+(?:\.\d*)?(?:[eE][¯-]?\d+)?', clean.replace('¯', '-'))): continue
        try: expected = dyalog_expected(apl, dyalog_code)
        except AplError as e:
            case['expectation_note'] = 'Dyalog rejected the concrete example: '+str(e)
            continue
        case.update(code=code, expected=expected, adaptation='TIO output expressions collected as one value; original recipe and example retained',
            oracle='concrete TIO example executed in Dyalog 20.0.53963.0; IO=1 CT=1E-14 DIV=0 ML=1')
        captured += 1
    return captured


def write_cases(directory, sources, replace=False):
    'Write data artifacts; replacing reviewed records requires an explicit flag.'
    directory = Path(directory)
    directory.mkdir(parents=True, exist_ok=True)
    for source, cases in sources.items():
        with (directory/f'{source}.jsonl').open('w' if replace else 'x') as f:
            for case in cases: f.write(json.dumps(case, ensure_ascii=False, separators=(',', ':'))+'\n')
    return {source: len(cases) for source, cases in sources.items()}

REPORT = 'meta/reference-scan.json'

def scan(directory='provenance', source='', match='', timeout=.25, report=REPORT):
    "Check pending cases with independent expectations; never change fixture metadata."
    from basedpl.worker import Worker
    rows, inventory = [], Counter()
    worker = Worker()
    try:
        for path, case in Corpus(directory)._rows(source):
            if match and not re.search(match, case['id']+' '+case['code']): continue
            if case['status'] != 'pending':
                inventory[case['status']] += 1
                continue
            if 'expected' not in case and not case.get('expected_code') and not case.get('expected_error'):
                inventory['needs expectation'] += 1
                continue
            clean = re.sub(_dyalog_string+r"|⍝[^\n]*", '', case['code'])
            if '?' in clean:
                inventory['random: review separately'] += 1
                continue
            try: result = worker.request(dict(case=case), timeout=timeout)
            except (TimeoutError, EOFError, BrokenPipeError) as e:
                result = dict(status='worker failure', message=str(e), diagnostics=worker.diagnostics)
                worker.close()
                worker = Worker()
            rows.append(dict(file=str(path), case=case, **result))
    finally: worker.close()
    result = dict(inventory=dict(inventory), results=rows)
    path = Path(report)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(result, ensure_ascii=False, indent=2)+'\n')
    print(f'{len(rows)} checked: {dict(Counter(r["status"] for r in rows))}')
    print(f'Not scanned: {dict(inventory)}')
    print(f'Review: {report}')
    return result


def selected(report, source='', match='', status='pass'):
    rows = json.loads(Path(report).read_text())['results']
    return [r for r in rows if (not source or Path(r['file']).stem == source) and (not status or r['status'] == status)
        and (not match or re.search(match, r['case']['id']+' '+r['case']['code']+' '+r.get('message', '')))]


def review(report=REPORT, source='', match='', status='pass', limit=20, details=False):
    rows = selected(report, source, match, status)
    for row in rows[:limit or None]:
        case = row['case']
        print(f'{case["id"]} [{row["status"]}] {row.get("kind", "")} {row.get("message", "")}')
        print('  '+case['code'].replace('\n', ' ⋄ '))
        if details: print(json.dumps(row, ensure_ascii=False, indent=2))
    print(f'{len(rows)} matching; {min(limit or len(rows), len(rows))} shown')


def activate(report=REPORT, source='', match='', output='tests/reference'):
    "Activate reviewed passing selections only if their saved fixture records are unchanged."
    from basedpl.bpltests import add
    rows = selected(report, source, match)
    if not rows:
        print('Activated 0 reviewed cases')
        return
    updates = {r['case']['id']: r['case'] for r in rows}
    corpus = Corpus(Path(rows[0]['file']).parent)
    current = corpus.get_many(updates, '*')
    for id, case in updates.items():
        if current[id] != case: raise ValueError(f'{id}: fixture changed since scan; rescan before activation')
    add(list(updates), output, corpus.directory)
    print(f'Activated {len(updates)} reviewed cases')

"Word names and composition over the interpreter's immutable function nodes."
import builtins
from keyword import iskeyword
from unicodedata import normalize
from . import Array, _Operators, _Expression, _Function, _array, _show, bpl, symbols
from ._core import _builtin_names, _number_marks

_HOLE = object()


def _build(kind, *operands, valence=0):
    if any(o is _HOLE or isinstance(o, _Pending) for o in operands): return _Pending(kind, operands, valence)
    values = [o._inner if isinstance(o, Function) else _array(o) for o in operands]
    return Function(_Function.build(kind, values), valence=valence)

class _Combinators(_Operators):
    def __bool__(self): raise TypeError('a BPL function has no truth value')
    def __or__(self, value): return _build('↢', self, value, valence=1)
    def __ror__(self, value): return _build('↣', value, self, valence=1)
    def __pow__(self, counts): return _build('⍣', self, counts)
    def __getitem__(self, index): return _build('∘', Function(_Function.selection(index, _array)), self, valence=self._valence)
    def __lshift__(self, g): return _build('∘', self, g)
    def __rshift__(self, g): return _build('∘', g, self)
    def __matmul__(self, g):
        if not isinstance(g, _Combinators): raise TypeError('inner product requires two functions')
        return _build('.', self, g)
    def __rmatmul__(self, g): raise TypeError('inner product requires two functions')

class _Pending(_Combinators):
    "Function construction awaiting operator operands, innermost first."
    def __init__(self, kind, operands, valence): self.kind, self.operands, self._valence = kind, operands, valence
    def __repr__(self): return self.kind + '(' + ', '.join('□' if o is _HOLE else repr(o) for o in self.operands) + ')'
    def __call__(self, operand):
        values = list(self.operands)
        for i,o in enumerate(values):
            if isinstance(o, _Pending):
                values[i] = o(operand)
                break
        else:
            i = next(i for i,o in enumerate(values) if o is _HOLE)
            values[i] = operand
        return _build(self.kind, *values, valence=self._valence)

class _Help:
    "Gives the class its docstring, and each function its own help."
    def __init__(self, doc): self.doc = doc
    def __get__(self, obj, cls=None): return self.doc if obj is None else obj.inspect()['help']

class Function(_Combinators):
    "A BPL function node."
    def __init__(self, inner, valence=0): self._inner, self._valence = inner, valence
    def __repr__(self): return repr(self._inner)
    def __dir__(self): return sorted(set(super().__dir__()) | _builtins.keys())
    def __getattr__(self, name):
        name = _prefix(name, set(dir(type(self))) | _builtins.keys())
        if name not in _builtins: return getattr(self, name)
        tines = self.__dict__.get('_tines', (self,)) + (_builtin(name),)
        result = bpl.fn(*tines)
        result._tines = tines
        return result
    def inspect(self):
        "BPL source and help, without running the function."
        info = bpl._session.inspect(function=self._inner)
        calls = ('f(right) or f(left, right)', 'f(right)', 'f(left, right); f(right) binds the right argument')[self._valence]
        title, _, rest = info['help'].partition('\n')
        info['help'] = f"{title.removeprefix('# ')}\n\nCalls: {calls}\n{rest}"
        return info
    @property
    def source(self): return self.inspect()['source']
    __doc__ = _Help(__doc__)
    def __call__(self, *args, **kwargs):
        "Call with `ω` or `α, ω`. Keywords alone make one keyed argument; with positional arguments they supply `α`."
        if len(args) == 1 and not kwargs and isinstance(args[0], Function): return atop(self, args[0])
        if kwargs: args = (kwargs,) if not args else (kwargs, args[0] if len(args) == 1 else list(args))
        if len(args) == 1 and self._valence == 2: return _build('↢', self, args[0], valence=1)
        if len(args) not in (1, 2) or len(args) == 2 and self._valence == 1: raise TypeError('wrong number of arguments for this BPL function')
        return self._invoke([_array(o) for o in args])
    def __rrshift__(self, value): return self(value)
    def _invoke(self, args): return bpl._call(self._inner, args, _show).value

class _Attaching(Function):
    "`f.undo` or `f.derivative`. Called with one function `g`, it attaches `g` to `f` as its inverse or derivative, as `f⁻←g` and `f∂←g` do in BPL."
    def __init__(self, glyph, f, attach, valence):
        super().__init__(_build(glyph, f)._inner, valence)
        self._f, self._attach = f, attach
    def __call__(self, *args, **kwargs):
        if len(args) == 1 and not kwargs and isinstance(args[0], Function): return Function(getattr(self._f._inner, self._attach)(args[0]._inner))
        return super().__call__(*args, **kwargs)

class Operator:
    "A BPL operator held as a value, as a module record holds it. Call it with its operand, or both operands of a dyadic operator, to get a `Function`."
    def __init__(self, inner): self._inner = inner
    def __repr__(self): return repr(self._inner)
    def __call__(self, *operands): return Function(self._inner.derive(*[o._inner if isinstance(o, Function) else _array(o) for o in operands]))

def fork(f, g, h):
    f, h = (o if isinstance(o, _Combinators) else _build('⍨', o) for o in (f, h))
    return _build('fork', f, g, h)
def atop(f, g, *rest):
    for h in (g, *rest): f = _build('∘', f, h)
    return f

def _python_name(name):
    name = normalize('NFKC', name.replace('-', '_'))
    return name+'_' if iskeyword(name) else name

def _symbol_names(s): return tuple(_python_name(s[k]) for k in ('name', 'monad', 'dyad'))
# Every documented name of an operator is a property, in Python spelling. Its glyph name gives the derived function with both
# valences, and each name for what it does gives the valences that name covers. A dyadic operator's property waits for its right
# operand. `f.axis(axes)` spells `⍠`, `f.undo` spells `⁻`, and number-marker properties use their native word names.
# `f.undo(g)` and `f.derivative(g)` attach `g` as an inverse or derivative.
_marks = dict(_number_marks)
_operators = {'undo': ('⁻', False, 0)} | {name: (glyph, False, 0) for glyph, name in _marks.items()}  # Python name: glyph, whether the operator is dyadic, and the derived function's valence
_operator_names = {}  # An operator's glyph: its default name, then its names with one argument and with two, in Python spelling
for _s in symbols:
    if not _s['kind'].endswith('-operator'): continue
    _glyph, _dyadic = _s['glyph'], _s['kind'] == 'dyadic-operator'
    _name, _monad, _dyad = _symbol_names(_s)
    _operators[_name] = (_glyph, _dyadic, 0)
    for _valence, _alias in enumerate((_monad, _dyad), 1):
        if _alias: _operators[_alias] = (_glyph, _dyadic, _valence if _dyad else 0)
    _operator_names[_glyph] = (_name if _dyad and _dyad != _monad else _monad, _monad, _dyad or _monad)
_ATTACHING = dict(undo='with_inverse', derivative='with_derivative')

def _operator(name, glyph, dyadic, valence):
    if name in _ATTACHING:
        return property(lambda self: _Attaching(glyph, self, _ATTACHING[name], valence) if isinstance(self, Function) else _build(glyph, self, valence=valence))
    if dyadic: return property(lambda self: _build(glyph, self, _HOLE, valence=self._valence if glyph == '⍠' else valence))
    return property(lambda self: _build(glyph, self, valence=valence))
for _name, _spec in _operators.items(): setattr(_Combinators, _name, _operator(_name, *_spec))
for _name in _marks.values(): setattr(Array, _name, property(lambda self, name=_name: getattr(bpl.same, name)(self)))

_builtins = {}
for _spelling, _name, *_forms in _builtin_names:
    for _alias in (_spelling, _name): _builtins[_alias] = _builtins[_python_name(_alias)] = (_spelling, 0)
    for _valence, _alias in enumerate(_forms, 1):
        if _alias: _builtins[_alias] = _builtins[_python_name(_alias)] = (_spelling, _valence)

__all__ = ['Function', 'Operator', 'fork', 'atop', *(name for name in _builtins if name.isidentifier() and not iskeyword(name) and not hasattr(builtins, name))]

def _builtin(name):
    "Resolve a builtin with operation-name valence."
    source, valence = _builtins.get(name, (name if name.startswith('•') else '•'+name, 0))
    try: inner = _Function.builtin(source)
    except ValueError: raise AttributeError(f'unknown builtin function: {name!r}') from None
    return Function(inner, valence)

def _prefix(name, names):
    "Resolve an exact name or a unique prefix, listing ambiguous matches."
    if name in names: return name
    matches = sorted(n for n in names if not n.startswith('_') and n.startswith(name)) if not name.startswith('_') else []
    if len(matches) == 1: return matches[0]
    if matches: raise AttributeError(f'ambiguous name {name!r}: {", ".join(matches)}')
    raise AttributeError(f'unknown name: {name!r}')

def __getattr__(name): return _builtin(_prefix(name, _builtins))
def __dir__(): return sorted(set(globals()) | _builtins.keys())

def _glyph(glyph):
    "The primitive function `glyph`, with both valences."
    return Function(_Function.builtin(glyph))

def _binary(f, x, y):
    if isinstance(f, str): f = _glyph(f)
    if isinstance(x, _Expression) or isinstance(y, _Expression): return _Expression(x, f, y)
    composed = isinstance(x, _Combinators) or isinstance(y, _Combinators)
    try:
        if composed: operands = [o if isinstance(o, _Combinators) else _array(o) for o in (x, y)]
        else: args = [_array(o) for o in (x, y)]
    except TypeError: return NotImplemented
    return fork(operands[0], f, operands[1]) if composed else f._invoke(args)

def _unary(f, y):
    if y is NotImplemented: return NotImplemented
    if isinstance(f, str): f = _glyph(f)
    if isinstance(y, _Expression): return _Expression(f, y)
    return atop(f, y) if isinstance(y, _Combinators) else f(y)

def _bitwise(glyph, *operands):
    if glyph == '∨' and any(isinstance(o, _Combinators) for o in operands): return NotImplemented
    try: operands = [o if isinstance(o, (Array, _Combinators, _Expression)) else Array(o) for o in operands]
    except TypeError: return NotImplemented
    f = _glyph(glyph).bitwise
    return _unary(f, *operands) if len(operands) == 1 else _binary(f, *operands)

_matrix_product = _glyph('+').inner_product(_glyph('×')).rank(2)

def _matmul(x, y):
    if isinstance(x, _Combinators) or isinstance(y, _Combinators): raise TypeError('inner product requires two arrays or two functions')
    if isinstance(x, _Expression) or isinstance(y, _Expression): return _Expression(x, _matrix_product, y)
    try: x, y = (o if isinstance(o, Array) else Array(o) for o in (x, y))
    except TypeError: return NotImplemented
    return _matrix_product(x, y)

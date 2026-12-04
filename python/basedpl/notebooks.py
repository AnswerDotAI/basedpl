"""BPL magics and BPL output display for Jupyter and IPython

Docs: https://bpl.fast.ai/magics.md"""

import html, re, basedpl
from pathlib import Path
from IPython import get_ipython
from IPython.core.completer import SimpleCompletion, context_matcher
from IPython.display import Javascript, display
from IPython.paths import get_ipython_dir
from . import symbols
from .ipython import load_ipython_extension as _load_help

__all__ = ['AplOut', 'display_event', 'BPLMagic', 'create_magic', 'load_ipython_extension', 'create_ipython_config']


class AplOut(str):
    "APL output text, displayed in the BPL code font where HTML is available."
    def __repr__(self): return str(self)
    def _repr_html_(self): return f'<pre class="bpl_out">{html.escape(self.rstrip(chr(10)))}</pre>'


def display_event(e):
    "Display one output event, using its MIME bundle for a rich result. Text output is printed without adding a line ending."
    data = e['data']
    if e['kind'] == 'text': print(data['text/plain'], end='')
    elif set(data) == {'text/plain'}: display(AplOut(data['text/plain']))
    else: display(data, raw=True)


class BPLMagic:
    "IPython BPL magics that evaluate in the workspace `basedpl.bpl`."
    def bpl(self, line, cell=None):
        "Evaluate a line of BPL and return its native value, or evaluate a cell and display it as a BPL session."
        display(Javascript(r"""if (window.loadBplInput) window.loadBplInput();
else import('https://cdn.jsdelivr.net/npm/basedpl/browser/bpl-editor.js').then(m => m.install());"""))
        code = line if cell is None else cell.rstrip()
        show = not (cell is not None and code.endswith(';'))
        if not show: code = code[:-1]
        result = basedpl.bpl._eval(code, {}, display_event if show else None, echo=cell is not None)
        if cell is None: return result.value

    @context_matcher(identifier='basedpl.names')
    def complete(self, context):
        "Complete visible BPL names in `%bpl` and `%%bpl`."
        empty = dict(completions=[])
        before = '\n'.join(context.full_text.split('\n')[:context.cursor_line] + [context.text_until_cursor])
        if m := re.match(r'%%bpl[^\S\n]*\n', before): code = before[m.end():]
        elif m := re.match(r'\s*(?:\w+\s*=\s*)?%bpl\s+', context.text_until_cursor): code = context.text_until_cursor[m.end():]
        else: return empty
        if any(m.end() == len(code) for m in re.finditer(r""""(?:[^"]|"")*(?:"|$)|'(?:[^\n]'?|$)|⍝[^\n]*""", code)): return empty
        start = len(code)
        glyphs = {s['glyph'] for s in symbols} - {'•'}
        while start and code[start-1] not in glyphs and (code[start-1].isalnum() or code[start-1] in '_∆⍙•'): start -= 1
        prefix = code[start:]
        if not prefix: return empty
        return dict(completions=[SimpleCompletion(n, type='BPL name') for n in basedpl.bpl.complete(prefix)],
            matched_fragment=prefix, suppress=True)


def create_magic(shell=None):
    "Register the `%bpl` and `%%bpl` magics and their tab completer with `shell`. The magics evaluate in `basedpl.bpl`, which is given the BPL prompt's display settings."
    if shell is None: shell = get_ipython()
    basedpl.bpl._session.make_interactive()
    magic = BPLMagic()
    shell.register_magic_function(magic.bpl, 'line_cell', 'bpl')
    matchers = shell.Completer.custom_matchers
    matchers[:] = [m for m in matchers if getattr(m, 'matcher_identifier', None) != 'basedpl.names']
    matchers.append(magic.complete)
    _load_help(shell)
    return magic


def load_ipython_extension(ipython):
    "Register the BPL magics when IPython loads this extension."
    create_magic(shell=ipython)


def create_ipython_config():
    "Add `basedpl.notebooks` to the default IPython profile's extensions; called by `bpl-install-magic`"
    ipython_dir = Path(get_ipython_dir())
    cf = ipython_dir/'profile_default'/'ipython_config.py'
    cf.parent.mkdir(parents=True, exist_ok=True)
    if cf.exists() and 'basedpl.notebooks' in cf.read_text(): return print('BPL magics already installed!')
    with cf.open(mode='a') as f: f.write("\nc.InteractiveShellApp.extensions.append('basedpl.notebooks')\n\n")
    print(f"Jupyter config updated at {cf}")

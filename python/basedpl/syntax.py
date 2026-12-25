"Parse BPL source into a tree of nodes, for tools that read or rewrite source."
from itertools import pairwise
from dataclasses import dataclass
from fastcore.tools import replace_spans as edit
from . import BplError, symbols
from ._core import _parse

_separators = '⁝' + ''.join(next(s['hanzi'] for s in symbols if s['glyph'] == '⁝'))
_unseparate = str.maketrans('', '', _separators)

@dataclass(frozen=True)
class Node:
    "A parse tree node: its kind, its character span in the parsed text, its own source text, its child nodes, and the `BplError` of an `Error` node."
    kind:str
    span:tuple
    text:str
    children:tuple
    error:BplError|None = None

    def walk(self):
        "This node, then each descendant, in source order."
        yield self
        for child in self.children: yield from child.walk()

    def edit(self, edits):
        "This node's text with each `(span, new)` pair in `edits` replaced. Spans are offsets in the parsed text, like `Node.span`. They must lie in this node and not overlap."
        start = self.span[0]
        return edit(self.text, (((a-start, b-start), new) for (a, b), new in edits))

    def _lines(self, depth):
        yield f'{"  "*depth}{self.kind} {self.span[0]}:{self.span[1]} {self.text!r}'
        for child in self.children: yield from child._lines(depth+1)

    def __repr__(self): return '\n'.join(self._lines(0))

def parse(text):
    "The parse tree of BPL `text`, as a `Program` node. Lines that don't parse become `Error` nodes."
    def node(kind, start, end, children, error):
        return Node(kind, (start, end), text[start:end], tuple(node(*c) for c in children), error and BplError(error, []))
    return node(*_parse(text))

def linear(text):
    "Show BPL's structural grouping. Literal strands are in brackets and multi-token runs in parentheses, except beside a run-ending dot. Multi-token bracket items use ` ; `. A literal touching a name, as in `x1`, is parenthesized."
    dotted = lambda n: n and n.kind == 'Run' and n.children[-1].text == "."
    def form(n, before=None, gap=''):
        if n.kind in ('Comment', 'Error'): return n.text
        if n.kind in ('Name', 'System', 'Literal'):
            own = n.text if n.kind != 'Literal' or n.text.startswith(('"', "'")) else n.text.translate(_unseparate)
            separated = before and gap and not gap.strip(_separators)
            attached = before and not gap and before.kind == 'Name' and n.kind == 'Literal'
            return f'({own})' if separated or attached else own
        cells = n.children
        semis = (n.kind == 'ArrayLiteral' and n.text.startswith('[') and any(len(c.children) > 1 for c in cells)
            and all(text[a.span[1]:b.span[0]].isspace() for a, b in pairwise(cells)))
        parts, pos, prev = [], n.span[0], None
        for c in cells:
            gap = text[pos:c.span[0]]
            parts.append(' ; ' if semis and prev else gap.translate(_unseparate))
            parts.append(form(c, prev, gap))
            pos, prev = c.span[1], c
        own = ''.join(parts) + text[pos:n.span[1]].translate(_unseparate)
        if n.kind == 'Strand': return f'[{own}]'
        grouped = n.kind == 'Run' and not (dotted(n) or dotted(before))
        return f'({own})' if grouped or (n.kind == 'Group' and not n.text.startswith('(')) else own
    return form(parse(text))

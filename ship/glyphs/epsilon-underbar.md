# `⍷` — Groups / Find

Function. Keys: `Alt-Minus e`. Hanzi: `寻/群` (`尋/群`). Ranks: `∞` monadic, `∞ ∞` dyadic

`⍷Y` gives the positions of each distinct major cell of `Y`, matched and ordered as by [`∪`](down-shoe.md). On a keyed axis, the positions are keys. In Dyalog, this is `{⊂ω}⌸Y`.

```bpl
⍷"abca"             ⍝ (0 3◇1◇2)ₓ
```

`X⍷Y` marks starting positions where the whole pattern `X` occurs in `Y`. The result has `Y`'s shape. Overlapping occurrences are marked.

```bpl
"ana"⍷"banana"      ⍝ $f $t $f $t $f $f
1 1⍷1 1 1          ⍝ $t $t $f
```

Works with multidimensional patterns, and compares items with [tolerance](../evaluation.md#equality-and-ordering).

## See also

[Key `⌸`](quad-equal.md) applies a function to each group. [Where `⍸`](iota-underbar.md) converts Find’s mask to the starting positions of the matches.

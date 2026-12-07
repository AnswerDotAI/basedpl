# `=` — Classify / Equal

Function. Hanzi: `等`. Ranks: `∞` monadic, `0 0` dyadic

`=Y` classifies the major cells of `Y`. The result has a row for each distinct cell, in order of first occurrence, and a column for each cell of `Y`. An item is `$t` where its column's cell equals its row's cell.

```bpl
="aba"            ⍝ [$t $f $t◇$f $t $f]
```

`X=Y` tests equality, pervasively. NaN equals nothing, as IEEE 754 defines.

```bpl
1 2 3=2            ⍝ $f $t $f
0.3=0.1+0.2        ⍝ $t
"abc"='b'          ⍝ $f $t $f
```

See [tolerance](../evaluation.md#equality-and-ordering) for numeric comparisons.

## Inverse

On Booleans, `=` is its own inverse with either argument fixed.

```bpl
1 0=⁻1 1   ⍝ $t $f
```

## See also

[Groups `⍷`](epsilon-underbar.md) lists positions in each class instead of giving a row of Booleans. [Match `≡`](equal-underbar.md) compares two whole arrays and returns one Boolean.

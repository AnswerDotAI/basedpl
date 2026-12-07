# `↓` — Split / Drop

Function. Keys: `Alt-j`. Hanzi: `去/拆`. Ranks: `1` monadic, `1 ∞` dyadic

`↓Y` nests vectors along the last axis.

```bpl
↓2 3ρι6ₓ            ⍝ [[0 1 2] [3 4 5]]ₓ
```

`N↓Y` drops from the front; negative `N` drops from the end.

```bpl
2↓1 2 3 4          ⍝ 3 4
¯2↓1 2 3 4         ⍝ 1 2
```

With [axes](quad-colon.md), `⍠K` selects the split axis or the drop axes.

```bpl
↓₀2 3ρι6ₓ          ⍝ [[0 3] [1 4] [2 5]]ₓ
```

Vector counts apply to successive leading axes. Overdrop gives an empty axis.

```bpl
1 1↓2 3ρι6ₓ         ⍝ [4 5◇]ₓ
5↓1 2              ⍝ ⍬
```

## Inverse

`↓⁻Y` mixes the items of `Y` into one array.

```bpl
↓⁻[1 2;3 4]   ⍝ [1 2◇3 4]
```

## See also

[Mix `⊃`](right-shoe.md) assembles the vectors that Split produces. [Take `↑`](up-arrow.md) keeps a prefix or suffix instead of dropping it.

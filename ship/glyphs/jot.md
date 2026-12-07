# `∘` — Atop

Dyadic operator. Keys: `Alt-t`. Hanzi: `承`

`f∘g Y` is `f(g Y)`, and `X f∘g Y` is `f(X g Y)`.

```bpl
2 -∘+ 3            ⍝ ¯5
```

## Inverse

`(f∘g)⁻Y` is `g⁻ f⁻ Y`. `X(f∘g)⁻Y` is `X g⁻ f⁻ Y`.

```bpl
(-∘÷)⁻¯0.5   ⍝ 2
```

## See also

A [two-function train `(f g)`](parentheses.md) also forms an atop. [Over `⍥`](circle-diaeresis.md) applies `g` to both arguments before `f`. Use [Rank `⍤`](jot-diaeresis.md) to apply a function to cells of a chosen rank.

# `⊢` — Same / Right

Function. Keys: `Alt-'`. Hanzi: `右`. Ranks: `∞` monadic, `∞ ∞` dyadic

`⊢Y` and `X⊢Y` return `Y`.

```bpl
⊢1 2               ⍝ 1 2
1 2⊢3 4            ⍝ 3 4
```

Both arguments are evaluated.

## Inverse

`⊢⁻` is `⊢`.

```bpl
3⊢⁻5   ⍝ 5
```

## See also

[Left `⊣`](left-tack.md) returns the other argument in a dyadic call. [Unary `ᵘ`](superscript-u.md) calls a function on the right argument alone.

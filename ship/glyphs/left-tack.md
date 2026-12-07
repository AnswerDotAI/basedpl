# `⊣` — Same left / Left

Function. Keys: `Alt-;`. Hanzi: `左`. Ranks: `∞` monadic, `∞ ∞` dyadic

`⊣Y` returns `Y`.

```bpl
⊣1 2               ⍝ 1 2
```

`X⊣Y` returns `X`. Both arguments are evaluated.

```bpl
1 2⊣3 4            ⍝ 1 2
```

## Inverse

`⊣⁻` is `⊣`. `X⊣⁻Y` is `Y`, which must match `X`.

```bpl
3⊣⁻3   ⍝ 3
```

## See also

In a [train](parentheses.md), `⊣` selects the left argument and [Right `⊢`](right-tack.md) selects the right. Both return their argument on a monadic call.

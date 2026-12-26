# `∞` — Infinity

Literal. Keys: `Alt-8`. Hanzi: `永`

`∞` and `¯∞` are approximate real infinities.

```bpl
∞+3                ⍝ ∞
3÷∞                ⍝ 0
⌊/⍬                ⍝ ∞
⌈/⍬                ⍝ ¯∞
```

`¯∞` < every finite real < `∞`. Each infinity equals itself. `⌊/` and `⌈/` of an empty array of numbers are infinite, even for exact arrays. Under [static kinds](../numbers.md#static-kinds), an empty array of integers gives the greatest or least number of its type instead. Under dynamic kinds, the functions that [Infinities and NaN](../numbers.md#infinities-and-nan) lists raise `DOMAIN` where they have no result, as `∞∨2` does. The following undefined results give NaN. Results at infinities and NaNs can differ by execution route, as [Accuracy](../numbers.md#accuracy) describes:

```bpl
∞-∞                ⍝ $n
0×∞                ⍝ $n
```

[Infinities and NaN](../numbers.md#infinities-and-nan) covers how infinities combine with exact numbers.

## Errors

- `DOMAIN`: an infinite index or count

## See also

[Power `⍣`](star-diaeresis.md) takes `∞` for iteration to a fixed point. In [Index `⌷`](squad.md), `∞` keeps all remaining axes and `¯∞` inserts a new one.

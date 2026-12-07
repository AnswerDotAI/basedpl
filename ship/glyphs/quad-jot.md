# `⌻` — Roots / Polyval

Function. Keys: `Alt-q t`. Hanzi: `零/值`. Ranks: `1` monadic, `1 0` dyadic

J's `p.` family.

## Coefficients

`C⌻X` evaluates the polynomial with coefficients `C` at `X`, constant term first. [Decode](up-tack.md) uses the opposite order.

```bpl
[1 2 3]ₓ⌻[0 1 2]ₓ   ⍝ [1 6 17]ₓ
```

`⌻C`: leading coefficient and numerical roots, as a nested pair. Ignores trailing zeros. Constants have no roots.

```bpl
≢1⊃⌻1 0 1           ⍝ 2ₓ
```

## Multiplier and roots

`[M R]⌻X`: `M××/X-R`. `⊂R` assumes `M=1`; use `⊂,R` for one root. `⌻⁻[M R]` gives the coefficients.

```bpl
[2;1 3]ₓ⌻[0 1 2 3]ₓ        ⍝ [6 0 ¯2 0]ₓ
⌻⁻[2;1 3]ₓ               ⍝ [6 ¯8 2]ₓ
⌻⁻⊂[1 3]ₓ                ⍝ [3 ¯4 1]ₓ
```

## Coefficient/exponent tables

Enclosed matrix: one row per term, coefficient then exponents. Enclose one coordinate vector to evaluate one point. A number alone is used for every variable. The result has one answer for each item of `X`.

```bpl
t←⊂[1 2 0◇1 0 2]ₓ
t⌻⊂[3 4]ₓ                               ⍝ 25ₓ
t⌻[3 4;5 12]ₓ                           ⍝ [25 169]ₓ
⊂[2 1r2◇3 1r4] ⌻ 16                    ⍝ 14
⌻⁻⊂[1 5◇¯1 0]ₓ                         ⍝ [¯1 0 0 0 0 1]ₓ
```

`⌻` evaluates a table with fractional and negative exponents. `⌻⁻` of a table requires one variable and nonnegative whole exponents, and adds together terms of the same degree.

Derivative coefficients: `1↓C×ι≢C`. Integral: `K,C÷↦≢C`. See [Derivative](partial.md).

## Errors

- `LENGTH`: wrong coordinate count
- `DOMAIN`: nonnumeric data, invalid conversion exponents or failed root solve

## See also

[Decode `⊥`](up-tack.md) evaluates coefficients in the opposite order, highest degree first. [Optimize `⇄`](right-left-arrows.md) can find a root of a function given a starting point.

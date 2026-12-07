# `×` — Sign / Multiply

Function. Keys: `Alt-m`. Hanzi: `乘/号` (`乘/號`). Ranks: `0` monadic, `0 0` dyadic

`×Y` gives the sign of `Y`: zero, or `Y÷|Y`. The sign of a real number is an exact integer. Pervasive.

```bpl
×¯3 0 4           ⍝ [¯1 0 1]ₓ
×0j2              ⍝ 0j1
```

`X×Y` multiplies. Pervasive.

```bpl
2ₓ×[1 2 3]ₓ       ⍝ [2 4 6]ₓ
```

## Inverse

`×⁻Y` gives back `Y` when `Y` is a possible sign: `¯1`, `0`, `1` or a unit complex number. With either argument fixed, `×⁻` divides by the fixed argument, which must hold no zero.

```bpl
×⁻¯1    ⍝ ¯1
4×⁻12   ⍝ 3
```

## See also

[Magnitude `|`](stile.md) gives the absolute value without the sign. [Divide `÷`](obelus.md) undoes multiplication by a nonzero factor when the product is exact.

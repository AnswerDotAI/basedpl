# `-` — Negate / Subtract

Function. Hanzi: `减` (`減`). Ranks: `0` monadic, `0 0` dyadic

`-Y` negates. Pervasive.

```bpl
-3                ⍝ ¯3
```

`X-Y` subtracts. Pervasive.

```bpl
10-1 2 3          ⍝ 9 8 7
```

Subtracting a number shifts a character by code point. Character differences are exact integers.

```bpl
'd'-3             ⍝ 'a'
'd'-'a'           ⍝ 3ₓ
```

[`¯`](overbar.md) marks negative literals.

## Inverse

`-⁻` is `-`. With the right argument fixed, `(-↢X)⁻Y` is `Y+X`.

```bpl
10-⁻3     ⍝ 7
-↢3 ⁻ 7   ⍝ 10
```

## See also

[Add `+`](plus.md) undoes subtraction of a fixed number. [Decrement `≤`](less-than-or-equal.md) subtracts one.

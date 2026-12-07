# `≢` — Tally / Not match

Function. Keys: `Alt-?`. Hanzi: `数/异` (`數/異`). Ranks: `∞` monadic, `∞ ∞` dyadic

`≢Y` counts major cells: first-axis length, or 1 for a unit.

```bpl
≢2 3ρ0             ⍝ 2ₓ
≢42                ⍝ 1ₓ
≢⍬                 ⍝ 0ₓ
```

`X≢Y` negates [Match](equal-underbar.md).

```bpl
1≢,1               ⍝ $t
```

## See also

[Shape `ρ`](rho.md) gives every axis length rather than just the first. [Match `≡`](equal-underbar.md) reverses the whole-array test. [Not equal `≠`](not-equals.md) compares item by item.

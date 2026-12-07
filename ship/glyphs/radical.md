# `√` — Sqrt / Root

Function. Keys: `Alt-3`. Hanzi: `根`. Ranks: `0` monadic, `0 0` dyadic

`√Y`: square root. Pervasive. Every result is approximate, for exact arguments too.

```bpl
√9 ¯4             ⍝ 3 0j2
√1r4              ⍝ 0.5
```

`X√Y`: principal `X`th root. Negative real `Y`, odd whole `X`: real root. Negative `X` gives the reciprocal of `(|X)√Y`. `¯2√0` is `∞`.

```bpl
3√¯8              ⍝ ¯2
¯3ₓ√¯8ₓ           ⍝ ¯0.5
2√3j4             ⍝ 2j1
```

## Inverse

`√⁻Y` squares `Y`. `X√⁻Y` is `Y*X`. `(√↢X)⁻Y` is `Y⊛X`.

```bpl
√⁻3       ⍝ 9
3√⁻2      ⍝ 8
√↢8 ⁻ 2   ⍝ 3
```

## Errors

- `DOMAIN`: zero or infinite degree

## See also

[Square `⊼`](wedge-bar.md) is the inverse of square root. For the roots of a polynomial given its coefficients, use [Roots `⌻`](quad-jot.md).

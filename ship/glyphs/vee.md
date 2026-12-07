# `∨` — Real-imag / Or

Function. Keys: `Alt-9`. Hanzi: `析/或`. Ranks: `0` monadic, `0 0` dyadic

`∨Y` gives real/imaginary pairs along a new last axis. `Y` is numeric. A real item's imaginary part is a zero of the item's kind: a number of its type, or `$f` for a Boolean.

```bpl
∨3j4              ⍝ 3 4
∨3j4 1j2          ⍝ [3 4◇1 2]
∨1r3              ⍝ 1ᵣ3 0ᵣ
∨1=1              ⍝ $t $f
```

`X∨Y` gives GCD; on Booleans, OR. Pervasive.

```bpl
0 0 1 1∨0 1 0 1   ⍝ 0 1 1 1
12ₓ∨18ₓ            ⍝ 6ₓ
∨/0 0 1            ⍝ 1
```

Includes rational and complex GCD. Inputs are finite. Empty reduction identity: zero, or `$f` on Booleans.

For approximate real inputs, GCD reconstructs the ratio of their magnitudes using continued fractions. It chooses the first convergent equal to that ratio within the [comparison tolerance](../system/prefs.md). Integer convergents are computed exactly. The result is the larger magnitude divided by the convergent's numerator. Exact inputs use exact GCD. Complex inputs use Gaussian-integer Euclidean iteration.

## Inverse

`∨⁻Y` rebuilds complex numbers from the real and imaginary pairs on the last axis of `Y`.

```bpl
∨⁻3 4   ⍝ 3j4
```

## See also

[Polar / And `∧`](wedge.md) gives magnitude and angle with one argument, LCM or Boolean AND with two. [NOR `⊽`](vee-bar.md) negates Boolean OR.

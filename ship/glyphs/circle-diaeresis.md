# `⍥` — Over

Dyadic operator. Keys: `Alt-1 o`. Hanzi: `经` (`經`)

`f⍥g Y` is `f(g Y)`.

```bpl
+/⍥, [1 2◇3 4]   ⍝ 10
```

`X f⍥g Y` is `(g X)f(g Y)`.

```bpl
1 2 +⍥≢ 3 4 5      ⍝ 5ₓ
```

## Inverse

`X(f⍥g)⁻Y` is `g⁻((g X)f⁻Y)`.

```bpl
1(+⍥⊽)⁻8   ⍝ 3
```

## See also

[After `↢`](left-tail-arrow.md) transforms only the right argument. [Atop `∘`](jot.md) applies the outer function to the result of the inner dyad.

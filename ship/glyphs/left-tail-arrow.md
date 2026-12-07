# `↢` — After

Dyadic operator. Keys: `Alt-,`. Hanzi: `后` (`後`)

The [hook](../terms.md#term-hook) `f↢g Y` is `Y f(g Y)`. The left argument of `f` is `Y` itself. For `f(g Y)`, use [Atop](jot.md) `f∘g`.

```bpl
×↢- 5              ⍝ ¯25
```

`X f↢g Y` is `X f(g Y)`.

```bpl
10 +↢- 3           ⍝ 7
"abc" ,↢⌽ "de"     ⍝ "abced"
```

`f↢A` binds `A` as the right argument of `f`. The bound function takes one argument. A literal argument after a space joins a literal operand's strand: `-↢10 3` binds the vector `10 3` and has no argument. The [token separator `⁝`](tricolon.md) keeps the two literals apart, as in `-↢10⁝3`.

```bpl
-↢10⁝3           ⍝ ¯7
y←3 ◇ -↢10 y       ⍝ ¯7
```

## Inverse

With an array operand, `(f↢X)⁻Y` inverts `f` with `X` fixed on the right. With two functions, `X(f↢g)⁻Y` inverts `f` with `X` fixed, then applies `g⁻`. The hook `(×↢*)⁻` gives the Lambert W function.

```bpl
-↢3 ⁻ 7   ⍝ 10
×↢* ⁻ 1   ⍝ 0.567143290409784
```

## See also

[Before `↣`](right-tail-arrow.md) transforms or binds the left argument. [Over `⍥`](circle-diaeresis.md) transforms both arguments. [Atop `∘`](jot.md) calls `f` on the result of `g`.

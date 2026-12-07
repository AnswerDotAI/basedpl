# `↣` — Before

Dyadic operator. Keys: `Alt-.`. Hanzi: `先`

`f↣g Y` is `(f Y)g Y`. Operators bind from the left. For example, `3↣<↣#` is `(3↣<)↣#`, which keeps the items greater than 3.

```bpl
-↣+ 5              ⍝ 0
3↣<↣#2 7 1 8       ⍝ 7 8
' '↣≠↣⊆"a bc  d"   ⍝ "a" "bc" "d"
```

`X f↣g Y` is `(f X)g Y`.

```bpl
10 -↣+ 3           ⍝ ¯7
```

`A↣f` binds the left argument, giving a monadic function. A train binds the same way: `10- y` is `(10↣-)y`.

```bpl
10↣- 3             ⍝ 7
32+1.8↣× 100       ⍝ 212
```

## Inverse

With a subject operand, `(X↣f)⁻Y` is `X f⁻ Y`. `X(f↣g)⁻Y` is `(f X)g⁻ Y`.

```bpl
2↣× ⁻ 6    ⍝ 3
3(-↣+)⁻7   ⍝ 10
```

## See also

[After `↢`](left-tail-arrow.md) transforms the right argument or binds a value on the right. [Over `⍥`](circle-diaeresis.md) transforms both arguments. [Atop `∘`](jot.md) transforms the result.

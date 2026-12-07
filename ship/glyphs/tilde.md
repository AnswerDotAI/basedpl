# `~` — NOT / Without

Function. Hanzi: `非/无` (`非/無`). Ranks: `0` monadic, `∞ ∞` dyadic

`~Y` negates Booleans, pervasively.

```bpl
~0 1               ⍝ $t $f
```

`X~Y` removes the major cells of `X` found among the major cells of `Y`, retaining order and repetitions. Uses [tolerant](../numbers.md#mathish-mode) matching.

```bpl
1 2 1 3~2 4        ⍝ 1 1 3
"banana"~"an"       ⍝ "b"
[1 2◇3 4◇1 2]~[1 2◇] ⍝ [3 4◇]
```

An atom on the right acts as a one-item vector.

```bpl
"a b c"~' '         ⍝ "abc"
```

## Inverse

`~⁻Y` is `~Y`.

```bpl
~⁻1 0   ⍝ $f $t
```

## Errors

- `RANK`: `Y` is a scalar, or the set operation would compare cells of different ranks
- `LENGTH`: the major cells of `X` and `Y` differ in shape

## See also

[Bitwise `ᵇ`](superscript-b.md) applies NOT to every bit of a whole number. [Intersection `∩`](up-shoe.md) keeps the cells that Without removes.

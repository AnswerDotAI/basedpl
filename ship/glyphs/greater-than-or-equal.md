# `≥` — Increment / Greater equal

Function. Keys: `Alt->`. Hanzi: `达/进` (`達/進`). Ranks: `0` monadic, `0 0` dyadic

`≥Y` is `Y+1`. Pervasive.

```bpl
≥[1 2 3]ₓ         ⍝ [2 3 4]ₓ
```

`X≥Y` tests whether `X` is greater than or equal to `Y`, for real numbers, and for characters by code point. A number is less than any character, as [`⍋`](delta-stile.md) orders them. Pervasive; [tolerant](../evaluation.md#equality-and-ordering).

```bpl
1 2 3≥2            ⍝ $f $t $t
"ba"≥"ab"          ⍝ $t $f
3≥'a'              ⍝ $f
```

## Inverse

`≥⁻Y` decrements `Y`.

```bpl
≥⁻5   ⍝ 4
```

## See also

[Decrement `≤`](less-than-or-equal.md) undoes Increment. [Greater `>`](greater-than.md) excludes equality.

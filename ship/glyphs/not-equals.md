# `≠` — Unique mask / Not equal

Function. Keys: `Alt-Shift-=`. Hanzi: `别/初` (`別/初`). Ranks: `∞` monadic, `0 0` dyadic

`≠Y` marks the first occurrence of each distinct major cell. Cells are compared with [tolerance](../evaluation.md#equality-and-ordering).

```bpl
≠3 1 3 2 1         ⍝ $t $t $f $t $f
```

`X≠Y` tests inequality, pervasively.

```bpl
1 2 3≠2            ⍝ $t $f $t
```

## Inverse

On Booleans, `≠` is its own inverse with either argument fixed.

```bpl
1 0≠⁻1 1   ⍝ $f $t
```

## See also

[Unique `∪`](down-shoe.md) returns the cells that the unique mask marks. [Equal `=`](equals.md) compares corresponding items for equality.

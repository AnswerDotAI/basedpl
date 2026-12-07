# `⊼` — Square / NAND

Function. Keys: `Alt-Minus 0`. Hanzi: `方/否`. Ranks: `0` monadic, `0 0` dyadic

`⊼Y`: Y<sup>2</sup>. Pervasive.

```bpl
⊼[2 3]ₓ           ⍝ [4 9]ₓ
```

`X⊼Y` is Boolean NAND. Pervasive.

```bpl
0 0 1 1⊼0 1 0 1   ⍝ $t $t $t $f
```

## Inverse

`⊼⁻Y` is `√Y`.

```bpl
⊼⁻9   ⍝ 3
```

## See also

[Sqrt `√`](radical.md) gives the principal square root. Boolean [And `∧`](wedge.md) is true exactly when NAND is false.

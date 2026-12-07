# `⍀` — Scan first

Monadic operator. Keys: `Alt-Minus Backslash`. Hanzi: `续` (`續`)

`f⍀Y` scans down the first axis.

```bpl
+⍀[1 2 3◇4 5 6]  ⍝ [1 2 3◇5 7 9]
```

`S f⍀ Y` supplies a seed.

```bpl
10+⍀[1 2◇3 4]    ⍝ [11 12◇14 16]
```

Seeds, `⍠K` and errors follow [`\`](backslash.md).

## Inverse

`f⍀⁻` undoes `f⍀` when `f` has an inverse.

```bpl
×⍀⁻[1 2◇3 8]   ⍝ [1 2◇3 4]
```

## See also

[Scan `\`](backslash.md) runs along the last axis. [Reduce first `⌿`](slash-bar.md) folds the first axis to one result per column of a matrix.

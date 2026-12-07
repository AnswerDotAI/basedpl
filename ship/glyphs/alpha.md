# `α` — Left argument

Argument. Keys: `Alt-a`. Hanzi: `甲`

`α` is the current dfn's left argument. In a call with one argument, `α` is absent and drops out of the expression that uses it. For example, `{α-ω}3` is `¯3`. [Dfns](../dfns.ipynb#arguments) gives the full rule.

```bpl
10{α-ω}3           ⍝ 7
```

`α←expression` supplies a lazy default, evaluated only on monadic calls.

```bpl
{α←2 ◇ α×ω}3       ⍝ 6
4{α←2 ◇ α×ω}3      ⍝ 12
```

## See also

[Right argument `ω`](omega.md) is present in both monadic and dyadic calls. [Left operand `⍶`](alpha-underbar.md) is the function or subject to the left of a defined operator.

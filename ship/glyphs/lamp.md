# `⍝` — Comment

Comment. Keys: `Alt-o c`. Hanzi: `注`

`⍝` comments to end of line.

```text
v←ι10ₓ    ⍝ first ten integers
+/v       ⍝ sum
```

Inside character and string literals it is an ordinary character.

```bpl
≢"a⍝b"             ⍝ 3ₓ
```

## See also

A [token in quotes](quote.md) can contain `⍝` as text. A [separator `◇`](diamond.md) cannot restart code after `⍝` on the same line.

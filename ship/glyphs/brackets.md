# `[ ]` — Vector / Array notation

`[A B C]` is a vector of the items `A`, `B` and `C`, whatever their number. Inside brackets, spaces separate items, and a line break means `◇`. Items can be subjects or functions, and they are evaluated left to right. `[Y]` is a one-item vector, and `[]` is the empty vector `⍬`. A strand of literals needs no brackets: `1 2 3` is `[1 2 3]`.

```bpl
a←1 ◇ b←2
[a+b a×b]          ⍝ 3 2
≢[+/ ÷ ≢]          ⍝ 3ₓ
[5]≡,5             ⍝ $t
[]≡⍬               ⍝ $t
```

`[A;B C]` separates items with `;`. Each item is read as if it were in parentheses: `[A;B C]` is `[(A) (B C)]`. Inside an item, spaces separate runs, as they do outside brackets. A `;` is needed only when an item contains spaces. Inside nested brackets, spaces separate items instead: `[ι 3]` is the vector of `ι` and `3`, while the item `ι 3` in `[ι 3;⌽ 1 2]` is `0 1 2`.

```bpl
[1 2;3 4]                     ⍝ [[1 2] [3 4]]
x←2 4 9
[+/x ; +/x ÷ ≢x]              ⍝ 15 5
[ι 3;⌽ 1 2]≡[(ι 3) (⌽ 1 2)]   ⍝ $t
≢¨[[ι 3] [⌽ 1 2]]             ⍝ [2 3]ₓ
```

`[A◇B]` is an array whose major cells are `A` and `B`, padded with fill to a common shape. `[A◇]` has the single major cell `A`. A row that is one number is a cell of rank 0.

```bpl
[1 2◇3]          ⍝ [1 2◇3 0]
ρ[1 2 3◇]         ⍝ [1 3]ₓ
[1◇2]            ⍝ 1 2
ρ[[1]◇[2]]       ⍝ [2 1]ₓ
```

Around literals, `[…]ₓ` makes every number exact, at any depth. Fractional numbers are floored: `[1.5 2]ₓ` is `[1 2]ₓ`. After a list that holds anything other than literals, `ₓ` floors its numbers to exact integers, as [Superscripts and subscripts](../scripts.ipynb) describes.

```bpl
[1 0 1]ₓ≡1ₓ 0ₓ 1ₓ  ⍝ $t
```

A bracket list with any `key:value` item is one [keyed vector](../keyed.ipynb). An item without a key is a position with no key.

```bpl
["aa":1 "bb":2]              ⍝ "aa" "bb":1 2
["a":1 "b":(•ucs 65 66)]     ⍝ "a" "b":[1 "AB"]
```

As an assignment target, `[a b]←Y` [destructures](left-arrow.md) by position, and the pattern `[a: k:b]←Y` by key. Brackets don't index. [Index](squad.md) `⌷` selects. [Types of brackets](../bracket-types.ipynb) compares brackets with parentheses and braces.

## Errors

- `SYNTAX`: a trailing `;`, or both `;` and `◇` in one pair of brackets

## See also

[Parentheses `( )`](parentheses.md) group an expression without making it a vector. [Index `⌷`](squad.md) selects from an existing array.

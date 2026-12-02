# Glyph reference

Each glyph has a name, which links to its definitions and examples. A function glyph also has a name for its monad, which takes one argument, and for its dyad, which takes two. Operators take functions or arrays and derive functions. Notes flag unusual differences from Dyalog APL. Each function's page gives its ranks. Given an argument of higher rank, the function is applied to each cell of that rank, as [Rank](glyphs/jot-diaeresis.md) does.

## Typing glyphs

The [keyboard map](keyboard.md) shows the Option and Option-Shift bindings, with dead keys outlined in orange.

Hold Alt, which is Option on a Mac, and press the key in the Key column. The keys are for a US keyboard layout. `≤` is Alt-< and `≥` is Alt->, each with Shift held. When the column shows a second key, press it with or without Alt held. For example, `Alt-o c` means Alt-o, then `c`. You can type a shifted second key without Shift. For example, `Alt-q ;` types `⍠`, the same as `Alt-q :`. When an Alt key takes a second key, press Space or an unlisted key instead to type the Alt key's glyph. For example, Alt-o then Space gives `○`. Backspace or Escape cancels the sequence.

Superscripts start with Alt-6. Type Alt-6, `-`, then Space for bare inverse `⁻`; Alt-6 then `-1` gives signed `⁻¹`. The second key is a digit, `-` then a digit, `t` for `ᵀ`, `u` for `ᵘ`, `s` for `ˢ`, or `b` for `ᵇ`. Subscripts start with Alt-5. The second key is a digit, `-` then a digit, or `x`, `j`, `e` or `r` for the number suffixes `ₓ`, `ⱼ`, `ₑ` and `ᵣ`. A glyph with no entry in the Key column, such as `+`, is on an ordinary ASCII key. The arrow glyphs `←`, `↓`, `↑` and `↦` are on Alt-h, Alt-j, Alt-k and Alt-l. Alt-[ types nothing, because terminals send it as the start of a control sequence. Type `∆` with Alt-7, and `⍙` with Alt-Minus then `7`.

In the REPL, type a backtick followed by one of the names in these tables, then press Tab to enter the glyph, as [named entry](repl.md#named-entry) describes. In Python, each function's name has `_` in place of `-` and a trailing `_` on Python keywords, as in `index_of` and `and_`. Each operator is a property of a function, under the operator's name, as in `f.reduce`.

## Functions

| Glyph | Key | Monad | Dyad | Note |
|---|---|---|---|---|
| `+` [plus](glyphs/plus.md) | | conjugate | add | Character offsets as BQN |
| `-` [minus](glyphs/minus.md) | | negate | subtract | Character difference as BQN |
| `×` [times](glyphs/times.md) | Alt-m | sign | multiply | |
| `÷` [obelus](glyphs/obelus.md) | Alt-u | reciprocal | divide | Exact rationals as J |
| `⌊` [downstile](glyphs/downstile.md) | Alt-d | floor | minimum | `⌊/⍬` is `∞` |
| `⌈` [upstile](glyphs/upstile.md) | Alt-s | ceiling | maximum | `⌈/⍬` is `¯∞` |
| `\|` [stile](glyphs/stile.md) | | magnitude | residue | |
| `*` [star](glyphs/star.md) | | exponential | exponent | |
| `⊛` [circle-star](glyphs/circle-star.md) | Alt-o 8 | natural-log | logarithm | |
| `○` [circle](glyphs/circle.md) | Alt-o | cis | circular | Pi-times is `π`. Codes 0 to 8, inverted by `k○⁻` |
| `π` [pi](glyphs/pi.md) | Alt-p | pi-times | pi-ratio | |
| `√` [radical](glyphs/radical.md) | Alt-3 | sqrt | root | As BQN's `√` |
| `!` [exclamation](glyphs/exclamation.md) | | factorial | binomial | |
| `⍭` [stile-tilde](glyphs/stile-tilde.md) | Alt-Backslash | prime | prime-mode | Like J's `p:`, with different codes |
| `⨸` [circle-divide](glyphs/circle-divide.md) | Alt-o u | factors | factor-spec | As J's `q:` |
| `⌻` [quad-jot](glyphs/quad-jot.md) | Alt-q t | roots | polyval | As J's `p.`, but coefficients come from `⌻⁻` |
| `¿` [inverted-question](glyphs/inverted-question.md) | Alt-/ | roll | deal | Dyalog's `?` |
| `∨` [vee](glyphs/vee.md) | Alt-9 | real-imag | or | Monad as J's `+.` |
| `∧` [wedge](glyphs/wedge.md) | Alt-0 | polar | and | Monad as J's `*.` |
| `⊼` [wedge-bar](glyphs/wedge-bar.md) | Alt-Minus 0 | square | nand | Dyad as Dyalog's `⍲`. Monad as J's `*:` |
| `⊽` [vee-bar](glyphs/vee-bar.md) | Alt-Minus 9 | double | nor | Dyad as Dyalog's `⍱`. Monad as J's `+:` |
| `~` [tilde](glyphs/tilde.md) | | not | without | Major cells, as BQN |
| `=` [equals](glyphs/equals.md) | | classify | equal | Monad as J |
| `≠` [not-equals](glyphs/not-equals.md) | Alt-Shift-= | unique-mask | not-equal | |
| `<` [less-than](glyphs/less-than.md) | | sort-up | less | Monad sorts major cells |
| `≤` [less-than-or-equal](glyphs/less-than-or-equal.md) | Alt-< | decrement | less-equal | Monad as J's `<:` |
| `>` [greater-than](glyphs/greater-than.md) | | sort-down | greater | Monad sorts major cells |
| `≥` [greater-than-or-equal](glyphs/greater-than-or-equal.md) | Alt-> | increment | greater-equal | Monad as J's `>:` |
| `≡` [equal-underbar](glyphs/equal-underbar.md) | Alt-= | depth | match | Unsigned depth, as APL2/BQN |
| `≢` [equal-underbar-slash](glyphs/equal-underbar-slash.md) | Alt-? | tally | not-match | |
| `ρ` [rho](glyphs/rho.md) | Alt-r | shape | reshape | Rank-0 reshape encloses |
| `,` [comma](glyphs/comma.md) | | ravel | catenate | |
| `⍪` [comma-bar](glyphs/comma-bar.md) | Alt-Minus , | table | catenate-first | |
| `⌽` [circle-stile](glyphs/circle-stile.md) | Alt-2 | reverse | rotate | |
| `⍉` [circle-backslash](glyphs/circle-backslash.md) | Alt-o Backslash | transpose | reorder-axes | |
| `↑` [up-arrow](glyphs/up-arrow.md) | Alt-k | first | take | Monad takes first major cell |
| `↓` [down-arrow](glyphs/down-arrow.md) | Alt-j | split | drop | |
| `↕` [up-down-arrow](glyphs/up-down-arrow.md) | Alt-K | pairs | windows | Monad is `2↕`; dyad as BQN's `↕`, plus movement/padding |
| `⊂` [left-shoe](glyphs/left-shoe.md) | Alt-z | enclose | partitioned-enclose | Encloses atoms; partitions first axis |
| `⊆` [left-shoe-underbar](glyphs/left-shoe-underbar.md) | Alt-Minus z | nest | partition | Partitions first axis |
| `⊃` [right-shoe](glyphs/right-shoe.md) | Alt-x | mix | pick | Monad as Dyalog `⎕ML≥2`; pick cells or keys |
| `⌷` [squad](glyphs/squad.md) | Alt-q Backslash | materialise | index | Negative indices; `:` keeps one axis, `∞` the rest; `¯∞` inserts one |
| `ι` [iota](glyphs/iota.md) | Alt-i | indices | index-of | Axis selectors; negative lengths count down |
| `↦` [right-arrow-from-bar](glyphs/right-arrow-from-bar.md) | Alt-l | range | to | Counts up or down from `1`, `¯1` or `X` to `Y`; not Dyalog's branch |
| `:` [colon](glyphs/colon.md) | | unkey | keyed | [Axis keys](keyed.ipynb) |
| `⍸` [iota-underbar](glyphs/iota-underbar.md) | Alt-Minus i | where | interval-index | Dyad as BQN's `⍋` |
| `∊` [epsilon](glyphs/epsilon.md) | Alt-e | enlist | member | Major cells, as BQN |
| `∪` [down-shoe](glyphs/down-shoe.md) | Alt-v | unique | union | Major cells, as BQN |
| `∩` [up-shoe](glyphs/up-shoe.md) | Alt-c | duplicates | intersection | Major cells, as BQN |
| `⍷` [epsilon-underbar](glyphs/epsilon-underbar.md) | Alt-Minus e | groups | find | Monad as Dyalog's `{⊂⍵}⌸` |
| `⍋` [delta-stile](glyphs/delta-stile.md) | Alt-Backslash 7 | grade-up | grade-up-by | |
| `⍒` [del-stile](glyphs/del-stile.md) | Alt-Backslash g | grade-down | grade-down-by | |
| `#` [hash](glyphs/hash.md) | | runs | replicate | Dyad as Dyalog's `⌿`; monad run-length encodes, and `#⁻` decodes |
| `⊤` [down-tack](glyphs/down-tack.md) | Alt-n | binary-encode | encode | Digits on last axis, as J |
| `⊥` [up-tack](glyphs/up-tack.md) | Alt-b | binary-decode | decode | Digits on last axis, as J |
| `⌹` [domino](glyphs/domino.md) | Alt-q u | matrix-inverse | matrix-divide | |
| `⊣` [left-tack](glyphs/left-tack.md) | Alt-; | same-left | left | |
| `⊢` [right-tack](glyphs/right-tack.md) | Alt-' | same | right | |
| `⍎` [hydrant](glyphs/hydrant.md) | Alt-o b | execute | execute-in | `X` has keys on its first axis, whereas Dyalog takes a namespace |
| `⍕` [thorn](glyphs/thorn.md) | Alt-o n | format | format-spec | |

## Monadic operators

A monadic operator takes one operand, on its left, as in `+/`. The Monad and Dyad columns give the names of the derived function's monadic and dyadic forms. When both forms do the same thing, one name in the Monad column covers them. In the notes, `f` and `g` are functions, and `a`, `n` and `r` are arrays or numbers.

| Glyph | Key | Monad | Dyad | Note |
|---|---|---|---|---|
| `/` [slash](glyphs/slash.md) | | reduce | | `f/`, along the last axis. A left argument is a seed, as BQN’s `´` |
| `⌿` [slash-bar](glyphs/slash-bar.md) | Alt-Minus / | reduce-first | | `f⌿`, along the first axis. Seed as `/` |
| `\` [backslash](glyphs/backslash.md) | | scan | | `f\`, along the last axis. A left argument is a seed. Accumulates LTR as BQN |
| `⍀` [backslash-bar](glyphs/backslash-bar.md) | Alt-Minus Backslash | scan-first | | `f⍀`, along the first axis. Seed as `\`. Accumulates LTR as BQN |
| `¨` [diaeresis](glyphs/diaeresis.md) | Alt-1 | each | | `f¨` |
| `ᵇ` [superscript-b](glyphs/superscript-b.md) | Alt-6 b | bitwise | | `fᵇ` applies a Boolean function to integer bits |
| `ᵘ` [superscript-u](glyphs/superscript-u.md) | Alt-6 u | unary | | `X fᵘ Y` is `f Y` |
| `⁻` [superscript-minus](glyphs/superscript-minus.md) | Alt-_ | inverse | | `f⁻` undoes `f`. A superscript digit immediately after the minus instead makes a negative Rank |
| `⍨` [tilde-diaeresis](glyphs/tilde-diaeresis.md) | Alt-1 Backtick | self | commute | `f⍨`. `a⍨` is a constant function |
| `⊗` [circle-times](glyphs/circle-times.md) | Alt-o m | outer-product | | `g⊗`, as BQN's `⌜` |
| `⌸` [quad-equal](glyphs/quad-equal.md) | Alt-q = | key | | `f⌸` |
| `⇄` [right-left-arrows](glyphs/right-left-arrows.md) | Alt-4 | optimize | | `f⇄` searches for the point where `f` is least, or with `"solve":$t`, where its residuals are zero. A left argument holds options |
| `∂` [partial](glyphs/partial.md) | Alt-f | derivative | | `f∂` gives the Jacobian. The dyad differentiates `α f ω` with respect to `ω` |

## Dyadic operators

A dyadic operator takes an operand on each side, as in `f⍤1`. The columns are as for monadic operators.

| Glyph | Key | Monad | Dyad | Note |
|---|---|---|---|---|
| `↣` [right-tail-arrow](glyphs/right-tail-arrow.md) | Alt-. | before | | `f↣g`. `a↣f` binds a left argument. As BQN's `⊸` |
| `↢` [left-tail-arrow](glyphs/left-tail-arrow.md) | Alt-, | after | | `f↢g`. `f↢a` binds a right argument. As BQN's `⟜` |
| `⍤` [jot-diaeresis](glyphs/jot-diaeresis.md) | Alt-1 t | rank | | `f⍤r`, `f⍤g`. Rank 0 preserves atom/scalar distinction |
| `∘` [jot](glyphs/jot.md) | Alt-t | atop | | `f∘g`, as BQN's `∘` |
| `⍠` [quad-colon](glyphs/quad-colon.md) | Alt-q ; | axis | | `f⍠A`, `f⍠g` apply `f` along named or numbered axes |
| `⍥` [circle-diaeresis](glyphs/circle-diaeresis.md) | Alt-1 o | over | | `f⍥g` |
| `.` [dot](glyphs/dot.md) | | determinant | inner-product | `f.g`. The monad is J's determinant form, `u .v`. Also array fields and indexing |
| `⍣` [star-diaeresis](glyphs/star-diaeresis.md) | Alt-1 8 | power | | `f⍣n` iterates or inverts, `f⍣g` computes counts once, `f⍣∞` finds a fixed point; `f⍣gˢ` stops at `g`, `f⍣[g]` keeps every state until `g`. List counts give history, as J/BQN |
| `⊘` [circle-slash](glyphs/circle-slash.md) | Alt-o / | valences | | `f⊘g` calls `f` with one argument and `g` with two, as BQN's `⊘` |
| `⍚` [diamond-underbar](glyphs/diamond-underbar.md) | Alt-Minus Backtick | agenda | | `selector⍚cases` calls the function that the selector picks, as BQN's `◶`, or one for each cell |
| `@` [at](glyphs/at.md) | | under | | `f@g`, `f@a`, `f@[p]` apply `f` under a selection, positions, mask or transform. As BQN's `⌾`, not Dyalog's `@` |
| `⌺` [quad-diamond](glyphs/quad-diamond.md) | Alt-q Backtick | stencil | | `f⌺a`, `f⌺g` |

## Syntax and literals

| Glyph | Key | Name | Note |
|---|---|---|---|
| `←` [left-arrow](glyphs/left-arrow.md) | Alt-h | assign | Includes modified and selective assignment |
| `(…)` [parentheses](glyphs/parentheses.md) | | | Grouping. With `◇`, a vector of rows: `(4◇4 5)` is `[[4] [4 5]]` |
| `[…]` [brackets](glyphs/brackets.md) | | | Vectors and arrays: `[a b c]`, `[a;b c]`, `[1 2◇3 4]`. One item makes a one-item vector: `[x]` is `,⊂x` |
| `{…}` [braces](glyphs/braces.md) | | | Defined function or operator. `;` separates its bodies |
| `α` [alpha](glyphs/alpha.md), `ω` [omega](glyphs/omega.md) | Alt-a, Alt-w | left-argument, right-argument | |
| `⍶` [alpha-underbar](glyphs/alpha-underbar.md), `⍹` [omega-underbar](glyphs/omega-underbar.md) | Alt-Minus a, Alt-Minus w | left-operand, right-operand | |
| `∇` [del](glyphs/del.md), `⍢` [del-diaeresis](glyphs/del-diaeresis.md) | Alt-g, Alt-1 g | recursion, operator-recursion | A dfn's own function or operator |
| `?` [question](glyphs/question.md) | | predicate | Inside dfns |
| `::` [error-guard](glyphs/error-guard.md) | | | Error guard inside dfns |
| `◇` [diamond](glyphs/diamond.md) | Alt-Backtick | separator | Separates statements, rows inside brackets, and rows of a vector inside parentheses |
| `⁝` [tricolon](glyphs/tricolon.md) | Alt-: | token-separator | Separates tokens without ending the run or continuing a literal strand |
| `⍝` [lamp](glyphs/lamp.md) | Alt-o c | comment | |
| `⎕←` [quad](glyphs/quad.md) | Alt-q | io | Explicit output. Read alone, the next line of input |
| `•` [bullet](glyphs/bullet.md) | Alt-y | system | [System function](system-functions.md) prefix |
| `⍬` [zilde](glyphs/zilde.md) | Alt-Shift-0 | empty | Empty numeric vector |
| `'…'` `"…"` [quote](glyphs/quote.md) | | | Character and string literals |
| `¯` [overbar](glyphs/overbar.md) | Alt-Minus | negative | Negative literal sign |
| `∞` [infinity](glyphs/infinity.md) | Alt-8 | | Real infinity |
| `$t` `$f` `$n` [constants](system/constants.md) | | | True, false and NaN |
| `$e` [caught error](system/constants.md) | | | The error that an error guard's handler caught |
| `²` `⁻` `ᵀ` `ˢ` [superscript](scripts.ipynb#superscripts) | Alt-6 | | `x²` is `x*2`; on a function, `f¹` is `f⍤1`, `f⁰ ¹` is `f⍤[0 1]`, and `f⁻¹` is rank ¯1. Bare `f⁻` is inverse; `mᵀ` is `⍉m`; `xˢ` is a scalar holding `x` (subject or function) |
| `₁` `₋₁` [subscript](scripts.ipynb#subscripts) | Alt-5 | | Array positions: `v₁` is `1⌷v`, `v₋₁` is the last major cell, `m₁ ₂` is `m.[1 2]`, and `v₁←5` assigns to that cell. Function axes: `+/₀` is `+/⍠0`, and `+/₁ ₂` is `+/⍠[1 2]` |

[Numbers](numbers.md) covers numeric notation, such as `ₓ`, `r`, `j` and `e`.

## System names

System names start with `•`. [System functions](system-functions.md) lists them.

## Language-wide differences from Dyalog APL

- [Vectors](glyphs/brackets.md): a bracket list such as `[a b c]` is a vector. A strand of literals, such as `1 2 3`, needs no brackets. `[5]` is a one-item vector, the same as `,5`. [Parentheses](glyphs/parentheses.md) group: `(5)` is `5`. A scalar holding `5` is `⊂5`. Arrays side by side also form a vector: `a b` is `[a b]`. `(1 2◇3)` is the vector of rows `[[1 2] [3]]`.
- [Runs](syntax.md#runs): outside brackets, spaces group an expression into runs, and each run acts as one token. A run that ends in a function is a train: `+/÷≢` is the mean, and `2×` is `2↣×`. An operator takes the token next to it, so after a run that ends in a dyadic operator, the next run is its right operand: in `⌊@ 10× x`, the right operand of `@` is `10×`.
- [Indexing](glyphs/squad.md): brackets are used to write vectors, never to index. Positions and axes count from 0, and negative positions and axes count from the end. Index `⌷` selects items: `0⌷v` is the first item of `v`.
- [Atoms](arrays.ipynb): numbers, characters and functions are atoms, distinct from scalars, as in BQN. Enclosing always adds a layer: `⊂3 ≡ 3` is `$f`.
- [Numbers](numbers.md): bare numbers are approximate. `ₓ` marks an exact integer, and `r` or `ᵣ` an exact rational, as in J: `1ᵣ÷3ᵣ` is `1ᵣ3`, while `1ₓ÷3ₓ` floors to `0ₓ`. Predicates, positions, tally and shape are exact. See [Mathish mode](numbers.md#mathish-mode) for comparison and zero-division conventions.
- [Agreement](evaluation.md#agreement-and-pervasion): pervasive functions, Each and Rank align leading axes. An axis of length 1 expands to match: `2 3ρι6 + 10 20` is `[10 11 12◇23 24 25]`.
- [Major cells](principles.ipynb#functions-act-on-major-cells): `∊ ~ ∪ ∩` compare major cells, `N#Y` replicates them, `N⊂Y` and `N⊆Y` split along the first axis. `⊤` and `⊥` put digits on the last axis, as in J.
- [Reverse and rotate](glyphs/circle-stile.md): `⌽₀` selects the first axis, replacing `⊖`; plain `⌽` selects the last. With [Axis](glyphs/quad-colon.md), a nonnegative axis that the data lacks adds trailing length-1 axes up to that axis: `⌽₁` treats shape `[3]` as `[3 1]`.
- [System names](system-functions.md): written `•name`, as in BQN, not `⎕NAME`. Most Dyalog system functions and variables are not included.
- [Axis keys](keyed.ipynb) label positions along an axis. In `K:Y`, `K` is an expression that gives the keys. `T.a` is `"a"⊃T`. `T.(expr)` evaluates `expr`, and `T⍎Y` evaluates `Y`, with the keys of `T` as names.
- [Dfns](dfns.ipynb): BPL has dfns, with no tradfns and no colon control structures such as `:If`.
- Removed forms: Dyalog's bracket axes `f[A]`, outer product `∘.f`, windowed reduce and laminate are not in BPL. Use numeric subscripts or [`⍠`](glyphs/quad-colon.md) for axes, [`⊗`](glyphs/circle-times.md) for outer products, [`↕`](glyphs/up-down-arrow.md) for windows, as in `+/3↕v`, and `[x◇y]` for rows. `/ ⌿ \ ⍀` are only reduce and scan. A left argument to them is a seed, as in BQN: `2+/1 2 3` is `8`. Replicate and expand are [`#`](glyphs/hash.md) and `#⁻`.

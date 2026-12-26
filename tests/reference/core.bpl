⍝⍝ Bitwise lifting

⍝ bitwise-defined — Boolean-valued dfns supply their truth table
6{~α∧ω}ᵇ3   ⍝ ¯3ₓ

⍝ bitwise-implication — A true zero-bit case extends the result's sign bits
6≤ᵇ3   ⍝ ¯5ₓ

⍝ bitwise-constant — A true constant fills every bit, not just the low bit
{1}ᵇ6   ⍝ ¯1ₓ

⍝ bitwise-big — Complement preserves arbitrary integer precision
~ᵇ1208925819614629174706176ᵣ   ⍝ ¯1208925819614629174706177ᵣ

⍝ character-folds — Folds and scans of characters by `⌈` or `⌊` give characters at every length. Empty lanes give U+0000 and U+10FFFF, which leave every character unchanged
m←2 3ρ"cabfde" ◇ k←1000ρ"hello world"
[(⌈/¨"" "a" "bab")≡(↑⌈/""),"ab" ; (•ucs ⌈/"")≡0 ; (•ucs ⌊/2 0ρ"a")≡2ρ1114111 ; (⌈/m)≡"cf" ; (⌊⌿m)≡"cab" ; (⌈\"abca")≡"abcc" ; (2⌈/"ab")≡↑"b" ; (⌈/2↕"abca")≡"bcc" ; (⌈/k⌈"m")≡↑"w" ; (1 1 2 ⌈/ᵘ⌸ "abc")≡"bc" ; ("abc"⌈.⌊"bca")≡↑"b"]
⍝ =>
11ρ$t

⍝ bitwise-map — A bitwise call keeps native batching of mapped arguments, including monadic `~ᵇ`
[6{α∧ᵇω}¨3 5; ~ᵇ¨0 5 ¯1; ×ᵇ/[12 10 14]ₓ]   ⍝ [[2 4]ₓ; [¯1 ¯6 0]ₓ; 8ₓ]

⍝ bitwise-fold — A fold by a lifted primitive applies its table from the right, as other folds do
[∧ᵇ/[12 10 14]ₓ; <ᵇ/[1 2 7]ₓ]   ⍝ [8 4]ₓ

⍝ bitwise-scan — A scan by a lifted primitive accumulates from the left
≠ᵇ\[5 3 6]ₓ   ⍝ [5 6 0]ₓ

⍝ bitwise-boolean-fold — Folds and scans of Booleans by a lifted primitive give Booleans
[∨ᵇ/$f $f $t; ∨ᵇ\$f $t $f]   ⍝ [$t; $f $t $t]

⍝ bitwise-xnor-fold — An XNOR fold of bytes gives negative totals. Booleans fold by the logical function, unless a number seed turns the fold to the integer one
[=ᵇ/[200 3]ₓ; =ᵇ\[200 3 7]ₓ; =ᵇ/$t $t; 5=ᵇ/$t $t]   ⍝ [¯204ₓ; [200 ¯204 204]ₓ; $t; 5ₓ]

⍝ fold-one-item — A fold or scan whose lanes hold one item each gives the type that longer lanes give: Booleans that `+`, `-` or `×` fold become integers, and Booleans that `⌈` or `∧` fold stay Booleans
[+/,$t ; +/$t $f ; -/,$t ; ×/,$t ; ⌈/,$t ; ∧/,$t ; +\,$t ; +/3 1ρ$t $f $t ; 7+.=7]   ⍝ [1ₓ 1ₓ 1ₓ 1ₓ $t $t [1]ₓ [1 0 1]ₓ 1ₓ]

⍝ program-fold-one-item — `∂` of a dfn that counts Booleans in a lane of one item runs from a program on both calls
f←{(+/ω>0)×+/ω} ◇ e←•explain "[f∂ ,5 ; f∂ ,6]" ◇ e.value,≢e.programs.event   ⍝ [[1] [1] 2ₓ]

⍝ program-comparison-singleton-fold — A one-row comparison reduction returns its inputs without comparing, including under ∂
f←{+/,=⌿ω} ◇ [f 1 2ρ2 3 ; f∂1 2ρ2 3]   ⍝ [5 ; 1 2ρ1]

⍝ program-bounded-constant — `∂` of a dfn whose result is a constant, at three lengths, the last two in one bucket, gives zeros of each argument's length, whether or not a later call replays an earlier call's recording
g←{3} ◇ [g∂ 1 2 3 4 ; g∂ 1 2 3 4 5 ; g∂ 1 2 3 4 5 6 7]   ⍝ [[0 0 0 0] [0 0 0 0 0] [0 0 0 0 0 0 0]]

⍝ program-bounded-key — Key's operand runs batched over groups of one length. Where that length changes between calls, the operand's recording bounds it, and `≢` on the batch pins it, so a replay never returns an earlier call's counts
k←{≢ᵘ⌸ω}
j←{≢ᵘ⌸ω}
[k¨[10ρ2 ; (5ρ1),5ρ2 ; (6ρ1),6ρ2 ; (7ρ1),7ρ2] ; j¨[(5ρ1),5ρ2 ; (3ρ1),3ρ2 ; (6ρ1),6ρ2 ; (7ρ1),7ρ2 ; (8ρ1),8ρ2]]
⍝ =>
[[,10 ; 5 5 ; 6 6 ; 7 7]ₓ ; [5 5 ; 3 3 ; 6 6 ; 7 7 ; 8 8]ₓ]

⍝ program-bounded-rank — Rank's route on whole arguments gives `≢⍤1` each cell's length without calling `≢`, so it pins the length it reads, as a call does
r←{((≢ω)ρ0)(≢⍤1⊢)⌸ω} ◇ ,¨r¨[2 3ρ0 ; 2 4ρ0 ; 2 5ρ0 ; 2 6ρ0 ; 2 7ρ0]   ⍝ [3 3 ; 4 4 ; 5 5 ; 6 6 ; 7 7]ₓ

⍝ program-scalar-of-atom — `⊂` of a traced fold is an array of rank 0, not the atom: a recording reads the fold through a copy with no axes, so loops and a dfn's later calls give what the calls give one by one
g←{(⊂+/ω)+0.5}
q←{(⊂+/ω)×2}
y←g⍣4⁝1 2 3
a←q⍣2⁝1 2
b←q⍣2⁝3 4
[y≡g g g g 1 2 3 ; a≡q q 1 2 ; b≡q q 3 4 ; ≡y]
⍝ =>
[$t ; $t ; $t ; 1ₓ]

⍝ program-scalar-of-atom-gradient — the same copy under `∂`
{+/,ω×⊃(⊂+/ω)×2}∂1 2 3   ⍝ 24 24 24

⍝ program-map-pick — A map that picks by positions its trace computes reads the fill where a position is out of bounds. Later calls give their own results
f←{ω⊃10 20 30} ◇ g←{f¨ω} ◇ [g 0 1 5 ; g 0 1 2 ; g 0 1 2]   ⍝ [10 20 0 ; 10 20 30 ; 10 20 30]

⍝ bitwise-whole — Fractional input is not an integer bit pattern
~ᵇ1.5
⍝ error: DOMAIN ERROR

⍝ bitwise-table — Every truth-table entry must be Boolean-valued
6+ᵇ3
⍝ error: DOMAIN ERROR

⍝⍝ Selection after ordering

⍝ selected-order — Bound take and ranked selection compose with stable sort and grade
v←8 2 4 2 6 1 7 5 9 3
[((2↑)∘<)v ((¯2↑)∘>)v ((2↑)∘⍋)v ((¯2↑)∘⍒)v ((2⌷)∘<)v]
⍝ =>
[[1 2] [2 1] [5 1]ₓ [3 5]ₓ 2]

⍝⍝ Vector-axis reduction

⍝ reduce-axes — Selected axes form one ravelled cell; remaining axes form the result frame
n←2 2 3ρι6ₓ
[+/₁ ₂n;+⌿₀ ₂n;+/₂ ₁n]
⍝ =>
[15 15;6 24;15 15]ₓ

⍝ reduce-axes-order — Axis order determines the ravel, not a sequence of reductions
m←2 2ρι4ₓ ◇ [-/₀ ₁m;-/₁ ₀m]   ⍝ [¯2 ¯4]ₓ

⍝ reduce-axes-binding — Glyphs, named operators and already-derived reductions use the same axes
r←/
sum←+/
n←2 2 3ρι6ₓ
[+r₁ ₂n;sum₁ ₂n;+/₁ ₂n]
⍝ =>
[15 15;15 15;15 15]ₓ

⍝ reduce-axes-empty — Empty cells use identities, empty frames retain prototypes, no axes means singleton cells
[+/₁ ₂ (2 0 3ρ0);+/₁ ₂ (0 2 3ρ0);+/⍠⍬ (2 2ρι4ₓ)]
[0 0;⍬;2 2ρι4ₓ]

⍝ reduce-axes-seed — Each cell receives the whole seed
10 20+/₁ ₂ (2 2 3ρι6ₓ)   ⍝ [25 35◇25 35]

⍝ reduce-rank-seed — A number on the left of a fold under Rank seeds the fold of every cell, whether the function folds in any order or in its own order
[10ₓ+/⍤1 [1 2 3◇4 5 6]ₓ;10ₓ-/⍤1 [1 2 3◇4 5 6]ₓ;0.5⌈/⍤1 [0 0.25◇1 0.75]]   ⍝ [[16 25]ₓ;[¯8 ¯5]ₓ;0.5 1]

⍝ reduce-rank-seed-routes — Rank's number seed also seeds each cell's fold in a batched map and under `∂`, in the fold's value as well as in its derivative
[{10ₓ+/⍤1 ω}⍤2 (2 2 3ρι12ₓ) ; {2×/⍤1 ω}∂[1 2◇3 4] ; {3⌈/⍤1 ω}∂[1 2◇3 4] ; {×/ 10 (+/)⍤1 ω}∂[1 2◇3 4]]
[[13 22◇31 40]ₓ ; 2 2 2ρ4 2 0 0 0 0 8 6 ; 2 2 2ρ0 0 0 0 0 0 0 1 ; 2 2ρ17 17 13 13]

⍝ reduce-axes-keys — Unselected axes retain their labels
+/₁ ₂ ("aa" "bb":2 2 3ρι6ₓ)   ⍝ ("aa" "bb":15 15)ₓ

⍝ reduce-view-keys — A fold that reads a pending view of a computed array keeps the names of the axes it doesn't fold, as a fold of a stored array does
v←262144ρ1 ◇ ρ+/["row":2 "col":131072]ρ2×v   ⍝ ["row":2]ₓ

⍝ reduce-view-axis-keys — So does a fold along an axis given by `⍠`
v←262144ρ1 ◇ ρ(+/⍠0)["row":2 "col":131072]ρ2×v   ⍝ ["col":131072]ₓ

⍝ reduce-axes-batched — A fold by `+`, `×`, `⌈` or `⌊` along several axes of each cell in a map folds the whole batch along all of them at once, and keeps the names and keys of the axes it doesn't fold, as the fold of the whole array does
x←["n":"a" "b" "c" "d";"i":"p" "q";"j":ι3ₓ;"k":ι5ₓ]:4 2 3 5ρι120ₓ
b←{⌈/⍠"j" "k"ω}⍤3 x
[ρb ; ι₁b ; b≡⌈/⍠"j" "k"x]
⍝ =>
[["n":4 "i":2]ₓ ; ["i":2]ρ["p" "q"] ; $t]

⍝ reduce-axes-calls — Generic reductions retain right association and the order of the cells
f←{⎕←α ◇ α-ω} ◇ f/₁ ₂ (2 2 2ρι8ₓ)
[¯2 ¯2]ₓ
⍝ ⎕: 2ₓ\n1ₓ\n0ₓ\n6ₓ\n5ₓ\n4ₓ

⍝ reduce-axes-prototype — An empty frame invokes the reduction on its prototype cell
f←{⎕←α ◇ α+ω} ◇ f/₁ ₂ (0 2 2ρ0)
⍬
⍝ ⎕: 0\n0\n0

⍝ reduce-axes-repeat — Axes are distinct
+/₁ ₁ (2 2ρι4ₓ)
⍝ error: DOMAIN ERROR

⍝ reduce-axes-rank — An axis specification is a unit or vector
+/⍠[1 2◇] 2 2ρι4ₓ
⍝ error: RANK ERROR

⍝⍝ Axis keys

⍝ axis-description-single — A one-position description labels the existing axis without enclosing its values
["row":"only"]:,7   ⍝ ["row":1]ρ"only":⍠0,7

⍝ axis-description-collision — Axis descriptions cannot duplicate a surviving axis name
["city":["Jan" "Feb" "Mar"]]:₁ ["city":2 3]ρ0
⍝ error: DOMAIN ERROR

⍝ axis-shape — The shape is keyed by axis names, and reshaping by a keyed shape names the axes
M←["city":2 "month":3]ρι6ₓ
[ρM "month"⌷ρM ι₀ρM ρ(:ρM)ρM ρ("a" "b":ρM)ρM]
⍝ =>
[["city":2 "month":3] 3 ["city" "month"] [2 3] ["a":2 "b":3]]ₓ

⍝ axis-shape-gaps — An unnamed axis is an unnamed entry of the shape
A←["city":2 3]ρ1
B←["product":4 3]ρ2
[ρA+B ι₀ρA+B]
⍝ =>
[["city":2 3 "product":4] ["city" 1 "product"]]ₓ

⍝ axis-gap-agreement — Named entries match by name, and unnamed entries match in order
[["a":1 2]+[10 "a":20] ["a":1 2]+["b":10 20]]
⍝ =>
[["a":21 12] ["a":1 22 "b":10]]

⍝ —
["a":1 2]+["a":1 2 3]
⍝ error: LENGTH ERROR

⍝ axis-key-prefix — Where one argument's keys begin the other's, the result has the longer keys, and the shorter argument reads a fill past its own keys
[("a" "b":1 2)+"a" "b" "c":10 20 30 ; ("a" "b" "c":10 20 30)+"a" "b":1 2 ; ("a" 1:1 2)+"a" 1 "c":10 20 30]
⍝ =>
[["a":11 "b":22 "c":30] ["a":11 "b":22 "c":30] ["a":11 22 "c":30]]

⍝ fill-option-forms — `⍠["fill":v]` gives the item that each form that fills reads: a keyed call where an argument lacks a key, take past the end, replicate at a negative count, expand, mix, pick and first on an empty axis, index and pick at a NaN position, reshape of an empty array, and the windows of `↕` and `⌺`
[("p" "q":1 2)+⍠["fill":10] "q" "r":3 4 ; 5↑⍠["fill":¯1] 1 2 3 ; 1 ¯2 1#⍠["fill":9] 1 2 3 ; [1 0 1]#⁻⍠["fill":9] 5 6 ; ⊃⍠["fill":¯1] (1 2)(,3) ; 0⊃⍠["fill":9] ⍬ ; ↑⍠["fill":9] 0 3ρ5 ; [[$n 1]]⌷⍠["fill":¯1] 10 20 30 ; $n⊃⍠["fill":¯1] 10 20 ; 3ρ⍠["fill":7] ⍬ ; ["size":¯3 "fill":¯1]↕1 2 3 ; +/⌺["size":3 "fill":100] 1 2 3 4]
⍝ =>
[["p":11 "q":5 "r":14] ; 1 2 3 ¯1 ¯1 ; 1 9 9 3 ; 5 9 6 ; [1 2◇3 ¯1] ; 9 ; 9 9 9 ; ¯1 20 ; ¯1 ; 7 7 7 ; [¯1 1 2◇1 2 3◇2 3 ¯1] ; 103 6 9 107]

⍝ fill-option-types — A fill takes the type of the data that it fills: exactly for integers and characters, with ordinary integers widened to hold it, and as any value for nested data
[5↑⍠["fill":255] [1 2 3]ₓ₁ ; 5↑⍠["fill":¯1000] [1 2 3]ₓ ; ⊃⍠["fill":¯1000] ([1 2]ₓ)(,3ₓ) ; 5↑⍠["fill":'-'] "abc" ; 1+5↑⍠["fill":'-'] "abc" ; 3↑⍠["fill":"NA"] "a" "bc"]
⍝ =>
[[1 2 3 255 255]ₓ₁ ; [1 2 3 ¯1000 ¯1000]ₓ ; [1 2◇3 ¯1000]ₓ ; "abc--" ; "bcd.." ; "a" "bc" "NA"]

⍝ fill-option-lost — A fill that the data's type doesn't hold exactly is a DOMAIN error, whether or not the call fills any position
5↑⍠["fill":0.5] [1 2 3 4 5 6]ₓ
⍝ error: DOMAIN ERROR

⍝ fill-option-none — A form that fills no position, such as a monadic pervasive call, takes no fill
-⍠["fill":0] 1 2
⍝ error: DOMAIN ERROR

⍝ fill-option-windows — `↕` and `⌺` take their fill in their own options records, not through `⍠`
(¯3↕)⍠["fill":¯1] 1 2 3 4
⍝ error: DOMAIN ERROR

⍝ fill-option-index — Index reads the chosen fill at each NaN position: from positions that `•edge` gives, from coordinates, at a pick path's last level, and in a batched map. A NaN at an earlier level of a pick path reads the prototype, as Pick does
x←10 20 30 40
i←ι4ₓ
[[(4•edge i-1)]⌷⍠["fill":¯1] x ; [[[0 1] [$n 0]]]⌷⍠["fill":¯1] [1 2◇3 4] ; [[[0 1] [1 $n]]]⌷⍠["fill":¯1] [1 2;3 4 5] ; [[[0 1] [$n 1]]]⌷⍠["fill":¯1] [1 2;3 4 5] ; {[ω]⌷⍠["fill":¯1] x}¨$n 0 2]
⍝ =>
[¯1 10 20 30 ; 2 ¯1 ; 2 ¯1 ; 2 0 ; ¯1 10 30]

⍝ fill-option-boundary — A missing item in the source keeps its default fill when an outer selection chooses another fill
v←100001↑ι100000 ◇ [[99999 100000 $n]]⌷⍠["fill":9]v   ⍝ 99999 0 9

⍝ fill-option-all-missing — An all-missing selection from a shared computed source gives the chosen fill
e←•explain "v←1+1 2 ◇ w←v ◇ [[$n $n $n]]⌷⍠[""fill"":9]v" ◇ e.value   ⍝ 9 9 9

⍝ fill-option-trace — A chosen fill on computed data stays in the differentiated program
⍝⍝⍝ route trace
{+/5↑⍠["fill":9]1+ω}∂1 2   ⍝ 1 1

⍝ fill-option-selective — Repeated selections from a shared computed source preserve their positions and the chosen fill [unfused]
⍝⍝⍝ route fusion
n←1000000 ◇ v←ιn ◇ w←2×1+v
e←•explain "[[0 $n 999999 0]]⌷⍠[""fill"":9]w"
s←•explain "[[1]]⌷⍠[""fill"":9]w"
t←•explain "[[500000]]⌷⍠[""fill"":9]w"
[e.value;s.value≡,4;t.value≡,1000002]
⍝ =>
[2 9 2000000 2;$t;$t]

⍝ fill-option-mapped — Keyed arithmetic reads through the alignment maps without copying its operands first
⍝⍝⍝ route mapped kernel
a←"a" "b":1 2 ◇ b←"b" "c":3 4 ◇ a+⍠["fill":9]b   ⍝ ["a":10 "b":5 "c":13]

⍝ fill-option-half-mapped — A native fill follows half-precision operands through their working-precision kernel
⍝⍝⍝ route mapped kernel
a←"a" "b":16•float1 2 ◇ b←"b" "c":16•float3 4 ◇ a+⍠["fill":9]b   ⍝ 16•float["a":10 "b":5 "c":13]

⍝ fill-option-complex — A fill follows keyed operands when a real power needs complex arithmetic
⍝⍝⍝ route mapped kernel
["a":¯1 "b":4]*⍠["fill":1]["a":0.5 "c":2]   ⍝ ["a":0j1 "b":4 "c":1]

⍝ fill-option-mixed-atom — A mixed copy preserves the exact width of its chosen fill
v←2⊃3↑⍠["fill":9ₓ₂][1 'a'] ◇ [v ; (•storage v).kind]   ⍝ [9ₓ₂ "int16"]

⍝ trace-stop-gap — A guard on differentiated data stops its trace, including the cached attempt
⍝⍝⍝ route vector kernel
⍝⍝⍝ gap stopped "a read of a traced value": tracing needs branches for predicates on differentiated data
{0<+/ω?+/ω×ω;0}∂1 2   ⍝ 2 4

⍝ fill-option-through — A fill reaches its primitive through a bound argument and through `f⍠A`. A primitive's own axis form reads the axes with the fill, and any other function takes the fill on each cell. Arguments with no keyed axis fill nothing, and give the plain call's result
[(3↑₁)⍠["fill":¯1] [1 2◇3 4] ; (3↑)⍠["fill":¯1] 1 2 ; (-↢1)⍠["fill":0] 5 ; 1 ¯2 (#₁)⍠["fill":9] [1 2◇3 4] ; (⊃₀)⍠["fill":¯1] (1 2)(,3) ; [[$n 1]]⌷₁⍠["fill":¯1] [1 2◇3 4] ; ("p" "q":[1 2◇3 4])+₀⍠["fill":0] "q" "r":10 20 ; (1 0 1 #⁻₁)⍠["fill":9] [1 2◇3 4] ; [2 3] (ρ₁)⍠["fill":7] 2 0ρ0]
⍝ =>
[[1 2 ¯1◇3 4 ¯1] ; 1 2 ¯1 ; 4 ; [1 9 9◇3 9 9] ; [1 3◇2 ¯1] ; [¯1 2◇¯1 4] ; ("p" "q" "r":[1 2◇13 14◇20 20]) ; [1 9 2◇3 9 4] ; 2 2 3ρ7]

⍝ fill-option-computed — A fill reaches its primitive through axes that a function gives, and through an options record inside another, whose own fill applies
[(3↑⍠{0})⍠["fill":¯1] [1 2◇3 4] ; 3 ((↑⍠{0})⍠["fill":¯1]) [1 2◇3 4] ; ((3↑)⍠["fill":¯1])⍠["fill":¯2] 1]
⍝ =>
[[1 2◇3 4◇¯1 ¯1] ; [1 2◇3 4◇¯1 ¯1] ; 1 ¯1 ¯1]

⍝ pervasive-axes-routes — A pervasive call with axes converts a weak atom to the other argument's type, as the call without axes does, and runs under `∂` and in a batched map
f←+⍠⍬
g←×₁
m←3 2ρι6
[(•storage [1 2]ₛ f 1.5).kind ; {p←(1 2) g ω ◇ +/,p}∂ m ; {p←(1 2) g ω ◇ +/,p}¨ m (m×2) (m+1)]
⍝ =>
["float32" ; [1 2◇1 2◇1 2] ; 24 48 33]

⍝ fill-option-routes — A filled position reads the chosen fill through `∂`, whose tangent there is 0, a batched map, a pending keyed call and a fold of padded windows
a←"p" "q":1 2
b←"q" "r":3 4
c←["k":["p" "q"]]:2 44000ρι88000
d←["k":["q" "r"]]:2 44000ρ1000+ι88000
r←c+⍠["fill":¯1] d
v←ι1000
[:{ω+⍠["fill":10] b}∂a ; {5↑⍠["fill":9] ω}∂1 2 ; ({5↑⍠["fill":¯1] ω}⍤1)2 3ρι6 ; (•storage r).pending ; :r.[[0 1 2] [0 0 43999]] ; (+/["size":¯3 "fill":100]↕v).[[0 1 999]]]
⍝ =>
[[1 0◇0 1◇0 0] ; [1 0◇0 1◇0 0◇0 0◇0 0] ; [0 1 2 ¯1 ¯1◇3 4 5 ¯1 ¯1] ; $t ; ¯1 45000 88998 ; 101 3 2097]

⍝ fill-option-reversed — A reversed read of a take's fills reads the chosen fill
v←ι1000
w←1005↑⍠["fill":¯1] v
r←2×⌽w
[5↑r ; (+/r)=998990 ; 5↑5↓r ; 5↑¯10↑r]
⍝ =>
[¯2 ¯2 ¯2 ¯2 ¯2 ; $t ; 1998 1996 1994 1992 1990 ; 18 16 14 12 10]

⍝ fill-option-transposed — A transposed read of a take's filled column reads the chosen fill at a stride
m←1000 2ρι2000
w←1000 3↑⍠["fill":¯1] m
t←2×⍉w
[ρt ; (+/0⌷t)=1998000 ; (+/1⌷t)=2000000 ; +/2⌷t]
⍝ =>
[[3 1000]ₓ ; $t ; $t ; ¯2000]

⍝ fill-option-product — A matrix-vector product widens a large mapped matrix's fill with its data. A small selection's fill is read after its items are copied
m←⍉[0 $n ; :]⌷⍠["fill":2]32•float3 100000ρ1
s←⍉[0 $n ; :]⌷⍠["fill":2]3 100ρ1
[↑m+.×64•float1 1 ; (+/m+.×64•float1 1)=300000 ; ↑s+.×1 1]
⍝ =>
[3 ; $t ; 3]

⍝ fill-option-under — Under passes its function the chosen fill at each position that its selection fills, and writes back only the positions that the selection reads from its argument. A take after another selection reads its own fill, and two takes that choose different fills each give theirs
[(-↢ +/)@(5↑⍠["fill":9]) 1 2 3 ; (-↢ +/)@(5↑⍠["fill":8]⌽) 1 2 3 ; (-↢ +/)@{7↑⍠["fill":20] 5↑⍠["fill":9] ω} 1 2 3]
⍝ =>
[¯23 ¯22 ¯21 ; ¯21 ¯20 ¯19 ; ¯63 ¯62 ¯61]

⍝ axis-gap-json — A JSON object needs a key for every entry
•json⁻ ["a":1 2]
⍝ error: DOMAIN ERROR

⍝ axis-colon — Colon binds as a function, including in a dfn, and literal separators keep their meanings
f←:
a←"n" f 5
g←{ω<0?-ω;+/:"n":ω}
[(:a);≢["a":1 "b":2];g ¯3;g 3]
⍝ =>
[[5] 2ₓ 3 3]

⍝ axis-pair-literal — A literal with key:value items builds one keyed vector, other items are unnamed entries, and display reads back
x←3
r←["one":[1 2] "two":x]
[r≡"one" "two":[[1 2] 3];r≡⍎⍕r;["a":1 2]≡("a":1),2;[["a":1] ["b":2]]≡[["a":1]],[["b":2]]]
⍝ =>
$t $t $t $t

⍝ axis-page-header — Each page of a keyed array of rank 3 or more is headed by the index that selects it
⎕←["pp":["x1" "x2"] "rr":["r1" "r2"] "cc":["c1" "c2"]]:2 2 2ρι8ₓ
0
⍝ =>
0ₚ
⍝ ⎕: "x1"⌷\n ₓ c1 c2\nr1  0  1\nr2  2  3\n\n"x2"⌷\n ₓ c1 c2\nr1  4  5\nr2  6  7

⍝ axis-colon-order — Construction uses ordinary right-to-left evaluation
:(⎕←'a'):(⎕←7)
,7
⍝ ⎕: 7\n'a'

⍝ axis-construct — Attach keys to axes without nesting the matrix; Iota with an axis inspects them
M←["alice" "bob";"price" "qty"]:[10 2◇20 4]
[ρM;ι₀M;ι₁M;ι₀ ₁ (:M);:M]
⍝ =>
[[2 2]ₓ ["alice" "bob"] ["price" "qty"] [0 1;0 1]ₓ [10 2◇20 4]]

⍝ axis-unkey — Monadic `:` removes the axis names with the position keys, on every axis or on the axes that `⍠` lists. Reshaping the ravel into the named shape removes only the keys, and reshaping into the unnamed shape removes only the names
M←["city":"NY" "LA";"month":"Jan" "Feb" "Mar"]:[1 2 3◇4 5 6]
[ρ:M;ρ:₀M;ι₁ :₀M;ι₀ (ρM)ρ,M;ι₀ (:ρM)ρM]
⍝ =>
[[2 3]ₓ [2 "month":3]ₓ ["month":3]ρ["Jan" "Feb" "Mar"] ["city":2]ρ[0 1]ₓ ["NY" "LA"]]

⍝ axis-unkey-reindex — After `:`, an array that index notation named reads under new indices, as attention reads its keys under a second token index
[t j u]←•index 3 2 3 ◇ k←(3 2ρι6).[t j]
:ρk+(:k).[u j]
⍝ =>
[3 2 3]ₓ

⍝ axis-unkey-inverse — `K:⁻` removes only the labels that `K:` attaches. A keyed `K` names the axes it labels, so its inverse removes those names with the keys. A plain list of key lists names no axes, so a named `Y` keeps its names, and keys on axes that `K` doesn't label stay
axes←["city":"NY" "LA";"month":"Jan" "Feb" "Mar"] ◇ M←axes:[1 2 3◇4 5 6]
K←["a" "b";"x" "y" "z"]
Y←["r":2 "c":3]ρι6
L←"a" "b"
W←"x" "y" "z":₁ [1 2 3◇4 5 6]
[ρaxes:⁻M ; ι₁axes:⁻M ; ρK:⁻K:Y ; ι₀K:⁻K:Y ; ι₁L:⁻L:W]
⍝ =>
[[2 3]ₓ ; [0 1 2]ₓ ; ["r":2 "c":3]ₓ ; ["r":2]ρ[0 1]ₓ ; "x" "y" "z"]

⍝ axis-unkey-under — Under through `K:` gives a result with the argument's own labels and no others, because `K:⁻` removes only what `K:` attaches
axes←["city":"NY" "LA";"month":"Jan" "Feb" "Mar"] ◇ K←["a" "b";"x" "y" "z"] ◇ Y←["r":2 "c":3]ρι6
[ρ(10×)@(axes:)[1 2 3◇4 5 6] ; ρ(10×)@(K:)Y ; ι₀ (10×)@(K:)Y]
⍝ =>
[[2 3]ₓ ; ["r":2 "c":3]ₓ ; ["r":2]ρ[0 1]ₓ]

⍝ axis-unkey-inverse-entry — A single key makes `K:Y` a record of one entry, so `K:⁻` gives back the entry's value, and Under through `K:` works on that value
k←"a"
[(k:⁻["a":5]) ; (k:⁻k:1 2) ; (10×)@(k:)5]
⍝ =>
[5 ; 1 2 ; 50]

⍝ axis-selection — Atomic row selection retains column keys; one string is one selector
M←["alice" "bob";"price" "qty"]:[10 2◇20 4]
["bob"⌷M;[: "price"]⌷M;"alice" "qty"⌷M;[,⊂"alice"]⌷M]
⍝ =>
[["price":20 "qty":4] ["alice":10 "bob":20] 2 ([["alice"];"price" "qty"]:[10 2◇])]

⍝ axis-insertion — Appending both axes fills every new coordinate with the original prototype
M←["alice" "bob";"price" "qty"]:[10 2◇20 4]
M.["cara" "tax"]←3
M
⍝ =>
["alice" "bob" "cara";"price" "qty" "tax"]:[10 2 0◇20 4 0◇0 0 3]

⍝ axis-agreement — Independently union axes, including coordinates absent from both inputs
A←"alice":₀ ("price":₁ [[10]◇])
B←"bob":₀ ("qty":₁ [[2]◇])
A+B
⍝ =>
["alice" "bob";"price" "qty"]:[10 0◇0 2]

⍝ axis-agreement-cells — Arguments read a cell at a time where the union's cells hold fills: keyed columns, a keyed middle axis over rows of five, and a cell with one item among fills. Keys built twice from one list pair as shared keys do
d←40 4ρι160
z_0←40 1ρι40
k←"a" "b" "c" "d":₁ d
q←"a" "b" "c" "e":₁ d
z←"z":₁ z_0
t←2 3 5ρι30
tk←"x" "y" "z":₁ t
tq←"x" "w" "z":₁ t
ks←⍕¨ι40
[(:k+q)≡(2×[:;0 1 2]⌷d),[:;3 3]⌷d ; (:k+z)≡d,z_0 ; ,tk+tq ; ((ks:d)+ks:d)≡ks:2×d]
⍝ =>
[$t ; $t ; 0 2 4 6 8 5 6 7 8 9 20 22 24 26 28 5 6 7 8 9 30 32 34 36 38 20 21 22 23 24 50 52 54 56 58 20 21 22 23 24 ; $t]

⍝ axis-singleton — Broadcasting expands positions; enclosure keeps a single named value
[("base":5)+10 20 30;("base":5)+⊂10 20 30]
[15 25 35;["base":[15 25 35]]]

⍝ axis-iota — Iota uses the dimension values, and a keyed shape names the result's axes, as it does for reshape
ι("rows" "cols":[2 3]ₓ)   ⍝ ("rows" "cols":[2 3]ₓ)ρι[2 3]ₓ

⍝ named-index-ends — A named selector counts a negative position back from the end, as an unnamed one does; arithmetic on it wraps or clamps
x←10×ι5ₓ ◇ i←ι["i":5] ◇ [x.[5|i+1] x.[i-1] x.[0⌈i-1]]   ⍝ [["i":5]ρ10 20 30 40 0;["i":5]ρ40 0 10 20 30;["i":5]ρ0 0 10 20 30]

⍝ named-selector-pairs — Named selectors with one name read one position along both; different names combine outer
m←[0 1 2◇3 4 5◇6 7 8]
i←ι["i":3]
j←ι["j":3]
[m.[i i];+/⍠"i" m.[i i];ρm.[i j];ρ[0 2;i]⌷m]
⍝ =>
[["i":3]ρ0 4 8;12;["i":3 "j":3]ₓ;[2 "i":3]ₓ]

⍝ named-selector-rank — A matrix of positions pairs its named axis with an earlier selector's
m←[0 1 2◇3 4 5◇6 7 8]
d←ι["d":3]
g←["d":3 "q":2]ρ[0 2◇1 0◇2 1]
m.[d g]
⍝ =>
["d":3 "q":2]ρ[0 2◇4 3◇8 7]

⍝ named-selector-keys — A named vector keeps the keys at the positions it selects
x←"a" "b" "c":10 20 30 ◇ i←ι["i":3] ◇ x.[2-i]   ⍝ ["i":3]ρ["c":30 "b":20 "a":10]

⍝ named-assignment-outside — Assignment through a named selector skips the positions outside its axis
x←10ₓ×ι5ₓ
i←ι["i":5]
x.[i+1]←0ₓ
x
⍝ =>
[0 0 0 0 0]ₓ

⍝ nan-positions — A NaN position reads the fill in every selection form, `•edge` gives NaN for a position outside its axis, and a write through a NaN position writes nothing
x←10 20 30 40
m←[1 2◇3 4]
n←[1 2;3 4]
[x.[[1 $n]];[[1 $n]]⌷m;[$n]⊃x;n.[[[1 $n] [0 1]]];-@[1 $n] x;x.[(4•edge (ι4ₓ)-1ₓ)]]
⍝ =>
[20 0;[3 4◇0 0];0;0 2;10 ¯20 30 40;0 10 20 30]

⍝ nan-exact-positions — Exact positions beside a NaN decode as other positions do, in selection and in `•edge`, and `•edge`'s fill keeps every position exact under a narrow float pref
x←10 20 30 40
•prefs ["float":16]
e←4096ₓ•edge 2049ₓ
•prefs ["float":64]
[x.[[1ₓ $n]];4ₓ•edge [1ₓ $n];e]
⍝ =>
[[20 0] [1 $n] 2049]

⍝ nan-writes — A write through a NaN position writes nothing, at a position, an item or a path level alike, and a modifier never runs for it. An atom keeps its value, and an empty array keeps its storage
y←10 20 30 40
z←y
p←[1 2;3 4]
q←p
r←p
a←5
e←⍬
y.[[1 $n]]←5 6
z.[$n]←5
([1 $n]⊃p)←9
[0 $n]⊃q +←9
r₀.[$n] {α+ω}←1
$n⊃a ←9
e.[[$n]]←⊂3 4
[y z p q r a e]
⍝ =>
[10 5 30 40;10 20 30 40;(1 2◇3 4);(1 2◇3 4);(1 2◇3 4);5;⍬]

⍝ named-selector-disagree — Named selectors that share a name must agree in length
m←3 3ρι9ₓ ◇ m.[ι["d":3] ι["d":2]]
⍝ error: LENGTH ERROR

⍝ axis-named-index — A named index as the axis operand names its axis; Iota with an axis keeps the axis name
a←["k":3 "n":2]ρι6ₓ ◇ k←ι["k":3] ◇ [+/⍠k a;ρι⍠"n" a]   ⍝ [["n":2]ρ[6 9]ₓ;["n":2]ₓ]

⍝ fresh-index — `•index n` is `ιn` along a fresh name: `_`, an optional stem, `·` and a random part. Indices from two calls have different names and build a grid
[b c]←"b"•index 2 2 ◇ [∧/b=ι2ₓ;≢ρb+c;3↑↑(ι₀)ρb;≢¨•index 2 3 4]   ⍝ [$t 2ₓ "_b·" [2 3 4]ₓ]

⍝ fresh-index-trace — `∂` of a dfn that calls `•index` runs from a program, which its second call replays. Each call's result still has a new name, with the same stem
f←{i←"r"•index≢ω ◇ ω.[i]×2}
e←•explain "[f∂1 2 3 ; f∂1 2 3]"
n←{↑(ι₀)ρω}¨e.value
[(1↓e.programs.event)≡,⊂"replayed" ; 3↑¨n ; ≢∪n]
⍝ =>
[$t ["_r·" "_r·"] 2ₓ]

⍝ fresh-index-map — a map calls a dfn that selects and computes by `•index` once on all its cells, which share each name that it draws. Where the dfn's result holds a drawn name, the map calls it once for each cell, and each cell's result has a name of its own. A selection by an index named for an axis of the cells keeps the cells' order of axes
m←3 4ρι12
f←{i←•index≢ω ◇ +/ω.[i]×1+i}
e←•explain "f⍤1 m"
r←{•index 3}¨1 2
[n j k]←•index 2 3 4
y←(2 3 4ρι24).[n j k]
[e.value ; ≢e.fallbacks.reason ; ≢ρ(0⊃r)+1⊃r ; (ρ{ω.[k]}⍤2y)≡ρy]
⍝ =>
[[20 60 100] 0ₓ 2ₓ $t]

⍝ program-record — `∂` of a dfn on a record of arrays runs from a program: each of the record's arrays is one of its inputs, and the gradient is a record with the same keys. The second call replays it
p←["w":1 2 3 ; "b":4]
f←{+/(⊼ω.w)+ω.b}
e←•explain "[f∂p ; f∂p]"
[(1↓e.programs.event)≡,⊂"replayed" ; e.value≡2ρ⊂["w":2 4 6 ; "b":3]]
⍝ =>
$t $t

⍝ program-record-atom — `∂` of a dfn on a record that holds an atom runs from a program: the atom is one of its inputs, held in the record as a node (a nested array holds a pending atom as an item), and the second call replays it
p←["w":1 2 3 ; "b":4]
f←{+/(⊼ω.w)+ω.b}
e←•explain "[f∂p ; f∂p]"
[(1↓e.programs.event)≡,⊂"replayed" ; e.value≡2ρ⊂["w":2 4 6 ; "b":3]]
⍝ =>
$t $t

⍝ program-row — `∂` of a dfn that selects one row of a large array, once or repeated, runs from a program. Its gradient holds the cotangent in that row and zeros elsewhere
x←0.001×[70000 2]ρι140000 ◇ s←{(+/,ω),5⌷ω} ◇ [s {+/,ω.[[5]ₓ]}∂x ; s {+/,2×ω.[[5 5 5]ₓ]}∂x]   ⍝ [2 1 1 ; 12 6 6]

⍝ program-free — `∂` of a dfn that reads free names as positions, as positions computed from them, or as a count runs from a program, which its second call replays
y←1 4 9 16 25
p←ι["p":4]
n←3
f←{(+/ω.[p+1]-ω.[p])++/n↑ω}
e←•explain "[f∂y ; f∂y]"
[(1↓e.programs.event)≡,⊂"replayed" ; ↑e.value]
⍝ =>
[$t ; 0 1 1 0 1]

⍝ program-counts — `∂` of a dfn that replicates by counts that a free name holds, or by a mask computed from one, runs from a program, which its second call replays. New counts trace again
x←1 2 3 4 5
k←1 0 2 1 0
f←{+/⊼k#ω}
g←{+/⊼(x>2)#ω}
e←•explain "[f∂x ; f∂x ; g∂x]"
k←0 1 0 0 3
[1⌷e.programs.event ; ≢e.programs.event ; ≢e.stopped.reason ; e.value ; f∂x]
⍝ =>
["replayed" 3ₓ 0ₓ (2 0 12 8 0◇2 0 12 8 0◇0 0 6 8 10) [0 4 0 0 30]]

⍝ program-atom — `∂` runs from a program where a traced atom, such as `+/ω`, scales or divides an array. No trace stops
v←1 1 2
f←{+/(+/ω)×ω}
g←{+/ω×ω÷+/ω}
e←•explain "[f∂v ; g∂v]"
e.value,(≢e.programs.event),≢e.stopped.reason
⍝ =>
[[8 8 8] [0.125 0.125 0.625] 2ₓ 0ₓ]

⍝ program-picks — `∂` of a dfn that folds by `⌈` or `⌊` runs from a program, which picks the item of each lane that gives the extreme, the first of any ties. No trace stops
m←[3 1 2◇0 5 5]
f←{+/⌈/ω}
g←{+/⌊⌿ω}
e←•explain "[f∂m ; g∂m]"
e.value,(≢e.programs.event),≢e.stopped.reason
⍝ =>
[[1 0 0◇0 1 0] [0 1 1◇1 0 0] 2ₓ 0ₓ]

⍝ program-picks-stopped — Where a trace has stopped, `⌈/` and `⌊/` of a dual still pick their item's tangent through a mask, a linear map, since reverse mode's tangent is a linear node whose items nothing may read. A loop whose predicate takes `⌈/` runs that way under `∂`.
x←2 3 1
n←{(ω+2÷ω)÷2}
a←{z←⍕ω ◇ ⌈/ω}∂ x
b←{z←⍕ω ◇ ⌊/ω}∂ x
c←{+/n⍣{1e¯9>⌈/|α-ω}ˢ⁝ω}∂ x
[a≡0 1 0 ; b≡0 0 1 ; 1e¯9>⌈/|c]
⍝ =>
$t $t $t

⍝ program-item — `∂` runs from a program where a dfn reads one item of a traced array, as `↑`, `⊃`, subscripts and selection do. No trace stops
v←1 2 3 4
f←{(↑ω)×+/ω}
g←{(1⊃ω)+ω₃}
h←{+/ω×ω.[2]}
e←•explain "[f∂v ; g∂v ; h∂v]"
e.value,(≢e.programs.event),≢e.stopped.reason
⍝ =>
[[11 1 1 1] [0 1 0 1] [3 3 13 3] 3ₓ 0ₓ]

⍝ pending-fill-scalar-read — A small read of deferred filled arithmetic preserves selection shapes, fills, out-of-range reads and explicit width conversions
a←128ρ0.5
r←a×a
b←1+128↑0.5
c←0.5+64•float 32•float 128ρ16777217.0
[r₁ ; ρr.[[1]] ; ρ1ˢ⌷r ; ↑r ; b.[[0 1 127 128]] ; ↑c]   ⍝ [0.25 [1]ₓ ⍬ₓ 0.25 [1.5 1 1 0] 16777216.5]

⍝ pending-fill-static-floor — A scalar-box Copy keeps its planned float storage before a static floor reads it
•prefs ["kinds":"static" "float":32]
a←128ρ0.5
r←⌊a
[r₁ ; (•storage r).kind ; ρ3↑r]
⍝ =>
[0 "float32" [3]ₓ]

⍝ pending-fill-typed-items — Partial reads retain Boolean results and the fixed width of an integer fill's product
a←128ρ$t
b←128ρ2ₓ₂
r←b×b
x←r₁
[(~a)₁ ; x ; (•storage x).kind]
⍝ =>
$f 4ₓ₂ "int16"


⍝ program-per-item — A dfn equivalent to multiplication uses the fold's program; Each through a guard on traced data runs without one
v←1 2 3 4
f←{{α×ω}/ω}
g←{+/{ω>2?ω×2;ω}¨ω}
e←•explain "[f∂v ; g∂v]"
e.value,(≢e.programs.event),≢e.stopped.reason
⍝ =>
[[24 12 8 6] [1 1 2 2] 1ₓ 1ₓ]

⍝ program-each-call — `∂` of a dfn that draws random numbers or runs text with `⍎` runs without a program, with the reasons "a random draw" and "text that ⍎ runs". Each call draws new numbers, where a replay of a program would reuse its first call's draws
v←1 2 3
f←{+/ω×¿3ρ0}
g←{+/⍎"ω×ω"}
e←•explain "[f∂v ; g∂v]"
[(f∂v)≡f∂v ; 1⊃e.value ; ≢e.programs.event ; e.stopped.reason]
⍝ =>
[$f [2 4 6] 0ₓ ["a random draw" "text that ⍎ runs"]]

⍝ program-draw — `∂` of a dfn that rolls from a generator records the draw: each call reads the stream that the generator's count picks, so replays draw what the same calls draw untraced from the same seed, and the count moves on as theirs does
g←•rand 42
f←{+/ω×g.roll 0 0 0}
a←f∂ 1 2 3
b←f∂ 1 2 3
h←•rand 42
x←h.roll 0 0 0
y←h.roll 0 0 0
p←g.roll 0
q←h.roll 0
[a≡x ; b≡y ; p=q]
⍝ =>
$t $t $t

⍝ — `¿` draws from the session's generator, whose count is an input too
•prefs ["seed":7]
f←{+/ω×¿0 0 0}
a←f∂ 1 2 3
b←f∂ 1 2 3
•prefs ["seed":7]
x←¿0 0 0
y←¿0 0 0
[a≡x ; b≡y]
⍝ =>
$t $t

⍝ program-record-carry — Record carries keep their current leaves through field reads, differentiation and arithmetic on each iteration
x←ι8 ÷ 7
p←["w":1○ι4 "c":0.5]
f←{ω - 0.1× {+/,(ω.c+x)×⊗ω.w}∂ω}
q←f⍣3⁝p
r←f f f p
[1e¯9>⌈/|q.w-r.w ; 1e¯9>|q.c-r.c]
⍝ =>
$t $t

⍝ program-loop-node — Nested Power matches explicit outer calls while its inner body reads a current enclosing value
x←0.1×ι8
g←{c←ω×0.5 ◇ y←{(ω×0.9)+c×0.1}⍣3⁝ω+1 ◇ (y-c×0.01)×1.001}
q←g⍣6⁝x
r←g g g g g g x
1e¯9>⌈/|q-r
⍝ =>
$t

⍝ program-loop-node-data — Both a named capture and a computed bound argument use the enclosing call's current value in nested Power
x←0.1×ι8
k←{d←ω ◇ y←{d+ω×0.5}⍣4⁝ω ◇ (y×0.9)+d×0.1}
h←{c←ω×0.5 ◇ y←((c×0.1)↣+)⍣3⁝ω ◇ (y×0.9)+c×0.1}
q←k⍣6⁝x
r←k k k k k k x
s←h⍣6⁝x
t←h h h h h h x
[1e¯9>⌈/|q-r ; 1e¯9>⌈/|s-t]
⍝ =>
$t $t

⍝ program-loop-node-effect — Nested Power runs each body's output once, in iteration order
x←1 2 3
g←{c←ω×0.5 ◇ y←{⎕←+/ω ◇ (ω×0.5)+c}⍣2⁝ω ◇ (y×0.9)+c×0.1}
q←g⍣2⁝x
⎕←"done"
q
⍝ =>
0.9025 1.805 2.7075
⍝ ⎕: 6\n6\n5.7\n5.7\n"done"

⍝ program-loop-node-items — A dfn fold and scan inside repeated calls match explicit outer calls
x←0.1×ι8
g←{t←{α+ω×0.5}/ω ◇ s←{α-0.9×ω}\ω ◇ ω+(t×0.1)+s×0.01}
q←g⍣4⁝x
r←g g g g x
1e¯9>⌈/|q-r
⍝ =>
$t

⍝ program-loop-node-seed — Folds and scans with array seeds match explicit outer calls and preserve their nested carries
b←{t←(0 0){ω+α×1 2}/ω ◇ ω+0.001×+/t}
s←{c←(0 0){α+ω×1 2}\ω ◇ ω+0.001×+/↑c}
x←1 2 3
q←b⍣3⁝x
r←b b b x
u←s⍣3⁝x
w←s s s x
[1e¯9>⌈/|q-r ; 1e¯9>⌈/|u-w]
⍝ =>
$t $t

⍝ program-loop-node-interned — Nested Power and folds keep computed enclosing values current as the outer carry changes
g←{s←0.1×+/ω ◇ c←{ω×1+s}⍣3⁝0.5 ◇ t←{α+ω×0.5}/ω ◇ ω+(c×0.001)+t×0.01}
x←0.1×ι8
q←g⍣4⁝x
r←g g g g x
1e¯12>⌈/|q-r
⍝ =>
$t

⍝ program-part-view — Selections from computed arrays use the current carry on every iteration
g←{m←2 3ρω×2 ◇ ω+0.001×(+/ω)×+/0⊃↓m}
x←1 2 3
q←g⍣3⁝x
r←g g g x
1e¯12>⌈/|q-r
⍝ =>
$t

⍝ program-weak-atom — A weak atom keeps its weak flag in a recorded body: beside float32 data it gives float32 in a loop's traced step and in a map, as the untraced call does, and a strong float64 left argument gives float64
v←[1 2 3]ₛ
s←+/[2.5]
[(•storage 2.5({α+ω}⍣2)v).kind ; (•storage s({α+ω}⍣2)v).kind ; (•storage 2.5 {α+ω}¨ v).kind]
⍝ =>
"float32" "float64" "float32"

⍝ program-weak-spelling — A weak bound tine and a dfn literal use the same typed preparation beside fixed data
•prefs ["kinds":"static" "mathish":$f]
v←[0 1 2]ₓ₁
x←[1 2 3]ₛ
d←{+/(1ₓ+v)×ω}
t←+/((1ₓ+)∘(v⍨))×⊢
e←•explain "[d∂x;t∂x]"
[e.value≡2ρ⊂[1 2 3]ₛ;2=≢e.programs.event;≢e.stopped.reason]
⍝ =>
$t $t 0ₓ

⍝ program-weak-classes — Fresh bound integers replay within a minimum-width class and use the proper width across the 255/256 boundary
•prefs ["kinds":"static" "mathish":$f]
v←[0 1 2]ₓ₁
x←[1 2 3]ₛ
g←{(+/((α+)∘(v⍨))×⊢)∂ω}
e←•explain "[1ₓ g x;255ₓ g x;256ₓ g x;257ₓ g x]"
[e.value≡[1 2 3;255 0 1;256 257 258;257 258 259];(4=≢e.programs.event)∧e.programs.event.[[1 3]ₓ]≡2ρ⊂"replayed"]
⍝ =>
$t $t

⍝ program-weak-computed — An input keeps its class while adding one crosses 255/256; computed promotion and a reduction seed decline rather than reuse the first width
•prefs ["kinds":"static" "mathish":$f]
v←[0 1 2]ₓ₁
x←[1 2 3]ₛ
f←{+/((α+1ₓ)+v)×ω}
g←{((α+1ₓ)+/v)×+/ω}
e←•explain "[254ₓ(f∂)x;255ₓ(f∂)x;254ₓ(g∂)x;255ₓ(g∂)x]"
[e.value≡[255 0 1;256 257 258;2 2 2;259 259 259];≢e.programs.event]
⍝ =>
$t 0ₓ

⍝ program-weak-observed — Observing a capture as a count also guards its weakness before reusing arithmetic on it
•prefs ["kinds":"dynamic" "mathish":$f]
p←[254 255]ₓ₁
x←[1 2 3]ₛ
a←2ₓ
f←{q←a↑ω ◇ +/(a+p)×q}
e←•explain "f∂x"
a←↑,2ₓ
b←•explain "f∂x"
[e.value≡[0 1 0]ₛ;b.value≡[256 257 0]ₛ;1=≢e.programs.event]
⍝ =>
$t $t $t

⍝ program-weak-polymorphic — Changing weak floating captures and fresh bound tines keep value-polymorphic replay
•prefs ["kinds":"dynamic" "mathish":$f]
v←[1 2 3]ₛ
a←1
f←{+/a×ω}
e←•explain "r←f∂v ◇ a←1.5 ◇ s←f∂v ◇ a←256 ◇ t←f∂v ◇ a←257 ◇ [r;s;t;f∂v]"
•prefs ["kinds":"static"]
g←{(+/α×⊢)∂ω}
t←•explain "[1 g v;1.5 g v;256 g v;257 g v]"
wanted←[1 1 1;1.5 1.5 1.5;256 256 256;257 257 257]
events←3ρ⊂"replayed"
[e.value≡wanted;t.value≡wanted;(1↓e.programs.event)≡events;(1↓t.programs.event)≡events]
⍝ =>
$t $t $t $t


⍝ — Power computes the same result when its body reads the clock before and after arithmetic
h←{t←•time 0 ◇ y←1+2×3×ω ◇ z←0≤•time⁝t ◇ y×z} ◇ +/h⍣3⁝1 2 3   ⍝ 1425

⍝ — An effect that fails on a replay raises its error after the effects before it have run, as an untraced call does
w←{⎕←+/ω ◇ •delay 0.001×2-+/ω>30 ◇ 1+2×3×ω} ◇ w⍣5⁝1 2 3
⍝ error: DOMAIN ERROR
⍝ ⎕: 6\n39\n237

⍝ program-effect-speculation — A body that has acted speculates on no kind: a replay that failed a check on its values once the effect had acted would run the call again, which would act twice. Its value-dependent call computes at once and stops the trace, so the loop prints once each iteration
b←{⎕←+/ω ◇ ω-1+0×+/√ω} ◇ +/|b⍣3⁝2 1.5 3   ⍝ 2.5
⍝ ⎕: 6.5\n3.5\n0.5

⍝ program-fresh-keys — A replay renames each name that `•index` drew, in keys as in axis names, as an untraced call draws new names
f←{ω×ρ•index⁝3} ◇ (f∂2)≡f∂2   ⍝ $f

⍝ program-tacit — `∂` of a function other than a dfn, such as a train or an inverse, runs from a program, which later calls replay. Programs are kept by the function's structure for the session. Its gradient is the dfn form's
v←1 2 3
f←+/×⍨
g←+/(2×)⁻
ef←•explain "[f∂v ; f∂v ; f∂v]"
eg←•explain "[g∂v ; g∂v ; g∂v]"
[(↑⌽ef.programs.event)≡"replayed" ; (↑⌽eg.programs.event)≡"replayed" ; ↑ef.value ; ↑eg.value]
⍝ =>
[$t $t [2 4 6] [0.5 0.5 0.5]]

⍝ program-tacit-data — a train built afresh at each call, because it reads a name, runs from its structure's program. Each array that it binds as an argument is an input, as a free name of a dfn is, so a replay takes each call's new values
v←1 2 3
g←{w←α ◇ +/w× ∂ω}
e←•explain "[4 5 6 g v ; 7 8 9 g v ; 1 1 1 g v]"
[(↑⌽e.programs.event)≡"replayed" ; e.value]
⍝ =>
[$t (4 5 6◇7 8 9◇1 1 1)]

⍝ program-positions — `∂` of a dfn that selects at positions from its left argument runs from a program, which reads the positions again at each replay. A pick from each row, as `⌷⍤[0 1]` makes it, selects every row at once. No trace stops
v←0.5×ι10
m←0.1×3 4ρι12
p←[3 5 3]ₓ
q←[1 2 2]ₓ
r←[0 3 1]ₓ
s←[2 2 0]ₓ
f←{+/(ω.[α])*2}
g←{+/(α⌷⁰ ¹ω)*2}
e←•explain "[p f∂ v ; q f∂ v ; r g∂ m ; s g∂ m]"
e.value,(≢e.programs.event),≢e.stopped.reason
⍝ =>
[[0 0 0 6 0 5 0 0 0 0] [0 1 4 0 0 0 0 0 0 0] [0 0 0 0◇0 0 0 1.4◇0 1.8 0 0] [0 0 0.4 0◇0 0 1.2 0◇1.6 0 0 0] 4ₓ 0ₓ]

⍝ program-positions-range — Out-of-range positions read fill with zero derivative. Changing source and index-vector lengths within the same length class still uses current positions and shape
v←0.5×ι10
f←{+/(ω.[α])*2}
p←[3 5 3]ₓ
q←[3 50 3]ₓ
a←p f∂ v
b←q f∂ v
c←[0 2 2 3]ₓ f∂ 1 2 3 4
[b ; c ; ρc]
⍝ =>
[[0 0 0 6 0 0 0 0 0 0] [2 0 12 8] [4]ₓ]

⍝ program-rank-fork — `∂` of a dfn that applies a fork by Rank or along a named axis, as a layer norm's mean `(+/÷≢)¹` does, runs from a program, and so does a pick from each row at positions that a free name holds. A replay after the name changes picks the new positions [batched]
m←1×3 4ρι12
[n d]←•index ρm
x←m.[n d]
t←[2 0 3]ₓ
f←{+/,⊼ω-(+/÷≢)¹ω}
g←{+/,⊼ω-(+/÷≢)⍠dω}
h←{+/t⌷⁰ ¹ω×ω}
e←•explain "[f∂m ; ,g∂x ; h∂m]"
t←[1 1 1]ₓ
[(≢e.programs.event),≢e.stopped.reason ; e.value ; h∂m]
⍝ =>
[[3 0]ₓ [[¯3 ¯1 1 3◇¯3 ¯1 1 3◇¯3 ¯1 1 3] [¯3 ¯1 1 3 ¯3 ¯1 1 3 ¯3 ¯1 1 3] [0 0 4 0◇8 0 0 0◇0 0 0 22]] [0 2 0 0◇0 10 0 0◇0 18 0 0]]

⍝ program-map-dfn-replay — Rank and Each of a dfn inside a differentiated dfn replay their second invocation on new input values, including when already warm [batched]
f←{+/{⊼ω}⍤0ω}
g←{+/{⊼ω}¨ω}
a←f∂1 2 3
b←•explain "f∂4 5 6"
c←g∂1 2 3
d←•explain "g∂4 5 6"
[(b.programs.event≡,⊂"replayed")∧d.programs.event≡,⊂"replayed" ; [a ; b.value ; c ; d.value]]
⍝ =>
[$t [2 4 6 ; 8 10 12 ; 2 4 6 ; 8 10 12]]

⍝ program-rank-named — `∂` of a dfn that applies a pervasive function by Rank to arguments whose frames have the same names runs from a program, and gives the gradient of the same dfn without names
m←1×3 4ρι12
[n d]←•index ρm
x←m.[n d]
f←{c←+/⍠d ω ◇ +/,⊼ω-¹ ⁰c}
e←•explain "f∂x"
[(≢e.programs.event),≢e.stopped.reason ; ,e.value ; ,{c←+/¹ω ◇ +/,⊼ω-¹ ⁰c}∂m]
⍝ =>
(1ₓ 0ₓ◇24 26 28 30 96 98 100 102 168 170 172 174◇24 26 28 30 96 98 100 102 168 170 172 174)

⍝ program-rank-pick-named — `∂` of a dfn that picks from each row by Rank, with positions on the same named frame as the rows, runs from a program, and gives the gradient of the same dfn without names
m←1×3 4ρι12
[n d]←•index ρm
x←m.[n d]
u←[2 0 3]ₓ
p←u.[n]
f←{+/,⊼p⌷⁰ ¹ω}
e←•explain "f∂x"
[(≢e.programs.event),≢e.stopped.reason ; ,e.value ; ,{+/,⊼u⌷⁰ ¹ω}∂m]
⍝ =>
(1ₓ 0ₓ◇0 0 4 0 8 0 0 0 0 0 0 22◇0 0 4 0 8 0 0 0 0 0 0 22)

⍝ program-fold-ravel-windows — `∂` of a dfn that sums windows of a ravel down their starts, each window longer than the source's last axis, runs from a program and gives the gradient of the windows' sums
x←1×2 3 4ρι24
f←{+/,⊼+⌿["size":13 "step":4]↕,ω}
e←•explain "f∂x"
[(≢e.programs.event),≢e.stopped.reason ; ,e.value]
⍝ =>
(1ₓ 0ₓ◇24 30 36 42 72 84 96 108 144 162 180 198 216 132 144 156 168 78 84 90 96 0 0 0)

⍝ match-names — Match pairs axes as arithmetic does: the same name or no name matches, different names don't, and keyed axes match by key in any order, or match an unkeyed axis. Search matches cells by the same rule
m←["r":2 "c":3]ρι6ₓ ◇ [(ι["i":3])≡ι3ₓ;(ι["i":3])≡ι["j":3];["a":1 "b":2]≡["b":2 "a":1];["a":1 "b":2]≡1 2;mιι3ₓ;mιι["d":3]]   ⍝ [$t $f $t $t 0ₓ 2ₓ]

⍝ named-selector-address — A selector with a name that no other selector has selects along the axis with that name, wherever it stands; other selectors take the free axes in order
x←["i":3 "j":4]ρι12ₓ
i←ι["i":3]
j←ι["j":4]
[x≡x.[j i] x≡[j i]⌷x x.[[1 2]]]
⍝ =>
[$t $t ["i":2 "j":4]ρ[4 5 6 7◇8 9 10 11]ₓ]

⍝ named-coordinates — A named selector of coordinates claims every axis it covers, as an unnamed one does, and pairs in `⌷` with an index array that shares its name
a←["r":2 "c":3 "z":4]ρι24ₓ
p←["r":2]ρ[[0 1] [1 2]]
b←3 3 3ρι27ₓ
c←["p":2]ρ[[0 1] [1 2]]
j←["p":2]ρ0 1
[[p 1]⌷a [c j]⌷b]
⍝ =>
[["r":2]ρ[5 21]ₓ;["p":2]ρ[3 16]ₓ]

⍝ named-selector-no-axis — A named selector with no axis to select along is an error
z←["i":3 "k":2]ρι6ₓ ◇ z.[ι["j":2]]
⍝ error: INDEX ERROR

⍝ named-selector-shared — Selectors that share a name read the free axes in order, as unnamed index arrays do: a row number for each column, and a diagonal
x←["i":3 "j":4]ρι12ₓ
i←ι["i":3]
j←ι["j":4]
k←["j":4]ρ2 0 1 2
[x.[k j] x.[i i]]
⍝ =>
[["j":4]ρ[8 1 6 11]ₓ;["i":3]ρ[0 5 10]ₓ]

⍝ grade-keeps-name — Grade's positions keep the name of the axis they run along, through ranks and partial grades too, so a grade along `i` sorts each column
x←["i":3 "j":4]ρ3 1 4 1 5 9 2 6 5 3 5 8
v←["i":12]ρ⌽ι12ₓ
[x.[(⍋⍠"i" x)];⍋⍋ v;3↑⍋ v;ρ(⍋⍤1)x]
⍝ =>
[["i":3 "j":4]ρ[3 1 2 1◇5 3 4 6◇5 9 5 8];["i":12]ρ⌽ι12ₓ;["i":3]ρ[11 10 9]ₓ;["i":3 "j":4]ₓ]

⍝ grade-keyed — A grade along an axis with keys gives those keys in sorted order, on an axis with the same name and no keys of its own
v←["n":("x" "y" "z")]:30 10 20 ◇ [⍋v ; ⍒v]   ⍝ [["n":3]ρ["y" "z" "x"] ; ["n":3]ρ["x" "z" "y"]]

⍝ named-selector-along — `⌷⍠` places a named selector on an axis with another name, which the result renames. An axis that shares a name with an index array pairs with it, reading one item from each row
m←["r":3 "c":3]ρι9ₓ ◇ p←["r":3]ρ2 0 1 ◇ [[p]⌷⍠"c" m;ρ[ι["q":2]]⌷⍠"c" m]   ⍝ [["r":3]ρ[2 3 7]ₓ ["r":3 "q":2]ₓ]

⍝ hidden-names — A `_` name meets a visible name, or no name, as if that axis had no name, and the result keeps the visible name
h←•index 3 ◇ v←ι["v":3] ◇ [ρh+v ρv+h h≡ι3ₓ h≡ι["v":3]]   ⍝ [["v":3]ₓ;["v":3]ₓ;$t;$t]

⍝ axis-structure — Transpose moves labels; reduction removes only the reduced axis
M←["alice" "bob";"price" "qty"]:[10 2◇20 4]
[+/M +⌿M ⍉M ⌽M 1↑M]
⍝ =>
[["alice":12 "bob":24] ["price":30 "qty":6] (["price" "qty";"alice" "bob"]:[10 20◇2 4]) (["alice" "bob";"qty" "price"]:[2 10◇4 20]) (["alice";"price" "qty"]:[10 2◇])]

⍝ axis-reshape — Shape-changing reshape drops keys and may cycle values
4ρ"aa" "bb":1 2   ⍝ 1 2 1 2

⍝ axis-replicate — An unkeyed axis may repeat while another axis retains its keys
2#₋₁ ["aa" "bb"]:[1 2◇3 4]   ⍝ "aa" "bb":[1 1 2 2◇3 3 4 4]

⍝ axis-repeat — Repeating items along a keyed axis gives that axis with no keys, as a selection that repeats an item does
2#("aa" "bb":[1 2◇3 4])   ⍝ [1 2◇1 2◇3 4◇3 4]

⍝ axis-search — Outer labels do not restrict value search; found positions return labels
A←"left":7
B←"right":7
[A∊B AιB A∩B A∪B A,B]
⍝ =>
[["left":$t] ["right":"left"] ["left":7] ["left":7] ["left":7 "right":7]]

⍝ axis-indices — Grade, interval index and index-of return keys, retaining numeric sentinels
V←"low" "mid" "high":10 20 30
[⍒V;Vι20 99;V⍸5 15 25 40;[⍒V]⌷V]
⍝ =>
[["high" "mid" "low"] ["mid" 3]ₓ [0 "low" "mid" "high"]ₓ ["high":30 "mid":20 "low":10]]

⍝ axis-match — Match aligns keys independently on both axes
M←["alice" "bob";"price" "qty"]:[10 2◇20 4]
M≡⌽⌽₀M   ⍝ $t

⍝ axis-outer — Outer product keeps each argument's labelled axes
("aa" "bb":1 2)+⊗("xx" "yy":10 20)
["aa" "bb";"xx" "yy"]:[11 21◇12 22]

⍝ axis-rank — Frame keys survive assembly; cell axes need the same labels in every result
M←["alice" "bob";"price" "qty"]:[10 2◇20 4]
[+/⍤1 M;⊢⍤1 M;⌽⍤1 M;{10=↑ω?⌽ω;ω}⍤1 M]
⍝ =>
[["alice":12 "bob":24] (["alice" "bob";"price" "qty"]:[10 2◇20 4]) (["alice" "bob";"qty" "price"]:[2 10◇4 20]) ("alice" "bob":[2 10◇20 4])]

⍝ axis-rank-union — Rank aligns frame keys before applying the cell function
A←"alice" "bob":[1 2◇3 4]
B←"bob" "cara":[10 20◇30 40]
A +⍤1 B
⍝ =>
"alice" "bob" "cara":[1 2◇13 24◇30 40]

⍝ rank-fork — Rank applies a fork to each cell through its tines over the whole argument. A constant tine pairs with every cell, the middle function needn't be pervasive, and named frame axes keep their names
S←3 3ρι9 ◇ m←["r":2 "c":4]ρι8 ◇ [(1 2 3+⊢)⍤1 S ; (+/,≢)⍤1 S ; (+/÷≢)⍤1 m]   ⍝ [[1 3 5◇4 6 8◇7 9 11] [3 3◇12 3◇21 3] ["r":2]ρ[1.5 5.5]]

⍝ rank-named-frames — Rank pairs named frames by name before it calls its function on each pair of cells. The same name pairs. A different name adds a frame axis before the cells, and a frame name never pairs with a cell axis of the other argument
x←["n":2 "d":3]ρι6
y←["n":2]ρ10 20
m←["m":4]ρ10×ι4
e←["d":3]ρ10×ι3
[x+¹ ⁰y ; ρx+¹ ⁰m ; :ρx+¹ ⁰e]
⍝ =>
[["n":2 "d":3]ρ[10 11 12◇23 24 25] ["n":2 "m":4 "d":3]ₓ [2 3 3]ₓ]

⍝ axis-windows — Windows have no keys on their windowed axes; stencil centres keep their axis labels
V←"aa" "bb" "cc":1 2 3
[2↕V;3↕V;+/⌺3 V;{(ι₀ω)≡ι3ₓ}⌺3 V]
⍝ =>
[[1 2◇2 3];[1 2 3◇];["aa":3 "bb":6 "cc":5];["aa":$t "bb":$t "cc":$t]]

⍝ window-folds-short — A fold along a window axis of at most 8 positions gives each window's fold: windows that pad by each edge mode, windows that tile as pooling's do, and windows along two axes, folded by one fold along both or by two folds
v←0.5×ι10
m←0.5×4 6ρι24
[+/3↕v ; ⌈/3↕v ; +/¯3↕v ; +/["size":3 "edge":"wrap"]↕v ; +/["size":3 "edge":"clamp"]↕v ; +/["size":4 "edge":"reflect"]↕v ; ⌈/⌈/[[2 2]◇[2 2]]↕m ; (+/₂ ₃)3 3↕m ; +/+/3 3↕m ; (⌊/₂ ₃)¯3 ¯3↕m]
⍝ =>
[[1.5 3 4.5 6 7.5 9 10.5 12] [1 1.5 2 2.5 3 3.5 4 4.5] [0.5 1.5 3 4.5 6 7.5 9 10.5 12 8.5] [5 1.5 3 4.5 6 7.5 9 10.5 12 8.5] [0.5 1.5 3 4.5 6 7.5 9 10.5 12 13] [2 3 5 7 9 11 13 15 16] [3.5 4.5 5.5◇9.5 10.5 11.5] [31.5 36 40.5 45◇58.5 63 67.5 72] [31.5 36 40.5 45◇58.5 63 67.5 72] [0 0 0 0 0 0◇0 0 0.5 1 1.5 0◇0 3 3.5 4 4.5 0◇0 0 0 0 0 0]]

⍝ axis-coordinates — Pick, Squad and coordinate indexing resolve each axis independently
M←["alice" "bob";"price" "qty"]:[10 2◇20 4]
["bob" "qty"⊃M;"bob" "qty"⌷M;"alice"⊃M;[(⊂"alice" "price")]⌷M;↑⍸M=20]
⍝ =>
[4 4 ["price":10 "qty":2] ⊂10 ["bob" "price"]]

⍝ axis-explicit — Explicit axes for a pervasive function align the labels on those axes
M←["alice" "bob";"price" "qty"]:[10 2◇20 4]
M+₁ ("qty" "tax":10 2)
⍝ =>
["alice" "bob";"price" "qty" "tax"]:[10 12 2◇20 14 2]

⍝ axis-assembly — Added axes are unkeyed; unchanged axes retain labels
M←["alice" "bob";"price" "qty"]:[10 2◇20 4]
[⊃⊂₁M;{[ω◇]}⍤1 M;⍪"aa" "bb":1 2]
⍝ =>
[(["alice" "bob";"price" "qty"]:[10 2◇20 4]) (["alice" "bob";"price" "qty"]:₀ ₂ (2 1 2ρ10 2 20 4)) ("aa" "bb":[[1]◇[2]])]

⍝ axis-permuted-agreement — Explicit axes carry keys with their mapped dimensions
X←["xx" "yy" "zz";"aa" "bb"]:3 2ρι6ₓ
(2 3 1ρ0)+₁ ₀ X
⍝ =>
["aa" "bb";"xx" "yy" "zz"]:₀ ₁ (2 3 1ρ0 2 4 1 3 5)

⍝ axis-compact-union — Compact integer and float paths use the same missing-position fill
X←"aa" "bb":[2 3]ₓ
Y←"bb" "cc":[5 7]ₓ
[X+Y X×Y X<Y (X+0)+Y X+¨Y]
⍝ =>
[("aa" "bb" "cc":[2 8 7]ₓ) ("aa" "bb" "cc":[0 15 0]ₓ) ("aa" "bb" "cc":[$f $t $t]) ("aa" "bb" "cc":2 8 7) ("aa" "bb" "cc":[2 8 7]ₓ)]

⍝ axis-partition — Partition cells retain sliced labels; group axes are new and unkeyed
M←["alice" "bob";"xx" "yy" "zz"]:2 3ρι6ₓ
[1 2⊆M;1 0 1⊂₁ M]
⍝ =>
((([["alice"];"xx" "yy" "zz"]:[0 1 2◇]) ([["bob"];"xx" "yy" "zz"]:[3 4 5◇])◇(["alice" "bob";"xx" "yy"]:[0 1◇3 4]) (["alice" "bob";["zz"]]:[[2]◇[5]])))ₓ

⍝ axis-selective-write — Keyed RHS follows selected labels; Pick of a row updates its elements
M←["alice" "bob";"price" "qty"]:[10 2◇20 4]
("alice"⊃M)←"qty" "price":7 8
(⌽M)←["bob" "alice";"price" "qty"]:[30 3◇40 4]
M
⍝ =>
["alice" "bob";"price" "qty"]:[40 4◇30 3]

⍝ axis-catenate-alignment — Catenate aligns non-joined keys and concatenates joined labels
A←["aa" "bb";"xx" "yy"]:[1 2◇3 4]
B←["bb" "aa";["zz"]]:[[5]◇[6]]
A,B
⍝ =>
["aa" "bb";"xx" "yy" "zz"]:[1 2 6◇3 4 5]

⍝ axis-empty-shapes — Empty axes preserve other dimensions and their labels
M←"xx" "yy":₁ (0 2ρ0)
[ι₁M;⍉M;+/M;⊢⍤1 M;(0ρ0)⌽₁ M]
⍝ =>
[["xx" "yy"] ("xx" "yy":2 0ρ0) (0ρ0) ("xx" "yy":₁ (0 2ρ0)) (0 2ρ0)]

⍝ transpose-empty — Structural reads of an array with no items keep their shapes, long axes included
[ρ⍉0 17ρ0;ρ3↕₀17 0ρ0]
⍝ =>
[17 0;15 3 0]ₓ

⍝ axis-numeric-frames — Number-theory and radix results retain their argument frames
V←"aa" "bb":1 2
[⍭V ⊤V 2⊥⊤V ("days" "hours":0 24)⊤("aa" "bb":25 50)]
⍝ =>
[["aa":3 "bb":5]ₓ (["aa" "bb";0 1]:[0 1◇1 0]) ["aa":1 "bb":2] (["aa" "bb";"days" "hours"]:[1 1◇2 2])]

⍝ axis-product-frame — Inner product retains uncontracted axes
A←"aa" "bb":[1 2◇3 4]
B←"xx" "yy":₁ [5 6◇7 8]
A+.×B
⍝ =>
["aa" "bb";"xx" "yy"]:[19 22◇43 50]

⍝ axis-native-rank — Native numerical cell functions align labelled frames like Rank
P←"aa" "bb":[1 2◇10 3]
X←"bb" "aa":4 5
[P⌻X ("aa" "bb":3 3)⍭("bb" "aa":10 9)]
⍝ =>
[["aa":11 "bb":22] ["aa":6 "bb":4]ₓ]

⍝ axis-matrix-layout — Inversion swaps axes; a solution retains the coefficient column axis
M←["r1" "r2";"xx" "yy"]:[2 0◇0 4]ₓ
[⌹M [4 12]ₓ⌹M]
⍝ =>
[(["xx" "yy";"r1" "r2"]:[0.5 0◇0 0.25]) ["xx":2 "yy":3]]

⍝ axis-power-frame — Array-valued iteration counts supply the result frame
N←"initial" "once" "twice":0 1 2
2×⍣N 3   ⍝ "initial" "once" "twice":3 6 12

⍝ axis-contract — Contracted axes pair names, retaining the left contraction order
A←"hi" "lo":1 2
B←"lo" "hi":10 20
M←["r1" "r2";"xx" "yy"]:[2 0◇0 4]ₓ
[A+.×B ("hi" "lo":10 10)⊥("lo" "hi":2 1) ("r2" "r1":[12 4]ₓ)⌹M]
⍝ =>
[40 12 ["xx":2 "yy":3]]

⍝ axis-complex-parts — Complex decomposition adds an unkeyed axis after the original axes
∨"first" "second":3j4 5j12   ⍝ "first" "second":[3 4◇5 12]

⍝ axis-gradient — the Jacobian keeps the keys of the result and of the argument
f←[1 2 3]ₓ↣⌻
g←⊂[1 2 0◇1 0 2]ₓ ↣⌻
[f∂ ("aa" "bb":[1 2]ₓ);g∂⊂"xx" "yy":[3 4]ₓ]
⍝ =>
[(["aa" "bb";"aa" "bb"]:[8 0◇0 14]) ⊂["xx":6 "yy":8]]

⍝ axis-contract-missing — Labelled contractions require the same key set, including singletons
("aa":1)+.×("bb":2)
⍝ error: LENGTH ERROR

⍝ axis-decode-missing — Decode cannot invent a radix position
("hi" "lo":10 10)⊥("hi" "other":1 2)
⍝ error: LENGTH ERROR

⍝ axis-inverse-layout — Inverse scan and outer-product inversion retain surviving axis labels
V←"aa" "bb":1 3
B←"row1" "row2":10 20
f←(×↢*)⍨
[(+\)⁻ V;B↣(+⊗)⁻ ⌽₀B+⊗V;ι₀ f⁻ f V]
⍝ =>
[["aa":1 "bb":2] ["aa":1 "bb":3] ["aa" "bb"]]

⍝ axis-nested-matrix-write — Named insertion uses the same axis extension inside stored matrices
T←"data":["r1" "r2";"xx" "yy"]:[1 2◇3 4]
T.data.["r3" "zz"]←9
("r4"⊃T.data)←10 11 12
T.data
⍝ =>
["r1" "r2" "r3" "r4";"xx" "yy" "zz"]:[1 2 0◇3 4 0◇0 0 9◇10 11 12]

⍝ axis-selector-once — Preparing named insertion evaluates a computed selector once
T←"data":"aa":1
calls←0
(({calls+←1 ◇ "bb"}0)⌷T.data)←2
calls   ⍝ 1

⍝ axis-key-groups — Key returns named positions monadically and slices labelled value cells dyadically
V←"aa" "bb" "cc":1 2 1
[{⊂ω}⌸V;1 2 1{⊂ω}⌸V]
⍝ =>
[[["aa" "cc"] ["bb"]] [["aa":1 "cc":1] ["bb":2]]]

⍝ axis-solve-missing — Solve cannot invent an equation
("r1" "other":4 12)⌹("r1" "r2":[2 0◇0 4])
⍝ error: LENGTH ERROR

⍝⍝ Operand glyphs

⍝ — Left and right operands bind without spaces
2{⍶+⍹×ω}3(4)   ⍝ 14

⍝ — An operator that starts a run takes the whole run before it as its left operand
x←0 1 1 0 1 1 ◇ ≢⊢ ⌸x   ⍝ [2 4]ₓ

⍝ — A joined run that still starts with an operator joins again
+ / ¨[1 2;3 4 5]   ⍝ 3 12

⍝ — An operator in parentheses, a name that holds one, or a dot path to one starts a run as the operator does without them
x←0 1 1 0 1 1
k←⌸
m←["k":⌸]
[≢⊢ (⌸)x;≢⊢ (k)x;≢⊢ (m.k)x]
⍝ =>
[2 4;2 4;2 4]ₓ

⍝ — A run that ends in a dyadic operator in parentheses, or in a name that holds one, takes the next run as its right operand
j←∘ ◇ [-(∘) | ¯3;-(j) | ¯3]   ⍝ ¯3 ¯3

⍝ — A dot path after a space reads as the touching form
T←["a":1 "b":2] ◇ T .b+1   ⍝ 3

⍝ — An operator that starts a bracket item has no run before it
[≢ ⌸0 1 1]
⍝ error: SYNTAX ERROR

⍝⍝ Recorded statements

⍝ — A dfn's statement replays on later calls, and binds again where an operand it read turns from a function into an array
w←{X¨ω}
X←{ω+1}
a←w 1 2
X←5
b←w 1 2
a b
⍝ =>
[2 3;5 5]

⍝ — An operator name that changes between calls
r←{+O ω}
O←/
a←r 1 2 3
O←\
b←r 1 2 3
a b
⍝ =>
[6;1 3 6]

⍝ — A name in parentheses that turns from an operator into a function, and back, changes whether its run joins the run before it
k←⌸
g←{≢⊢ (k)ω}
a←g 1 1 2
k←⌽
b←g 1 1 2
k←⌸
a b (g 1 1 2)
⍝ =>
[[2 1]ₓ 3ₓ [2 1]ₓ]

⍝ — A dot root that turns from a record into a function
s←{T.a ω}
T←["a":5]
a←s 1
b←s 2
T←⊢
c←s ["a":7]
a b c
⍝ =>
[5 1;5 2;7]

⍝ — A dot path whose field turns from an operator into a function binds again, though its root stays a record
m←["k":⌸]
g←{≢⊢ m.k ω}
a←g 1 1 2
m←["k":⌽]
b←g 1 1 2
a b
⍝ =>
[[2 1]ₓ 3ₓ]

⍝ — A superscript on an array, a subscript and a train replay as they first bound
f←{ω₀² + +/÷≢ ω} ◇ (f 1 3) (f 2 4)   ⍝ 3 7

⍝ — A group that reads no names records the train it gave, beside dfns whose closures change between calls
h←{y←ω ◇ [((+/÷≢)+{y}) 1 2 3;(+/{ω×y}) 1 2 3]} ◇ (h 10) (h 20)   ⍝ [12 60;22 120]

⍝ — An operator bound to a primitive operand replays as it first bound
p←{+/⍤1 ω} ◇ (p [2 2]ρι4ₓ) (p [2 3]ρι6ₓ)   ⍝ [1 5;3 12]ₓ

⍝ — An operator bound to a name binds again on each call
q←{↑,(⌽₀⍤n)ω}
n←1
a←q [2 3]ρι6ₓ
n←2
a (q [2 3]ρι6ₓ)
⍝ =>
[2 3]ₓ

⍝ — A name that switches from a monadic operator to a superscript binds again where the derive's result changes category
s←⍨
h←{2 s ω}
a←h 5
a_2←h 5
s←²
b←h 5
b_2←h 5
a a_2 b b_2
⍝ =>
[2 2 [4 5] [4 5]]

⍝ — A group whose name changes category binds again inside the group, and the statement carries on where the group's value keeps its category
x←-
f←{(x ω)+1}
a←f 2
x←[- +]
b←f 2
a b
⍝ =>
[¯1 [¯1 3]]

⍝ — A statement binds again where a group's value changes category
x←-
f←{(x) ω}
a←f 2
x←10
b←f 2
a b
⍝ =>
[¯2 [10 2]]

⍝ — A name that changes category with items already on the binder's stacks binds again from that state
f←{ω g 1}
g←+
a←f 2
g←10
b←f 2
a b
⍝ =>
[3 [2 10 1]]

⍝ — Inside a group, a name that holds a function on one call and an array on the next binds again
f←{g←ω⊃[- 10] ◇ (g 1) 2} ◇ (f 0) (f 1) (f 0)   ⍝ [¯1 2;[10 1] 2;¯1 2]

⍝ — A group whose only item is a name binds again when the name turns from a function into an array
f←{g←ω⊃[⊢ 10] ◇ (g) 5} ◇ (f 0) (f 1) (f 0)   ⍝ [5 [10 5] 5]

⍝ — A group binds again from its start where what a name holds changes how its run binds, here whether the run ends in a dyadic operator
o←⊢
f←{(+o 0) ω}
a←f 5
o←⍤
b←f 5
o←⊢
a b (f 5)
⍝ =>
[[0 5] 5 [0 5]]

⍝ — A statement that assigns replays, and binds again where its target's start moves: here `x` turns from an array, which `x(g)←` modifies, into a function, which applies to `(g)←3`
g←+
x←1
h←{x(g)←ω ◇ 0}
a←h 2
b←x
x←-
c←h 3
b (x 5) (g 1 2)
⍝ =>
[3 ¯5 [1 2]]

⍝ — An assignment whose value changes category binds again with the assignment in progress
h←{x←(ω⊃[- 5]) ◇ x 1} ◇ (h 0) (h 1) (h 0)   ⍝ [¯1 [5 1] ¯1]

⍝ — Chained and destructuring assignments replay
f←{a←b←ω+1 ◇ [c d]←a (b×2) ◇ c-d} ◇ (f 1),(f 2)   ⍝ ¯2 ¯3

⍝ — A modified assignment with no value replays
f←{x←ω ◇ x(-)← ◇ x} ◇ (f 3),(f 4)   ⍝ ¯3 ¯4

⍝ — An assignment inside a group replays
f←{y←ω ◇ z×(z←y+1)} ◇ (f 3),(f 4)   ⍝ 16 25

⍝ — A last statement that assigns replays, and its call after the assignment returns to the caller's loop
f←{ω=0?0;f k←ω-1} ◇ f 50   ⍝ 0

⍝ — A default argument replays
f←{α←ω ◇ α+ω} ◇ (f 1),(2 f 3),(f 4)   ⍝ 2 5 8

⍝ — An error guard's kinds replay
k←"LENGTH" ◇ f←{k::¯1 ◇ +/1 2+ωρ1} ◇ (f 2),(f 3),(f 2)   ⍝ 5 ¯1 5

⍝ — A bracket literal's items replay in order, left to right
f←{[a←ω+1;a×10]} ◇ (f 1),(f 2)   ⍝ 2 20 3 30

⍝ — An item that fails stops the items after it, as when the binder evaluates the literal
f←{"VALUE"::n ◇ [n←1;{}0;n←2]} ◇ (f 0),(f 0)   ⍝ 1 1

⍝ — A keyed item whose keys don't fit its value fails before the items after it, after a successful call has compiled the literal too
f←{n←0 ◇ ∞::n ◇ ["a" "b":ω;n+←1]}
a←f 3
_←f 1 2
a,(f 3)
⍝ =>
0 0

⍝ — A literal whose item turns into a function holds the function, and the statement binds again around the literal
h←2
f←{[h;ω]}
a←f 1
h←+
b←f 1
a b
⍝ =>
[2 1] [+ 1]

⍝ — A record literal with constant keys replays, and an absent α drops its key
f←{["a":α "b":ω]} ◇ (f 1) (2 f 3) (f 4)   ⍝ ["b":1] ["a":2 "b":3] ["b":4]

⍝ — A literal whose key reads a name stays with `resolve`, and follows the name
k←"x"
f←{[k:ω]}
a←f 1
k←"y"
a (f 2)
⍝ =>
["x":1] ["y":2]

⍝ — A run that ends in a dyadic operator replays with its right operand, and binds again where a name changes whether the run ends in one
op←⍤
f←{(+/op 1) ω}
a←f [2 2]ρι4
op←⍨
b←f [2 2]ρι4
a b
⍝ =>
[1 5;2 ([2 2]ρι4)]

⍝ — A run's right operand that turns from an array into a function binds again
r←1
f←{+/⍤ r ω}
a←f [2 3]ρι6
r←{1}
a (f [2 3]ρι6)
⍝ =>
[3 12;3 12]

⍝ — A dfn called with and without α keeps a recording for each
f←{α-ω} ◇ (f 3),(5 f 3),(f 3),(1 f 3)   ⍝ ¯3 2 ¯3 ¯2

⍝ — A name that a statement reads before anything in it acts binds again where its role changed since the last call, here an argument that turns into an array of functions
t←{ω 2} ◇ [t 1 ; t [-] ; t 1]   ⍝ (1 2◇¯2◇1 2)

⍝ — A statement that binds again puts back the arguments that its first reads took out of the frame
t←{α ω} ◇ [1 t 2 ; [-] t 2 ; 1 t 2]   ⍝ (1 2◇¯2◇1 2)

⍝ — A module's name that a statement reads after a call binds again when it turns from a function into an array
g←{ω+1}
h←{(g ω)×g⁝ω}
a←h 1
g←10
b←h 1
g←{ω+1}
a b (h 1)
⍝ =>
[4 [100 1] 4]

⍝ — An assignment in a dfn that keeps an outer name's role writes it
x←1 2 3
f←{x₀←9 ◇ 0}
a←f 0
x
⍝ =>
9 2 3

⍝ — A whole-root assignment gives a later read in the same statement the new value and role
x←[- 2] ◇ x,(x←1 2)   ⍝ 1 2 1 2

⍝ — An assignment earlier in a statement gives the name the assigned expression's role for the rest of it
x←+ ◇ x+(x←3)   ⍝ 6

⍝ — A name that is unbound when its statement starts binds as an array, the role that ⍎ gives it here
x+⍎"x←3"   ⍝ 6

⍝ — A scope's result is a value to the binder, as a call's result is: a function that it gives joins a strand, where a field read from the record is called
T←["f":-] ◇ (T.f 3) (T.(f) 3)   ⍝ [¯3 [- 3]]

⍝ — A call's result is a value to the binder, whatever it holds, so ÷ gets the function that f returns as its argument
f←{≢} ◇ +/÷(f 0)
⍝ error: DOMAIN ERROR

⍝ — A function that a call returns binds as a function once a name holds it
f←{≢} ◇ g←f 0 ◇ (+/÷g) 1 2 3   ⍝ 2

⍝ — A subscript's selection of a function is a value, so it strands with the argument after it
fs←[- ×] ◇ fs₁ 3   ⍝ [× 3]

⍝ — Agenda calls the function that it selects
fs←[- ×] ◇ 2 (1⍚fs) 3   ⍝ 6

⍝ — A call's result strands with the argument after it, inside one pair of parentheses or two
f←{≢} ◇ [(f 0) 3 ; ((f 0)) 3]   ⍝ [[≢ 3] ; [≢ 3]]

⍝ — Agenda with one argument calls the function that it selects. Monadic × of a float gives a machine integer
fs←[- ×] ◇ x←¯3 ◇ 1⍚fs x   ⍝ ¯1ₓ

⍝ — An array of functions followed by a subject calls each function on the whole arguments
2 [+ ×] 3   ⍝ 5 6

⍝ — A dot path names a field, so the function that a field holds is called, at any depth. Monadic × of a float gives a machine integer
ops←["mul":×] ◇ T←["a":["f":-]] ◇ [ops.mul 3 ; 2 ops.mul 3 ; T.a.f 3]   ⍝ [1ₓ ; 6 ; ¯3]

⍝ — A field read from a call's result is a value, so a function that it holds strands with the argument after it
f←{["a":-]} ◇ (f 0).a 3   ⍝ [- 3]

⍝ — A call that gives no result fails where a value is needed
1+{}0
⍝ error: VALUE ERROR

⍝ — A compiled read of a global follows the global when it's assigned again
g←1
f←{ω+g}
a←f 0
g←10
a,f 0
⍝ =>
1 10

⍝ — A global deleted and assigned again keeps its entry, and a compiled read finds the new value
g←1
f←{ω+g}
a←f 0
_←•ex "g"
g←5
a,f 0
⍝ =>
1 5

⍝ — A compiled read of a deleted global is a VALUE error, as the binder's read is
g←1
f←{ω+g}
a←f 0
_←•ex "g"
f 0
⍝ =>
⍝ error: VALUE ERROR

⍝ — A closure's read of its parent's local goes on to the global once the local is deleted
k←7 ◇ f←{k←3 ◇ h←{k} ◇ a←h 0 ◇ _←•ex "k" ◇ a,h 0} ◇ (f 0),(f 0)   ⍝ 3 7 3 7

⍝ — A read by text of a dfn's local after the dfn's last read of it is a VALUE error, and never reads an outer binding of the name
a←99 ◇ op←{a←ω ◇ b←a+1 ◇ b,⍶"a"} ◇ ⍎ op 5
⍝ error: VALUE ERROR

⍝ — A dfn's last read of a local takes it out of the frame, so a pending array that only the reader then holds joins the reader's group
x←¿1000000ρ0 ◇ e←•explain "{a←ω×2 ◇ +/a+1} x" ◇ ≢e.stored.reason   ⍝ 0ₓ

⍝ — A statement that reads a dfn's local more than once releases it at the read that runs last: the leftmost in a run, the rightmost item in a bracket. A dot path or subscript that reads it twice binds its root first, and keeps it
[{+/ω×ω} 1 2 3 ; {[ω ; ω+1]} 3 ; {x←ω ◇ x.[x]} 1 0 ; {x←ω ◇ x₀.[x₁]} [10 20] 1 ; {T←ω ◇ T.(a+T.b)} ["a":1 "b":2]]   ⍝ [14 [3 4] [0 1] 20 3]

⍝ — Released at its leftmost read, `ω` in `ω×ω` leaves the pending array to the reader's group
x←¿1000000ρ0 ◇ e←•explain "{+/ω×ω} x-0.5" ◇ ≢e.stored.reason   ⍝ 0ₓ

⍝ — A name that `⍎` binds in the frame hides the global from a compiled read
x←1 ◇ f←{a←x ◇ ⍎"x←2" ◇ a,x} ◇ (f 0),(f 0)   ⍝ 1 2 1 2

⍝ — A compiled read in a dfn defined inside a scope reads the scope's key
r←["k":5] ◇ f←{r.({ω+k} ω)} ◇ (f 1),(f 2)   ⍝ 6 7

⍝ — A group's train calls its tines in place on later calls, in the order its function would call them: right tine, left tine, then the middle tine
a←{⎕←"a" ◇ ω}
b←{⎕←"b" ◇ α+ω}
c←{⎕←"c" ◇ ω×2}
f←{(a b c) ω}
(f 1),(f 2)
⍝ =>
3 6
⍝ ⎕: "c"\n"a"\n"b"\n"c"\n"a"\n"b"

⍝ — A group's train called with a left argument, whose array tine binds the function after it
f←{α (ω-+) 10} ◇ (3 f 1),(5 f 2)   ⍝ ¯12 ¯13

⍝ — A group's train whose last tine is a grade is built, so that it keeps its idiom
f←{(ω↑⍋) 5 3 9 1} ◇ (f 2),(f 3)   ⍝ [3 1 3 1 0]ₓ

⍝ — A run binds again where its first name turns from a function into an operator, which joins the run to the node before it
s←-
t←{+ sω}
a←t 1 2 3
s←{⍶/ω}
b←t 1 2 3
s←-
a b (t 1 2 3)
⍝ =>
[[¯1 ¯2 ¯3] 6 [¯1 ¯2 ¯3]]

⍝ — A run that ends in a dyadic operator, with a constant right operand, records as the function it gives
f←{(+/⍤ 1) ω} ◇ (f [2 2]ρι4),(f [2 2]ρ4+ι4)   ⍝ 1 5 9 13

⍝ — A last statement first recorded while an error guard stops its tail call returns its call to the caller's loop on later calls
f←{α←0 ◇ α=1?"DOMAIN"::0 ◇ 0?⍬ ; ω≤0?0 ; 0 f ω-1} ◇ [1 f 1;0 f 25000]   ⍝ 0 0

⍝ — `•explain` and route capture keep no argument of a call, so a call outside tail position takes the routes that a tail call takes: under a batched map, the fold reads through the reversal of a pending batch that nothing else holds
⍝⍝⍝ route fused fold
⍝⍝⍝ allows forced "¿": a roll reads its argument whole
m←¿[1024 1024]ρ0 ◇ g←{+/⌽ω}
≢{1+(g 0⌈ω-0.5)}⍤1 m   ⍝ 1024ₓ

⍝⍝ Mathematical monads

⍝ — Real and imaginary parts form a trailing pair axis
∨3j4 5 0j¯2   ⍝ [3 4◇5 0◇0 ¯2]

⍝ — Exact real parts stay exact
⍝⍝⍝ allows itemwise "number parts": rational parts retain arbitrary-precision exact values
∨1r3   ⍝ 1r3 0ᵣ

⍝ — A Boolean's parts stay Boolean, with `$f` imaginary parts
∨ $t $f   ⍝ [$t $f◇$f $f]

⍝ — Magnitude and phase, in radians
∧3j4 0j1   ⍝ [5 0.9272952180016122◇1 1.5707963267948966]

⍝ — Empty decomposition retains frame and pair axis
ρ∨2 0ρ0ₓ   ⍝ [2 0 2]ₓ

⍝ — Self-classification keeps classes in first-occurrence order
="aba"   ⍝ [$t $f $t◇$f $t $f]

⍝ — Self-classify major cells
=[1 2◇3 4◇1 2]   ⍝ [$t $f $t◇$f $t $f]

⍝ — An atom has one class and one item
=7   ⍝ [[$t]◇]

⍝ — No items, no classes
=⍬   ⍝ 0 0ρ$f

⍝ — Zero-width rows are equal
=3 0ρ0   ⍝ 1 3ρ$t

⍝ — Binary encode chooses enough last-axis digits
⊤[2 5]ₓ   ⍝ [0 1 0◇1 0 1]ₓ

⍝ — Binary decode reads the last digit axis
⊥[0 1 0◇1 0 1]ₓ   ⍝ [2 5]ₓ

⍝ — Rank-0 and singleton-frame decode preserves float width, fixed integer wrapping and empty frames
[2⊥1 0 1; 10ₛ⊥[1 2 3]ₛ; 2ₓ⊥[1 0 1]ₓ; 2ₓ₄⊥40ρ1ₓ₄; 1 3ρ2ₓ ⊥ [1 0 1]ₓ; 0 3ρ2 ⊥ 1 0 1; 2ₓ⊥0 3ρ1ₓ]   ⍝ [5; 123ₛ; 5ₓ; ¯1ₓ₄; [5]ₓ; ⍬; ⍬ₓ]

⍝ — Binary zero needs no digits
⊤0ₓ   ⍝ ⍬ₓ

⍝ — Binary encoding works above machine-integer range
⊥⊤18446744073709551615ᵣ   ⍝ 18446744073709551615ᵣ

⍝ — Float binary encoding must not use tolerant floor
⊤9007199254740991   ⍝ 53ρ1

⍝ — Float mixed-radix digits retain low bits
(16ρ16)⊤¯1+2*53   ⍝ 0 0 1,13ρ15

⍝ — Binary digits require whole values
⊤1.5
⍝ error: DOMAIN ERROR

⍝ — Binary encoding is unsigned
⊤¯1
⍝ error: DOMAIN ERROR

⍝ — Increment/decrement pervade and preserve exactness
≥≤[1ₓ [2 3]ₓ]   ⍝ [1 [2 3]]ₓ

⍝ — Increment wraps on overflow
≥9223372036854775807ₓ   ⍝ ¯9223372036854775808ₓ

⍝ — Square wraps on overflow
⊼3037000500ₓ   ⍝ ¯9223372036709301616ₓ

⍝ — Doubling preserves rational values
⊽1r3   ⍝ 2r3

⍝ — Square and double preserve empty exact prototypes
[⊼0ρ0ₓ ⊽0ρ0ₓ]   ⍝ [⍬ ⍬]ₓ

⍝ — Square root extends into complex numbers
√0 9 ¯4 3j4   ⍝ 0 3 0j2 2j1

⍝ planned-scalar-domain — A saved plan retains a domain proved by its observed scalar-array operand
√⊂4.0   ⍝ ⊂2

⍝ planned-scalar-domain-broadcast — Broadcasting the scalar result retains its declared domain
(√⊂4.0)+1 2   ⍝ 3 4

⍝ — Roots of exact rationals and big integers are approximate too
√1r9 18446744073709551616ᵣ   ⍝ 0.3333333333333333 4294967296

⍝ — Roots of exact numbers are approximate, perfect squares included
√[2 4 9]ₓ   ⍝ 1.4142135623730951 2 3

⍝ — Odd whole roots of negative reals use the real branch
3 ¯3√¯8   ⍝ ¯2 ¯0.5

⍝ — A degree that isn't whole uses the principal power
0.5√¯2   ⍝ 4

⍝ — Complex square root uses the principal branch
1E¯14>|(√¯3j¯4)-1j¯2   ⍝ $t

⍝ — Zero degree is undefined
0√2
⍝ error: DOMAIN ERROR

⍝ — Zero has an infinite negative-degree root
¯3√0   ⍝ ∞

⍝ runtime-power-shortcuts — A replayed whole exponent retains small exact powers as its base and exponent change; a negative exponent floors, as integer `÷` does, so `2ₓ*¯3ₓ` is `0ₓ`
f←{(≢α)*⌊ω}
a←1 2 f 3
b←1 2 3 f 4
c←1 2 f ¯3
[0=a-8 ; 0=b-81 ; 0=c]
⍝ =>
$t $t $t

⍝ — Pi fractions and multiples
[π2 1π2 2π3]
6.283185307179586 1.5707963267948966 2.0943951023931953

⍝ — Unit-circle points
○[0 1π2 π1]   ⍝ 1 0j1 ¯1

⍝ — Complex angles use exp(i z)
○0j1   ⍝ 0.36787944117144233

⍝ — Principal inverses of root and circle
[√⁻3 ○⁻○0.5]   ⍝ 9 0.5

⍝ — Bound pi fractions invert either argument
(1↣π)⁻1π4   ⍝ 4

⍝ rewrite-log1p-data — `⊛1+x` computes log1p on data in every spelling: an expression, spaced or parenthesised, a train, a composition, a named train and a dfn
{x←ω ◇ f←⊛1+ ◇ 1E17×[⊛1+x ; ⊛ 1+x ; ⊛(x+1) ; (⊛1+)x ; ⊛∘(1+)x ; f x ; {⊛1+ω}x]}1E¯17   ⍝ 7ρ1

⍝ mark-integer-kernels — `ₓ` after `÷`, `⌊` or `⌈` runs one exact kernel in place of the call and the floor, on arrays and on atoms
⍝⍝⍝ route vector kernel
7 8 ¯7 9÷ₓ2   ⍝ [3 4 ¯4 4]ₓ
⌊ₓ 3.7 ¯2.5   ⍝ [3 ¯3]ₓ
⌈ₓ 3.2 ¯2.5   ⍝ [4 ¯2]ₓ
¯7÷ₓ2   ⍝ ¯4ₓ

⍝ — `ₐ` converts to real floats: a complex number gives its real part at its parts' width, an exact number or a Boolean gives a float of the default width, and a float keeps its width
x←(1.5j2 2j3)ₛ ◇ [(3j4)ₐ ; 3j4ₐ ; 1r3ₐ ; ($t $f)ₐ ; xₐ ; (•storage xₐ).kind]   ⍝ [3 3 0.3333333333333333 [1 0] [1.5 2]ₛ "float32"]

⍝ mark-real-kernels — `√ₐ`, `⊛ₐ` and `*ₐ` give the real part outside the real domain, through one kernel in place of the call and the conversion, at the float width of their arguments. `¯8*ₐ÷3` is 1, the real part of the principal root 1+i√3, and `ₓ₁` arguments give float32
⍝⍝⍝ route vector kernel
√ₐ¯4 9   ⍝ 0 3
⊛ₐ¯1 ¯2   ⍝ 0 0.6931471805599453
√ₐ 0j4 ¯4   ⍝ 1.4142135623730951 0
x←(4 9)ₛ ◇ (•storage √ₐ x).kind   ⍝ "float32"

⍝ — Real powers keep the requested single-precision kind
¯8 ¯4 ¯2*ₐ[÷3;0.5;3]   ⍝ 1 0 ¯8
(0j1)*ₐ2   ⍝ ¯1
x←(¯8 4)ₛ ◇ [(•storage x*ₐ0.5).kind ; (•storage 2ₓ₁*ₐ3ₓ₁).kind]   ⍝ "float32" "float32"

⍝ mark-circle-kernels — `○ₐ` and `○⁻ₐ` give the real part of a circle code's principal value outside the code's real domain, through one kernel for a constant code: arcsin of 2 is π÷2, `2○⁻ₐ¯2` is π, `4○⁻ₐ` takes APL's branch, and `8○ₐ` is 0 on reals, where `8○` is imaginary. A complex argument gives the real part of the complex result
⍝⍝⍝ route vector kernel
1○⁻ₐ¯2 0.5 2   ⍝ ¯1.5707963267948966 0.5235987755982988 1.5707963267948966
[2○⁻ₐ¯2 2 ; 4○⁻ₐ¯2 0.5 ; 6○⁻ₐ¯2 0.5 ; 7○⁻ₐ¯2 0.5 ; 0○ₐ¯2 0.5 ; 8○ₐ¯2 0.5]   ⍝ [3.141592653589793 0 ; ¯1.7320508075688772 0 ; 1.3169578969248166 0 ; ¯0.5493061443340549 0.5493061443340549 ; 0 0.8660254037844386 ; 0 0]
[8○ₐ 3j4 ; 8○⁻ₐ 3j4 ; 1○⁻ₐ 0j1 ; 2○ₐ 1j1]   ⍝ 3.920372032964854 ¯3.920372032964854 0 0.8337300251311489
x←(¯2 0.5)ₛ ◇ (•storage 1○⁻ₐ x).kind   ⍝ "float32"

⍝ — `○ₐ` with codes that vary by item gives each item's real part
0 1 2 8○ₐ 2   ⍝ 0 0.9092974268256816 ¯0.4161468365471424 0

⍝ — Under `∂`, `√ₐ` has slope 0 at and below 0, `⊛ₐ` has slope 1÷x, and `*ₐ`'s slope in its exponent is the real part of xʸ ln x: ln 8 - π√3 at `¯8*ₐ÷3`. `√ₐ`'s second derivative is 0 below 0 too: its slope's select reads 1 in place of the result there, so the case it drops has no infinite slope to turn a zero cotangent into NaN
{+/√ₐω}∂¯1 4   ⍝ 0 0.25
{+/{+/√ₐω}∂ω}∂¯1 4   ⍝ 0 ¯0.03125
{+/⊛ₐω}∂¯2 4   ⍝ ¯0.5 0.25
{+/¯8*ₐω}∂÷3   ⍝ ¯3.3619565510228174
⍝⍝⍝ route trace
{+/2 ¯8*ₐω}∂[0.5;÷3]   ⍝ 0.9802581434685472 ¯3.3619565510228174

⍝ — Under `∂`, `○ₐ` and `○⁻ₐ` take their real parts' slopes: 0 where a clamp or a constant 0 gives the real part, and finite on both sides of a code's real domain, second derivatives included
{+/1○⁻ₐω}∂¯2 0.5 2   ⍝ 0 1.1547005383792517 0
{+/{+/1○⁻ₐω}∂ω}∂¯2 0.5   ⍝ 0 0.7698003589195014
[{+/4○⁻ₐω}∂¯2 0.5 ; {+/6○⁻ₐω}∂¯2 0.5 ; {+/0○ₐω}∂ 0.6 2 ; {+/8○⁻ₐω}∂ 0.5]   ⍝ [1.1547005383792517 0 ; ¯0.5773502691896258 0 ; ¯0.75 0 ; 0]
⍝⍝⍝ route trace
{+/7○⁻ₐω}∂ 2 0.5   ⍝ ¯0.3333333333333333 1.3333333333333333

⍝ — A train with a computed bound addend gives the same result grouped, inside a dfn and as a spaced run
x←1 ◇ y←3 ◇ [(⊛(x)+⊢)y ; {(⊛(x)+⊢) ω}y ; ⊛(x)+⊢ y]   ⍝ 3ρ1.3862943611198906

⍝ — `¯1+*x` and `(*x)-1` compute expm1. Softplus, `⊛1+*x`, keeps its accuracy for a very negative x
[{¯1+*ω}1E¯17 ; {(*ω)-1}1E¯17 ; {⊛1+*ω}¯40]   ⍝ 1ₑ¯17 1ₑ¯17 4.248354255291589ₑ¯18

⍝ — On arrays, log1p and expm1 keep tiny items, in an expression, a train and a dfn
v←1E¯17×1+¿1000ρ0 ◇ [(⊛1+v)≡v ; ((⊛1+)v)≡v ; (¯1+*v)≡v ; ({(*ω)-1}v)≡v]   ⍝ $t $t $t $t

⍝ — The log1p combination preserves the complex result below ¯1 and the real result at a positive item
{⊛1+ω}¯3 0.5   ⍝ 0.6931471805599453ⱼ3.141592653589793 0.4054651081081644

⍝ — The log1p and expm1 combinations preserve complex inputs
{[⊛1+ω ; ¯1+*ω]}0j1 2   ⍝ [0.34657359027997264ⱼ0.7853981633974483 1.0986122886681098 ; ¯0.45969769413186035ⱼ0.8414709848078966 6.3890560989306495ⱼ0]

⍝ — Dyadic `⊛` takes no fast combination: `y⊛1+x` is the base-y logarithm
y←2 ◇ y⊛1+3   ⍝ 2

⍝ — `∂` takes the slopes of log1p and expm1
[{+/⊛1+ω}∂ 0.5 ; {+/¯1+*ω}∂ 0]   ⍝ 0.6666666666666666 1

⍝⍝ Function arrays

⍝ — Select a function from a vector, then call it
fs←[+ × ÷]
mul←fs₁
2 mul 3   ⍝ 6

⍝ — Primitives, dfns and derived functions share one function vector
fs←[+/ {ω×ω} 3↣+]
square←fs₁
square4   ⍝ 16

⍝ — A record entry can hold a function, and the record's text reads back
r←["sum":+/ "max":⌈/] ◇ s←⍎⍕r ◇ [r.sum 1 2 3;s.max 1 2 3]   ⍝ 6 3

⍝ — Reverse and disclose a function vector
fs←[+ × ÷]
div←↑⌽fs
6 div 3   ⍝ 2

⍝ — A function vector remains one nested item in a list
fs←[+ ×]
gs←[fs ÷]
f←1⊃0⊃gs
2 f 3   ⍝ 6

⍝ — Overtake preserves existing functions
fs←[+ ×]
f←0⊃3↑fs
2 f 3   ⍝ 5

⍝ — Function-vector fill retains the first function
fs←[+ ×]
f←2⊃3↑fs
2 f 3   ⍝ 5

⍝ — Empty function vectors retain their positions in a list
fs←[+ ×]
f←2⊃[0↑fs 0↑fs ÷]
6 f 3   ⍝ 2

⍝ — Arrays and functions can share a mixed vector
fs←[+ ×]
result←[1 2 3;fs₁]
back←result₁
2 back 3   ⍝ 6

⍝ — A pick path descends into a nested function vector
x←[[+ ×] [- ÷]]
f←1⊃0⊃x
2 f 3   ⍝ 6

⍝ — A dfn can return a selected function
fs←[+ ×]
f←{ω₁}fs
2 f 3   ⍝ 6

⍝ — Inverse enclose discloses a callable function
fs←[+ ×]
f←⊂⁻ [⊂1]⌷fs
2 f 3   ⍝ 6

⍝ — Each assembles function results back into an array
fs←[+ ×]
f←↑↑¨fs
2 f 3   ⍝ 5

⍝ — Rank assembles function results back into an array
fs←[+ ×]
f←↑↑⍤0 fs
2 f 3   ⍝ 5

⍝ — An empty pick path preserves the scalar array, without disclosing its function
fs←[+ ×]
s←[⊂1]⌷fs
s≡⍬⊃s   ⍝ $t

⍝ — Functions built from matching parts match, with values compared as `≡` compares them, and a dfn matches only itself
([+ +/ ×⍤1 1ₓ↣+]≡[+ +/ ×⍤1 1↣+]) ([{ω}]≡[{ω}])   ⍝ $t $f

⍝ — A selected function can use its still-active lexical binding
{a←ω ◇ fs←[{a+ω} ×] ◇ f←↑fs ◇ f3}4   ⍝ 7

⍝ — Passing a function vector to another dfn retains lexical lookup
use←{f←↑ω ◇ f3} ◇ {a←ω ◇ use [{a+ω} +]}4   ⍝ 7

⍝ — A helper may return a function while its defining frame remains active
id←{↑ω} ◇ {a←ω ◇ f←id [{a+ω} +] ◇ f3}4   ⍝ 7

⍝ — Returning a top-level function needs no escaping local frame
fs←[{ω×ω} +]
f←{↑ω}fs
f3   ⍝ 9

⍝ — Formatting a function vector produces character text
fs←[+ ×] ◇ ρ⍕fs   ⍝ [6]ₓ

⍝ — One list may contain numbers, callable functions and text
x←[1 + "abc"]
f←x₁
x₀f≢x₂   ⍝ 4

⍝ — Functions have no grade ordering
⍋[+ ×]
⍝ error: DOMAIN ERROR

⍝ — Grade fails only when a comparison reaches a function
⍋[[1 +] [2 -]]   ⍝ [0 1]ₓ

⍝ — Interval index requires ordered data, not functions
[+ ×]⍸[+ ×]
⍝ error: DOMAIN ERROR

⍝ — A returned function vector cannot retain an expired local frame
{x←ω ◇ [{x+ω} +]}2
⍝ error: DOMAIN ERROR

⍝ — Assignment to a selection cannot export a local function into an outer array
fs←[+ ×] ◇ {fs₀←0⌷[{ω} +] ◇ 0}2
⍝ error: DOMAIN ERROR

⍝ — Even an empty function vector retains its prototype function
{0↑[{ω} +]}2
⍝ error: DOMAIN ERROR

⍝ — Disclosing before return does not permit an escaping closure
{x←ω ◇ ↑[{x+ω} +]}2
⍝ error: DOMAIN ERROR

⍝ — Directly returning an escaping closure is also rejected
{x←ω ◇ {x+ω}}2
⍝ error: DOMAIN ERROR

⍝ — A level of a pick path has at most one position for each axis
[[0 0]]⊃[+ ×]
⍝ error: RANK ERROR

⍝ path-suffix — After pick paths that end at cells, more selectors select within each cell
a←[(2 3ρι6ₓ) 7] ◇ [[[0 1] [0 0]] [2 0]]⌷a   ⍝ [5 3◇2 0]ₓ

⍝ path-suffix-assign — The same selection is a target
a←[(2 3ρι6ₓ) 7ₓ]
([[[0 1] [0 0]] 2]⌷a)←50ₓ 20ₓ
a   ⍝ [[0 1 20◇3 4 50] 7]ₓ

⍝ path-suffix-fill — A suffix that selects a fill, such as `$n`, reads the cell's prototype, in an empty cell too, and a write through it changes nothing
a←[(2 3ρι6ₓ) 7ₓ]
z←[(2 0ρ0ₓ) 7ₓ]
b←a
([[[0 1] [0 0]] $n]⌷b)←50ₓ 20ₓ
[[[[0 1] [0 0]] $n]⌷a;[[[0 0] [0 1]] $n]⌷z;b≡a]
⍝ =>
[[0 0]ₓ;[0 0]ₓ;$t]

⍝ path-suffix-keys — Each cell that a path reaches resolves the suffix with its own keys, for reads and writes. Where the cells' keys differ, the result's axes keep only their lengths
ka←["r":"x" "y";"c":"a" "b"]
kb←["r":"x" "y";"c":"b" "a"]
t←[(ka:[1 2◇3 4]ₓ) (kb:[5 6◇7 8]ₓ)]
u←t
([[[0 0] [1 0]] "b"]⌷u)←20ₓ 50ₓ
[[[[0 0] [1 0]] "b"]⌷t;[[[0 0] [1 0]] :]⌷t;[[[0 0] [1 0]] :]⌷u]
⍝ =>
[[2 5]ₓ;[1 2◇5 6]ₓ;[1 20◇50 6]ₓ]

⍝ path-nosuffix-keys-fill — Without a suffix, pick paths drop differing keys and mix hit and fill cells of one shape
ka←["r":"x" "y";"c":"a" "b"] ◇ kb←["r":"x" "y";"c":"b" "a"] ◇ t←[(ka:[1 2◇3 4]ₓ) (kb:[5 6◇7 8]ₓ)]
[[[0 0] [1 0]]ˢ⌷t;[[0] [9]]ˢ⌷2 3ρι6ₓ]   ⍝ [[1 2◇5 6]ₓ;[0 1 2◇0 0 0]ₓ]

⍝⍝ Calling function arrays

⍝ — In a slot that takes only a function, an array that holds functions calls each one on the whole argument
aggs←["mean":+⌿÷≢ "sum":+⌿] ◇ aggs∘⊢ 1 2 3   ⍝ ["mean":2 "sum":6]

⍝ — Rank calls the array on each row, and the results keep the array's keys
aggs←["mean":+⌿÷≢ "sum":+⌿] ◇ aggs⍤1[1 2 3◇4 5 6]
⊃[["mean":2 "sum":6] ["mean":5 "sum":15]]

⍝ — A dyadic call gives each function both arguments, and other items are their own results
10 [+ 0 -]¨ 1 2   ⍝ [11 0 9;12 0 8]

⍝ — A matrix of functions gives its frame to the results
6 [+ -◇× ÷]¨ 2   ⍝ [8 4◇12 3]

⍝ — Results of different lengths pad with fill, as Rank pads them
[ι ⊢]∘⊢ 3ₓ   ⍝ [0 1 2◇3 0 0]ₓ

⍝ — A scalar that holds a function adds no axis to the function's result
{ω×10}ˢ∘⊢ 2   ⍝ 20

⍝ — Each calls a scalar that holds a function on each item
{ω×10}ˢ¨ 1 2   ⍝ 10 20

⍝ — A function inside a nested item is a constant, not a call
[[+] -]∘⊢ 1   ⍝ 2 1ρ[+ ¯1]

⍝ — An empty array holds no function, and acts as a constant
(0ρ[+ -])¨ 1 2   ⍝ [(0ρ[+ -]) (0ρ[+ -])]

⍝ — The functions run in ravel order
[{⎕←ω} {⎕←-ω}]∘⊢ 7   ⍝ 7 ¯7
⍝ ⎕: 7\n¯7

⍝ — Reduce calls the array on each pair, as it calls any function
[+ ×]/ 1 2 3   ⍝ [6 7◇5 6]

⍝ — An array stops being callable when whole-root replacement removes its last function, even after an earlier call [mixed]
x←[+ 0]
_←x¨ 1
x←[5 0]
x¨ 1 2   ⍝ [5 0;5 0]

⍝ — An array stops being callable when a write replaces its last function, even after an earlier call [mixed]
x←[+ 0]
_←x¨ 1
x₀←5
x¨ 1 2   ⍝ [5 0;5 0]

⍝ — A write that puts a function into an array makes it callable, even after an earlier call found none
x←[0 [1 2]]
_←x¨ 1
x₀←-
x¨ 5   ⍝ [¯5 0◇1 2]

⍝ — Appending a function makes an array callable, even after an earlier call found none
x←[0 [1 2]]
_←x¨ 1
x,←-
x¨ 5   ⍝ [0 0◇1 2◇¯5 0]

⍝ — ∂ differentiates through each function of an array
{+/ , [⊢ ×⍨]⍤0ω}∂ 1 2   ⍝ 3 5

⍝ — Before binds a left argument to an array that holds functions
10↣[+ -] 3   ⍝ 13 7

⍝ — Commute's operand can be either kind, and an array that holds functions stays a constant there
[+ -]⍨ 5   ⍝ [+ -]

⍝ — A function made from an array reads back from its text
r←["f":[+ -]¨ "g":[+ ×]⍤1] ◇ (⍎⍕r)≡r   ⍝ $t

⍝ — An array that holds functions calls them when an array follows it
aggs←["mean":+⌿÷≢ "sum":+⌿] ◇ aggs 1 2 3   ⍝ ["mean":2 "sum":6]

⍝ — An array before it is the left argument
10 [+ -] 3   ⍝ 13 7

⍝ — With nothing after it, an array that holds functions is data, and strands
10 [+ -]   ⍝ [10 [+ -]]

⍝ — A function before it applies to the call's result
⌽₀ [+ -] 1 2   ⍝ [¯1 ¯2◇1 2]

⍝ — Before a function, the array is that function's left argument
[+ -] , 10   ⍝ [+ - 10]

⍝ — In a train, the array is data
f←[+ -], ◇ ≢f 1 2   ⍝ 4ₓ

⍝ — In brackets, each run is its own item, and a semicolon item calls
d←1 2 ◇ [≢[[+ -] d];[+ -] 1]   ⍝ [2ₓ;1 ¯1]

⍝ — An array that holds functions can be another such array's argument
[≢ ≡] [+ -]   ⍝ [2 1]ₓ

⍝ — A scalar holding a function calls it when an array follows it
(-ˢ)3   ⍝ ¯3

⍝ — An array after the absent α of a monadic call calls it, as a function does, and gives an absent result
{≢ [+ -] α} 1
⍝ error: VALUE ERROR

⍝ — A recorded statement resumes the binder when its name's array loses its last function
f←{x ω}
x←[+ -]
a←f 1
x←[1 2]
b←f 1
[a;b]   ⍝ [1 ¯1;[1 2] 1]

⍝ — A recorded statement resumes the binder when its name's array gains a function
f←{x ω}
x←[1 2]
a←f 1
x←[+ -]
b←f 1
[a;b]   ⍝ [[1 2] 1;1 ¯1]

⍝⍝ Bracket lists

⍝ —
[1 2 3]   ⍝ 1 2 3

⍝ — Semicolons separate items that contain spaces
[1;2 3;4]   ⍝ [1 [2 3] 4]

⍝ — Brackets make an inner list one nested item
[[1 2] 3]   ⍝ [1 2;3]

⍝ — Unspaced expressions become separate items
[1+2 3+4]   ⍝ 3 7

⍝ — Named vectors remain nested rather than being catenated
a←1 2
b←3 4
[a b]   ⍝ [1 2;3 4]

⍝ — A function list can be one item within a list
x←[1 [+ ×] 4]
f←1⊃x₁
x₀ f x₂   ⍝ 4

⍝ — The list forms before reduction applies
+/[1 2 3]   ⍝ 6

⍝ — Bracket items evaluate left to right
a←0 ◇ [(a←1) a]   ⍝ 1 1

⍝ — Bracket lists support destructuring and modified assignment
[a b]←[1 2]
[a b]+←[3 4]
[a b]   ⍝ 4 6

⍝ — A higher-rank value destructures into its major cells
[a b]←2 3ρι6ₓ
b   ⍝ [3 4 5]ₓ

⍝ — A pattern takes keyed rows by key, in any order
m←"top" "bottom":2 3ρι6ₓ
[bottom: top:]←m
bottom   ⍝ [3 4 5]ₓ

⍝ — A list of names destructures keyed rows by position
m←"top" "bottom":2 3ρι6ₓ
[bottom top]←m
bottom   ⍝ [0 1 2]ₓ

⍝ — A pattern's key is spelled, never a value
top←"bottom" ◇ m←"top" "bottom":2 3ρι6ₓ
[top:x]←m
x   ⍝ [0 1 2]ₓ

⍝ — A string key serves a key that isn't a name
["first name":n]←["first name":3 "age":4]
n   ⍝ 3

⍝ — A key with no value takes the value of the name it spells
a←1 ◇ b←2
[a: b:]   ⍝ ["a":1 "b":2]

⍝ — A key with no value is a name
["a":]
⍝ error: SYNTAX ERROR

⍝ — Each item evaluates its value, then a computed key, before the next item. The key of an absent value doesn't evaluate
k←{⎕←ω ◇ ω} ◇ {[(k "a"):α ; (k "b"):(⎕←ω) ; 7]} 5
["b":5 7]
⍝ ⎕: 5\n"b"

⍝ — An absent α isn't a key. It can only be an argument
{[(α):1]} 5
⍝ error: VALUE ERROR

⍝ — Replicate stored as an element acts as a function after disclosure
fs←[# +]
f←↑fs
1 0 1 f 2 3 4   ⍝ 2 4

⍝ — A defined operator can put its function operand in a returned list
op←{[⍶ +]}
fs←(×op)0
f←↑fs
2 f 3   ⍝ 6

⍝⍝ Strands of arrays

⍝ — Arrays side by side form a strand, as brackets do
a←1 2
b←3 4
a b   ⍝ [1 2;3 4]

⍝ — A longer strand has one item for each array
a←1 2
b←3 4
a b a   ⍝ [1 2;3 4;1 2]

⍝ — An argument beside itself
{ωω}1 0   ⍝ [1 0;1 0]

⍝ — A vector beside a bracket list is a strand, not a selection
v←10 20 30 ◇ v[2]   ⍝ [10 20 30;[2]]

⍝ — Two bracket lists side by side form a strand
[10 20 30] [2 0]   ⍝ [10 20 30;2 0]

⍝ — A scalar holding a function is one item of a strand when no array follows it
≢3(-ˢ)   ⍝ 2ₓ

⍝ — Each run is one item
a←1
b←2
a b+1   ⍝ 1 3

⍝ — A parenthesised strand stays one item
a←1 2
b←3 4
a (b b)   ⍝ [1 2;[3 4;3 4]]

⍝ — A strand is not an assignment target
{v←1 2 3 ◇ i←0 ◇ (v)i←9 ◇ v}0
⍝ error: SYNTAX ERROR

⍝ — A selecting function with nothing after it is not an assignment target
x←1 2 3 ◇ (1⌷)←5 ◇ x
⍝ error: SYNTAX ERROR

⍝⍝ Agenda

⍝ — Agenda chooses negate for a negative argument
cases←[- ⊢]
abs←(0≤)⍚cases
abs¯3   ⍝ 3

⍝ — Agenda chooses identity for a nonnegative argument
cases←[- ⊢]
abs←(0≤)⍚cases
abs3   ⍝ 3

⍝ — A constant selector chooses the second function
mul←1⍚[+ ×] ◇ 2 mul 3   ⍝ 6

⍝ — A negative selector counts from the end
mul←¯1⍚[+ ×] ◇ 2 mul 3   ⍝ 6

⍝ — The selector and selected function both receive the original arguments
choose←>⍚[- ÷] ◇ 12 choose 3   ⍝ 4

⍝ — An agenda branch may itself return a function
choose←0⍚[↑ ⊢]
f←choose [+ ×]
2 f 3   ⍝ 5

⍝ — A singleton vector is a selector for each cell, and its axis expands
(,0)⍚[- ⊢] 4 5   ⍝ ¯4 ¯5

⍝ — The cases must be a vector, not a function-containing scalar
1⍚ ⍬ρ[+]
⍝ error: RANK ERROR

⍝ — Each axis of a selector needs an axis of the argument to pair with
{1 2}⍚[+ ×] 3
⍝ error: RANK ERROR

⍝ — A selector that isn't whole picks its case floored first: 1.5 picks case 1ₓ
2 (1.5⍚[+ ×]) 3   ⍝ 6

⍝ —
1⍚ 0↑[+ ×]
⍝ error: DOMAIN ERROR

⍝ — An array among agenda's options acts as a constant function
1⍚[1 2] 5   ⍝ 2

⍝ —
{'a'}⍚[+ ×] 3
⍝ error: DOMAIN ERROR

⍝ — A selector picks its case modulo the number of cases
3 (2⍚[+ ×]) 4   ⍝ 7

⍝ — A negative selector picks its case modulo the number of cases
3 (¯3⍚[+ ×]) 4   ⍝ 12

⍝ — A computed selector picks its case modulo the number of cases. Monadic × of a float gives a machine integer
{3}⍚[+ ×] 3   ⍝ 1ₓ

⍝ — Agenda evaluates the selector, then only the selected branch
choose←{⎕←9 ◇ 1}⍚[{⎕←1 ◇ 1÷0} {⎕←2 ◇ α-ω}] ◇ 10 choose 3
7
⍝ ⎕: 9\n2

⍝ — A selector for each cell runs each case only on the cells that pick it
(0≤)⍚[0 √] ¯4 9 16   ⍝ 0 3 4

⍝ — An index for each cell picks among several cases
k←0 2 1 2 ◇ k⍚[- ⊢ 10×] 1 2 3 4   ⍝ ¯1 20 3 40

⍝ — With `⊣` and `⊢` as its cases, a selector picks each item from one of the arguments
3 1 4 <⍚[⊣ ⊢] 2 5 1   ⍝ 3 5 4

⍝ — A case runs once, on the list of all the cells that pick it
(0≤)⍚[{⎕←ω ◇ -ω} √] ¯1 4 ¯9 16
1 2 9 4
⍝ ⎕: ¯1 ¯9

⍝ — A unit result fills each cell of its case
(0≤)⍚[+/ ⊢] ¯1 4 ¯2   ⍝ ¯3 4 ¯3

⍝ — So does a result of one item, as under `@`
(0≤)⍚[1↓ ⊢] ¯1 4 ¯2   ⍝ ¯2 4 ¯2

⍝ — Any other result needs one cell for each cell of its case
(0≤)⍚[2↑ ⊢] ¯1 4 ¯2 ¯3
⍝ error: LENGTH ERROR

⍝ — An array case gives one value for each cell that picks it
(0≤)⍚[[10 20] ⊢] ¯1 4 ¯2   ⍝ 10 4 20

⍝ — A selector of the leading axis picks a case for each row, and a unit fills the whole row
(0<⊣/)⍚[1 ⊢] [¯1 2◇3 4]   ⍝ [1 1◇3 4]

⍝ — A result of one item spreads across each of its cells, even where other cases' cells differ in shape
0 1 2⍚[5 (1↓)¹ ⊢] [1 2 3◇4 5 6◇7 8 9]   ⍝ [5 5 5◇5 6 0◇7 8 9]

⍝ agenda:singleton-fill — A one-item list fills a cell even when only one cell picks its case
0 1⍚[[5] ⊢] [1 2 3◇4 5 6]   ⍝ [5 5 5◇4 5 6]

⍝ agenda:constant-fill-shape — When every result fills, the argument gives the cell shape
0 0⍚[0 ⊢] [1 2 3◇4 5 6]   ⍝ [0 0 0◇0 0 0]

⍝ agenda:recorded-cells — A dfn's second call replays its select of rows, whether the cases' results share a kind or not
g←{0 1⍚[{ω×10} {ω+100}] ω} ◇ f←{0 1⍚[{ω×10} {'x'}] ω} ◇ m←2 3ρι6
[g m ; g m+1 ; f m ; f m+1]
⍝ =>
[[0 10 20◇103 104 105] ; [10 20 30◇104 105 106] ; [0 10 20◇'x' 'x' 'x'] ; [10 20 30◇'x' 'x' 'x']]

⍝ agenda:result-keys — A case's result keys align with the cells that picked it
x←["a":1 "b":2 "c":3]
p←{["a":0 "b":1 "c":1]} ◇ f←{⌽ω+0j1}
p⍚[⊢ f] x
⍝ =>
["a":1 "b":2j1 "c":3j1]

⍝ agenda:cell-names — Conflicting result-cell names drop, as in ordinary assembly
m←["r":2 "c":2]ρι4ₓ
ρ0 1⍚[{["r":1 "a":2]ρω} {["r":1 "b":2]ρω}] m
⍝ =>
["r":2 2]ₓ

⍝ — The selector's axes pair with the argument's by name, and cells of the argument's rank return to its axes
m←["i":2 "j":3]ρι6ₓ ◇ {4ₓ<+⌿ω}⍚[⊢ -] m   ⍝ ["i":2 "j":3]ρ[0 ¯1 ¯2 3 ¯4 ¯5]ₓ

⍝ — Cells of another rank keep the selector's axes first
m←["i":2 "j":3]ρι6ₓ ◇ {4ₓ<+⌿ω}⍚[+/ ⌈/] m   ⍝ (["j":3]ρ3 4 5)ₓ

⍝ — An empty frame along a named axis keeps the argument's axes in their places
ρ{4ₓ<+⌿ω}⍚[⊢ -] ["i":2 "j":0]ρ0   ⍝ ["i":2 "j":0]ₓ

⍝ — A keyed selector lines up with the argument by key
k←["a":1 "b":0] ◇ k⍚[- ⊢] ["b":4 "a":5]   ⍝ ["b":¯4 "a":5]

⍝ — A cell whose key the selector lacks counts as NaN: it picks no case, and gets the result's fill
k←["a":1] ◇ k⍚[- ⊢] ["b":4 "a":5]   ⍝ ["b":0 "a":5]

⍝ — The fill of nested items is nested, beside a case of `⊢` too
["a":0]⍚[⊢ -] ["b":[3 4] "a":[1 2]]   ⍝ ["b":[0 0] "a":[1 2]]

⍝ — A key that only the selector has is ignored
["a":1 "c":0]⍚[- 10×] ["b":4 "a":5]   ⍝ ["b":0 "a":50]

⍝ — A left argument lines up with the right argument by position, and a unit goes whole to each case
10 (0≤⊢)⍚[- +] ¯1 2   ⍝ 11 12

⍝ —
10 20 (0≤⊢)⍚[- +] ¯1 2 3
⍝ error: LENGTH ERROR

⍝ — A keyed left argument lines up by key: a key it lacks reads the fill, and a key that only it has is ignored
["b":10 "a":20 "c":30] (0≤⊢)⍚[- +] ["a":1 "b":¯2]   ⍝ ["a":21 "b":12]

⍝ —
["a":20] (0≤⊢)⍚[- +] ["a":1 "b":¯2]   ⍝ ["a":21 "b":2]

⍝ — A left argument's axis of length 1 stretches across the frame, as agreement stretches it
(1 3ρ100 200 300) +@[{1 0 1}] [1 2 3◇4 5 6◇7 8 9]   ⍝ [101 202 303◇4 5 6◇107 208 309]

⍝ — A case that no cell picks doesn't run
(0≤)⍚[{÷0} √] 4 9   ⍝ 2 3

⍝ — An argument with no cells gives an empty result, with the cells of the case that the selector's fill picks
ρ (0≤)⍚[0 ⊢] 0 3ρ0   ⍝ [0 3]ₓ

⍝ — A case that fails on no cells gives an empty result, as Each's operand does
(0<)⍚[{÷0} ⊢] ⍬   ⍝ ⍬

⍝ — Selector values decode as positions do, so a negative value counts back from the end
¯1 0⍚[- ⊢] 4 5   ⍝ 4 ¯5

⍝ — Per-cell selectors pick their cases modulo the number of cases
2 0⍚[- ⊢] 4 5   ⍝ ¯4 ¯5

⍝ — Each selector floors before it picks: 0.5 picks case 0ₓ
0.5 0⍚[- ⊢] 4 5   ⍝ ¯4 ¯5

⍝ — A case of `⊢` leaves its cells where they are, and the other cases' results go around them
(0>)⍚[⊢ -] ¯1 4 ¯2   ⍝ 1 4 2

⍝ — With a case of `⊢`, a result of another kind keeps its kind
⍕(0>)⍚[⊢ {2ₓ}] ¯1 4 ¯2   ⍝ "2ₓ 4 2ₓ"

⍝ — ⍚ keeps each result's kind, as Each does
⍕(0≤)⍚[0ₓ √] ¯4 9   ⍝ "0ₓ 3"

⍝ — `f@[p] Y` matches `p⍚[⊢ f] Y`
(√@[0≤] ¯4 9) ≡ (0≤)⍚[⊢ √] ¯4 9   ⍝ $t

⍝ — The derivative goes through the case that each cell picks
{+/(ω>0)⍚[0 √]ω}∂ 0 1 4   ⍝ 0 0.5 0.25

⍝ agenda:masked-unpicked — Where every case can run on every item, a select runs each case on all the items and keeps what each item picks: `÷` gives ∞ for the 0 that picks `⊢`, and no result keeps it
(0≥)⍚[÷ ⊢] ¯2 0 4   ⍝ ¯2 0 0.25

⍝ agenda:masked-explain — `•explain` names a select as a fast combination
(•explain "(0≥)⍚[÷ ⊢] ¯2 0 4").fast.rule   ⍝ ["masked select"]

⍝ agenda:masked-nan — A NaN or ¯0 item picks its case by the comparison's result, as it does without the select
(0>)⍚[⊢ -] ¯4 $n ¯0 2   ⍝ 4 $n ¯0 2

⍝ agenda:masked-kind — A 64-bit constant beside 32-bit items keeps the gathered path, whose result is 64-bit only where some item picks the constant
(•storage (0>)⍚[⊢ 0.5] 32 •float 1 2 3).kind   ⍝ "float32"

⍝ —
(•storage (0>)⍚[⊢ 0.5] 32 •float ¯1 2 3).kind   ⍝ "float64"

⍝ agenda:masked-narrow — A 32-bit constant case beside 64-bit items keeps the gathered path, whose result keeps the constant's width where every item picks it
(•storage (0<)⍚[⊢ (32 •float 0.5)] 1.5 2.5).kind   ⍝ "float32"

⍝ agenda:masked-sparse — Negation changes only selected items, even when only one item in ten is selected
e←•explain "-@[0>] ¯1 2 3 4 5 6 7 8 9 10" ◇ e.value   ⍝ 1 2 3 4 5 6 7 8 9 10

⍝ —
e←•explain "-@[0>] ¯1 ¯2 ¯3 4 5 6 7 8 9 10" ◇ e.value   ⍝ 1 2 3 4 5 6 7 8 9 10

⍝ agenda:masked-sampled — Dense negation fuses without forcing its selector; this sparse case compacts
x←¿262144ρ0
e←•explain "-@[0.5<]x"
s←•explain "-@[0.99<]x"
['⍚'∊∊e.fused.glyphs ; 0=≢e.forced.function ; (~'⍚'∊∊s.fused.glyphs)∧(+/s.routes.items×s.routes.route∊["vector kernel" "compiled"])<1.1×≢x]
⍝ =>
$t $t $t

⍝ —
x←¿262144ρ0 ◇ [(-@[0.99<]x)≡x-2×x×0.99<x (-@[0.5<]x)≡x-2×x×0.5<x]
[$t $t]

⍝ agenda:masked-costly — An item-local exponential changes only the selected items
e←•explain "*@[0>] ¯1 2 ¯3 4 ¯5 6 ¯7 8 ¯9 10" ◇ e.value≡[*¯1;2;*¯3;4;*¯5;6;*¯7;8;*¯9;10]   ⍝ $t

⍝ —
e←•explain "*@[0>] ¯1 ¯2 ¯3 ¯4 ¯5 ¯6 ¯7 8 9 10" ◇ e.value≡[*¯1;*¯2;*¯3;*¯4;*¯5;*¯6;*¯7;8;9;10]   ⍝ $t

⍝ agenda:masked-costly-compacted — On prepared floating data, this sparse exponential evaluates only the selected cells
x←(•explain "(ι200000)÷200000").value
e←•explain "*@[0.99<]x"
[e.value≡(x×x≤0.99)+(*x)×x>0.99 ; (~'⍚'∊∊e.fused.glyphs)∧(+/e.routes.items×e.routes.route∊["vector kernel" "compiled"])<1.1×≢x]
⍝ =>
$t $t

⍝ agenda:masked-derivative — Under ∂, each case still runs only on the items that pick it, so `÷`'s infinite slope at 0 can't make the gradient NaN
{+/(ω>0)⍚[0 ÷] ω}∂ 0 1 4   ⍝ 0 ¯1 ¯0.0625

⍝ agenda:masked-fused — After sampling the mask, the input arithmetic, comparison, cases, select and fold run as one fused group
x←¯0.5+(ι200000)÷200000 ◇ (•explain "+/(0>)⍚[⊢ -] x").fused.glyphs   ⍝ "÷+>" "÷+>-⍚+/"

⍝⍝ Leading unit axis broadcasting

⍝ — Unit axes broadcast a column against a row; predicates return exact Booleans
[[1]◇[2]]<[1 2 3◇]   ⍝ [$f $t $t◇$f $f $t]

⍝ —
[[1ₓ]◇[2ₓ]]<[1 2 3◇]ₓ   ⍝ [$f $t $t◇$f $f $t]

⍝ — Rank pairs vector cells using broadcast frames
(2 1 2ρ1 2 3 4) +⍤1 [1 3 2]ρ10 20 30 40 50 60
2 3 2ρ11 22 31 42 51 62 13 24 33 44 53 64

⍝ — Unit axes extend independently across three dimensions
(2 1 2ρ1 2 3 4)+1 3 1ρ10 20 30
2 3 2ρ11 12 21 22 31 32 13 14 23 24 33 34

⍝ — An explicit axis aligns the vector with columns rather than rows
(2 3ρι6ₓ)+₁ [10 20 30]   ⍝ [10 21 32◇13 24 35]

⍝ — Axis permutation and unit-axis extension work together
[[10]◇[20]]+₁ ₀ [[1]◇[2]◇[3]]   ⍝ [11 12 13◇21 22 23]

⍝ — Broadcasting keeps each argument on its own side, in every direction
m←[1 2 3◇4 5 6]
[m-10 20;10 20-m;m-₁ [10 20 30];[10 20 30]-₁ m;(1 3ρ1 2 3)-2 1ρ10 20;(2 1ρ10 20)-1 3ρ1 2 3]
⍝ =>
[[¯9 ¯8 ¯7◇¯16 ¯15 ¯14] [9 8 7◇16 15 14] [¯9 ¯18 ¯27◇¯6 ¯15 ¯24] [9 18 27◇6 15 24] [¯9 ¯8 ¯7◇¯19 ¯18 ¯17] [9 8 7◇19 18 17]]

⍝ — Broadcasting recurs inside nested arrays
[[1]◇[2]]ˢ+⊂[10 20 30◇]   ⍝ ⊂[11 21 31◇12 22 32]

⍝ — Broadcast integer overflow wraps at i64
[9223372036854775807 1◇]ₓ+[1 2]ₓ
[¯9223372036854775808 2◇¯9223372036854775807 3]ₓ

⍝ — Rank-zero application extends a singleton frame
(,1) +⍤0 [1 2 3]   ⍝ 2 3 4

⍝ — A vector frame aligns with the leading matrix axis
1 2 +⍤0 [2 3]ρ0   ⍝ [1 1 1◇2 2 2]

⍝ — A pervasive function under nested Rank pairs each level's frames
x←2 3ρι6ₓ ◇ m←[10 20 30◇40 50 60◇70 80 90]
x(-⍤1)⍤2 1(m)
⍝ =>
3 2 3ρ¯10 ¯19 ¯28 ¯7 ¯16 ¯25 ¯40 ¯49 ¯58 ¯37 ¯46 ¯55 ¯70 ¯79 ¯88 ¯67 ¯76 ¯85

⍝ — Keyed frames align by key under Rank, and a missing key fills
x←"a" "b":[1 2◇3 4] ◇ y←"a" "c":[10 20◇30 40] ◇ x(+⍤1)y   ⍝ "a" "b" "c":[11 22◇3 4◇30 40]

⍝ — Under Rank, a key that one argument lacks reads a cell of that argument's prototype, as overtake fills a new row
x←"a" "b":2 2ρ[1 2;3;4;5 6] ◇ y←"a" "c":[10 20◇30 40] ◇ :2⌷x(⊣⍤1)y   ⍝ (0 0◇0 0)

⍝ — A keyed vector cell keeps its keys on the result's cell axis
r←("p" "q":10 20)(+⍤1)2 2ρι4ₓ ◇ r.[: "q"]   ⍝ 21 23

⍝ — An empty frame keeps its shape under a pervasive function
ρ(0 3ρ0)+⍤1[1 2 3]   ⍝ [0 3]ₓ

⍝ — An empty frame whose call on the prototype cell fails gives an empty result, as in J
⍬ ({α√ω}⍤0) ⍬   ⍝ ⍬

⍝ — That empty result keeps the frame's shape
m←(0 3)ρ0
ρ m ({α√ω}⍤0) m   ⍝ [0 3]ₓ

⍝ — A pervasive function gives the same empty result, at an outer or an inner level
[ρ(0 2ρ0)(+⍤1)0 3ρ0;ρ(2 0 2ρ0)((+⍤1)⍤2 1)2 3ρ0]   ⍝ [[0]ₓ;[2 0]ₓ]

⍝ — Frames that don't agree still raise an error when one is empty
⍬ ({α√ω}⍤0) ι3ₓ
⍝ error: LENGTH ERROR

⍝ — Rank folds and scans along each cell's axis of the whole argument, as a call for each cell does
s←2 3 4ρι24ₓ
[(+/⍤2 s)≡{+/ω}⍤2 s;(+⌿⍤2 s)≡{+⌿ω}⍤2 s;(-/⍤1 s)≡{-/ω}⍤1 s;(+\⍤2 s)≡{+\ω}⍤2 s;(×⍀⍤2 s)≡{×⍀ω}⍤2 s]   ⍝ $t $t $t $t $t

⍝ — Rank's structural functions and reshapes act along the cell axes of the whole argument
s←2 3 4ρι24ₓ
[(⌽₀⍤2 s)≡{⌽₀ω}⍤2 s;(,⍤2 s)≡{,ω}⍤2 s;((1↑)⍤2 s)≡{1↑ω}⍤2 s;((1 2↑)⍤2 s)≡{1 2↑ω}⍤2 s;((¯1↓)⍤2 s)≡{¯1↓ω}⍤2 s;((1 2↣⌷)⍤2 s)≡{1 2⌷ω}⍤2 s;((1⌽₀)⍤2 s)≡{1⌽₀ω}⍤2 s;((4 3ρ)⍤2 s)≡{4 3ρω}⍤2 s]
⍝ =>
$t $t $t $t $t $t $t $t

⍝ — Rank's reshape reads each cell's items in order, repeating them where the shape holds more and dropping them where it holds fewer
s←2 3 4ρι24ₓ
[((5 4ρ)⍤2 s)≡{5 4ρω}⍤2 s;((5ρ)⍤2 s)≡{5ρω}⍤2 s;((2 3ρ)⍤1 s)≡{2 3ρω}⍤1 s;((5↣ρ)⍤1⁝2 3ρι6ₓ)≡[0 1 2 0 1◇3 4 5 3 4]]   ⍝ $t $t $t $t

⍝ — Rank gives every cell's tally and shape at once
s←2 3 4ρι24ₓ
[(≢⍤2 s)≡{≢ω}⍤2 s;(≢⍤0 s)≡{≢ω}⍤0 s;(ρ⍤2 s)≡{ρω}⍤2 s;(ρ⍤0 s)≡{ρω}⍤0 s]   ⍝ $t $t $t $t

⍝ — Rank applies each part of an atop by its own rule
s←2 3 4ρι24ₓ
[((+/,)⍤2 s)≡{+/,ω}⍤2 s;((-/,)⍤2 s)≡{-/,ω}⍤2 s;((⌽,)⍤2 s)≡{⌽,ω}⍤2 s;((⌽₀⌽₀)⍤2 s)≡{⌽₀⌽₀ω}⍤2 s]   ⍝ $t $t $t $t

⍝ — Rank's whole-array rules keep the keys and names that a call for each cell keeps
n←["i":"a" "b";"j":"p" "q" "r"]:[1 2 3◇4 5 6] ◇ m←["r":3 3]ρι9ₓ ◇ i←ι["r":3]
[(+/⍤1 n)≡{+/ω}⍤1 n;(⌽₀⍤1 n)≡{⌽₀ω}⍤1 n;((2↑)⍤1 n)≡{2↑ω}⍤1 n;(≢⍤1 n)≡{≢ω}⍤1 n;(ρ⍤1 n)≡{ρω}⍤1 n;((+/,)⍤1 n)≡{+/,ω}⍤1 n;(([i]⌷)⍤1 m)≡{[i]⌷ω}⍤1 m]
⍝ =>
$t $t $t $t $t $t $t

⍝ — Rank's whole-array rules agree with a call for each cell on an empty frame and on windows
e←0 3 4ρ0 ◇ w←3 3↕4 5ρι20ₓ
[(+/⍤2 e)≡{+/ω}⍤2 e;(≢⍤2 e)≡{≢ω}⍤2 e;(ρ⍤2 e)≡{ρω}⍤2 e;((1↑)⍤2 e)≡{1↑ω}⍤2 e;((+/,)⍤2 e)≡{+/,ω}⍤2 e;((+/,)⍤2 w)≡{+/,ω}⍤2 w]   ⍝ $t $t $t $t $t $t

⍝ — Rank's whole-array rules give the gradient a call for each cell gives
m←2 3ρι6ₓ
({+/,(+/⍤1)ω×ω}∂ m)≡{+/,({+/ω}⍤1)ω×ω}∂ m   ⍝ $t

⍝ — A dyad applies to the cells of its declared ranks when an argument's rank is higher
(2 1ρ1 2)↑ι5ₓ   ⍝ [0 0◇0 1]ₓ

⍝ —
(2 1ρ0 2)⌷"abc"   ⍝ "ac"

⍝ — The results of different shapes pad to a common shape
(2 2ρ2 3 1 2)ρι6ₓ
(2 2 3ρ0 1 2 3 4 5 0 1 0 0 0 0)ₓ

⍝ — A right argument of rank 3 divides by each matrix
y←(2 2 2)ρ1 0 0 1 2 0 0 2
(2 2ρ1 0 0 1)⌹y
⍝ =>
2 2 2ρ1 0 0 1 0.5 0 0 0.5

⍝ — Each and rank 0 align leading axes as pervasive functions do
x←2 3ρι6ₓ ◇ [x+10 20;x+¨10 20;x+⍤0[10 20]]
3ρ⊂[10 11 12◇23 24 25]

⍝ — Rank 0 passes a scalar argument to every cell, where Each passes the scalar's item
[1 2 3 {≢ω}⍤0 ⊂4 5;1 2 3 {≢ω}¨ ⊂4 5]   ⍝ (1 1 1◇2 2 2)ₓ

⍝ —
a←[10◇20]
b←[1 2 3◇]
[a+b;a+¨b;a+⍤0 b]
⍝ =>
3ρ⊂[11 12 13◇21 22 23]

⍝ —
a←[10◇] ◇ [a+1 2 3;a+¨1 2 3;a+⍤0[1 2 3]]
3ρ⊂[11◇12◇13]

⍝ — An empty frame broadcasts too
a←1 0ρ0ₓ
b←2 1ρ0ₓ
[a+b;a+¨b;a+⍤0 b]   ⍝ 3ρ⊂2 0ρ0ₓ

⍝ — Unequal axes longer than one don't broadcast
(2 3ρ0)+1 2 3
⍝ error: LENGTH ERROR

⍝ —
(2 3ρ0)+¨1 2 3
⍝ error: LENGTH ERROR

⍝ —
(2 3ρ0)+⍤0[1 2 3]
⍝ error: LENGTH ERROR

⍝ —
(0 2ρ0)+3 2ρ0
⍝ error: LENGTH ERROR

⍝ —
(0 2ρ0)+¨3 2ρ0
⍝ error: LENGTH ERROR

⍝ —
(0 2ρ0)+⍤0(3 2ρ0)
⍝ error: LENGTH ERROR

⍝ — Broadcast exact integers keep integer storage
x←[10◇20]ₓ+[1 2 3◇]ₓ ◇ [x (•storage x).kind]   ⍝ [[11 12 13◇21 22 23]ₓ;"integer"]

⍝ — An empty Each calls its operand once on prototypes, and the call's output shows
(1 0ρ0){⎕←9 ◇ α+ω}¨(2 1ρ0)
2 0ρ0
⍝ ⎕: 9

⍝ —
(1 0ρ0){⎕←9 ◇ α+ω}⍤0(2 1ρ0)
2 0ρ0
⍝ ⎕: 9

⍝⍝ Selective assignment

⍝ — Selection through identity and disclose replaces the whole nested item
a←[1 2;3 4]
(⊢↑a)←7 8 9
a   ⍝ [7 8 9;3 4]

⍝ — Identity selection may replace the whole array with a different shape
a←1 2
(⊣a)←3 4 5
a   ⍝ 3 4 5

⍝ — An empty pick path selects the whole atom for replacement
a←1
(⍬⊃a)←3 4
a   ⍝ 3 4

⍝ — Whole-array replacement also works when the old array is empty
a←⍬
(⍬⊃a)←3 4
a   ⍝ 3 4

⍝ — Modified assignment through an empty pick path can resize the array
a←1 2
(⍬⊃a),←3 4
a   ⍝ 1 2 3 4

⍝ — Whole-item replacement composes with a nested pick
a←[1 2;3 4]
(⍬⊃0⊃a)←5 6 7
a   ⍝ [5 6 7;3 4]

⍝ — Assignment through reverse maps replacements back to original positions
a←1 2
(⍬⊃⌽a)←3 4
a   ⍝ 4 3

⍝ — Ravel selection cannot resize its source through an empty pick path
a←1 2 ◇ (⍬⊃,a)←3 4 5
⍝ error: LENGTH ERROR

⍝ — Squad selection still requires replacement-shape agreement
a←1 2 ◇ (⍬⊃⍬⌷a)←2 2ρ3 4
⍝ error: LENGTH ERROR

⍝ — Replace vowels selected by a Boolean mask
a←"HELLO"
(a∊"AEIOU" # a)←'*'
a   ⍝ "H*LL*"

⍝ — Assign through a ravel prefix without changing matrix shape
z←3 4ρι12ₓ
(5↑,z)←0ₓ
,z
⍝ =>
[0 0 0 0 0 5 6 7 8 9 10 11]ₓ

⍝ — Repeated transpose axes select the diagonal
m←3 3ρι9ₓ
(0 0⍉m)←0ₓ
,m   ⍝ [0 1 2 3 0 5 6 7 0]ₓ

⍝ — Selection through enlist updates characters inside nested vectors
⍝⍝⍝ allows itemwise "nested labels": nested selection records each leaf's path
⍝⍝⍝ allows itemwise "label ids": nested writeback follows the selected paths
a←"Andy" "Karen" "Liam"
(('a'=∊a)#∊a)←'*'
a   ⍝ "Andy" "K*ren" "Li*m"

⍝ — Each selects a prefix in every nested vector
a←"HELLO" "WORLD"
(2↑¨a)←'*'
a   ⍝ "**LLO" "**RLD"

⍝ write-nested-replace — Selecting outer items replaces each whole string, not its old character shape
a←"red" "green" "blue"
(2↑a)←"orange" "violet"
a   ⍝ "orange" "violet" "blue"

⍝ write-refill — Replaying a selection uses the new count, index and array
f←{a←ω ◇ (α↑a)←0 ◇ a}
g←{a←ω ◇ a.[α]←9 ◇ a}
[1 f 1 2 3;2 f 4 5 6;1 g 1 2 3;0 g 4 5 6]   ⍝ [0 2 3;0 0 6;1 9 3;9 5 6]

⍝ write-computed-mask — Mask counts are read before planning the write, including on replay with changed masks
f←{a←ω ◇ ((0<a)#a)←0 ◇ a}
[f ¯1 2 ¯3 4;f 5 ¯6 7 ¯8]   ⍝ [¯1 0 ¯3 0;0 ¯6 0 ¯8]

⍝ write-static-absent — Invalid static destinations are skipped, including on empty arrays; negative indices still count from the end
•prefs ["kinds":"static"]
f←{a←ω ◇ a.[α]←9 ◇ a}
r←[5 f 1 2 3;0 f ⍬;¯1 f 1 2 3;{a←ω ◇ a.[[5 ¯1]]←9 ◇ a}⍤1[1 2 3◇4 5 6]]
•prefs ["kinds":"dynamic"]
r   ⍝ [1 2 3;⍬;1 2 9;[1 2 9◇4 5 9]]

⍝ write-grouped-fill — Each selected prefix spreads its own replacement before writes are grouped
g←{[2↑ω;¯2↑ω]}
[7 8]@g 1 2 3 4 5 6   ⍝ 7 7 3 4 8 8

⍝ write-boolean-comparison — A comparison writes Boolean results into a Boolean array
b←$t $f ◇ b.[0]<←$f ◇ b   ⍝ $f $f

⍝ write-boolean-fold — A Boolean combiner keeps Boolean storage
b←$t $f ◇ b.[0]∧←$f ◇ b   ⍝ $f $f

⍝ write-native-box — Replacing one numeric item with an array reconstructs the outer items
a←1 2 3 ◇ a.[0]←7 8 9 ◇ a   ⍝ [[7 8 9] 2 3]

⍝ — Each uses a separate mask for each nested vector
a←"HELLO" "WORLD"
(a='O' #¨ a)←'*'
a   ⍝ "HELL*" "W*RLD"

⍝ — A result of a nested root's own items writes each item whole, after its items are dropped or reversed, in mixed and in segmented storage
a←{ωρω}¨1 2 3
(1↓a)←[7] [8 8]
(1↓↑⌽a)←9
b←{ωρω}¨1 2 3
(⌽b)←[7] [8 8] [9 9 9]
c←{2ρω}¨0.5 1.5 2.5
(1↓c)←[7 7] [8 8]
[a ; b ; c]   ⍝ [[1] [7] [8 9]] [[9 9 9] [8 8] [7]] [[0.5 0.5] [7 7] [8 8]]

⍝ — A selection through mix is not valid for selective assignment
a←{ωρω}¨1 2 3
(1↓⊃⌽a)←9
⍝ =>
⍝ error: DOMAIN ERROR

⍝ — A selection through mix of a reverse is not valid for selective assignment
a←[1 2;3 4;5 6]
(⊃⌽a)←3 2ρ10×ι6
⍝ =>
⍝ error: DOMAIN ERROR

⍝ — A mix of a view of segmented items pads the view's items alone, not its base's
c←2 5 9ρ"ab"
(⊃0⊃↓↓c)≡0⌷c   ⍝ $t

⍝ mix-view-rank-limit — Rejoining cells still validates the assembled rank before returning a view
a←(128ρ1)ρ⊂¹1 2ρι2ₓ ◇ ≢ρ⊃a
⍝ error: LIMIT ERROR

⍝ — Mix pads with a chosen fill at the type that holds both the items and the fill: small integers widen for a large fill, and floats keep their type for an exact one
[⊃⍠["fill":1000]⍷2 0 2 1 2 ; ⊃⍠["fill":0ₓ]0.5×⍷2 0 2 1 2]   ⍝ [[0 2 4◇1 1000 1000◇3 1000 1000]ₓ ; [0 1 2◇0.5 0 0◇1.5 0 0]]

⍝ write-split — A selection through split is not valid for selective assignment
m←2 3ρι6ₓ
(↓m)←[10 20 30;40 50 60]ₓ
⍝ =>
⍝ error: DOMAIN ERROR

⍝ write-partitions — Selections through partitioned enclose and partition write each part's elements, and Each over the parts writes inside each part
v←1 2 3 4
(1 0 1 0⊂v)←[10 20;30 40]
w←1 2 3 4
(1 1 0 1⊆w)←[10 20;40]
x←1 2 3 4
(1↑¨1 0 1 0⊂x)←0
[v ; w ; x]   ⍝ [10 20 30 40;10 20 3 40;0 2 0 4]

⍝ write-enclose — A selection through enclose is not valid for selective assignment
a←1 2 3
(⊂a)←⊂4 5
⍝ =>
⍝ error: DOMAIN ERROR

⍝ write-leaf — Element writes keep each nested item's axis, including one-item groups
g←⍷2 0 2 1 2 0 3
(1↑¨g)←9ₓ
[g ; (•storage g).kind]   ⍝ [[9 2 4]ₓ [9 5]ₓ [9]ₓ [9]ₓ ; "mixed"]

⍝ nested-construction — Nested arrays keep their items in mixed storage
a←[1 2 3;4 5;,6]
m←(2*17)ρ0.5 ◇ n←(2*17)ρ0.25
[a ; (•storage a).kind ; (•storage [m n]).kind]   ⍝ [[1 2 3;4 5;,6] ; "mixed" ; "mixed"]

⍝ write-item-nested — Whole-item replacement can change the selected child's length without changing its siblings
a←[1 2 3;4 5;,6]
(1⊃a)←7 8 9 ◇ (2⊃a)←,0 ◇ (0⊃a)←10 20 30
[a ; (•storage a).kind]   ⍝ [[10 20 30;7 8 9;,0] ; "mixed"]

⍝ write-shared-leaf — Element and whole-item writes change only their selected item, even when equal text values share storage
t←•json "[""ab"",""ab"",""cd""]" ◇ u←t
(0 0⊃t)←'X' ◇ (1⊃u)←"zz"
[t ; u]   ⍝ [["Xb" "ab" "cd"] ; ["ab" "zz" "cd"]]

⍝ write-every-position — A selection that keeps every item of its argument, in order and in its shape, selects every position, so a write through it keeps that shape, for a root and for an item of a nested one. A form that gives an argument itself, as `⊢` does, takes the value whole
v←1 2 3
w←1 2 3
g←[1 2;,5]
[a b c d e]←5ρ⊂g
(3ρv)←9
(⊢w)←9
(1↑¨a)←9
(2ρ¨b)←9
(⌽¨c)←[3 4;7]
(1↑1⊃d)←9
(,¨e)←9
[v ; w ; a ; b ; c ; d ; e]   ⍝ [[9 9 9] ; 9 ; [[9 2];,9] ; [[9 9];,9] ; [[4 3];,7] ; [[1 2];,9] ; [[9 9];,9]]

⍝ write-framed — A write inside a batched map writes each cell's selection with one write on the batch's whole, and reads no item one at a time
⍝⍝⍝ route batching
[{(1↑ω)←0 ◇ ω}¨[1 2 3;4 5 6] ; 10 20{α@(1↑)ω}¨[1 2 3;4 5 6]]   ⍝ [[0 2 3;0 5 6] ; [10 2 3;20 5 6]]

⍝ write-shared — A selected write changes only one position of a shared record array
r←3ρ⊂["a":1]
(1↑r)←⊂["a":2]
r   ⍝ ["a":2] ["a":1] ["a":1]

⍝ — Selecting Under changes only one position of a shared record array
r←3ρ⊂["a":1]
{⊂["a":2]}@(1↑)r   ⍝ ["a":2] ["a":1] ["a":1]

⍝ write-types — A nested root whose items have several types writes each item's elements
a←[1 2 3;"ab";4.5 6]
(1↑¨a)←[0 ; 'z' ; 0.5]
a   ⍝ [[0 2 3] "zb" [0.5 6]]

⍝ write-host — A selective write into exact-rational leaves keeps them exact
v←1r2 1r3 1r4 ◇ (¯1↑v)←1r5 ◇ v   ⍝ 1ᵣ2 1ᵣ3 1ᵣ5

⍝ write-host-functions — A selective write into function leaves replaces them
fs←[+ - ×] ◇ (1↓fs)←[÷ ⌈] ◇ fs   ⍝ [+ ÷ ⌈]

⍝ under-host-rational — Selecting Under updates exact-rational leaves. A bare 2 is a float, so its product with 1r2 follows float promotion
(2×)@(1↑)1r2 1r3   ⍝ 1 1ᵣ3

⍝ under-host-functions — Selecting Under updates function leaves
{[-]}@(1↑)3ρ[+]   ⍝ [- + +]

⍝ write-deep — A nested selection updates only the selected child elements and keeps the outer mixed structure
a←[[1 2;3 4];5 6]
(1↑¨↑a)←9
[a ; (•storage ↑a).kind]   ⍝ [[[9 2;9 4];5 6] ; "mixed"]

⍝ write-dual — Under and a selective assignment inside `∂` write through the dual's primal, and a written position's slope comes from its new value
[{+/(2×)@(1↑)ω}∂ 1 2 3 ; {v←ω ◇ (1↑v)←0 ◇ +/v×ω}∂ 1 2 3]   ⍝ (2 1 1◇0 4 6)

⍝ write-derivatives — Replacement removes the old slope; addition retains it, and a broadcast replacement collects every selected contribution
[{v←ω ◇ v.[0]←0 ◇ +/v}∂1 2 3 ; {v←ω ◇ v.[0]+←ω.[1] ◇ +/v}∂1 2 3 ; {v←ω ◇ v.[[0 2]]←+/ω ◇ +/v}∂1 2 3]   ⍝ [0 1 1;1 2 1;2 3 2]

⍝ write-jacobian — Each output direction uses the same selected positions
{v←ω ◇ v.[0]+←ω.[1] ◇ v}∂1 2 3   ⍝ [1 1 0◇0 1 0◇0 0 1]

⍝ write-computed-replacement — A computed replacement for several positions writes each one, in a dfn's recorded call and its replay, and under ∂
f←{v←0 0 0 ◇ v.[[0 2]]←ω ◇ v} ◇ [f 5 6 ; f 7 8 ; {v←ω ◇ v.[[0 2]]←ω.[[1 1]]×ω.[[0 2]] ◇ +/v}∂1 2 3]   ⍝ [5 0 6;7 0 8;2 5 2]

⍝ write-derivative-mask — The mask is a primal choice, not a differentiated input
{v←ω ◇ ((0<v)#v)←0 ◇ +/v}∂¯1 2 ¯3 4   ⍝ 1 0 1 0

⍝ write-derivative-refill — Repeated derivatives use the current captured positions
f←{v←ω ◇ v.[i]←0 ◇ +/v}
i←0
a←f∂1 2 3
i←1
[a;f∂4 5 6]
⍝ =>
[0 1 1;1 0 1]

⍝ write-add-repeated — Repeated additions contribute each time
{v←ω ◇ v.[[0 0]]+←ω.[1] ◇ +/v}∂1 2 3   ⍝ 1 3 1

⍝ write-replace-repeated — A replacement derivative at a repeated destination
{v←ω ◇ v.[[0 0]]←0 ◇ +/v}∂1 2 3   ⍝ 0 1 1

⍝ write-derivative-boxing — A differentiated write that changes a native item into a nested array
{v←ω ◇ v.[0]←7 8 ◇ +/∊v}∂1 2 3   ⍝ 0 1 1

⍝ write-derivative-host — A differentiated write of an exact rational item
{v←ω ◇ v.[0]←1r2 ◇ +/v}∂1 2 3   ⍝ 0 1 1

⍝ — A selection written with spaces finds its array as the touching form does
lv←1 2 3
e←0 1 0
(e # 1⌽lv)←9
lv   ⍝ 1 2 9

⍝ — Replacing one nested item may change its length
a←[1 2;3 4]
(1↑a)←⊂8 9 10
a   ⍝ [8 9 10;3 4]

⍝ — Repeated selection updates the same source element more than once
a←3ρ0ₓ
(5ρa)+←1ₓ
a   ⍝ [2 2 1]ₓ

⍝ — Reverse composes with an index selection
a←1 2 3
(⌽[[0 2]]⌷a)←8 9
a   ⍝ 9 2 8

⍝ — An empty selection leaves the source unchanged
a←1 2 3
(0↑a)←9
a   ⍝ 1 2 3

⍝ — Empty each-selection preserves the nested prototype shape
a←0ρ⊂2 3ρι6ₓ
(⌽₁¨a)←9
ρ↑a   ⍝ [2 3]ₓ

⍝ — Overtake's fill positions do not create new source elements
a←1 2
(3↑a)←4
a   ⍝ 4 4

⍝ —
a←[1 2;3 4]
(↑a)←7 8 9
a₀   ⍝ 7 8 9

⍝ — First selection replaces an atom with a vector
a←1
(↑a)←3 4
a   ⍝ 3 4

⍝ — Disclose-each selects the first element of each nested vector
a←[1 2;3 4]
(↑¨a)←[5 6;7 8]
a   ⍝ [[[5 6] 2] [[7 8] 4]]

⍝ — A bound take function remains assignment-selective
a←1 2 3
(1↣↑a)←9
a   ⍝ 9 2 3

⍝ — A fork in a target reads the target's values in its left tine, as under Under
a←10 20 30 40
((15<)↣# a)←0
a   ⍝ 10 0 0 0

⍝ — A bound pick function can replace an item with a nested vector
a←1 2
(0↣⊃a)←3 4
a   ⍝ [[3 4] 2]

⍝ — Binding an empty pick path retains whole-array replacement
a←1 2
(⍬↣⊃a)←3 4 5
a   ⍝ 3 4 5

⍝ — Bound pick under each updates the selected nested elements
a←[1 2;3 4]
(0↣⊃¨a)←[5 6;7 8]
a   ⍝ [[[5 6] 2] [[7 8] 4]]

⍝ — The first item of an empty array is a fill, so a write to it is dropped
a←⍬ ◇ (↑a)←3 4 ◇ a   ⍝ ⍬

⍝ — The selection expression executes only once
a←1 2
((⎕←1)#a)←3
a
⍝ =>
3 3
⍝ ⎕: 1

⍝ — First, pick and a named function select the same item for replacement
a←1 2
(↑a)←3 4
a   ⍝ [[3 4] 2]

⍝ —
a←1 2
(0⊃a)←3 4
a   ⍝ [[3 4] 2]

⍝ —
first←↑
a←1 2
(first a)←3 4
a   ⍝ [[3 4] 2]

⍝ — A replacement must fit what the selection returns
a←1 2 ◇ (,↑a)←2 2ρ3 4
⍝ error: LENGTH ERROR

⍝ —
a←1 2 ◇ (↑¨a)←2 2ρ3 4
⍝ error: LENGTH ERROR

⍝ — Arithmetic is not a selection
a←1 2 ◇ (1+a)←0
⍝ error: DOMAIN ERROR

⍝ dfn-selector-assign — A dfn selects in an assignment as its body does
v←10 20 30
{ω.[⍸ω>15]}v ←0
v   ⍝ 10 0 0

⍝ —
v←10 20 30
{2↑⌽ω}v ←1 2
v   ⍝ 10 2 1

⍝ dfn-selector-strand — A strand of selected items writes each one back
v←10 20 30
{[ω₀ ω₂]}v ←1 2
v   ⍝ 1 20 2

⍝ dfn-selector-foreign — An item that a selector makes rather than selects can't be written
v←10 20 30 ◇ {[ω₀ 5]}v ←1 2
⍝ error: DOMAIN ERROR

⍝ assign-ravel — A ravel target writes back into the matrix in order
m←[2 3]ρι6ₓ ◇ (,m)←⌽ι6ₓ ◇ m   ⍝ [5 4 3◇2 1 0]ₓ

⍝ assign-transpose — A transposed target writes each item back to its own place
m←[2 2]ρι4ₓ ◇ (⍉m)←[10 20◇30 40]ₓ ◇ m   ⍝ [10 30◇20 40]ₓ

⍝ assign-keys-align — Replacement keys line up with the keys the target selects, in its order
k←["a":1 "b":2 "c":3] ◇ ([["b" "a"]]⌷k)←["a":10 "b":20] ◇ k   ⍝ ["a":10 "b":20 "c":3]

⍝ assign-keys-repeat — A target that names a key twice writes there, keeping one of its values, as a target does at any repeated position
T←["a":1 "b":2] ◇ ([["a" "a"]]⌷T)←10 20 ◇ [T.a∊10 20 ; T.b]   ⍝ [$t 2]

⍝ select-keys-repeat — Repeated indexed positions remain usable as an unkeyed result
T←["a":1 "b":2] ◇ T.[["a" "a"]]   ⍝ 1 1

⍝ assign-ravel-length — A replacement of another length doesn't fit the target
v←1 2 3 ◇ (,v)←4 5
⍝ error: LENGTH ERROR

⍝⍝ Modified, selective and destructuring assignment

⍝ — A modified assignment's function compiles with its statement, so a dfn can modify
x←4 ◇ x({ω×2})← ◇ x   ⍝ 8

⍝ — An array before a bound operator is its left operand, so this target is a derived function, not a modified assignment
x←1 ◇ x (⍥⊢)←3
⍝ error: SYNTAX ERROR

⍝ — A target that ends in an operator with no operand fails
x←1 ◇ /¨←3
⍝ error: SYNTAX ERROR

⍝ — An absent α counts as an array, so α.x reads a field of it and fails as a read of α does
{α.x}0
⍝ error: VALUE ERROR

⍝ — Modified assignment updates an outer lexical binding
a←10
f←{a+←ω ◇ a}
z←f3
z,a   ⍝ 13 13

⍝ — A local array can shadow an outer operator
o←¨ ◇ {o←3 ◇ o}0   ⍝ 3

⍝ — Destructuring creates local names even when an outer name is an operator
o←¨ ◇ {[a o]←3 4 ◇ [a o]}0   ⍝ 3 4

⍝ — A local function can shadow an outer operator
o←¨ ◇ {o←{ω} ◇ o3}0   ⍝ 3

⍝ — Modified assignment finds the nearest lexical binding
a←10
f←{a←2 ◇ g←{a+←ω ◇ a} ◇ z←g ω ◇ z,a}
z←f3
z,a   ⍝ 5 5 10

⍝ — The caller's local name does not redirect a callee's lexical assignment
a←10
g←{a+←ω ◇ a}
f←{a←2 ◇ z←g ω ◇ z,a}
z←f3
z,a   ⍝ 13 2 13

⍝ — Updating an outer array leaves a previously assigned copy unchanged
a←1 2
b←a
f←{a₀←ω ◇ a}
z←f3
z,a,b   ⍝ 3 2 3 2 1 2

⍝ — Writing into an array that shares only another's storage leaves the other unchanged
x←1 2 3
y←,x
y₀←9
x,y   ⍝ 1 2 3 9 2 3

⍝ — Writing inside a nested item that another item shares leaves the other unchanged
a←1 2
n←[a a]
(n₀)₁←9
[n a]   ⍝ ([1 9] [1 2]◇1 2)

⍝ — Writing an array into one of its own items stores the array as it was
x←1 2 3
x₀←x
x   ⍝ [[1 2 3] 2 3]

⍝ — Appending leaves an array that shares the original unchanged
a←1 2
b←a
a,←3
[a b]   ⍝ [[1 2 3] [1 2]]

⍝ — Appending to an empty compact array takes the kind of the new items, as joining does
r←⍬
r,←$t
s←(•storage r).kind
r,←2ₓ
[s (•storage r).kind r]
⍝ =>
["bool" "integer" [1 2]ₓ]

⍝ — Joining short lanes of an integer array and a float array converts the integers as they're written
a←[5000 2]ρ⌊ι10000 ◇ b←a+0.5 ◇ +/+/a,b
⍝ =>
99995000

⍝ — An empty mixed array takes its prototype from the first appended item
r←0ρ⊂1 2
r,←⊂"abc"
ρ↑0ρr   ⍝ [3]ₓ

⍝ — A row of a segmented matrix takes its own first item's prototype, not the matrix's
r←↓[2 2]ρ1 1 0 0 1 0 0 0 0 1 0⊂"abcdefghijk"
ρ↑0ρ1⊃r   ⍝ [5]ₓ

⍝ — Appending keeps keys
r←["a":1]
r,←["b":2]
r   ⍝ ["a":1 "b":2]

⍝ — Appending a key the array already has is an error
r←["a":1] ◇ r,←["a":2]
⍝ error: DOMAIN ERROR

⍝ — A local dfn can't be appended to an outer array
x←1 2 ◇ {x,←{ω} ◇ 0}0
⍝ error: DOMAIN ERROR

⍝ — Appending rows to a matrix spreads a unit into a row
m←[1 2◇3 4]
m⍪←5 6
m⍪←0
m   ⍝ [1 2◇3 4◇5 6◇0 0]

⍝ — A new key leaves an array that shares the original unchanged
T←["a":1]
T.b←2
U←T
T.c←3
[T U]
⍝ =>
[["a":1 "b":2 "c":3] ["a":1 "b":2]]

⍝ — A new key inside a nested record, and a new record on the way to a key
T←["a":["x":1]]
T.a.y←2
T.b.c←3
T   ⍝ ["a":["x":1 "y":2] "b":["c":3]]

⍝ — Selective modified assignment can update an outer array
a←1 2
f←{(⌽a)+←ω ◇ a}
z←f3
z,a   ⍝ 4 5 4 5

⍝ — Modified selective assignment writes as plain assignment does: a float leaves the exact integers beside it exact, and a number written into Booleans leaves them mixed
x←[1 2 3]ₓ
x₀+←0.5
b←$t $f $t
b₀+←1
[x b]   ⍝ [1.5 2ₓ 3ₓ;2 $f $t]

⍝ modified-repeated-positions — Repeated positions accumulate, with a primitive or a dfn
x←0 0 0
y←x
x.[[1 1]]+←1
y.[[1 1]]{α+ω}←1
x,y   ⍝ 0 2 0 0 2 0

⍝ — In a batched map, each cell's own repeated positions accumulate on the batch's whole, with a primitive. A dfn stops the batched run, and each cell runs alone
m←2 3ρ0 0 1 2 2 2
[{y←3ρ0 ◇ y.[ω]+←1 ◇ y}⍤1 m; {y←3ρ0 ◇ y.[ω]{α+ω}←1 ◇ y}⍤1 m]   ⍝ [[2 1 0◇0 0 3]; [2 1 0◇0 0 3]]

⍝ — Repeated positions accumulate at the kind that the function gives. Ordinary integer storage widens within i64 and wraps beyond it.
h←[0 0]ₓ
h.[300ρ0]+←1ₓ
w←[9223372036854775807]ₓ
w.[[0 0]]+←1ₓ
h,w   ⍝ 300ₓ 0ₓ ¯9223372036854775807ₓ

⍝ — 16-bit floats accumulate in 32 bits and round once [rtol=0]
g←[2048]ₕ
g.[[0 0 0 0]]+←1ₕ
g   ⍝ [2052]ₕ

⍝ — Places that an accumulation by `⌈` or `×` doesn't reach keep their items, in a loop's recording too
[{b←ω ◇ b.[[0 2]]⌈←¯1 ¯2 ◇ b}⍣2⁝¯5 ¯5 ¯5 ¯5 ; {b←ω ◇ b.[[0 2]]×←3 4 ◇ b}⍣2⁝2 2 2 2]   ⍝ [¯1 ¯5 ¯2 ¯5;18 2 32 2]

⍝ — An accumulation of ordinary integers in a loop's recording gives them at the width that its plan gives them
{b←ω ◇ b.[[0 2]]⌈←[1 2]ₓ ◇ b}⍣2⁝[¯5 ¯5 ¯5 ¯5]ₓ   ⍝ [1 ¯5 2 ¯5]ₓ

⍝ — Modified integer division floors each quotient and keeps the earlier targets' results
z←[6 7]ₓ
z.[[0 1]]÷←2ₓ
z   ⍝ [3 3]ₓ

⍝ — A target at a fill reads the fill, and its write is dropped
y←10 20 30 40
y.[[1 $n]]+←5
y   ⍝ 10 25 30 40

⍝ — A modifier that reassigns or erases its target doesn't change the update
⍝⍝⍝ allows itemwise "accumulation": a modifier with side effects runs once for each target
x←1 2 3
x₀{x,←5 ◇ α+ω}←10
y←1 2 3
y₀{•ex "y" ◇ α+ω}←10
x,y   ⍝ 11 2 3 11 2 3

⍝ — An error in the modifier leaves the target unchanged
x←1 2 3 ◇ {"DOMAIN"::x ◇ x.[[0 1]]{ω=2?÷'a';α+ω}←1 2}0   ⍝ 1 2 3

⍝ — A length error leaves the target unchanged
x←1 2 3 ◇ {"LENGTH"::x ◇ x.[[0 1]]←9 8 7}0   ⍝ 1 2 3

⍝ — A replacement of the wrong length leaves the target unchanged
x←1 2 3 ◇ {"LENGTH"::x ◇ x.[[0 1]]←1 2 3}0   ⍝ 1 2 3

⍝ — A rejected local closure leaves the target unchanged
x←1 2 3 ◇ {"DOMAIN"::x ◇ x₀←{ω} ◇ 0}0   ⍝ 1 2 3

⍝ — A local error guard does not roll back writes to an outer binding
a←10
f←{∞::a ◇ a+←ω ◇ 1÷'a'}
z←f3
z,a   ⍝ 13 13

⍝ — A handler sees local bindings as they were when the error happened
{a←2 ◇ ∞::a ◇ a+←3 ◇ 1÷'a'}0   ⍝ 5

⍝ —
1+a←3   ⍝ 4

⍝ — Applying a function to an assignment result makes it non-shy
{1+a←3}0   ⍝ 4

⍝ — Modified assignment yields its right argument, not the updated binding
{a←1 ◇ +a+←3}0   ⍝ 3

⍝ —
a←1+b←2 ◇ [a b]   ⍝ 3 2

⍝ — Modified assignment to a selection yields the supplied increment
a←1 2 3 ◇ 2×a₂+←10   ⍝ 20

⍝ — An enclosing expression sees the replacement in selection order
a←1 2 3 ◇ 1+(⌽a)←4 5 6   ⍝ 5 6 7

⍝ —
[[a b] c]←[[3 4] 5] ◇ [a b c]   ⍝ 3 4 5

⍝ — A named reverse function remains assignment-selective
a←1 2 3
rev←⌽
(rev a)←4 5 6
a   ⍝ 6 5 4

⍝ — At top level a named function between the target and the arrow performs modified assignment
a←1
f←+
a(f)←3
a   ⍝ 4

⍝ — In a dfn, brackets destructure into local names, whatever the outer binding
{a←1 ◇ f←+ ◇ [a f]←3 ◇ [a f]}0   ⍝ 3 3

⍝ — In a dfn, deriving the modifier marks it as a function rather than a local array
{a←1 ◇ f←+ ◇ a(f↢⊢)←3 ◇ a}0   ⍝ 4

⍝ — In a dfn, a named function directly after an array performs modified assignment, in either spelling
{a←1 ◇ f←+ ◇ a(f)←3 ◇ (a)f←3 ◇ a}0   ⍝ 7

⍝ — A named rank operand binds before modified assignment
a←1 2
r←0
1+a+⍤r←3 4   ⍝ 4 5

⍝ — Inside the parentheses of a modifier, spaces group as they do in a value
m←[0 1 2◇3 4 5]
m(⌽@ 1⌷)←
m   ⍝ [0 1 2◇5 4 3]

⍝ —
a←1 2 3
a(+⍤ 0)←1
a   ⍝ 2 3 4

⍝ — A parenthesised array after the target is still a strand, even with a space inside
a←1 ◇ b←2 ◇ a(b+ 1)←3
⍝ error: SYNTAX ERROR

⍝ — A space before the arrow makes the whole run before it the target, as if parenthesised
m←[1 2◇3 4] ◇ [[0] [1]]⌷m ←0 ◇ m   ⍝ [1 0◇3 4]

⍝ — A space before a modifier does the same for modified assignment
m←[1 2◇3 4]
x←3
[[0] [1]]⌷m +←10
x (-)←
[m x]
⍝ =>
[[1 12◇3 4] ¯3]

⍝ —
a←1
b←2
[a b]+←3 4
[a b]   ⍝ 4 6

⍝ —
a←1
b←2
[a b]+←3
[a b]   ⍝ 4 5

⍝ — With nothing after the arrow, modified assignment applies the function monadically
a←1 2 3
a⌽←
a   ⍝ 3 2 1

⍝ —
a←1 2 3
f←10×
a(f)←
a   ⍝ 10 20 30

⍝ — Monadic modified assignment updates the selected positions
v←1 2 3 4
v.[[0 2]]-←
v   ⍝ ¯1 2 ¯3 4

⍝ — Monadic modified assignment applies the function to each destructured name
a←1 2
b←3 4 5
[a b]⌽←
a,b   ⍝ 2 1 5 4 3

⍝ — A plain name with nothing after the arrow is still an error
a←
⍝ error: SYNTAX ERROR

⍝ — Repeated names receive successive modified assignments
a←1
[a a]+←3 4
a   ⍝ 8

⍝ —
a←1 2 3
a₁←9
a   ⍝ 1 9 3

⍝ — Repeated indices accumulate rather than overwriting from the original value
a←1 2 3
r←a.[[1 1]]+←10 20
a   ⍝ 1 32 3

⍝ — The result of modified assignment is the original right argument
a←1 2 3
r←a.[[1 1]]+←10 20
r   ⍝ 10 20

⍝ — Repeated row and column indices multiply the number of updates
a←3 5ρ0
[0 0 2;0 2 2 4]⌷a +←1
,a   ⍝ 2 0 4 0 2 0 0 0 0 0 1 0 2 0 1

⍝ — Assignment to a dot path preserves value semantics for an earlier copy
a←1 2 3
b←a
a.[[0 2]]←8 9
b   ⍝ 1 2 3

⍝ —
a←[1 2]ₓ
a×←2ₓ
a   ⍝ [2 4]ₓ

⍝ — Modified integer assignment wraps on overflow
a←1ₓ
a+←9223372036854775807ₓ
a   ⍝ ¯9223372036854775808ₓ

⍝ — Left-to-right evaluation lets a later bracket item see an earlier item's update
a←1
f←{a+←1 ◇ a}
[f0 a]   ⍝ 2 2

⍝ —
[a [b c]]←[1 [2 3]] ◇ [a b c]   ⍝ 1 2 3

⍝ —
[a b]←1 ◇ [a b]   ⍝ 1 1

⍝ — Successive dot selections map back to the original array
a←1 2 3
a.[[2 0]].[1]←9
a   ⍝ 9 2 3

⍝ — A pick path updates an element inside the second item
a←[1 2;3 4]
[1 0]⊃a ←9
↑a₁   ⍝ 9

⍝ — Destructuring modification calls the operand from left to right
a←1
b←2
[a b]{⎕←α ◇ α+ω}←3 4
[a b]
⍝ =>
4 6
⍝ ⎕: 1\n2

⍝ — The right-hand assignment runs before the parenthesized read
a←0 ◇ (⎕←a)+a←⎕←3
6
⍝ ⎕: 3\n3

⍝ — A modifying dfn may read the array it is updating
a←1 2
f←{⎕←a ◇ α+ω}
a.[[0 1]]f←10 20
a   ⍝ 11 22

⍝⍝ General axis forms

⍝ — Ravel merges adjacent selected axes. Dyalog 20.0.53963.0, IO=1, CT=1e-14, ML=1.
ρ,⍠1 2 (2 3 4ρι24ₓ)   ⍝ [2 12]ₓ

⍝ — Fractional axes are removed, so ravel cannot insert a unit axis between existing axes
ρ,⍠0.5 (2 3ρι6ₓ)
⍝ error: DOMAIN ERROR

⍝ — Empty-axis ravel appends a unit axis
ρ,⍠⍬ (2 3ρι6ₓ)   ⍝ [2 3 1]ₓ

⍝ — Mix places the item axis at the given position
⊃⍠0 [1 2;3 4]   ⍝ [1 3◇2 4]

⍝ — Mix places the matrix-cell axes at positions zero and two
⊃⍠0 2 [2 3ρι6ₓ;2 3ρ6ₓ+ι6ₓ]   ⍝ (2 2 3ρ0 1 2 6 7 8 3 4 5 9 10 11)ₓ

⍝ — A single Mix axis outside the result rank is a domain error, as axis vectors are
⊃⍠3 [2 3ρι6ₓ;2 3ρ6ₓ+ι6ₓ]
⍝ error: DOMAIN ERROR

⍝ — Laminate is removed, so catenate takes no fractional axis
1 2,⍠0.5 [3 4]
⍝ error: DOMAIN ERROR

⍝ — Pervasive-function axis zero aligns the vector with rows
1 2+⍠0 (2 3ρι6ₓ)   ⍝ [1 2 3◇5 6 7]

⍝ — Take counts follow the specified axis order
2 1↑⍠1 0 (3 4ρι12ₓ)   ⍝ [0 1◇]ₓ

⍝ — Drop counts follow the specified axis order
1 1↓⍠1 0 (3 4ρι12ₓ)   ⍝ [5 6 7◇9 10 11]ₓ

⍝ — Pick along an axis selects one position on that axis
0⊃⍠1 (2 3ρι6ₓ)   ⍝ [0 3]ₓ

⍝ — First along an axis takes position 0 on that axis
↑⍠1 (2 3ρι6ₓ)   ⍝ [0 3]ₓ

⍝ — Squad's index vectors correspond to the listed axes
[1 0;0 1]⌷⍠1 0 (2 3ρι6ₓ)   ⍝ [1 0◇4 3]ₓ

⍝ — Enclosing all axes in reverse order transposes the enclosed cell
↑⊂⍠1 0 (2 3ρι6ₓ)   ⍝ [0 3◇1 4◇2 5]ₓ

⍝ — Axis enclosure leaves the unselected frame, including its zero dimension
ρ⊂⍠2 (2 0 4ρ0ₓ)   ⍝ [2 0]ₓ

⍝ — Empty axis-enclosure retains the length-four cell prototype
ρ↑↑⊂⍠2(2 0 4ρ0ₓ)   ⍝ [4]ₓ

⍝ — Ravel axes must be adjacent. Dyalog 20.0.53963.0, IO=1, CT=1e-14, ML=1.
,⍠0 2 (2 3 4ρι24ₓ)
⍝ error: DOMAIN ERROR

⍝ — Enclose axes are distinct
⊂⍠0 0 (2 3ρι6ₓ)
⍝ error: DOMAIN ERROR

⍝ — A pervasive function's axes must match the lower-rank argument
1+⍠0 (2 3ρι6ₓ)
⍝ error: LENGTH ERROR

⍝ — Take counts must match the listed axes
2↑⍠0 1 (3 4ρι12ₓ)
⍝ error: LENGTH ERROR

⍝⍝ The axis operator

⍝ — ⍠ selects axes. Reduce keeps its own axis meaning
+/⍠0 (3 4ρι12ₓ)   ⍝ [12 15 18 21]ₓ

⍝ — A plain number is still a cell rank
+/⍤1 [3 4]ρι12ₓ   ⍝ [6 22 38]ₓ

⍝ — A name can hold the axes
ax←0 ◇ +/⍠ax 3 4ρι12ₓ   ⍝ [12 15 18 21]ₓ

⍝ — A dfn applies to the cells made of the selected axes
{+/ω}⍠0 (3 4ρι12ₓ)   ⍝ [12 15 18 21]ₓ

⍝ — A primitive without its own axis meaning follows the general rule
≢⍠0 (3 4ρι12ₓ)   ⍝ [3 3 3 3]ₓ

⍝ — Result cells of the selected rank return to the selected axes
{⌽ω}⍠0 (3 4ρι12ₓ)   ⍝ ⌽₀3 4ρι12ₓ

⍝ — Other result cells start at the first selected axis
{,ω}⍠0 1 (2 3 4ρι24ₓ)   ⍝ ,⍠0 1 (2 3 4ρι24ₓ)

⍝ — An argument without the selected axes is one whole cell
1 0 1 0{α#ω}⍠1 (3 4ρι12ₓ)   ⍝ 1 0 1 0#⍠¯1(3 4ρι12ₓ)

⍝ —
1{α⌽ω}⍠0 (3 4ρι12ₓ)   ⍝ 1⌽₀3 4ρι12ₓ

⍝ — Both arguments supply cells when both have the selected axes
(2 3ρι6ₓ){α,ω}⍠0 (2 3ρι6ₓ)   ⍝ (2 3ρι6ₓ)⍪2 3ρι6ₓ

⍝ — Names select axes
m←["row":3 "col":4]ρι12ₓ ◇ ({+/ω}⍠"row" m)≡{+/ω}⍠0 m   ⍝ $t

⍝ — Exception: multi-axis reduce flattens each cell
+/⍠1 2 (2 3 4ρι24ₓ)   ⍝ [66 210]ₓ

⍝ — Exception: a count array rotates each cell by its own count
1 2 3 4⌽⍠0 (3 4ρι12ₓ)   ⍝ [4 9 2 7◇8 1 6 11◇0 5 10 3]ₓ

⍝⍝ Brackets

⍝ — Brackets round one item make a one-item vector
[[1 2]]   ⍝ ,⊂1 2

⍝ —
[1]≡,1   ⍝ $t

⍝ — Spaces inside brackets separate items
≢[1 2]   ⍝ 2ₓ

⍝ — Semicolons separate items only inside brackets
1;2
⍝ error: SYNTAX ERROR

⍝ — Assignment through ⌷ adds a missing key
T←"aa" "bb":1 2
"cc"⌷T ←3
T   ⍝ "aa" "bb" "cc":1 2 3

⍝ — Adding a key to an axis with no keys gives the new position a key and leaves the others without
v←10 20 30
"x"⌷v ←9
v   ⍝ [10 20 30 "x":9]

⍝ — Dot assignment adds a named position to an unkeyed vector
v←10 20 30
v.x←9
v   ⍝ [10 20 30 "x":9]

⍝ — A matrix with no row keys gains a named row
M←[1 2 3◇4 5 6]
"r"⌷M ←7 8 9
M   ⍝ 0 1 "r":[1 2 3◇4 5 6◇7 8 9]

⍝ — A strand of keys or a bracketed key array also adds missing keys
M←["aa" "bb";"xx" "yy"]:[1 2◇3 4]
"cc" "zz"⌷M ←9
"cc" "zz"⌷M   ⍝ 9

⍝ —
T←"aa":1
[["cc" "dd"]]⌷T ←3 4
T   ⍝ "aa" "cc" "dd":1 3 4

⍝ — Dot access after a group that contains dot access
inner←"bb" "cc":1 2
x←["aa":inner "zz":0]
(x.aa).bb   ⍝ 1

⍝ —
inner←"bb" "cc":1 2
x←["aa":inner "zz":0]
(x.aa).bb←5
x.aa   ⍝ "bb" "cc":5 2

⍝⍝ Dot indexing

⍝ — A group after the dot evaluates with the array's keys as names, beside the caller's names
T←["a":1 "b":2]
c←100
T.(a+b+c)   ⍝ 103

⍝ — Assignment inside a scope is local to it
T←["a":1]
r←T.(a←5)
[r T.a]   ⍝ 5 1

⍝ — A key holding a function binds as a function
T←["f":{ω×2} "a":3] ◇ T.(f a)   ⍝ 6

⍝ — A scope inside a dfn sees the dfn's α
5 {ω.(a+α)} ["a":1]   ⍝ 6

⍝ — In a scope at top level, α is an undefined name, as it is at top level itself
["a":1].(α-a)
⍝ error: VALUE ERROR

⍝ — •ex erases bindings, not a scope's keys: a key still names its item after •ex
T←["a":1] ◇ T.({_←•ex "a" ◇ a} 0)   ⍝ 1

⍝ — A key spelled as one of a dfn's own names names nothing: ω comes from the call
f←{["ω":0].(ω+1)} ◇ f 5   ⍝ 6

⍝ — Over a keyed matrix, each key names its major cell, as dot access selects it
T←"a" "b":[1 2 3◇4 5 6] ◇ T.(a+b)   ⍝ 5 7 9

⍝ — A scope needs keys on its first axis
m←3 4ρι12ₓ ◇ m.(1 2)
⍝ error: DOMAIN ERROR

⍝ — Brackets after the dot hold one index item for each axis, so a one-item vector of positions selects rows
m←3 4ρι12ₓ ◇ m.[[2 0]]   ⍝ [8 9 10 11◇0 1 2 3]ₓ

⍝ — Each unspaced expression in brackets is one index item
m←3 4ρι12ₓ
k←ι3ₓ
m.[k~[1] 3]   ⍝ [3 11]ₓ

⍝ — Dot indexing chains from left to right
A←2 3 4ρι24ₓ ◇ A.[1 : 0].[¯1]   ⍝ 20ₓ

⍝ — Dot indexing binds tightly inside a larger expression
v←10 20 30 ◇ 9,v.[1],3   ⍝ 9 20 3

⍝ — Dot indexing follows a literal
"abc".[[2 0]]   ⍝ "ca"

⍝ — Dot indexing follows a constant
$a.[[2 0]]   ⍝ "CA"

⍝ — A decimal point needs a digit after it, so a dot after a number is not part of it
2.
⍝ error: SYNTAX ERROR

⍝ — Sorting through the dot: brackets round one item make a one-item vector, which selects along the first axis
v←3 1 2 ◇ v.[⍋v]   ⍝ 1 2 3

⍝ — Bracket indexing pairs its arrays of positions
m←2 2ρι4ₓ ◇ m.[0 1;1 0]   ⍝ [1 2]ₓ

⍝ — Assignment to a dot path goes through ⌷
v←10 20 30
v.[[2 0]]←7 8
v   ⍝ 8 20 7

⍝ —
m←2 2ρι4ₓ
m.[: 1]←0ₓ
m   ⍝ [0 0◇2 0]ₓ

⍝ — Dot assignment adds missing keys
T←"aa":1
T.[["bb" "cc"]]←2 3
T   ⍝ "aa" "bb" "cc":1 2 3

⍝ — An assignment inside the container of a dot assignment is a syntax error, raised before anything runs
T←["a":1] ◇ (⎕←T).[⎕←"b"]←2
⍝ error: SYNTAX ERROR
⍝ ⎕:

⍝ — Between functions the dot is inner product, even before a group
1 2 3 +.(×⍨) 4 5 6   ⍝ 32

⍝ — After a function, `.[I]` selects from the function's result, with one argument or two. Under writes back through the selection
v←10 20 30 40 ◇ [⊢.[[1 3]] v;1 2 3 4 +.[[0 2]] v;(10×)@ ⊢.[[1 3]] v]   ⍝ [20 40;11 33;10 200 30 400]

⍝ — After a function, `.name` reads a field of the function's result, and a path goes on from there. A name or path that holds a function gives an inner product
T←["a":1 "x":[10 20 30]] ◇ ops←["mul":×] ◇ [⊢.a T;1 +.a T;⊢.x.[[2 0]] T;(10×)@ ⊢.a T;1 2 3 +.ops.mul 4 5 6]   ⍝ [1;2;30 10;["a":10 "x":[10 20 30]];32]

⍝ dot-section — A selector section uses ordinary indexing, including a vector of positions
v←10 20 30
[.[1] v;.[[2 0]] v]   ⍝ [20;30 10]

⍝ dot-section-operators — Each, superscript Rank, Rank operands and Over use ordinary operator derivation
m←2 3ρι6ₓ
v←10 20 30
[m.¹[1];m.¹ ²[1];m.⍤(1 2)[1];m. (⍤1)[1];v.⍥⌽[0]]
⍝ =>
[[1 4]ₓ;[3 4 5]ₓ;[3 4 5]ₓ;[1 4]ₓ;30]

⍝ dot-section-named — Named, grouped and record-held operators follow a spaced dot
op←¨
ops←["map":¨]
T←[[10 20] [30 40]]
[T. op[1];T. (op)[1];T. ops.map[1]]
⍝ =>
[20 40;20 40;20 40]

⍝ dot-section-fields — Tight names and groups remain field calls and scopes beside an outside operator
op←¨
T←["op":+ "x":1]
[T.op[2];T.(x)[2]]   ⍝ [[2];[1 [2]]]

⍝ dot-section-function-head — A spaced function head remains an inner product's right operand
T←2
op←+
f←T. op[3]
[f]≡[(2⍨).([3]⍨)]   ⍝ $t

⍝ dot-section-function-result — Modifiers read the function's result, calling it once and retaining its dyadic call
calls←0
f←{calls+←1 ◇ ω}
g←f.¨[1]
r←g [[10 20] [30 40]]
h←+.¹[1]
T←[[10 20] [30 40]]
m←2 3ρι6
[r;calls;1 h [1 2 3◇4 5 6];
 (10×)@ ⊢.¨[1] T;
 ≢∘ ⊢.¨[1] T;≢∘ ⊢¨.¨[1] T;
 ≢(⊼).¹[0] m;≢(([0]⌷)¹((⊼)m));≢(⊼).[0] m]
⍝ =>
[20 40;1;3 6;[[10 200] [30 400]];2ₓ;2ₓ;2ₓ;2ₓ;3ₓ]

⍝ dot-section-order — The subject runs first and the selector runs once outside Each
s←{⎕←"subject" ◇ ω}
i←{⎕←"selector" ◇ 1}
f←{n←1 ◇ T←ω ◇ T.(x+n).¨[T.i]}
a←["x":[[10 20] [30 40]] "i":1]
[(s a.x).¨[i(0)];f a;f ["x":[[10 20] [30 40]] "i":1 "n":2]]
⍝ =>
[[20 40] [21 41] [22 42]]
⍝ ⎕: "subject"\n"selector"

⍝ dot-section-under — A captured key selects aligned nested records through Under
key←"b"
pick←.[key]¨
key←"a"
T←["r":["a":10 "b":20] "s":["b":30 "a":40]]
(10×)@pick T
⍝ =>
["r":["a":10 "b":200] "s":["b":300 "a":40]]

⍝ dot-section-target — Data-first modified selection is also a selective assignment target
T←[[10 20] [30 40]]
T.¨[1]←0
T   ⍝ [[10 0] [30 0]]


⍝ — Arrays of positions that step evenly select what the positions listed one by one select: a whole axis, every second item, a reversal, an array of positions, and one that steps back along its second axis
v←10×ι6
s←3 2ρι6
b←2 2ρ1 0
[v.[ι6] ; v.[2×ι3] ; v.[⌽ι6] ; v.[s] ; v.[b]]
⍝ =>
[0 10 20 30 40 50 ; 0 20 40 ; 50 40 30 20 10 0 ; [0 10◇20 30◇40 50] ; [10 0◇10 0]]

⍝ — An array of positions that steps back along its second axis selects whole cells of a rank-3 array
t←2 2 3ρι12ₓ ◇ b←2 2ρ1 0 ◇ t.[b]   ⍝ 2 2 2 3ρ[6 7 8 9 10 11 0 1 2 3 4 5]ₓ

⍝ — Two arrays of the same positions pair into the diagonal
k←ι4ₓ ◇ m←4 4ρι16ₓ ◇ m.[k k]   ⍝ [0 5 10 15]ₓ

⍝ — Named arrays of positions that share no axis select their cross product, whatever their positions
z←3 4ρι12ₓ
r←["r":3]ρ2 0 1
c←ι["c":4]
z.[r c]
⍝ =>
["r":3 "c":4]ρ[8 9 10 11◇0 1 2 3◇4 5 6 7]ₓ

⍝ — Arrays of positions that share an axis add their positions, and one that lacks an axis repeats along it
z←4 4ρι16ₓ
i←ι["i":2]
j←ι["j":3]
rr←["i":2 "j":3]ρ3 0 2 1 1 0
cc←["j":3]ρ3 0 2
[z.[i+j j] ; z.[rr cc]]
⍝ =>
[["i":2 "j":3]ρ[0 5 10◇4 9 14]ₓ ; ["i":2 "j":3]ρ[15 0 10◇7 4 2]ₓ]

⍝ — Assignment at evenly spaced positions writes each of them, and modified assignment at a repeated position adds every value there
w←10×ι6
w.[2×ι3]←¯1
u←10×ι6
u.[[0 0 0]]+←1 2 3
[w ; u]
⍝ =>
[¯1 10 ¯1 30 ¯1 50 ; 6 10 20 30 40 50]

⍝ — `∂` through repeated, reversed and stepped positions sends each gradient to the position it read
b←2 2ρ1 0 ◇ w←2 2ρ1 2 3 4 ◇ [{+/ω.[[2 2]]×1 2}∂1 2 3 ; {+/ω.[⌽ι3]×1 2 3}∂1 2 3 ; {+/,ω.[b]×w}∂10 20]   ⍝ [0 0 3 ; 3 2 1 ; 6 4]

⍝ — Positions that read a stretch of one axis past its ends select what the positions listed one by one select: positions that count back from the end, and `•edge`'s fill, clamp, wrap, reflect and symmetric modes
x←10 20 30 40
i←ι4ₓ
[clamp wrap reflect symmetric]←•edge "clamp" "wrap" "reflect" "symmetric"
[x.[i-1] ; x.[(4•edge i-1)] ; x.[(4 clamp i-2)] ; x.[(4 wrap i+3)] ; x.[(4 reflect i-2)] ; x.[(4 symmetric i-2)]]
⍝ =>
[40 10 20 30 ; 0 10 20 30 ; 10 10 10 20 ; 40 10 20 30 ; 30 20 10 20 ; 20 10 10 20]

⍝ — `∂` through positions past an axis's ends sends each gradient to the position it read: a rotation moves each one back, a fill drops it, and a clamp adds those at the end it repeats
i←ι4ₓ
clamp←•edge "clamp"
[{+/ω.[i-1]×1 2 3 4}∂10 20 30 40 ; {+/ω.[(4•edge i-1)]×1 2 3 4}∂10 20 30 40 ; {+/ω.[(4 clamp i-2)]×1 2 3 4}∂10 20 30 40]
⍝ =>
[2 3 4 1 ; 2 3 4 0 ; 6 4 0 0]

⍝ — A selection from a pending reversal reads each item it selects: through rows with a fill, and through rows of a reversal laid out over two axes, where each walk's entry reads backwards from its own far end
v←1+ι200000 ◇ w←1+ι400000 ◇ [+/,(1 200000ρ⌽v).[[0 $n]] ; +/,(2 200000ρ⌽w).[[1 0]] ; +/,(2 200000ρ⌽w).[[1 $n]]]   ⍝ 20000100000 80000200000 20000100000

⍝⍝ Format and execute

⍝ — Decimal formatting rounds halfway cases away from zero
2⍕3.125 ¯3.125 2.675 ¯2.675   ⍝ "3.13 ¯3.13 2.68 ¯2.68"

⍝ — Execute evaluates each string of an array of strings, with a left record applying to each
⍎"1+1" "2×3"   ⍝ 2 6

⍝ —
["a":5] ⍎ "a+1" "a×2"   ⍝ 6 10

⍝ — A string that gives no result contributes `⍬`
⍎"" "2"   ⍝ ⍬ 2

⍝ — An empty array of strings gives an empty result whose fill is `⍬`, as `⍎¨` gives
↑⍎ 0ρ⊂"1"   ⍝ ⍬

⍝ — Execute applies to each row of a character matrix
⍎["1+1"◇"2×3"]   ⍝ 2 6

⍝ — Integer formatting also rounds halves away from zero
0⍕2.5 ¯2.5 1.5 ¯1.5   ⍝ "3 ¯3 2 ¯2"

⍝ — A negative number that rounds to zero keeps its minus sign
2⍕¯0.001 0.001   ⍝ "¯0.00 0.00"

⍝ — A negative precision selects significant digits in exponential notation
¯2⍕3.25 ¯3.25 325 0.0325   ⍝ "3.3ₑ0 ¯3.3ₑ0 3.3ₑ2 3.3ₑ¯2"

⍝ — Matrix formatting aligns exponential fields by column
¯2⍕[3.125 0.002◇1000 20]   ⍝ ⊃"3.1ₑ0 2.0ₑ¯3" "1.0ₑ3 2.0ₑ1 "

⍝ —
⍕¯1E¯100j¯2E¯99   ⍝ "¯1ₑ¯100ⱼ¯2ₑ¯99"

⍝ — Default formatting switches to exponents beyond these magnitude thresholds
⍕1E¯6 1E¯7 1E16 1E17   ⍝ "0.000001 1ₑ¯7 10000000000000000 1ₑ17"

⍝ — Formatting a number produces a character vector
ρ⍕1   ⍝ [1]ₓ

⍝ — A zero-row matrix retains column widths and separators
ρ⍕0 3ρ0   ⍝ [0 5]ₓ

⍝ — A matrix with no columns formats to zero-width rows
ρ⍕3 0ρ0   ⍝ [3 0]ₓ

⍝ — Numbers that share a marked kind display as their literal laid out in rows, with one mark after the brackets, at any rank. A keyed matrix puts the mark in its corner
⎕←2 2ρι4ₓ
⎕←2 2 2ρι8ₓ
⎕←2 2ρ32•float ι4
⎕←"x" "y"(:₁)2 2ρι4ₓ
0
⍝ =>
0ₚ
⍝ ⎕: [0 1\n 2 3]ₓ\n[[0 1\n  2 3]\n [4 5\n  6 7]]ₓ\n[0 1\n 2 3]ₛ\nₓ x y\n  0 1\n  2 3

⍝ — ⍕ writes the same form, keeping a higher rank's leading axes with one bracketed block for each plane
[⍕2 2ρι4ₓ;⍕2 2 2ρι8ₓ;⍕32•float 1 2]   ⍝ [["[0 1  "◇" 2 3]ₓ"] [["[0 1  "◇" 2 3]ₓ"]◇["[4 5  "◇" 6 7]ₓ"]] "[1 2]ₛ"]

⍝ — Fixed-width formatting expands only the trailing dimension
ρ5 2⍕2 3 4ρι24ₓ   ⍝ [2 3 20]ₓ

⍝ — Per-column formats replace overflowing fields with stars
,3 0 6 2⍕[10.1 15◇1001 22.357◇101 1110.1]
" 10 15.00*** 22.36101******"

⍝ — Default matrix formatting aligns decimal points within each column
,⍕[1 12.3◇123 4]   ⍝ "  1 12.3123  4  "

⍝ — Format and execute preserve exact integer and rational domains
⍎⍕1ₓ 1r3   ⍝ 1ₓ 1r3

⍝ —
1⍕1j2
⍝ error: DOMAIN ERROR

⍝ —
¯1 2⍕1
⍝ error: DOMAIN ERROR

⍝ —
⍎1
⍝ error: DOMAIN ERROR

⍝ —
0.5⍕1
⍝ error: DOMAIN ERROR

⍝ —
⍕12.34   ⍝ "12.34"

⍝ —
⍕1ₓ 1r3   ⍝ "1ₓ 1ᵣ3"

⍝ —
⍕⍬   ⍝ ""

⍝ —
4 1⍕1.1 2 ¯4 2.547   ⍝ " 1.1 2.0¯4.0 2.5"

⍝ — Fixed-width fields retain a trailing space when the exponent is short
7 ¯3⍕5 15 155 1555   ⍝ "5.00ₑ0 1.50ₑ1 1.55ₑ2 1.56ₑ3 "

⍝ —
0 2⍕1 2   ⍝ "1.00 2.00"

⍝ —
0 2⍕1r3 2r3   ⍝ "0.33 0.67"

⍝ — Exact big integers format without conversion through float
0 0⍕9223372036854775808ᵣ   ⍝ "9223372036854775808"

⍝ — Requested digits beyond float precision are marked with underscores
0 20⍕÷3   ⍝ "0.3333333333333333____"

⍝ — Execute sees the active local binding without changing the global
a←4
f←{a←10 ◇ ⍎"a+ω"}
b←f3
[b a]   ⍝ 13 4

⍝ — Dyadic execute evaluates text with the keys of a keyed vector as names, beside the caller's names
T←["a":1 "b":2]
c←100
T⍎"a+b+c"   ⍝ 103

⍝ — Assignments in dyadic execute stay local, and the record is unchanged
T←["a":1]
r←T⍎"a←5 ◇ a+1"
[r T.a]   ⍝ 6 1

⍝ — The left argument of execute must be a keyed vector
""⍎"1+2"
⍝ error: DOMAIN ERROR

⍝ — Execute can return a primitive function
g←⍎'+' ◇ 2 g 3   ⍝ 5

⍝ — A final assignment in execute can also return a function
g←⍎"h←+" ◇ 2 g 3   ⍝ 5

⍝ — A dfn can return the function produced by execute
g←{⍎'+'}0 ◇ 2 g 3   ⍝ 5

⍝ — Execute can return a primitive operator
r←⍎'/' ◇ +r 1 2 3   ⍝ 6

⍝ — Execute can return a defined operator
op←⍎"{⍶ ω}" ◇ -op 3   ⍝ ¯3

⍝ — Empty execute produces no value
⍎""   ⍝ {}0

⍝ — A missing execute result cannot be assigned
a←⍎""
⍝ error: VALUE ERROR

⍝ — ⍕ marks each exact number when a big integer keeps the vector mixed
⍕1ₓ 0ₓ ¯2ₓ 9223372036854775808ᵣ   ⍝ "1ₓ 0ₓ ¯2ₓ 9223372036854775808ᵣ"

⍝ — Rationals display in lowest terms, and floats with every digit needed to read back
⍕¨[1ᵣ÷3ᵣ 6ₓ÷3ₓ 1ₓ÷3]   ⍝ "1ᵣ3" "2ₓ" "0.3333333333333333"

⍝⍝ Polynomial representations and derivatives

⍝ — Polynomial coefficients are constant-first
[1 2 3]ₓ⌻[0 1 2]ₓ   ⍝ [1 6 17]ₓ

⍝ polynomial-machine-wrap — Ordinary integer polynomial arithmetic wraps at 64 bits
[0 0 1]ₓ⌻4294967296ₓ   ⍝ 0ₓ

⍝ — Evaluating at an array of points preserves its shape
[1 2 3]ₓ⌻[0 1◇2 3]ₓ   ⍝ [1 6◇17 34]ₓ

⍝ — Evaluate the factored form 2(x-1)(x-3)
[2ₓ [1 3]ₓ]⌻[0 1 2 3]ₓ   ⍝ [6 0 ¯2 0]ₓ

⍝ — Convert multiplier and roots to constant-first coefficients
⌻⁻[2ₓ [1 3]ₓ]   ⍝ [6 ¯8 2]ₓ

⍝ — Enclosed roots imply a leading coefficient of one
⌻⁻⊂[1 3]ₓ   ⍝ [3 ¯4 1]ₓ

⍝ — Convert an exponent table for x⁵-1, filling missing degrees with zero
⌻⁻⊂[1 5◇¯1 0]ₓ   ⍝ [¯1 0 0 0 0 1]ₓ

⍝ — Fractional exponents evaluate numerically even with exact input
[2ₓ 1r2◇3ₓ 1r4]ˢ⌻16ₓ   ⍝ 14

⍝ — Evaluate a two-variable exponent table at an enclosed coordinate vector
[¯1 2 1◇1 1 1◇2 1 2◇3 0 2]ˢ⌻⊂2.5 ¯1   ⍝ 11.75

⍝ — Empty exact evaluation points retain an exact prototype
[1 2]ₓ⌻0ρ0ₓ   ⍝ ⍬ₓ

⍝ — Each polynomial row pairs with one evaluation point by frame
[1 2 3◇4 5 6]ₓ⌻[1 2]ₓ   ⍝ [6 38]ₓ

⍝ —
5ₓ⌻2ₓ   ⍝ 5ₓ

⍝ —
[0 0]ₓ⌻2ₓ   ⍝ 0ₓ

⍝ — A multiplier with no roots is a constant polynomial
⌻⁻[2ₓ 0ρ0ₓ]   ⍝ [2]ₓ

⍝ — Differentiate the bound polynomial evaluator
f←[1 2 3]ₓ↣⌻ ◇ f∂2ₓ   ⍝ 14

⍝ — Repeated differentiation gives the second derivative
f←[1 2 3]ₓ↣⌻ ◇ f∂∂2ₓ   ⍝ 6

⍝ — Differentiating beyond the polynomial's degree gives zero
f←[1 2 3]ₓ↣⌻ ◇ f∂∂∂2ₓ   ⍝ 0

⍝ polynomial-zero-boundary — Higher derivatives at zero follow the polynomial, without division by the point
f←[1 2 3]↣⌻ ◇ f∂∂0   ⍝ 6

⍝ polynomial-root-boundary — Higher derivatives of a factored polynomial remain defined at a root
f←[2 [1 3]]↣⌻ ◇ f∂∂1   ⍝ 4

⍝ polynomial-zero-coefficient — A zero coefficient does not evaluate a negative power at zero
f←[0 ¯1◇1 0]ˢ↣⌻ ◇ f∂0   ⍝ 0

⍝ power-opaque-zero — An exponent supplied as data retains higher derivatives at zero
exponent←2 ◇ f←{ω*exponent} ◇ f∂∂0   ⍝ 2

⍝ power-mixed-zero-exponent — A zero exponent keeps the nonzero base in mixed partials
{exponent←ω ◇ {ω*exponent}∂2}∂0   ⍝ 0.5

⍝ polynomial-power-table-zero — A power table uses the same higher derivative at zero
f←[1 2◇]ˢ↣⌻ ◇ f∂∂0   ⍝ 2

⍝ — A vector of points gives the Jacobian, which is diagonal
f←[1 2 3]ₓ↣⌻ ◇ f∂ [1 2]ₓ   ⍝ [8 0◇0 14]

⍝ — Differentiate directly from the factored representation
f←[2ₓ [1 3]ₓ]↣⌻ ◇ f∂2ₓ   ⍝ 0

⍝ — A multivariate gradient retains the coordinate enclosure
f←⊂[1 2 0◇1 0 2]ₓ ↣⌻ ◇ f∂⊂[3 4]ₓ   ⍝ ⊂[6 8]

⍝ — The left argument passes to the function, and ∂ differentiates with respect to the right
3 {α×ω×ω}∂ 2   ⍝ 12

⍝ ad-dynamic-input-map — A dynamic square root differentiates without inspecting its tangent values
{+/√ω}∂1 4   ⍝ 0.5 0.25

⍝ ad-structural-parameter-read — Scalar kind probes are not selectors; a bound circular code reads its actual value
c←1 ◇ [√∂4;⊛∂2;(c↣○)∂0]   ⍝ 0.25 0.5 1

⍝ ad-opaque-invocation — Caller data stay opaque; body literals remain constants
f←√ ◇ a←4
[f∂4;√∂a;√∂(1+3);{ω×√4}∂0]   ⍝ 0.25 0.25 0.25 2

⍝ ad-opaque-invocation-replay — A forced scalar derivative replays with the same literal
s←•json⁻ √∂4 ◇ √∂4   ⍝ 0.25

⍝ ad-pending-input-refill — Serializing two gradients warms the graph before the input length changes
sq←{+/⊼ω}
s←•json⁻ sq∂1 2 3 ◇ s←•json⁻ sq∂4 5 6 ◇ sq∂4 5 6 7   ⍝ 8 10 12 14

⍝ — A shared unit coordinate sums the partial derivatives
f←⊂[1 2 0◇1 0 2]ₓ ↣⌻ ◇ f∂3ₓ   ⍝ 12

⍝ — Two polynomials give one derivative each
f←[1 2◇3 4]ₓ↣⌻ ◇ f∂ 3ₓ   ⍝ [2 4]

⍝ — Assigning f∂ attaches a hand-written JVP rule, which the derivative calls with `α` as the direction
r←{ω×ω} ◇ r∂←{α×2×ω} ◇ r∂3   ⍝ 6

⍝ — Inside another function, an attached rule gives the call's derivative
r←{ω×ω} ◇ r∂←{α×7} ◇ {1+r ω}∂3   ⍝ 7

⍝ mark-inverse-rule — A mark keeps an inverse function's attached derivative
r←*⁻ ◇ r∂←{α×7} ◇ rₐ∂3   ⍝ 7

⍝ — A function with an attached derivative applies the function itself
r←{ω×ω} ◇ r∂←{α×2×ω} ◇ r 3   ⍝ 9

⍝ — A rule that passes its direction through gives the argument's kind, not the body's derivative of 0
ste←{⌊ω} ◇ ste∂←{α} ◇ [{+/ste ω}∂1.5 2.5 3.5; {×/ste¨ω}∂2 3; {|ste ω}∂¯2.5; {(ste ω)÷2ₓ}∂5.5]   ⍝ [1 1 1;3 2;¯1;0]

⍝ — Each keeps an attached rule, whether `∂` is outside the map or inside it
ste←{⌊ω}
ste∂←{α}
v←1.5 2.5 3.5 4.5
[{+/ste¨ω}∂ v; {ste∂ω}¨ v]
⍝ =>
[1 1 1 1; 1 1 1 1]

⍝ — Rank keeps an attached rule, whether `∂` is outside the map or inside it
ste←{⌊ω}
ste∂←{α}
m←[1.5 2.5◇3.5 4.5]
[{+/,ste⍤0ω}∂ m; {ste∂ω}⍤0 m]
⍝ =>
[[1 1◇1 1] [1 1◇1 1]]

⍝ — A stencil keeps an attached rule, whether `∂` is outside the map or inside it. Outside, each item's gradient counts the windows that hold it
ste←{⌊ω}
ste∂←{α}
v←1.5 2.5 3.5 4.5
[{+/({+/ste ω}⌺3)ω}∂ v; {{+/ste ω}∂ω}⌺3 v]
⍝ =>
[2 3 3 2; [1 1 1◇1 1 1◇1 1 1◇1 1 1]]

⍝ — The attached derivative replaces the polynomial's own
f←[1 2 3]ₓ↣⌻ ◇ f∂←{α×[0 0 5]ₓ⌻ω} ◇ f∂3ₓ   ⍝ 45

⍝ — A higher order differentiates the attached derivative
f←[1 2 3]ₓ↣⌻ ◇ f∂←{α×[0 0 5]ₓ⌻ω} ◇ f∂∂3ₓ   ⍝ 30

⍝ — The inverse inverts the function, not its derivative
k←3× ◇ k∂←{3×α} ◇ k⁻ 6   ⍝ 2

⍝ — A rule describes a function of one argument, so ∂ through a call with two gives an error
r←{ω×ω} ◇ r∂←{α×2×ω} ◇ 10 r∂ 3
⍝ error: DOMAIN ERROR

⍝ — The same holds for a call with two arguments inside other code that ∂ differentiates
r←{ω×ω} ◇ r∂←{α×2×ω} ◇ {10 r ω}∂ 3
⍝ error: DOMAIN ERROR

⍝ — A call with two arguments runs as usual where ∂ needs no derivative through it
r←{ω×ω} ◇ r∂←{α×2×ω} ◇ [10 r 3; {(10 r 3)+ω}∂ 2]   ⍝ [9; 1]

⍝ — Binding the left argument first gives a function of one argument, which can take a rule
r←{ω×ω}
bound←10↣r
bound∂←{α×2×ω}
bound∂3
⍝ =>
6

⍝ — A derivative must be a function
f←{ω×ω} ◇ f∂←3
⍝ error: DOMAIN ERROR

⍝ — A rule gives a result of its function's shape: `α[⍋ω]` is a strand of two items, not a selection
g←{⍋ω} ◇ g∂←{α[⍋ω]} ◇ {+/g ω}∂ 1 2 3
⍝ error: LENGTH ERROR

⍝ — A dfn differentiates through the primitives it calls
{ω×ω}∂3   ⍝ 6

⍝ — Third derivatives nest three levels of ∂
{ω×ω×ω}∂∂∂2   ⍝ 6

⍝ — Nested ∂ gives a mixed second derivative once
{ω₀×ω₁}∂∂ 2 3   ⍝ [0 1◇1 0]

⍝ — Nested ∂ takes rationals, and numbers that mix exact and approximate kinds
[{+/ω×ω}∂∂ [1r2 1r3]; {+/ω×ω}∂∂ [1ₓ 2]]   ⍝ [[2 0◇0 2]; [2 0◇0 2]]

⍝ — A Hessian–vector product differentiates a gradient along a direction
x←1 2
v←1 0
rosen←{[x y]←ω ◇ ⊼1-x + 100×⊼y-⊼x}
{rosen∂ x+ω×v}∂0
⍝ =>
402 ¯400

⍝ — With more than one number, ∂ runs the function once and transposes its record: a gradient
{+/ω×ω}∂ 1 2 3   ⍝ 2 4 6

⍝ — A list of results needs a number argument, as a nested result does
{[ω ; 1]}∂ 1 2 3
⍝ error: DOMAIN ERROR

⍝ — Reverse over reverse gives a Hessian
rosen←{[x y]←ω ◇ ⊼1-x + 100×⊼y-⊼x} ◇ {rosen∂ ω}∂ 1 2   ⍝ [402 ¯400◇¯400 200]

⍝ — Reverse over reverse moves items and folds them: the Hessian of +/ω×⌽ω is 2 on the anti-diagonal
{{+/ω×⌽ω}∂ ω}∂ 1 2 3   ⍝ [0 0 2◇0 2 0◇2 0 0]

⍝ — Reverse over reverse through a product: the Hessian of ω+.×m+.×ω is m plus its transpose
m←[3 3]ρι9 ◇ {ω+.×m+.×ω}∂∂ 1 2 3   ⍝ [0 4 8◇4 8 12◇8 12 16]

⍝ — An outer dual can be the coefficient of an inner record: the gradient of +/ω×x is x, whose derivative is the identity
{x←ω ◇ {+/ω×x}∂ ω}∂ 1 2   ⍝ [1 0◇0 1]

⍝ — A Jacobian with no more results than numbers transposes the record once, mapped over a unit cotangent for each result
cart←{[r t]←ω ◇ [r×2○t; r×1○t]} ◇ (cart∂ 2 0.5) - [2○0.5 ¯2×1○0.5◇1○0.5 2×2○0.5]   ⍝ [0 0◇0 0]

⍝ — A Jacobian with more results than numbers substitutes into the record once, mapped over a unit seed for each number
{(ω×ω),+/ω}∂ 1 2   ⍝ [2 0◇0 4◇1 1]

⍝ — A gradient over a nested argument has its structure
p←[1 2;3] ◇ {+/ω₀×ω₁}∂ p   ⍝ [[3 3] 3]

⍝ — A gradient keeps its argument's keys
{+/ω×ω}∂ "a" "b":3 4   ⍝ ["a":6 "b":8]

⍝ — Integer arguments give float gradients
{+/ω×ω}∂ [1 2 3]ₓ   ⍝ 2 4 6

⍝ — Copies transpose to sums: fill, rotation, replication and windows
[{+/3↑ω}∂ 1 2;{+/2⌽ω×ι3ₓ}∂ 1 2 3;{+/2 0 3#ω}∂ 1 2 3;{+/,2↕ω}∂ 1 2 3]   ⍝ [1 1;0 1 2;2 0 3;1 2 1]

⍝ — Each kind of copy transposes to its adjoint: the dot product of a copy with y equals the dot product of its argument with its gradient against y
dot←{f←⍶ ◇ r←f ω ◇ y←(ρr)ρ1+ι≢,r ◇ (+/,y×r)=+/,ω×({+/,y×(f ω)}∂ ω)}
x←4 6ρι24ₓ
∧/[⌽dot x;(1⌽)dot x;⌽₀dot x;(2 3↑)dot x;(¯1 ¯2↓)dot x;(5 8↑)dot x;⍉dot x;(0 0⍉)dot x;(2 3↕)dot x;(¯3 ¯3↕)dot x;([[2 2]◇[2 2]]↕)dot x;(2 0 1 3#)dot x;{ω,ω}dot x;{+/2↕ω}dot x;{ω+⊗0 0}dot x;{0 0+⊗ω}dot x;{⌽⍉ω}dot x;{2 2↕1↓ω}dot x;{1⌽2↓ω}dot x;{8↑¯7↑ω}dot x;([: [5 0 3]]⌷)dot x;([[2]]⌷)dot x;{[[3]◇[2]]↕,ω}dot x;(3 5↕)dot x;([[2 2]◇[2 2]]↕)dot 0.5×x]
⍝ =>
$t

⍝ — Under and selective assignment transpose through what they write
[{+/(10×)@0 2(ω)}∂ 1 2 3;{x←ω ◇ x₁←0 ◇ +/x×x}∂ 1 2 3]   ⍝ [10 1 10;2 0 6]

⍝ — Folds, scans and products have rules that transpose
[{+/+\ω}∂ 1 2 3;{×/ω}∂ 2 3 4;{⌈/ω}∂ 3 1 4;{+/(2 2ρω)+.×1 2}∂ 1 2 3 4]   ⍝ [3 2 1;12 8 6;0 0 1;1 2 1 2]

⍝ — The function runs once, so a random draw is the same for every result
j←{ω×¿0}∂ 1 2 ◇ (0 0⌷j)=1 1⌷j   ⍝ $t

⍝ — Catenating a number dual keeps its tangent
{x←1 2×ω ◇ +/x,+/x}∂ 1   ⍝ 6

⍝ — ∂ strips its tangents from a value that its function wrote to an outer name
s←0
f←{s+←ω×2 ◇ ω×ω}
_←f∂3
s×10
⍝ =>
60

⍝ ad-written-binding-lifetime — A written value keeps its tangent inside the call, then escapes without it
s←0 ◇ f←{s+←2×ω ◇ s×s} ◇ [f∂3 ; s ; (•storage s).active]   ⍝ [24;6;0ₓ]

⍝ — ∂ also strips its tangents from an outer array that its function changed by selective assignment or by appending in place
c←0 0
a←⍬
f←{([[0]]⌷c)←ω ◇ a,←ω ◇ ω×2}
_←f∂3
(•storage c).active (•storage a).active   ⍝ [0 0]ₓ

⍝ — Selective assignment accumulates a tangent in the kind that both tangents join to, as a cotangent sums, and as the transposed Jacobian's column gives it
f←{z←ω+[1 2 3]ₓ ◇ [[0 1]]⌷z +←ω×0.5 ◇ z} ◇ d←f∂2ₓ ◇ [d ; (•storage d).kind]   ⍝ [[1.5 1.5 1] "float64"]

⍝ — A power count reads its primal, so the count takes no derivative
{(ω×)⍣ω 1}∂ 3   ⍝ 27

⍝ derivative-loop-count — A fixed-count Power's gradient matches explicit calls on an array and on an atom
h←{ω×ω×0.5}
f←{+/h⍣3⁝ω}
g←{+/ h h h ω}
x←1.5 2
[1e¯12>⌈/|(f∂x)-g∂x ; 1e¯12>|(f∂1.5)-g∂1.5]
⍝ =>
$t $t

⍝ derivative-loop-fixed — A Power with an undifferentiated fixed left argument has the gradient of explicit body calls
f←{+/0.5{α×ω×ω}⍣3⁝ω}
h←{0.5×ω×ω}
g←{+/ h h h ω}
x←1.5 2
1e¯12>⌈/|(f∂x)-g∂x
⍝ =>
$t

⍝ derivative-loop-jacobian — Power's Jacobian matches explicit calls for an output larger than its input
h←{ω×ω×0.5}
f←{a←h⍣3⁝ω ◇ a,a×2}
g←{a←h h h ω ◇ a,a×2}
x←1.5 2
[ρf∂x ; 1e¯12>⌈/,|(f∂x)-g∂x]
⍝ =>
[4 2]ₓ $t

⍝ derivative-loop-counts — Gradients of Power histories match explicit states, including repeated counts and count 0
h←{ω×ω×0.5}
x←1.5 2
f←{+/+/¨h⍣(ι4)⁝ω}
g←{a←h ω ◇ b←h a ◇ c←h b ◇ +/ω+a+b+c}
p←{+/+/¨h⍣[2 2 3]⁝ω}
q←{a←h ω ◇ b←h a ◇ c←h b ◇ +/b+b+c}
r←{+/+/¨h⍣[0 2]⁝ω}
s←{a←h ω ◇ b←h a ◇ +/ω+b}
[1e¯12>⌈/|(f∂x)-g∂x ; 1e¯12>⌈/|(p∂x)-q∂x ; 1e¯12>⌈/|(r∂x)-s∂x]
⍝ =>
$t $t $t

⍝ derivative-loop-counts-jacobian — A Power history's Jacobian matches the requested explicit states
h←{ω×ω×0.5}
x←1.5 2
f←{⊃h⍣[1 3]⁝ω}
g←{a←h ω ◇ c←h h a ◇ ⊃[a ; c]}
[ρf∂x ; 1e¯12>⌈/,|(f∂x)-g∂x]
⍝ =>
[2 2 2]ₓ $t

⍝ derivative-loop-converge — Newton iteration for √2 loses dependence on its start as it converges
f←{+/{(ω+2÷ω)÷2}⍣∞⁝ω} ◇ 1e¯6>⌈/|f∂2 3   ⍝ $t

⍝ derivative-loop-predicate — Halving until every item is below 1e¯3 has the gradient of ten halvings
h←{ω×0.5}
f←{+/h⍣{1e¯3>⌈/|α}ˢ⁝ω}
g←{+/h⍣10⁝ω}
x←1 0.5
1e¯12>⌈/|(f∂x)-g∂x
⍝ =>
$t

⍝ derivative-loop-predicate-jacobian — A predicate-controlled Power's Jacobians match explicit calls for outputs of different sizes
h←{ω×0.5}
f←{h⍣{1e¯3>⌈/|α}ˢ⁝ω}
g←{h⍣10⁝ω}
p←{a←f ω ◇ a,a×2}
q←{a←g ω ◇ a,a×2}
x←1 0.5
[1e¯12>⌈/,|(f∂x)-g∂x ; ρp∂x ; 1e¯12>⌈/,|(p∂x)-q∂x]
⍝ =>
$t [4 2]ₓ $t

⍝ derivative-loop-fixed-predicate — Multiplying by a differentiated fixed left argument until every item is below 1e¯3 has the gradient of ten steps
h←{α×ω}
x←0.5 0.5
f←{+/ωh⍣{1e¯3>⌈/|α}ˢ⁝1 1}
g←{+/ωh⍣10⁝1 1}
1e¯12>⌈/|(f∂x)-g∂x
⍝ =>
$t

⍝ derivative-loop-fixed-jacobian — Power's Jacobians include a differentiated fixed left argument for outputs of different sizes
h←{α×ω}
x←1.5 2
f←{ωh⍣3⁝1 2}
g←{a←ω ◇ a h a h a h 1 2}
p←{a←f ω ◇ a,a×2}
q←{a←g ω ◇ a,a×2}
[1e¯12>⌈/,|(f∂x)-g∂x ; ρp∂x ; 1e¯12>⌈/,|(p∂x)-q∂x]
⍝ =>
$t [4 2]ₓ $t

⍝ derivative-loop-nested-predicate — A predicate loop inside a nested `∂` picks with `⌈/` by the values beneath both calls' duals. Squaring and halving from 0.5 0.6 until every item is under 1e¯3 takes 3 steps.
h←{ω×ω×0.5}
f←{+/h⍣{1e¯3>⌈/|α}ˢ⁝ω}
g←{+/h⍣3⁝ω}
x←0.5 0.6
1e¯12>⌈/|({+/f∂ω}∂x)-{+/g∂ω}∂x
⍝ =>
$t

⍝ derivative-loop-free — Power differentiates both its start and a captured value
{v←ω ◇ +/{ω×v}⍣3⁝ω}∂ 1 2   ⍝ 4 32

⍝ — A unit selector reads its primal to pick a case
{ω⍚[{ω×ω} {ω×ω×ω}] ω}∂ 1   ⍝ 3

⍝ — A predicate reads its primal to pick a body, so it takes no derivative
{(0×ω)?1;ω×3}∂ 2   ⍝ 3

⍝ — A cell rank reads its primal, so a dual ∞ is ∞
{(+/⍤ω)[1 2 3◇4 5 6]}∂ ∞   ⍝ 0 0

⍝ — An index selector reads its primal, so a dual ∞ selects every remaining axis
{+/ω⌷10 20 30}∂ ∞   ⍝ 0

⍝ — A position reads its primal, so a selection by ⌷, dot selection or pick takes no derivative from it
{ω×(ω⌷10 20 30)+((10 20 30).[ω])+[ω]⊃10 20 30}∂ 1   ⍝ 60

⍝ — A count reads its primal, so take, drop, rotate, reshape, replicate and windows take no derivative from it
v←1 2 3 4 ◇ {ω×+/(ω↑v),(ω↓v),(ω⌽v),(ωρv),(ω#v),,ω↕v}∂ 2   ⍝ 58

⍝ — Display shows a dual as its primal, with the primal's width marker
{⎕←ω ◇ ω×ω}∂ 1.5ₛ
3ₛ
⍝ ⎕: 1.5ₛ

⍝ — Display rounds a dual as it rounds its primal
{⎕←ω+0.2 ◇ ω}∂ 0.1
1
⍝ ⎕: 0.3

⍝ ad-output-result — Output returns its differentiated input without printing its tangent
{⎕←ω×ω}∂3
6
⍝ ⎕: 9

⍝ — •storage reads a dual's view flag from its primal, as it reads the dual's kind and pending flag
m←[1 2◇3 4] ◇ {⎕←(•storage ω).view ◇ +/ω}∂ ,m
1 1 1 1
⍝ ⎕: $t

⍝ — A machine integer argument gives a float derivative
{ω×ω}∂3ₓ   ⍝ 6

⍝ — A rational argument gives a float derivative
{ω×ω}∂2ᵣ3   ⍝ 4÷3

⍝ — A 32-bit argument gives a 32-bit derivative
{ω×ω}∂3ₛ   ⍝ 6ₛ

⍝ — An argument of integers that wrap gives float derivatives, in forward mode, in reverse mode and in a map: the derivative of `-ω` at a fixed byte is ¯1, not 255
[{-ω}∂3ₓ₁ ; {+/-ω}∂[2 3]ₓ₁ ; {!ω}∂6ₓ₁ ; {ω*3ₓ₁}∂2ₓ₁ ; {ω*2}∂¨[2 3]ₓ₁]   ⍝ [¯1ₛ ; [¯1 ¯1]ₛ ; 1348.4048ₛ ; 12ₛ ; [4 6]ₛ]

⍝ — Those floats have the width that `÷ₐ` gives the argument's integers: 32 bits for `u8` and `i16`, and 64 for `i32` and `i64`
•float¨[{ω}∂3ₓ₁ ; {ω}∂3ₓ₂ ; {ω}∂3ₓ₄ ; {ω}∂3ₓ₈ ; {+/ω×ω}∂[2 3]ₓ₄]   ⍝ [32 32 64 64 64]ₓ

⍝ — Under with a predicate differentiates through the selection
{+/(2×)@[0<] ω}∂ ¯1 2 3   ⍝ 1 2 2

⍝ — Under with positions differentiates through the selection
{+/(2×)@[1 2] ω}∂ 5 5 5   ⍝ 1 2 2

⍝ — Selective assignment keeps the tangent of the value it writes
{x←ω ◇ x₁←10×x₁ ◇ +/x}∂ 1 2 3   ⍝ 1 10 1

⍝ — A keyed argument gives a keyed gradient
{+/ω×ω}∂ "a" "b":1 2   ⍝ ["a":2 "b":4]

⍝ — A record argument gives a record gradient
p←["a":1 "b":2] ◇ {(ω.a)×ω.b}∂ p   ⍝ ["a":2 "b":1]

⍝ — Arithmetic pairs named axes, and each gradient sums back over the axes its argument lacks
a←["i":2]ρ1 2.0 ◇ b←["j":3]ρ0.5 1 1.5 ◇ [{+/,a×ω}∂b; {+/,ω×b}∂a; {+/,a+ω}∂b]   ⍝ [["j":3]ρ3 3 3; ["i":2]ρ3 3; ["j":3]ρ2 2 2]

⍝ — A shared named axis pairs, and the gradient sums over the other argument's own axis
q←["i":2 "d":3]ρι6ₓ ◇ k←["j":4 "d":3]ρι12ₓ ◇ {+/, ω×k}∂q   ⍝ ["i":2 "d":3]ρ[18 22 26]

⍝ — Folds along named axes, one or several, and along a middle axis, have rules
x←["i":2 "j":3]ρ[1 5 3 4 2 6]ₓ
[{+/⍠"i" "j" ω×ω}∂x; {+/⌈/⍠"i" ω}∂x; {+/, ⌈/₁ω}∂ 2 3 2ρ[7 1 3 9 2 2 8 0 5 4 6 6]ₓ]
⍝ =>
[["i":2 "j":3]ρ[2 10 6 8 4 12]; ["i":2 "j":3]ρ[0 1 0 1 0 1]; 2 3 2ρ[1 0 0 1 0 0 1 0 0 0 0 1]]

⍝ — Rank and Each with dfn operands transpose through each call
[{+/,({(+/ω)×ω}⍤1)ω}∂ [1 2◇3 4]; {+/{ω×ω}¨ω}∂ 1 2 3]   ⍝ [[6 6◇14 14]; 2 4 6]

⍝ — A transpose's transpose reads the cotangent transposed, and a gradient over a nested argument keeps its nesting
[{+/,(⍉ω)×ω}∂ [1 2◇3 4]; {+/(ω₀)×ω₁}∂ [2;3 4]]   ⍝ [[2 6◇4 8]; [7; 2 2]]

⍝ — A gradient through a tangent that holds an active item beside a constant one keeps the constant's tangent as zeros
[{+/↑{ω}¨[ω 1]}∂ 1 2 3; {+/∊{ω}¨[ω 1]}∂ 1 2 3]   ⍝ [1 1 1; 1 1 1]

⍝ — A result built only from a partition's empty parts has an empty Jacobian
ρ{+/,2⊂ω}∂ 1.5 2.5 3.5   ⍝ [0 3]ₓ

⍝ — A dual atom that a ravel or an enclosure leaves inside a plain array stays active beside a dual, in forward and in reverse mode
[{(,ω)+(,ω)+,ω}∂ 2; {+/⊃(⊂,ω)+(⊂,ω)+⊂,ω}∂ 1.5; {+/,,¨ω}∂ 1 2 3; {+/,⊂¨ω}∂ 1 2 3]   ⍝ [[3]; 3; 1 3ρ1; 1 1 1]

⍝ — An inner ∂ whose function closes over the outer argument differentiates through ⊥
x←1.5 2.5 3.5 ◇ {y←ω ◇ {+/,y⊥ω}∂ 2.5}∂ x   ⍝ 0 3.5 3.5

⍝ — A gradient through an empty selection of the argument is zeros
{+/,∩ω}∂ 1.5 2.5 3.5   ⍝ 0 0 0

⍝ — Rank over cells whose results are empty gives a gradient of zeros
{m←3 3ρω ◇ +/,{0↑ω}⍤1m}∂ 1.5 2.5 3.5   ⍝ 0 0 0

⍝ — An inner ∂ whose derivative doesn't depend on the outer argument it closes over gives a gradient of zeros
{y←ω ◇ +/,{+/,y,ω}∂2.5}∂ 1.5 2.5 3.5   ⍝ 0 0 0

⍝ — A 32-bit argument gives a 32-bit gradient through a reversal
{+/⌽ω×ω}∂ 32•float 1 2 3   ⍝ [2 4 6]ₛ

⍝ — A gradient with respect to coefficients pairs each polynomial with its point, as ⌻ does
[{+/ω⌻2}∂ [1 2◇3 4]; {+/,ω⌻1 2}∂ [1 2◇3 4]; {+/,ω⌻[1 2◇3 4]}∂ 1 2]   ⍝ [[1 2◇1 2]; [1 1◇1 2]; 4 10]

⍝ — Scans by × have zero-safe rules, and scans by ⌈ and ⌊ follow the item that gives each running extreme, the earlier of any ties
[{+/×\ω}∂ 1 2 3; {+/×\ω}∂ 1 0 3; {+/⌈\ω}∂ 1 3 2 3; {+/⌊\ω}∂ 3 1 2 0; {×\1 2 3×ω}∂ 1]   ⍝ [9 4 2; 1 4 0; 1 3 0 0; 1 2 0 1; 1 4 18]

⍝ — Scans along a matrix's axes follow the same rules in each lane: a tie keeps the earlier item, and a running product is zero-safe
[{+/,⌈⍀ω}∂ [1 3◇2 1◇2 4]; {+/,×⍀ω}∂ [1 2◇3 4]; {+/,×⍀ω}∂ [0 2◇3 0]; {+/,⌊\ω}∂ [3 1 2◇0 5 0]]   ⍝ [[1 2◇2 0◇0 1]; [4 5◇1 2]; [4 1◇0 2]; [1 2 0◇3 0 0]]

⍝ — A large argument takes one pass, with whole-array tangents
x←0.001×ι200000ₓ ◇ ({1○x+ω}∂0)≡2○x   ⍝ $t

⍝ — A running sum's Jacobian is lower triangular
{+\ω}∂ 1 2 3   ⍝ [1 0 0◇1 1 0◇1 1 1]

⍝ — An inner product's tangent comes from the product rule
m←[1 2◇3 4] ◇ {+/,m+.×ω}∂ 1 1   ⍝ 4 6

⍝ — `+.×` repeats a scalar factor along the axis it contracts, and the gradient sums back over the repeats, on either side and on stacks
m←3 4ρ0.5×ι12 ◇ w←2 3 4ρ0.5×ι24 ◇ [{+/,(+/ω)+.×m}∂ 1 2 3;{+/,m+.×+/ω}∂ 1 2 3;{+/,(+/ω)(+.×⍤2)w}∂ 1 2 3]   ⍝ [33 33 33;33 33 33;138 138 138]

⍝ — An outer product's arguments broadcast before the pervasive rule applies
{+/,ω×⊗ω}∂ 1 2   ⍝ 6 6

⍝ — The polar-to-Cartesian Jacobian has determinant r
cart←{[r t]←ω ◇ [r×2○t; r×1○t]} ◇ -.×cart∂ 2 0.5   ⍝ 2

⍝ — A product's tangent at a zero item is the product of the others
{×/ω}∂ 2 0 4   ⍝ 0 8 0

⍝ — A product along the first axis differentiates each column
{×⌿ω}∂ [2 3◇4 5]   ⍝ [2 2 2]ρ4 0 2 0 0 5 0 3

⍝ — A maximum's tangent is the tangent of its first largest item
{⌈/ω}∂ 1 5 5 2   ⍝ 0 1 0 0

⍝ — In a map over rows, each row's maximum and running maximum take their tangents from that row's own items, whether the map batches or not
M←[3 1 4◇1 5 9◇2 6 5◇7 7 1] ◇ [{{⌈/ω}∂ω}⍤1 M; {{+/⌈\ω}∂ω}⍤1 M; {⌈/ω}∂ 1ₓ 2.5 7ₓ]   ⍝ [[0 0 1◇0 0 1◇0 1 0◇1 0 0]; [2 0 1◇1 1 1◇1 2 0◇3 0 0]; 0 0 1]

⍝ — A row that `↓` gives, read at an offset into its matrix, takes its maximum's and running maximum's tangents from its own items, not from the matrix's first row
r←↓[3 1 4◇5 9 2] ◇ [{+/⌈/ω}∂ ↑1↓r ; {+/⌈\ω}∂ ↑1↓r]   ⍝ [0 1 0 ; 1 2 0]

⍝ — A gather by positions that the trace computes, paired with another part by axis name, pairs them by name when its recorded step runs, on the call that traces and on the replay
E←0.5×[4 5]ρι20
I←[2 3]ρ2 0 3 1 1 2
f←{ids←α ◇ [[b t] d]←•index[ρids ; ≢⍉ω] ◇ ω.[ids.[b t] d]}
X←0 1 3 2 4⍉(I=⊗ι4)×⊗=⊗⍨ι5
[X≡(I f∂ E) ; X≡(I f∂ E)]
⍝ =>
$t $t

⍝ — A minimum along the first axis takes each column's smallest item
{⌊⌿ω}∂ [1 5◇4 2]   ⍝ [2 2 2]ρ1 0 0 0 0 0 0 1

⍝ — Folds by - and ÷ trace through the rules of folds by + and ×, a lane with a zero item included, and give what ∂ gives by calling - or ÷ on each item. A fold by a comparison or by ∨ has no tangent
⍝⍝⍝ route trace
⍝⍝⍝ gap stopped "a result whose type depends on values": dynamic kinds stop the traces of ÷/ and ∨/ at a result whose type its values decide (Jeremy, 26 October 2026); static.bpl checks that they trace under static kinds
[{-/ω}∂1 2 3 4.5 ; {÷/ω}∂2 4 1 8 ; {÷/ω}∂0 4 1 8 ; {</ω}∂1 2 3 ; {∨/ω}∂1 2 3.5 ; {-⌿ω}∂2 2ρ1 2 3 4.5]
⍝ =>
[1 ¯1 1 ¯1 ; 0.03125 ¯0.015625 0.0625 ¯0.0078125 ; 0.03125 0 0 0 ; 0 0 0 ; 0 0 0 ; [2 2 2]ρ1 0 ¯1 0 0 1 0 ¯1]

⍝ — Under dynamic kinds, ranges settle the type of an inverse sine whose argument lies from ¯1 to 1, so its gradient traces
⍝⍝⍝ route trace
{+/1○⁻0.5×1○ω}∂0.1 0.2   ⍝ 0.4981230507594946 0.4924690006744106

⍝ — An inverse's tangent is -R+.×tA+.×R, floating even for an exact argument, and nested ∂ differentiates it again
[{⌹ω}∂ 2; {⌹ω}∂ 2ₓ; {⌹ω}∂∂ 2]   ⍝ [¯0.25; ¯0.25; 0.25]

⍝ — Monadic -.× and ⌹ differentiate at an invertible matrix
[{-.×ω}∂ [1 2◇3 4]; {+/,⌹ω}∂ [2 1◇1 3]]   ⍝ [[4 ¯3◇¯2 1]; -[4 2◇2 1]÷25]

⍝ — B⌹A is linear in B for any A, including the least-squares solution of a tall A
[{ω⌹[2 1◇1 3]}∂ 1 2; {ω⌹[1 0◇0 1◇1 1]}∂ 3 3 3]   ⍝ [[3 ¯1◇¯1 2]÷5; [2 ¯1 1◇¯1 2 1]÷3]

⍝ — ⌹ under Rank differentiates each matrix of a stack
{+/,⌹⍤2ω}∂ [2 2 2]ρ2 1 1 3 4 1 1 2   ⍝ [2 2 2]ρ(-4 2 2 1÷25),-1 3 3 9÷49

⍝ — A matrix whose pivot falls under rustymath's cutoff has no derivative of its inverse
{⌹ω}∂ [1 2◇3 6+1e¯15]
⍝ error: UNSUPPORTED

⍝ — ⊥ differentiates digits and bases, preserving float width, keys and shape guards
basic←[{10⊥ω}∂ 1 2 3; {24 60 60⊥ω}∂ 1 2 3; {ω⊥1 2 3}∂ 10; {ω⊥1 2 3}∂ 24 60 60; {⊥ω}∂ 1 0 1; {10 10 10⊥ω}∂ 2]
d←{10ₛ⊥ω}∂[1 2 3]ₛ ◇ e←{⊥ω}∂[1 0 1]ₛ
b←["a":10 "b":10 "c":10] ◇ v←["c":3 "a":1 "b":2]
g←{2⊥ω}∂ ◇ replay←[g 1 2;g 1 2 3;g 1 2 3 4;g 3 4]
[basic;d;e;[(•storage d).kind;(•storage e).kind];[{⊥ω}∂⍬;{⍬⊥ω}∂2;{10 10 10⊥ω}∂2ˢ];{b⊥ω}∂v;replay;{"LENGTH"::1 ◇ {["a":10]⊥ω}∂v ◇ 0}0]
⍝ =>
[[100 10 1;3600 60 1;22;0 60 62;4 2 1;111];[100 10 1]ₛ;[4 2 1]ₛ;["float32" "float32"];[⍬;0;⊂111];["c":1 "a":100 "b":10];[2 1;4 2 1;8 4 2 1;2 1];1]

⍝ — ⊥ under Rank differentiates each cell, monadic, with a base, or with its base bound
[{+/,⊥⍤1[3 3]ρω}∂ ι9; {+/,2(⊥⍤1)[3 3]ρω}∂ ι9; {+/,(2↣⊥)⍤1[3 3]ρω}∂ ι9]   ⍝ 3#⊂9ρ4 2 1

⍝ — Mix of dual cells copies each part whole
{+/,⊃[ω 2×ω]}∂ 1 2 3   ⍝ 3 3 3

⍝ — Discrete results have derivative 0: the digits of ⊤ and the draws of ¿
[{+/2 2⊤ω}∂ 3; {¿ω}∂ 5]   ⍝ 0 0

⍝ — The bits that ᵇ gives and floor division `÷ₓ` are step functions with derivative 0, without stopping reverse-mode folds
[{ω∧ᵇ3}∂ 2; {+/ω÷ₓ 2}∂ 1.5 3.5; {÷ₓ/ω}∂ 20 3 2; ≢(•explain "{÷ₓ/ω}∂ 20 3 2").itemwise.items]   ⍝ [0; 0 0; 0 0 0; 0ₓ]

⍝ — The items of x↦y move with the start x, so each has derivative 1 with respect to it. The end gives only the count, as monadic ↦ does
[{+/ω↦5}∂ 2; {+/2↦ω}∂ 5; {+/↦ω}∂ 5; {+/ω₀↦5}∂ 2 3]   ⍝ [4;0;0;4 0]

⍝ — On real numbers, monadic ∨ gives each number and 0, and monadic ∧ its magnitude and angle, whose derivatives are 1 or the sign, beside 0
[{+/,∨ω}∂ 1 2; {+/,∧ω}∂ 1 ¯2; {+/∧ω}∂ ¯3]   ⍝ [1 1;1 ¯1;¯1]

⍝ — A circle code reads its plain value, as a count does, so its derivative is 0
{+/ω○1}∂ 1 2   ⍝ 0 0

⍝ — !y is Γ(y + 1), whose derivative is Γ(y + 1)ψ(y + 1), and x!y is C(y, x), whose partials are C(y, x) times differences of ψ. At a whole n, ψ(n + 1) is 1 + 1/2 + … + 1/n - γ
[{!ω}∂ 3; {2!ω}∂ 5; {ω!5}∂ 2; {ω!2×ω}∂ 2]   ⍝ [6×(11÷6)-0.5772156649015329; 4.5; 10÷3; 7]

⍝ — A whole x makes x!y the polynomial y(y-1)…(y-x+1)÷!x, whose slope stays finite at its roots and at a negative whole y, where the ψ of the general form meet poles
[{2!ω}∂ 1; {3!ω}∂ 1; {2!ω}∂ ¯1; {ω!1}∂ 2]   ⍝ [0.5; ¯1÷6; ¯1.5; ¯0.5]

⍝ — The binomial's partials keep the float width that x!y has, here 32 bits
x←32 •float 1 2 5 ◇ k←32 •float 2 ◇ [(•storage {+/k!ω}∂ x).kind; {+/k!ω}∂ x]   ⍝ ["float32"; 32 •float 0.5 1.5 4.5]

⍝ — In reverse mode, ! gives each item's derivative
{+/!ω}∂ 1 2 3   ⍝ [1 2 6]×[1 1.5 (11÷6)]-0.5772156649015329

⍝ — A second derivative of ! takes ψ's slope, trigamma: Γ(4)(ψ(4)² + ψ′(4)) at 3
{{!ω}∂ω}∂ 3   ⍝ 11.169927316101946

⍝ — Second and third derivatives of x!y differentiate the binomial's slopes through ψ and trigamma: C(7, k) at k = 3.5, C(n, 7) at n = 9.5, and C(n, k)'s Hessian at n = 9.5 and k = 3.5, as mpmath gives them
[{ω!7}∂∂ 3.5; {7!ω}∂∂ 9.5; {7!ω}∂∂∂ 9.5; {ω₁!ω₀}∂∂ 9.5 3.5]
⍝ =>
[¯18.530692356833047; 81.8131076388889; 67.39427083333334; [17.788834483090596 48.94944327947272◇48.94944327947272 ¯22.746922430924926]]

⍝ — Differentiating x needs no slope for polygamma's fixed order
pg←•special "polygamma" ◇ {1 pg ω}∂2   ⍝ pg←•special "polygamma" ◇ 2 pg 2

⍝ — Differentiating the order requires its unavailable partial
pg←•special "polygamma" ◇ {ω pg 2}∂1
⍝ error: UNSUPPORTED

⍝ — Incomplete gamma's x derivative includes the a=1, x=0 limit
ig←•special "gammainc" ◇ [{1 ig ω}∂0; {2 ig ω}∂3]   ⍝ [1;3×*¯3]

⍝ special-betainc — Shape pairs are call-time data; x slopes keep their endpoint limits
bi←•special "betainc"
ab←2 3
f←{ab bi ω}
before←f0.5
ab←4 5
[before; f0.5; [2 3◇4 5](bi¹ ⁰)0.5 0.25; {[2 3]biω}∂0.5; {[1 2]biω}∂0; {[2 1]biω}∂1; [$n 3]bi0.5; [2 3]bi$n]
⍝ =>
[0.6875; 0.63671875; 0.6875 0.1138153076171875; 1.5; 2; 2; $n; $n]

⍝ special-domain-digamma — Negative integer ψ has no result
psi←•special "digamma" ◇ psi ¯2
⍝ error: DOMAIN ERROR

⍝ special-domain-betainc — A bound formula keeps its domain
bi←•special "betainc" ◇ [2 3]bi1.5
⍝ error: DOMAIN ERROR

⍝ — In reverse mode, a result drawn only from constants has a gradient of zeros
c←1 2 3 ◇ {+/,c∩ω}∂ 1.5 2 3.5   ⍝ 0 0 0

⍝ — Complex arguments are outside the subset
{|ω}∂3j4
⍝ error: UNSUPPORTED

⍝ — The derivative of `|` at an integer is a float, the sign that `∂` records in floats
{|ω}∂¯3ₓ   ⍝ ¯1

⍝ — •json⁻ writes a dual as its plain value, as ⍕ does, so the length of its text has derivative 0
{≢•json⁻ ω}∂ 3   ⍝ 0

⍝ — A batched map stops at •json⁻, so each cell writes its own value
{t←•json⁻ ω×100 ◇ ω×≢t}¨[3 40]   ⍝ 15 240

⍝ — A system function is outside the subset
{•ucs ω}∂3
⍝ error: UNSUPPORTED

⍝ — Division and π's ratio differentiate either argument, including the denominator
[{ω÷2}∂4; {2÷ω}∂4; {ωπ2}∂4; {2πω}∂4]   ⍝ [0.5;¯0.125;0.5×π1;¯0.125×π1]

⍝ — ∂ needs a numeric result
{"ab"}∂2
⍝ error: DOMAIN ERROR

⍝ — Negative exponents cannot be converted to a coefficient vector
⌻⁻⊂[1 ¯1◇]
⍝ error: DOMAIN ERROR

⍝ — A nested result needs a number argument
{⊂ω}∂ 1 2
⍝ error: DOMAIN ERROR

⍝ — An infinite coefficient follows IEEE
⌻1 ∞   ⍝ [∞ [¯0]]

⍝ — A vector result gives the Jacobian
1 2↣⌻∂1 2   ⍝ [2 0◇0 2]

⍝ — A bound function takes one argument under ∂ too
1(1 2↣⌻∂)1 2
⍝ error: SYNTAX ERROR

⍝ — The coordinate count must match the exponent table's variables
[1 2 3◇]ˢ⌻⊂1 2 3
⍝ error: LENGTH ERROR

⍝ — Converting coefficients to roots and back gives the coefficients again [atol=1e-10]
[⌻⁻⌻0 16 ¯12 2;⌻⁻⌻1 0 1;⌻⁻⌻1 ¯2 1]
[0 16 ¯12 2;1 0 1;1 ¯2 1]

⍝⍝ ∂ through forms that move or order items

⍝ derivative-moves-same — same (`⊢`) moves a tangent with its primal, in forward mode and in reverse mode
[{⊢ω×1 2 3}∂ 1; {+/1 2 3×⊢ω}∂ 2.5 1.5 3.5]   ⍝ [1 2 3;1 2 3]

⍝ derivative-moves-same-left — same left (`⊣`) moves a tangent with its primal, in forward mode and in reverse mode
[{⊣ω×1 2 3}∂ 1; {+/1 2 3×⊣ω}∂ 2.5 1.5 3.5]   ⍝ [1 2 3;1 2 3]

⍝ derivative-moves-ravel — ravel (`,`) moves a tangent with its primal, in forward mode and in reverse mode
[{,ω×[1 2◇3 4]}∂ 1; {+/1 2 3 4×,ω}∂ [1.5 2.5◇3.5 4.5]]   ⍝ [[1 2 3 4] [1 2◇3 4]]

⍝ derivative-moves-table — table (`⍪`) moves a tangent with its primal, in forward mode and in reverse mode
[{⍪ω×1 2 3}∂ 1; {+/,[1◇2◇3]×⍪ω}∂ 2.5 1.5 3.5]   ⍝ [[[1]◇[2]◇[3]] [1 2 3]]

⍝ derivative-moves-enclose — enclose (`⊂`) moves a tangent with its primal, in forward mode and in reverse mode
[{∊⊂ω×1 2}∂ 1; {+/1 2×∊⊂ω}∂ 2.5 1.5]   ⍝ [1 2;1 2]

⍝ derivative-moves-mix — mix (`⊃`) moves a tangent with its primal, in forward mode and in reverse mode
[{⊃[ω×1 2;ω×3 4]}∂ 1; {+/,[1 2◇3 4]×⊃ω}∂ [1.5 2.5;3.5 4.5]]   ⍝ [[1 2◇3 4] [1 2;3 4]]

⍝ derivative-moves-nest — nest (`⊆`) moves a tangent with its primal, in forward mode and in reverse mode
[{∊⊆ω×1 2}∂ 1; {+/1 2×∊⊆ω}∂ 2.5 1.5]   ⍝ [1 2;1 2]

⍝ derivative-moves-enlist — enlist (`∊`) moves a tangent with its primal, in forward mode and in reverse mode
[{∊[ω×1 2;ω×3]}∂ 1; {+/1 2 3×∊ω}∂ [1.5 2.5;3.5]]   ⍝ [1 2 3;[[1 2] 3]]

⍝ derivative-enlist-stopped — Enlist preserves nested derivative contributions. Nested traced arrays stop recording
⍝⍝⍝ allows stopped "a function called on each item": nested traced arrays differentiate eagerly
[{+/∊[ω ; ω]}∂ 1 2 3 ; {+/∊[ω ; [ω ; ω×2]]}∂ 1 2 3]   ⍝ [2 2 2 ; 4 4 4]

⍝ derivative-moves-first — first (`↑`) moves a tangent with its primal, in forward mode and in reverse mode
[{↑ω×[1 2◇3 4]}∂ 1; {+/,1 2×↑ω}∂ [1.5 2.5◇3.5 4.5]]   ⍝ [[1 2] [1 2◇0 0]]

⍝ derivative-moves-split — split (`↓`) moves a tangent with its primal, in forward mode and in reverse mode
[{∊↓ω×[1 2◇3 4]}∂ 1; {+/1 2 3 4×∊↓ω}∂ [1.5 2.5◇3.5 4.5]]   ⍝ [[1 2 3 4] [1 2◇3 4]]

⍝ derivative-moves-reverse — reverse (`⌽`) moves a tangent with its primal, in forward mode and in reverse mode
[{⌽ω×1 2 3}∂ 1; {+/1 2 3×⌽ω}∂ 2.5 1.5 3.5]   ⍝ [3 2 1;3 2 1]

⍝ derivative-moves-reverse-first — reverse first (`⌽₀`) moves a tangent with its primal, in forward mode and in reverse mode
[{⌽₀ω×[1 2◇3 4]}∂ 1; {+/,[1 2◇3 4]×⌽₀ω}∂ [1.5 2.5◇3.5 4.5]]   ⍝ [[3 4◇1 2] [3 4◇1 2]]

⍝ derivative-moves-transpose — transpose (`⍉`) moves a tangent with its primal, in forward mode and in reverse mode
[{⍉ω×[1 2◇3 4]}∂ 1; {+/,[1 2◇3 4]×⍉ω}∂ [1.5 2.5◇3.5 4.5]]   ⍝ [[1 3◇2 4] [1 3◇2 4]]

⍝ derivative-moves-materialise — materialise (`⌷`) moves a tangent with its primal, in forward mode and in reverse mode
[{⌷ω×1 2 3}∂ 1; {+/1 2 3×⌷ω}∂ 2.5 1.5 3.5]   ⍝ [1 2 3;1 2 3]

⍝ derivative-moves-pairs — pairs (`↕`) moves a tangent with its primal, in forward mode and in reverse mode
[{↕ω×1 2 3}∂ 1; {+/,[1 2◇3 4]×↕ω}∂ 2.5 1.5 3.5]   ⍝ [[1 2◇2 3] [1 5 4]]

⍝ derivative-moves-unkey — unkey (`:`) moves a tangent with its primal, in forward mode and in reverse mode
[{:ω×"a" "b":1 2}∂ 1; {+/1 2×:ω}∂ "a" "b":2.5 1.5]   ⍝ [1 2;["a":1 "b":2]]

⍝ derivative-moves-right — right (`⊢`) moves a tangent with its primal, in forward mode and in reverse mode
[{5⊢ω×1 2}∂ 1; {+/1 2×5⊢ω}∂ 2.5 1.5]   ⍝ [1 2;1 2]

⍝ derivative-moves-left — left (`⊣`) moves a tangent with its primal, in forward mode and in reverse mode
[{(ω×1 2)⊣5}∂ 1; {+/1 2×ω⊣5}∂ 2.5 1.5]   ⍝ [1 2;1 2]

⍝ derivative-moves-catenate — catenate (`,`) moves a tangent with its primal, in forward mode and in reverse mode
[{(ω×1 2),ω×3}∂ 1; {+/1 2 3 4×ω,ω×2}∂ 2.5 1.5]   ⍝ [1 2 3;7 10]

⍝ derivative-moves-catenate-first — catenate first (`⍪`) moves a tangent with its primal, in forward mode and in reverse mode
[{(ω×[1 2◇3 4])⍪ω×[5 6◇]}∂ 1; {+/,[1 2◇3 4]×ω⍪ω×2}∂ [1.5 2.5◇]]   ⍝ [[1 2◇3 4◇5 6] [7 10◇]]

⍝ derivative-moves-reshape — reshape (`ρ`) moves a tangent with its primal, in forward mode and in reverse mode
[{2 2ρω×1 2 3}∂ 1; {+/1 2 3 4×4ρω}∂ 2.5 1.5 3.5]   ⍝ [[1 2◇3 1] [5 2 3]]

⍝ derivative-moves-partitioned-enclose — partitioned enclose (`⊂`) moves a tangent with its primal, in forward mode and in reverse mode
[{∊1 0 1⊂ω×1 2 3}∂ 1; {+/1 2 3×∊1 0 1⊂ω}∂ 2.5 1.5 3.5]   ⍝ [1 2 3;1 2 3]

⍝ derivative-moves-pick — pick (`⊃`) moves a tangent with its primal, in forward mode and in reverse mode
[{1⊃ω×1 2 3}∂ 1; {1⊃ω}∂ 2.5 1.5 3.5]   ⍝ [2;0 1 0]

⍝ derivative-moves-partition — partition (`⊆`) moves a tangent with its primal, in forward mode and in reverse mode
[{∊1 1 2⊆ω×1 2 3}∂ 1; {+/1 2 3×∊1 1 2⊆ω}∂ 2.5 1.5 3.5]   ⍝ [1 2 3;1 2 3]

⍝ derivative-moves-take — take (`↑`) moves a tangent with its primal, in forward mode and in reverse mode
[{2↑ω×1 2 3}∂ 1; {+/1 2 3 4×4↑ω}∂ 2.5 1.5 3.5]   ⍝ [1 2;1 2 3]

⍝ derivative-moves-drop — drop (`↓`) moves a tangent with its primal, in forward mode and in reverse mode
[{1↓ω×1 2 3}∂ 1; {+/1 2×1↓ω}∂ 2.5 1.5 3.5]   ⍝ [2 3;0 1 2]

⍝ derivative-moves-rotate — rotate (`⌽`) moves a tangent with its primal, in forward mode and in reverse mode
[{1⌽ω×1 2 3}∂ 1; {+/1 2 3×1⌽ω}∂ 2.5 1.5 3.5]   ⍝ [2 3 1;3 1 2]

⍝ derivative-moves-rotate-first — rotate first (`⌽₀`) moves a tangent with its primal, in forward mode and in reverse mode
[{1⌽₀ω×[1 2◇3 4]}∂ 1; {+/,[1 2◇3 4]×1⌽₀ω}∂ [1.5 2.5◇3.5 4.5]]   ⍝ [[3 4◇1 2] [3 4◇1 2]]

⍝ derivative-moves-reorder-axes — reorder axes (`⍉`) moves a tangent with its primal, in forward mode and in reverse mode
[{0 0⍉ω×[1 2◇3 4]}∂ 1; {+/1 2×0 0⍉ω}∂ [1.5 2.5◇3.5 4.5]]   ⍝ [[1 4] [1 0◇0 2]]

⍝ derivative-moves-named-reorder — a named `⍉⁻` moves a tangent as the numeric spec that orders the same axes does
y←2 3 4ρι24 ◇ W←4 2 3ρι24 ◇ {[b i j]←•indexρω ◇ +/,W×:[j b i]⍉⁻ω.[b i j]}∂ y
⍝ =>
y←2 3 4ρι24 ◇ W←4 2 3ρι24 ◇ {+/,W×2 0 1⍉⁻ω}∂ y

⍝ derivative-moves-reorder-merge — a `⍉⁻` that merges axes moves a tangent as the reshape that merges them does
y←2 3 4ρι24 ◇ W←6 4ρ⌽ι24 ◇ {+/,W×[[0 1] 2]⍉⁻ω}∂ y
⍝ =>
y←2 3 4ρι24 ◇ W←6 4ρ⌽ι24 ◇ {+/,W×6 4ρω}∂ y

⍝ derivative-moves-reorder-split — a `⍉` that splits an axis moves a tangent as the reshape that splits it does
y←6 4ρι24 ◇ W←2 3 4ρ⌽ι24 ◇ {+/,W×[[0 2;1 ∞]]⍉ω}∂ y
⍝ =>
y←6 4ρι24 ◇ W←2 3 4ρ⌽ι24 ◇ {+/,W×2 3 4ρω}∂ y

⍝ derivative-moves-index — index (`⌷`) moves a tangent with its primal, in forward mode and in reverse mode
[{[[2 0]]⌷ω×1 2 3}∂ 1; {+/1 2×[[2 0]]⌷ω}∂ 2.5 1.5 3.5]   ⍝ [3 1;2 0 1]

⍝ derivative-moves-bracket — bracket (`.[]`) moves a tangent with its primal, in forward mode and in reverse mode
[{(ω×1 2 3).[[2 0]]}∂ 1; {+/1 2×ω.[[2 0]]}∂ 2.5 1.5 3.5]   ⍝ [3 1;2 0 1]

⍝ derivative-under-selecting — Under through a selecting function preserves derivatives. Writes stop the trace
⍝⍝⍝ allows stopped "a write": Under writes stop recording; their eager derivatives remain correct
⍝⍝⍝ allows itemwise "∂ items": a selecting Under differentiates eagerly after its trace stops
{+/(2×)@(1↑) ω}∂ 1 ¯2 3   ⍝ 2 1 1

⍝ derivative-under-positions — Under at positions preserves derivatives. Writes stop the trace
⍝⍝⍝ allows stopped "a write": Under writes stop recording; their eager derivatives remain correct
{+/10 20@[0 2] ω}∂ 1 ¯2 3   ⍝ 0 1 0

⍝ derivative-selective-assignment — Selective assignment preserves derivatives. Writes stop the trace
⍝⍝⍝ allows stopped "a write": selective assignment stops recording; its eager derivative remains correct
{a←ω ◇ a.[[0]]←5 ◇ +/a×ω}∂ 1 ¯2 3   ⍝ 5 ¯4 6

⍝ derivative-moves-replicate — replicate (`#`) moves a tangent with its primal, in forward mode and in reverse mode
[{2 0 1#ω×1 2 3}∂ 1; {+/1 2 3×2 0 1#ω}∂ 2.5 1.5 3.5]   ⍝ [1 1 3;3 0 3]

⍝ derivative-moves-windows — windows (`↕`) moves a tangent with its primal, in forward mode and in reverse mode
[{2↕ω×1 2 3}∂ 1; {+/,[1 2◇3 4]×2↕ω}∂ 2.5 1.5 3.5]   ⍝ [[1 2◇2 3] [1 5 4]]

⍝ derivative-moves-keyed — keyed (`:`) moves a tangent with its primal, in forward mode and in reverse mode
[{"a" "b":ω×1 2}∂ 1; {+/1 2×:"a" "b":ω}∂ 2.5 1.5]   ⍝ [["a":1 "b":2];1 2]

⍝ derivative-orders-sort-up — sort up (`<`) orders a tangent with its primal, in forward mode and in reverse mode
[{<3 1 2+ω×10 20 30}∂ 0; {+/1 2 3×<ω}∂ 3.5 1.5 2.5]   ⍝ [20 30 10;3 1 2]

⍝ derivative-orders-sort-down — sort down (`>`) orders a tangent with its primal, in forward mode and in reverse mode
[{>3 1 2+ω×10 20 30}∂ 0; {+/1 2 3×>ω}∂ 3.5 1.5 2.5]   ⍝ [10 30 20;1 3 2]

⍝ derivative-orders-unique — unique (`∪`) orders a tangent with its primal, in forward mode and in reverse mode
[{∪3 1 3 2+ω×10 20 30 40}∂ 0; {+/1 2 3×∪ω}∂ 3.5 1.5 3.5 2.5]   ⍝ [10 20 40;1 2 0 3]

⍝ derivative-orders-duplicates — duplicates (`∩`) orders a tangent with its primal, in forward mode and in reverse mode
[{∩3 1 3 2 3+ω×10 20 30 40 50}∂ 0; {+/1×∩ω}∂ 3.5 1.5 3.5 2.5 3.5]   ⍝ [[10];1 0 0 0 0]

⍝ derivative-orders-runs — runs (`#`) orders a tangent with its primal, in forward mode and in reverse mode
⍝⍝⍝ gap stopped "a read of a traced value": runs should remain in the differentiated program
⍝⍝⍝ gap itemwise "∂ items": runs should select carried values without building individual dual items
[{1⊃#3 3 1+ω×10 20 30}∂ 0; {+/1 2×1⊃#ω}∂ 3.5 3.5 1.5]   ⍝ [10 30;1 0 2]

⍝ derivative-orders-union — union (`∪`) orders a tangent with its primal, in forward mode and in reverse mode
[{(1 2+ω×10 20)∪2 3+ω×30 40}∂ 0; {+/1 2 3×ω∪2.5 3.5}∂ 1.5 2.5]   ⍝ [10 20 40;1 2]

⍝ derivative-orders-union-right — union (`∪`) orders a tangent with its primal, in forward mode and in reverse mode
[{1 2∪2 3+ω×30 40}∂ 0; {+/1 2 3×1.5 2.5∪ω}∂ 2.5 3.5]   ⍝ [0 0 40;0 3]

⍝ derivative-orders-intersection — intersection (`∩`) orders a tangent with its primal, in forward mode and in reverse mode
[{(1 2 3 4+ω×10 20 30 40)∩2 4}∂ 0; {+/1 2×ω∩2.5 4.5}∂ 1.5 2.5 3.5 4.5]   ⍝ [20 40;0 1 0 2]

⍝ derivative-orders-without — without (`~`) orders a tangent with its primal, in forward mode and in reverse mode
[{(1 2 3 4+ω×10 20 30 40)~2 4}∂ 0; {+/1 2×ω~2.5 4.5}∂ 1.5 2.5 3.5 4.5]   ⍝ [10 30;1 0 2 0]

⍝ derivative-orders-duplicates-repeated — duplicates (`∩`) keeps the first of each repeated value, in first-occurrence order
[{∩3 1 1 3 3 1+ω×10 20 30 40 50 60}∂ 0; {+/1 2×∩ω}∂ 3.5 1.5 1.5 3.5 3.5 1.5]   ⍝ [10 20;1 2 0 0 0 0]

⍝ derivative-orders-union-duplicates — union (`∪`) keeps duplicates from both arguments, with their tangents
[{(1 1 2+ω×10 20 30)∪2 3 3+ω×40 50 60}∂ 0; {+/1 2 3 4 5×ω∪ω+1}∂ 1.5 2.5 2.5]   ⍝ [10 20 30 50 60;1 6 8]

⍝ derivative-orders-intersection-duplicates — intersection (`∩`) and without (`~`) keep the left argument's duplicates, with their tangents
[{(1 1 2 3+ω×10 20 30 40)∩1 3}∂ 0; {(1 1 2 3+ω×10 20 30 40)~,1}∂ 0]   ⍝ [10 20 40;30 40]

⍝ derivative-orders-keys — ordered items keep their keys, with their tangents
[{∪("a" "b" "c":3 1 3)+ω×10 20 30}∂ 0; {<("a" "b" "c":3 1 2)+ω×10 20 30}∂ 0]   ⍝ [["a":10 "b":20] ["b":20 "c":30 "a":10]]

⍝ derivative-orders-cells — unique (`∪`) and sort (`<`) order major cells, with their tangents
[{∪[1 2◇3 4◇1 2]+ω×[10 20◇30 40◇50 60]}∂ 0; {<[3 4◇1 2]+ω×[10 20◇30 40]}∂ 0]   ⍝ [[10 20◇30 40] [30 40◇10 20]]

⍝ derivative-orders-stable — sort (`<`) keeps equal values in order, with their tangents
[{<3 1 3+ω×10 20 30}∂ 0; {+/1 2 3×>ω}∂ 3.5 1.5 3.5]   ⍝ [20 10 30;1 3 2]

⍝ derivative-sort-unit — sorting (`<`, `>`) a unit leaves it unchanged under ∂, as it does without ∂
[{<ω}∂ 3; {>2×ω}∂ 3]   ⍝ 1 2

⍝ derivative-orders-unit — intersection (`∩`) still refuses a scalar right argument under ∂
{ω∩⊂3}∂ 1 2
⍝ error: RANK ERROR

⍝⍝ Optimizing

⍝ — ∂ differentiates the cost, so the search runs L-BFGS from the start [atol=1e-6]
rosen←{[x y]←ω ◇ ⊼1-x + 100×⊼y-⊼x}
rosen⇄ ¯1.2 1   ⍝ 1 1

⍝ — An attached JVP rule gives the gradient that L-BFGS follows
rosen←{[x y]←ω ◇ ⊼1-x + 100×⊼y-⊼x}
rosen∂←{[x y]←ω ◇ +/α×[(¯2×1-x) - 400×x×y-⊼x; 200×y-⊼x]}
(["report":$t] rosen⇄ ¯1.2 1).evaluations<100   ⍝ $t

⍝ — Bounds make the search run Powell's method within them [atol=1e-6]
rosen←{[x y]←ω ◇ ⊼1-x + 100×⊼y-⊼x}
["lower":[¯∞ 0] "upper":[0.8 ∞]] rosen⇄ 0.5 0.5
⍝ =>
0.8 0.64

⍝ — A number as the start runs Brent's method [atol=1e-6]
{⊼ω-2}⇄ 10   ⍝ 2

⍝ — A record as the start gives a record with its keys [atol=1e-6]
cost←{(⊼ω.gap-6) + ⊼ω.margin-2×ω.gap}
cost⇄ ["gap":8 "margin":12]
⍝ =>
["gap":6 "margin":12]

⍝ — With batch, a call gets every candidate along a new last axis, so each field holds one value per candidate [atol=1e-6]
cost←{(⊼ω.gap-6) + ⊼ω.margin-2×ω.gap}
lo←["gap":0 "margin":0] ◇ hi←["gap":20 "margin":40]
["method":"differential-evolution" "lower":lo "upper":hi "batch":$t] cost⇄ ["gap":8 "margin":12]
⍝ =>
["gap":6 "margin":12]

⍝ — The report gives the evaluations and whether the search converged before reaching their limit
r←["method":"nelder-mead" "evaluations":10 "report":$t] {+/⊼ω-3}⇄ 1 2
[r.evaluations r.converged]   ⍝ 10ₓ $f

⍝ — A method that uses no derivative never differentiates the cost, so a call with two arguments of a function with a rule doesn't stop the search [atol=1e-4]
r←{ω×ω} ◇ r∂←{α×2×ω}
cost←{+/(10 r ω-2)}
(["method":"nelder-mead"] cost⇄ 0 0) , ["lower":0 "upper":5] cost⇄ ¯1 ¯1   ⍝ 2 2 2 2

⍝ — A start of 32-bit floats searches and answers in 32-bit floats
(•storage {⊼ω-0.5}⇄ 1ₛ).kind   ⍝ "float32"

⍝ — The function must give one real number
{⊼ω}⇄ 1 2
⍝ error: DOMAIN ERROR

⍝ — L-BFGS needs a gradient, which ∂ can't take through a system function. The •ucs round trip is there only as two numeric system functions with no rule under ∂. It gives back its whole numbers unchanged
["method":"l-bfgs"] {+/⊼•ucs •ucs ω}⇄ 1 2
⍝ error: DOMAIN ERROR

⍝ — L-BFGS rejects bounds before the cost can fail on mismatched lengths
["method":"l-bfgs" "lower":0] {+/ω+1 2 3}⇄ 1 2
⍝ error: DOMAIN ERROR

⍝ — Differential evolution needs finite bounds
["method":"differential-evolution"] {+/⊼ω}⇄ 1 2
⍝ error: DOMAIN ERROR

⍝ — Bounds give one number, or one for each variable in the start's shape
["lower":[0 0 0]] {+/⊼ω}⇄ 1 2
⍝ error: LENGTH ERROR

⍝ — Each lower bound must be at most its upper bound
["lower":2 "upper":1] {⊼ω}⇄ 0
⍝ error: DOMAIN ERROR

⍝ — Data goes to the function through ↣ [atol=1e-6]
data←1 2 3 4 ◇ [data↣{+/⊼α-ω}⇄ 0; ["method":"powell"] data↣{+/⊼α-ω}⇄ 0]   ⍝ 2.5 2.5

⍝ — The left argument holds options, not data for the function
1 2 3 4 {+/⊼α-ω}⇄ 0
⍝ error: DOMAIN ERROR

⍝ — With solve, one residual in one variable runs Brent's method, stepping outward from the start for a sign change [atol=1e-12]
["solve":$t] (2-⍨⊼)⇄ 1   ⍝ 1.4142135623730951

⍝ — A bracket gives two points where the signs differ [atol=1e-12]
["solve":$t "bracket":[1 2]] (2-⍨⊼)⇄ 1.5   ⍝ 1.4142135623730951

⍝ — A bracket whose ends have one sign doesn't converge
(["solve":$t "bracket":[2 3] "report":$t] {⊼ω-1}⇄ 2.5).converged   ⍝ $f

⍝ — Several residuals run Levenberg–Marquardt, here where a circle and a line cross [atol=1e-10]
f←{[x y]←ω ◇ [(⊼x)+(⊼y)-4 y-x-1]}
["solve":$t] f⇄ 1 0   ⍝ 1.8228756555322954 0.8228756555322954

⍝ — An attached derivative gives Levenberg–Marquardt its Jacobian through JVPs [atol=1e-10]
f←{[x y]←ω ◇ [(⊼x)+(⊼y)-4 y-x-1]}
f∂←{[x y]←ω ◇ [p q]←α ◇ [(2×x×p)+2×y×q; q-p]}
["solve":$t] f⇄ 1 0   ⍝ 1.8228756555322954 0.8228756555322954

⍝ — More residuals than variables give the point where the sum of their squares is least [atol=1e-6]
x←0 1 2 3 4 ◇ y←2.1 5.4 15.2 40.3 109.1 ◇ r←{ω.((a×*b×x)-y)}
(["solve":$t] r⇄ ["a":1 "b":1]) - ["tolerance":1E¯12] {+/⊼ r ω}⇄ ["a":1 "b":1]
⍝ =>
["a":0 "b":0]

⍝ — With more residuals than variables, each Jacobian product that ∂ gives holds every residual, here three that are zero at one point [atol=1e-10]
f←{[x y]←ω ◇ [(⊼x)-4 ; (⊼y)-9 ; x+y-5]}
["solve":$t] f⇄ 1 1   ⍝ 2 3

⍝ — With linear, a square system runs GMRES on products from the function [atol=1e-12]
m←[4 1◇1 3] ◇ b←1 2
(["solve":$t "linear":$t] {(m+.×ω)-b}⇄ 0 0) - b⌹m   ⍝ 0 0

⍝ — A large right-hand side costs no accuracy, because each product is computed at a scaled point [atol=1e-12]
m←[4 1◇1 3] ◇ b←1E8×1 2
(["solve":$t "linear":$t] {(m+.×ω)-b}⇄ 0 0) ÷ b⌹m   ⍝ 1 1

⍝ — CG on a symmetric positive definite system [atol=1e-12]
m←[4 1◇1 3] ◇ b←1 2
(["solve":$t "linear":$t "method":"cg"] {(m+.×ω)-b}⇄ 0 0) - b⌹m   ⍝ 0 0

⍝ — An attached JVP rule, transposed, gives the products with the transpose for least squares, and the report gives the residual's norm [atol=1e-10]
t←[1 0◇0 1◇1 1] ◇ c←1 2 4
g←{(t+.×ω)-c} ◇ g∂←{t+.×α}
r←["solve":$t "linear":$t "report":$t] g⇄ 0 0
[r.x-c⌹t; r.value]   ⍝ [0 0; 0.5773502691896258]

⍝ — Least squares needs products with the transpose, which ∂ can't give through a system function. The •ucs round trip is there only as two numeric system functions with no rule under ∂. It gives back its whole numbers unchanged
["solve":$t "linear":$t] {([1 0◇0 1◇1 1]+.×•ucs •ucs ω)-1 2 4}⇄ 0 0
⍝ error: DOMAIN ERROR

⍝ — Linear needs solve
["linear":$t] {ω-1}⇄ 0
⍝ error: DOMAIN ERROR

⍝ — Bounds apply only to minimizing
["solve":$t "lower":0] {ω-1}⇄ 0
⍝ error: DOMAIN ERROR

⍝ — The function gives the same number of residuals at every point
["solve":$t] {(1+ω>2)ρω-3}⇄ 1
⍝ error: LENGTH ERROR

⍝ — A diagonal preconditioner cuts the products a badly scaled system needs [atol=1e-10]
n←20
d←10*5×(ιn)÷n-1
m←(d×=⊗⍨ιn)+0.1×1=|-⊗⍨ιn
b←nρ1
f←{(m+.×ω)-b} ◇ o←["solve":$t "linear":$t "report":$t "tolerance":1E¯12]
p←o f⇄ nρ0 ◇ q←(o,["precondition":{ω÷d}]) f⇄ nρ0
[q.evaluations<p.evaluations; ⌈/|q.x-b⌹m]   ⍝ [$t; 0]

⍝ — A preconditioner needs a linear solve
["solve":$t "precondition":{ω}] {ω-1}⇄ 0
⍝ error: DOMAIN ERROR

⍝ — An invalid preconditioner fails before calling the function
["solve":$t "linear":$t "precondition":1] {+/ω+1 2 3}⇄ 0 0
⍝ error: DOMAIN ERROR

⍝ — A bracketed solve never differentiates the function [atol=1e-12]
r←{ω×ω} ◇ r∂←{α×2×ω}
["solve":$t "bracket":[1 2]] {(1 r ω)-2}⇄ 1.5   ⍝ 1.4142135623730951

⍝⍝ Prime and factor families

⍝ — Prime indexing counts from 0 and returns exact integers
⍭ι8ₓ   ⍝ [2 3 5 7 11 13 17 19]ₓ

⍝ — Prime lookup preserves shape and accepts repeated, unordered indices
⍭[9999 0◇9999 1]   ⍝ [104729 2◇104729 3]ₓ

⍝ —
n←4 ◇ ⍭n   ⍝ 11ₓ

⍝ — Previous prime is strictly below the argument
¯2⍭3 4 5 6   ⍝ [2 3 3 5]ₓ

⍝ — Count primes strictly below each argument
⍭⁻1 2 3 4 5 6   ⍝ [0 0 1 2 2 3]ₓ

⍝ — Test primality rather than indexing the prime sequence
1⍭¯1 0 1 2 3 4   ⍝ $f $f $f $t $t $f

⍝ — Next prime is strictly above the argument
2⍭1 2 3 4 5   ⍝ [2 3 5 5 7]ₓ

⍝ — Euler's totient counts positive integers up to n coprime to n
3⍭1 2 3 4 5 6 10   ⍝ [1 1 2 2 4 2 4]ₓ

⍝ —
⨸700   ⍝ [2 2 5 5 7]ₓ

⍝ — One has an empty exact factorization
⨸1   ⍝ ⍬ₓ

⍝ — Return exponents of only the first two primes
2⨸700   ⍝ [2 0]ₓ

⍝ — Requested primes beyond the largest factor receive zero exponents
10⨸700   ⍝ [2 0 2 1 0 0 0 0 0 0]ₓ

⍝ — Infinite count includes every prime through the largest factor
∞⨸700   ⍝ [2 0 2 1]ₓ

⍝ — Negative count selects the last distinct factors and their exponents
¯2⨸700   ⍝ [5 7◇2 1]ₓ

⍝ — Negative infinity requests the complete factor/exponent table
¯∞⨸700   ⍝ [2 5 7◇2 2 1]ₓ

⍝ —
0⨸700   ⍝ ⍬ₓ

⍝ — Factoring one retains the table's two-row shape
¯∞⨸1   ⍝ 2 0ρ0ₓ

⍝ — Inverse prime lookup recovers the positions, counting from 0
⍭⁻⍭ι10ₓ   ⍝ ι10ₓ

⍝ — Inverse factorization multiplies the factors
⨸⁻⨸700   ⍝ 700ₓ

⍝ — Primality accepts exact integers at and beyond the unsigned 64-bit boundary
1⍭[18446744073709551557ᵣ 18446744073709551615ᵣ 170141183460469231731687303715884105727ᵣ]
$t $f $t

⍝ — Strong pseudoprimes must not pass as primes
1⍭[341550071728321 3825123056546413051]ₓ   ⍝ $f $f

⍝ — Factor a semiprime whose two factors are both large
⨸1000000016000000063ₓ   ⍝ [1000000007 1000000009]ₓ

⍝ — Empty prime lookup preserves shape with an exact prototype
⍭0 2ρ0   ⍝ 0 2ρ0ₓ

⍝ — Factor lists of unequal lengths assemble with zero fill
⨸2 12   ⍝ 2 3ρ[2 0 0 2 2 3]ₓ

⍝ — Each and outer products keep each factor list's own length, where the array form pads them
[≢¨⨸¨[12 10]ₓ;≢¨[1 3]ₓ⨸¨[12 10]ₓ;≢¨∞⨸¨[12 10]ₓ;≢¨[2 3]ₓ⨸⊗[12 10]ₓ]   ⍝ [[3 2]ₓ;[1 3]ₓ;[2 3]ₓ;[2 2◇3 3]ₓ]

⍝ —
⍭¯1
⍝ error: DOMAIN ERROR

⍝ —
1⍭2.5
⍝ error: DOMAIN ERROR

⍝ —
⨸0
⍝ error: DOMAIN ERROR

⍝ —
⨸¯1
⍝ error: DOMAIN ERROR

⍝ —
⨸2j1
⍝ error: DOMAIN ERROR

⍝ —
6⍭7
⍝ error: DOMAIN ERROR

⍝ — There is no prime strictly below two
¯2⍭2
⍝ error: DOMAIN ERROR

⍝⍝ Windows

⍝ — Full vector windows overlap without padding
3↕ι5ₓ   ⍝ [0 1 2◇1 2 3◇2 3 4]ₓ

⍝ — Monadic `↕` gives the adjacent pairs, as `2↕` does
↕1 4 9 16   ⍝ [1 4◇4 9◇9 16]

⍝ — Window-position axes precede the two-dimensional window axes
2 2↕2 3ρι6ₓ   ⍝ (1 2 2 2ρ0 1 3 4 1 2 4 5)ₓ

⍝ — One window length slides along the leading axis, retaining whole rows
2↕3 2ρι6ₓ   ⍝ (2 2 2ρ0 1 2 3 2 3 4 5)ₓ

⍝ — An oversized window produces no windows but retains window shape and character fill
4↕"ab"   ⍝ 0 4ρ' '

⍝ — Zero-length windows occur at every boundary, including both ends
0↕"ab"   ⍝ 3 0ρ' '

⍝ — No window axes leaves the argument unchanged
⍬↕2 3ρι6ₓ   ⍝ 2 3ρι6ₓ

⍝ — Zero-length and nonempty window axes combine without losing the frame
0 2↕2 3ρι6ₓ   ⍝ (3 2 0 2ρ0)ₓ

⍝ — Negative sizes give stencil windows, including even sizes
(¯4↕ι5ₓ)≡⊢⌺4ι5   ⍝ $t

⍝ — Padded matrix windows with movements match stencil windows
([¯3 ¯2◇2 1]↕4 5ρι20ₓ)≡⊢⌺[3 2◇2 1] 4 5ρι20ₓ   ⍝ $t

⍝ window-fold-slides — A fold along a vector's or matrix's windows slides over the source, directly for narrow windows and by van Herk-Gil-Werman for wide ones, and matches folding each window alone, NaN included
•prefs ["seed":0]
v←¿3000ρ0
i←17 1000
v.[i]←$n
w←¿45000ρ0
m←¿[130 130]ρ0
j←¿3000ρ100ₓ
b←0=¿3000ρ3ₓ
[+/50↕v ; ⌈/50↕w ; ⌊/3↕w ; +/+/3 3↕m ; +/50↕j ; ∨/50↕b ; ⌈⌿3↕w ; ↑["sliding fold"]∊(•explain "+/50↕v").routes.route]
⍝ =>
•prefs ["seed":0] ◇ v←¿3000ρ0 ◇ i←17 1000 ◇ v.[i]←$n ◇ w←¿45000ρ0 ◇ m←¿[130 130]ρ0 ◇ j←¿3000ρ100ₓ ◇ b←0=¿3000ρ3ₓ
[({+/ω}⍤1)50↕v ; ({⌈/ω}⍤1)50↕w ; ({⌊/ω}⍤1)3↕w ; ({+/,ω}⍤2)3 3↕m ; ({+/ω}⍤1)50↕j ; ({∨/ω}⍤1)50↕b ; ({⌈/ω}⍤1)⍉3↕w ; $t]

⍝ window-axis-fold-slides — A fold along two axes of windows whose positions each hold several items, as pooling over channels has them, folds both axes in one pass over the source, for windows that tile or slide, under Rank too, and matches folding one axis at a time
a←¿[256 256 4]ρ0
j←(¿[130 130 2]ρ100)ₓ
r←¿[16 64 64 4]ρ0
∧/[((⌈/₂ ₃)[[2 2]◇[2 2]]↕a)≡(⌈/₂)(⌈/₂)[[2 2]◇[2 2]]↕a;((+/₂ ₃)3 3↕j)≡(+/₂)(+/₂)3 3↕j;({⌈/₂ ₃ [[2 2]◇[2 2]]↕ω}⍤3 r)≡{⌈/₂⌈/₂ [[2 2]◇[2 2]]↕ω}⍤3 r;↑["sliding fold"]∊(•explain "(⌈/⍠2 3)[[2 2]◇[2 2]]↕a").routes.route]
⍝ =>
$t

⍝ — Under `∂`, a maximum or minimum of windows takes each window's first extreme from the source, as the fold of built windows does
w←¿1000ρ0 ◇ t←⌊10×w ◇ ∧/[({+/,⌈/50↕ω}∂ w)≡{+/,⌈/1×50↕ω}∂ w;({+/,⌊/50↕ω}∂ t)≡{+/,⌊/1×50↕ω}∂ t;({+/,⌈/3↕ω}∂ t)≡{+/,⌈/1×3↕ω}∂ t]   ⍝ $t

⍝ window-sum-gradient-slides — Under `∂`, a sum along the windows' axis gives each item the sum of the cotangents of the windows that read it, at both ends and along a matrix's first axis, as summing built windows does
x←1.0×ι10
m←[6 4]ρ1.0×ι24
c←[4 4]ρ1.0+ι16
[{+/(1+ι8)×+/3↕ω}∂ x ; ({+/,c×+/⍠1⁝3↕ω}∂ m)≡{+/,c×+/⍠1⁝1×3↕ω}∂ m ; ({+/(1+ι6)×+/5↕ω}∂ x)≡{+/(1+ι6)×+/1×5↕ω}∂ x]
⍝ =>
[[1 3 6 9 12 15 18 21 15 8] $t $t]

⍝ window-sum-gradient-inner-axis — An inner-axis window sum transposes as a sliding sum and replays with the current input
f←{+/,⊼+/1 3↕ω} ◇ x←2 5ρ1+ι10 ◇ [f∂x ; f∂x+1]   ⍝ [[12 30 54 42 24◇42 90 144 102 54] [18 42 72 54 30◇48 102 162 114 60]]

⍝ window-sum-gradient-strided — Overlapping strided windows add each cotangent back to every source position they read
f←{+/,⊼+/["size":3 "step":2]↕ω} ◇ x←1+ι9 ◇ [f∂x ; f∂x+1]   ⍝ [[12 12 36 24 60 36 84 48 48] [18 18 48 30 72 42 96 54 54]]

⍝ — With an edge mode in an options record, every windowed axis is centred, and its edges read by that mode
["size":3 "edge":"wrap"]↕1 2 3 4   ⍝ [4 1 2◇1 2 3◇2 3 4◇3 4 1]

⍝ — Clamped, reflected with a movement, and symmetric windows
x←ι5ₓ
[["size":3 "edge":"clamp"]↕x;["size":3 "edge":"reflect" "step":2]↕x;["size":4 "edge":"symmetric"]↕x]
⍝ =>
[[0 0 1◇0 1 2◇1 2 3◇2 3 4◇3 4 4]ₓ [1 0 1◇1 2 3◇3 4 3]ₓ [0 0 1 2◇0 1 2 3◇1 2 3 4◇2 3 4 4]ₓ]

⍝ — A record without an edge mode reads as the plain specification does, and the fill mode pads as a negative size does
x←ι5ₓ
∧/[(["size":[3]]↕x)≡3↕x;(["size":¯3]↕x)≡¯3↕x;(["size":3 "edge":"fill"]↕x)≡¯3↕x;(["size":[3 2] "step":[1 2]]↕4 5ρι20ₓ)≡[3 2◇1 2]↕4 5ρι20ₓ]
⍝ =>
$t

⍝ window-padded-fold-slides — Folds of wrapped, clamped and filled windows slide over the padded source, a chosen fill included, and a product of them reads the windows in blocks
•prefs ["seed":0]
v←¿3000ρ0
k←¿3 4ρ0
wr←["size":50 "edge":"wrap"]
cl←["size":3 "edge":"clamp"]
fl←["size":¯51 "fill":2]
[+/wr↕v ; ⌈/cl↕v ; +/fl↕v ; ↑["sliding fold"]∊(•explain "+/wr↕v").routes.route ; ↑["sliding fold"]∊(•explain "+/fl↕v").routes.route ; ([3000 3]ρcl↕v)+.×k]
⍝ =>
•prefs ["seed":0] ◇ v←¿3000ρ0 ◇ k←¿3 4ρ0 ◇ wr←["size":50 "edge":"wrap"] ◇ cl←["size":3 "edge":"clamp"] ◇ fl←["size":¯51 "fill":2]
[({+/ω}⍤1)wr↕v ; ({⌈/ω}⍤1)cl↕v ; ({+/ω}⍤1)fl↕v ; $t ; $t ; (1×[3000 3]ρcl↕v)+.×k]

⍝ —
["size":3 "pad":1]↕ι3ₓ
⍝ error: DOMAIN ERROR

⍝ —
["size":3 "edge":"nope"]↕ι3ₓ
⍝ error: DOMAIN ERROR

⍝ —
["edge":"wrap"]↕ι3ₓ
⍝ error: DOMAIN ERROR

⍝ —
["size":0 "edge":"wrap"]↕ι3ₓ
⍝ error: DOMAIN ERROR

⍝ —
0.5↕ι3ₓ
⍝ error: DOMAIN ERROR

⍝ —
2↕3
⍝ error: RANK ERROR

⍝ —
1 2↕ι3ₓ
⍝ error: RANK ERROR

⍝ —
[[2]◇]↕ι3ₓ
⍝ error: LENGTH ERROR

⍝ —
(1 1 1ρ2)↕ι3ₓ
⍝ error: RANK ERROR

⍝ —
[[2]◇[0]]↕ι3ₓ
⍝ error: DOMAIN ERROR

⍝ —
¯4↕ι2ₓ
⍝ error: DOMAIN ERROR

⍝⍝ Assigned inverses, under and trajectories

⍝ — Negative power uses an assigned inverse
f←{ω+1} ◇ f⁻←{ω-1} ◇ f⍣¯2⁝5   ⍝ 3

⍝ — A dyadic assigned inverse recovers the right argument with the left fixed
f←{α+ω} ◇ f⁻←{ω-α} ◇ 3 f⁻ 8   ⍝ 5

⍝ — Binding the left argument retains the assigned inverse
f←{α+ω} ◇ f⁻←{ω-α} ◇ (3↣f)⁻8   ⍝ 5

⍝ — Inverting a function with an assigned inverse recovers the function
f←{ω+1} ◇ f⁻←{ω-1} ◇ (f⁻)⁻5   ⍝ 6

⍝ — Assigning an inverse inside a dfn updates the nearest binding, as selective assignment does
f←{ω+1}
g←{ω-1}
{f⁻←g ◇ 0}0
f⁻ 5
⍝ =>
4

⍝ — Dyadic under transforms both arguments, then inverts the result
3 +@ 2× 4   ⍝ 7

⍝ — Under writes back through an overtake, rotated or padding a matrix, and leaves out the fills
v←1+ι6
m←[2 3]ρι6
[(10×)@(8↑) v ; (10×)@(¯8↑) v ; (10×)@(¯1⌽8↑) v ; (1+)@([3 4]↑) m ; (1+)@([¯3 ¯4]↑) m ; 0@(9↑) v]
⍝ =>
[[10 20 30 40 50 60] [10 20 30 40 50 60] [10 20 30 40 50 60] [1 2 3◇4 5 6] [1 2 3◇4 5 6] [0 0 0 0 0 0]]

⍝ — Monadic under changes coordinates before and after reversal
⌽@ 1+ 1 2 3   ⍝ 3 2 1

⍝ under-dfn-selector — A dfn selector picks what Under changes, as its body selects
r←["a":1 "b":2] ◇ (1+)@{ω.a} r   ⍝ ["a":2 "b":2]

⍝ —
v←10 20 30 ◇ (1+)@{ω.[⍸ω>15]} v   ⍝ 10 21 31

⍝ —
v←10 20 30 ◇ (1+)@{2↑⌽ω} v   ⍝ 10 21 31

⍝ —
v←10 20 30 ◇ (1+)@{m←ω>15 ◇ m#ω} v   ⍝ 10 21 31

⍝ —
v←10 20 30 ◇ (1+)@{[ω₀ ω₂]} v   ⍝ 11 20 31

⍝ — Each inside a selector selects each item
v←10 20 30 ◇ (1+)@{{ω}¨ω} v   ⍝ 11 21 31

⍝ — Rank inside a selector writes each cell's selection back, also on Rank's call for each cell, whose results join as one node (`Value::mix`)
m←[2 3]ρι6 ◇ (100+)@{{¯2↑ω}⍤1⁝ω} m   ⍝ [0 101 102◇3 104 105]

⍝ under-selector-once — Under calls its selector once
n←0
v←10 20 30
r←(1+)@{n+←1 ◇ 1↑ω} v
n r
⍝ =>
[1 [11 20 30]]

⍝ under-dfn-selector-derivative — A dfn selector works under ∂
{+/(2×)@{1↑ω} ω}∂ 1 2 3   ⍝ 2 1 1

⍝ under-walk-column — A selection that reads its target in a pattern writes back along the same pattern
(1ₓ+)@{[: 0]⌷ω} [3 2]ρι6ₓ   ⍝ [1 1◇3 3◇5 5]ₓ

⍝ under-replicate-repeated — A count of 2 selects an item twice, and both of its writes give it the same value
(1+)@(1 0 2↣#) 10 20 30   ⍝ 11 20 31

⍝ under-each-nested — Under and selective assignment inside Each over a nested array write into each item
[{10@(1↑)ω}¨[1 2;3 4 5] ; {(1↑ω)←0 ◇ ω}¨[1 2;3 4 5]]   ⍝ ([10 2] [10 4 5]◇[0 2] [0 4 5])

⍝ — A count function runs once on the original argument, before the state changes
calls←0
count←{calls+←1 ◇ ≢ω}
r←,↢0⍣count 1 2
[r;calls]
⍝ =>
[1 2 0 0;1]

⍝ — The left argument sets the count. Unary calls successor monadically
3≥ᵘ⍣⊣5   ⍝ 8

⍝ — A count function can return an array of counts
≥⍣{0 2}10   ⍝ 10 12

⍝ — Power preserves the count array's shape, including negative and repeated counts
1+ ⍣[3 ¯2◇0 3] 10   ⍝ [13 8◇10 13]

⍝ — A singleton count vector adds a singleton result frame
+⍣[1] 2   ⍝ ,2

⍝ — Each state is one item, whatever its length
{ω,1}⍣0 1 2 ,2   ⍝ (2◇2 1◇2 1 1)

⍝ — Empty counts never call the operand, and give an empty array of the counts' shape with the argument's fill as prototype
{1÷0}⍣(0 2ρ0) "ab"   ⍝ 0 2ρ⊂"  "

⍝ — Counts from 0 give the starting value and each step
1+⍣(ι4ₓ) 5   ⍝ 5 6 7 8

⍝ — Negative counts follow the inverse
1+⍣(-ι3ₓ) 5   ⍝ 5 4 3

⍝ — A one-item vector holding a predicate keeps every state, including the one that satisfies the test
1 +⍣[{α=3}] 0   ⍝ 0 1 2 3

⍝ — Fixed-point history includes both the initial and unchanged next value
⊢⍣[≡] 4   ⍝ 4 4

⍝ — An infinite count and a Match predicate agree on this Newton step
{0.5×ω+2÷ω}⍣∞⁝1   ⍝ {0.5×ω+2÷ω}⍣≡ˢ(1)

⍝ — An infinite count can sit in a list of counts
{⌊ω÷2}⍣[0 1 ∞] 100ₓ   ⍝ [100 50 0]ₓ

⍝ — A negative infinite count runs the inverse until it converges
d←{2×ω} ◇ d⁻←{⌊ω÷2} ◇ d⍣¯∞⁝100   ⍝ 0ₓ

⍝ — A zero count in a list keeps the initial value without calling the operand
{1÷0}⍣[0] "ab"   ⍝ ["ab"]

⍝ — A named predicate list uses ordinary function calls and global lookup
limit←4
stop←[{α≥limit}]
1+⍣stop 1   ⍝ 1 2 3 4

⍝ — Counts must be whole or infinite
+⍣0.5(1)
⍝ error: DOMAIN ERROR

⍝ — A list of counts is not inverted as if it were ordinary repeated application
((1+)⍣ ι3ₓ)⁻1 2 3
⍝ error: DOMAIN ERROR

⍝ — Parenthesizing power leaves the following backslash as ordinary scan
(+⍣1)\1 2 3   ⍝ 1 3 6

⍝ — An assigned inverse recovers the right argument only, so it gives no left-argument inverse
p←+ ◇ p⁻←- ◇ (p↢3)⁻8
⍝ error: DOMAIN ERROR

⍝ —
+⍣0 0.5(1)
⍝ error: DOMAIN ERROR

⍝ — Repeated power counts reuse iterates rather than calling the operand again
f←{⎕←ω+1} ◇ f⁻←{⎕←ω-1} ◇ f⍣3 ¯2 3 0⁝0
3 ¯2 3 0
⍝ ⎕: 1\n2\n3\n¯1\n¯2

⍝ — Under transforms right then left, calls the operand, then applies the inverse
g←{⎕←ω ◇ 2×ω} ◇ g⁻←{⎕←ω ◇ ω÷2} ◇ 3(+@g)4
7
⍝ ⎕: 4\n3\n14

⍝⍝ Inverse power

⍝ — Inverting x×exp(x) gives the principal Lambert W function
W←×↢*⍨⁻ ◇ ⌊1E12×W [0 1 *1 ¯0.1 1j1]
0 567143290409 1000000000000 ¯111832559159 656966069230j325450339413

⍝ — Lambert W reaches -1 at its real branch point -1/e
W←×↢*⍨⁻ ◇ W ¯1÷*1   ⍝ ¯1

⍝ — Lambert W pervades nested exact input and produces approximate values
W←×↢*⍨⁻ ◇ W [[0 0]ₓ 0ρ0ₓ]   ⍝ [0 0;⍬]

⍝ — Check W(x)exp(W(x))=x across tiny and large real inputs
W←×↢*⍨⁻
x←1E¯100 ¯1E¯100 1E¯12 ¯1E¯12 0.099 ¯0.099 1E300
∧/1E¯12>|1-(W x)×(*W x)÷x   ⍝ $t

⍝ — Check the Lambert W inverse identity on complex inputs
W←×↢*⍨⁻
x←¯1j0.1 1j¯1
∧/1E¯12>|1-(W x)×(*W x)÷x   ⍝ $t

⍝ — A real Lambert W argument below -1/e gives the complex principal value
×↢*⍨⁻ ¯1   ⍝ ¯0.31813150520476396j1.3372357014306895

⍝ — An array of real arguments reruns on complex numbers where an item lies below -1/e
×↢*⍨⁻ ,¯1   ⍝ [¯0.31813150520476396j1.3372357014306895]

⍝ —
×↢*⍨⁻ 'a'
⍝ error: DOMAIN ERROR

⍝ — Invert an outer subtraction with its right vector fixed
(-⊗↢4 5)⁻[¯3 ¯4◇¯2 ¯3]   ⍝ 1 2

⍝ — Invert an outer subtraction with its left vector fixed
4 5↣(-⊗)⁻[3 2◇4 3]   ⍝ 1 2

⍝ — Outer-product inversion preserves exact rational results
(×⊗↢[4 5]ₓ)⁻[2ᵣ 5r2◇1ᵣ 5r4]   ⍝ 1r2 1r4

⍝ — A fixed matrix occupies the trailing axes of the outer-product result
(×⊗↢[1 2◇3 4])⁻3 2 2ρ1 2 3 4 2 4 6 8 3 6 9 12   ⍝ 1 2 3

⍝ — Outer inversion with a fixed number recovers a vector
4↣(×⊗)⁻4 8   ⍝ 1 2

⍝ — Removing the fixed vector's axes can leave a scalar
(×⊗↢4 5)⁻4 5   ⍝ ⊂1

⍝ — Outer inversion recovers an empty argument from an empty result frame
(+⊗↢4 5)⁻0 2ρ0   ⍝ ⍬

⍝ — With the left vector fixed, the remaining axes describe the recovered matrix
4 5↣(-⊗)⁻2 2 2ρ3 2 1 0 4 3 2 1   ⍝ [1 2◇3 4]

⍝ — Outer inversion preserves zero dimensions in the recovered frame
(+⊗↢4 5)⁻3 0 2ρ0   ⍝ 3 0ρ0

⍝ — Every outer-product cell must imply the same recovered value
(×⊗↢4 5)⁻[4 5◇8 11]
⍝ error: DOMAIN ERROR

⍝ — The result axes must agree with the fixed outer-product argument
(×⊗↢4 5)⁻2 3ρι6ₓ
⍝ error: DOMAIN ERROR

⍝ — An empty fixed argument contains no information to invert
(×⊗↢⍬)⁻2 0ρ0
⍝ error: DOMAIN ERROR

⍝ — Multiplication by an all-zero fixed argument is not invertible
(×⊗↢0 0)⁻2 2ρ0
⍝ error: DOMAIN ERROR

⍝ — Inverse iota returns the generating shape as an exact vector
ι⁻0 1 2   ⍝ [3]ₓ

⍝ — Inverse iota also recognizes multidimensional index arrays
ι⁻ι[2 3]ₓ   ⍝ [2 3]ₓ

⍝ —
1(+⍣¯3)10   ⍝ 7

⍝ — Invert a Celsius-to-Fahrenheit section in reverse function order
(32+1.8×)⁻32 212   ⍝ 0 100

⍝ — Inverse sum scan recovers successive differences
+\⁻1 3 6 10   ⍝ 1 2 3 4

⍝ — Inverse scan retains the exact numeric domain
+\⁻[1 3 6]ₓ   ⍝ [1 2 3]ₓ

⍝ — Inverse Boolean xor scan recovers changes between adjacent values
≠\⁻[1 1 0 0]ₓ   ⍝ [1 0 1 0]ₓ

⍝ — Inverse base-two decode chooses the required number of digits
2↣⊥⁻9   ⍝ 1 0 0 1

⍝ — Exact base and value produce exact inverse-decode digits
2ₓ↣⊥⁻9ₓ   ⍝ [1 0 0 1]ₓ

⍝ — Invert mixed-radix time decoding into hours, minutes and seconds
[0 60 60]ₓ↣⊥⁻3661ₓ   ⍝ [1 1 1]ₓ

⍝ — Inverse encode decodes the supplied digits
2ₓ↣⊤⁻[1 0 1]ₓ   ⍝ 5ₓ

⍝ — Inverse decode permits a fractional least-significant digit
2↣⊥⁻2.5   ⍝ 1 0.5

⍝ — Inverse transpose applies the inverse axis permutation
1 0↣⍉⁻2 3ρι6ₓ   ⍝ [0 3◇1 4◇2 5]ₓ

⍝ — Inverting self-addition halves the argument exactly
+⍨⁻3ᵣ   ⍝ 3r2

⍝ — Inverse sine selects a branch which maps back to the input
1↣○1↣○⁻0.5   ⍝ 0.5

⍝ — Inverse sine within the real domain has no imaginary component
⊢/∨1↣○⁻0.5   ⍝ 0

⍝ — sqrt(1+x²) avoids overflowing its intermediate square
4○1E300   ⍝ 1E300

⍝ — Signed sqrt(x²-1) avoids intermediate overflow for large negative x
4○⁻¯1E300   ⍝ ¯1E300

⍝ — Inversion preserves rank-zero application
(2ₓ↣+⍤0)⁻[3 4]ₓ   ⍝ [1 2]ₓ

⍝ — Inverse where counts repeated indices
⍸⁻0 2 2   ⍝ [1 0 2]ₓ

⍝ — Inverse where infers multidimensional shape from coordinate vectors
⍸⁻[0 1;1 0]   ⍝ [0 1◇1 0]ₓ

⍝ — Inverse where of no indices returns an empty exact count vector
⍸⁻⍬   ⍝ ⍬ₓ

⍝ — Zero needs no digits in minimal-width inverse decode
2↣⊥⁻0   ⍝ ⍬

⍝ —
3ₓ+⁻5ₓ   ⍝ 2ₓ

⍝ — Inversion distributes through each
(2ₓ↣+)¨⁻[3 4]ₓ   ⍝ [1 2]ₓ

⍝ — Inverting self-multiplication selects the positive square root
×⍨⁻4   ⍝ 2

⍝ —
⌽⁻ι3ₓ   ⍝ [2 1 0]ₓ

⍝ —
⊂⁻⊂[1 2]ₓ   ⍝ [1 2]ₓ

⍝ — Multiplication by zero has no inverse
0↣×⁻0
⍝ error: DOMAIN ERROR

⍝ — Inverse where counts positions in any order
⍸⁻3 1   ⍝ [0 1 0 1]ₓ

⍝ —
⍸⁻¯1
⍝ error: DOMAIN ERROR

⍝ —
2↣⊥⁻¯1
⍝ error: DOMAIN ERROR

⍝ — Inverse decode keeps the low digits of a value beyond its radix range
2 2↣⊥⁻5   ⍝ 0 1

⍝⍝ Inverse combinations

⍝ — An array at the start of a train binds the following function's left argument
(3+)⁻8   ⍝ 5

⍝ — Right binding requires inversion with respect to the left argument of composition
(+↢-↢2)⁻3   ⍝ 5

⍝ — Commute swaps which argument must be recovered
2 (+↢-)⍨⁻ 3   ⍝ 5

⍝ — Invert atop with a fixed right argument
(÷∘-↢2)⁻0.5   ⍝ 4

⍝ — Invert over with a fixed right argument
(-⍥-↢2)⁻¯3   ⍝ 5

⍝ — Before transforms the fixed left argument before solving for the right
3 -↣+⁻ 7   ⍝ 10

⍝ — Right-bound before also inverts the left-side transformation
(-↣+↢3)⁻¯7   ⍝ 10

⍝ — Right-bound each recovers every left element
(-¨↢2)⁻3 4   ⍝ 5 6

⍝ — Right-bound rank recovers vector cells against the fixed number
(-⍤1 0↢2)⁻3 4   ⍝ 5 6

⍝ — Invert left-accumulating subtraction scan
-\⁻1 ¯1 ¯4   ⍝ 1 2 3

⍝ — Inverse seeded scan uses the seed to recover the first input
10-\⁻9 7 4   ⍝ 1 2 3

⍝ — A weak seed takes the width of the items' floats, as a scan's seed does, so it doesn't widen them
v←0.5+\⁻1.5 3.5 6.5ₛ ◇ [(•storage v).kind;v]   ⍝ ["float32";1 2 3]

⍝ — Binding the seed retains scan inversion
10↣(+\)⁻11 13 16   ⍝ 1 2 3

⍝ — Scan inversion calls the composed operand's inverse
⍝⍝⍝ gap itemwise "inverse scan": a composed scan inverse should use whole-array adjacent pairs
(-↢-)\⁻1 3 6   ⍝ 1 2 3

⍝ — Inverting seeded division scan retains exact fractions
2ᵣ÷\⁻1ᵣ 1r3 1r12   ⍝ [2 3 4]ᵣ

⍝ — Axis-one scan inversion uses a separate seed for each column
⍉ 10 20 +\⁻⍤0 1 [11 22◇14 26]ᵀ   ⍝ [1 2◇3 4]

⍝ —
+\⁻⍬   ⍝ ⍬

⍝ — A seeded scan of a number still needs its first step undone
10+\⁻13   ⍝ 3

⍝ — Inverse axis-enclosure restores both shape and axis order
(⊂₁ ₀)⁻ ⊂₁ ₀ [2 3 4]ρι24ₓ   ⍝ 2 3 4ρι24ₓ

⍝ — Inverse split restores the original matrix axis
(↓₀)⁻ ↓₀ [2 3]ρι6ₓ   ⍝ 2 3ρι6ₓ

⍝ — Inverse mix along an axis recovers the original nested vectors
⊃⁻₀ [1 4◇2 5◇3 6]   ⍝ [1 2 3;4 5 6]

⍝ — Inverting a pervasive function with an axis aligns the fixed left vector with rows
10 20 +⁻₀ [11 12 13◇24 25 26]   ⍝ [1 2 3◇4 5 6]

⍝ — A zero product prefix loses information about subsequent factors
×\⁻1 0 0
⍝ error: DOMAIN ERROR

⍝ — A zero product seed loses information from the first step
0 ×\⁻ 0 0
⍝ error: DOMAIN ERROR

⍝ — Monadic (-↣+) is constant zero, so its input cannot be recovered
-↣+⁻ 0
⍝ error: DOMAIN ERROR

⍝ — Rank checks agreement between row seeds and cells
1 2 3 (+\⁻)⍤0 1 [2 3]ρι6ₓ
⍝ error: LENGTH ERROR

⍝ — Inverse polar form rebuilds complex numbers
∧⁻ ∧ 3j4 1j1   ⍝ 3j4 1j1

⍝ — Inverse real and imaginary parts read the pairs on the last axis
∨⁻ [3 4◇1 0]   ⍝ 3j4 1

⍝ — Inverse cis and inverse real and imaginary parts keep 32-bit parts
{(•storage ω).kind}¨[○⁻○1.5ₛ ; ∨⁻[1.5 2.5]ₛ]   ⍝ "complex64" "complex64"

⍝ — Inverse grade gives an array whose grade is the permutation
⍋⁻ 2 0 1   ⍝ [1 2 0]ₓ

⍝ — Inverse grade down
⍒ ⍒⁻ 2 0 1   ⍝ [2 0 1]ₓ

⍝ — Only a permutation is a grade
⍋⁻ 2 2 1
⍝ error: DOMAIN ERROR

⍝ — Inverse execute writes source that execute reads back
⍎⁻ [1 2.5;"ab"]   ⍝ "[[1 2.5]ₚ ""ab""]"

⍝ — Inverse ravel and table give back a vector
[,⁻ 1 2 3;⍪⁻ ⍪1 2 3]   ⍝ [1 2 3;1 2 3]

⍝ — A join always has an axis, so no argument catenates to give an atom
2,⁻5
⍝ error: DOMAIN ERROR

⍝ — A large array widens where a zero divides and where a root is complex
3↑÷⌊ι70000   ⍝ [9223372036854775807 1 0]ₓ
3↑√-(ι70000)ₓ   ⍝ (√0),√-1 2

⍝ — Inverse pairs and windows rebuild the array
[↕⁻ ↕ι4ₓ;3↕⁻ 3↕"abcde"]   ⍝ [0 1 2 3;"abcde"]ₓ

⍝ — Inverse reshape with the shape fixed ravels
2 3ρ⁻ 2 3ρι6ₓ   ⍝ [0 1 2 3 4 5]ₓ

⍝ — Inverse index-of with the table fixed selects from it
"abc"ι⁻ 2 0   ⍝ "ca"

⍝ — An index that wasn't found reads the fill
"abc"ι⁻ 3   ⍝ ' '

⍝ — Inverse keyed with the keys fixed removes them
"a" "b":⁻ ["a":1 "b":2]   ⍝ 1 2

⍝ — Equal on Booleans is its own inverse
1 0=⁻ 1 1   ⍝ $t $f

⍝ — Inverse partitioned enclose and partition join the parts
[1 2 0⊂⁻ 1 2 0⊂1 2 3;1 1 2⊆⁻ 1 1 2⊆1 2 3]   ⍝ [1 2 3;1 2 3]

⍝ — A partition that dropped items has no argument
0 1 1⊂⁻ (2◇3)
⍝ error: DOMAIN ERROR

⍝ — Inverse •ucs converts back, with or without an encoding
[•ucs⁻ 97 98;"UTF-8" •ucs⁻ 195 169]   ⍝ ["ab";"é"]

⍝ — A distribution's cdf and quantile invert each other
d←•distribution "normal" ◇ [d.cdf⁻ 0.5;d.quantile⁻ 0]   ⍝ 0 0.5

⍝ route-batched-sample-shape — Each requested sample shape contributes one cell
⍝⍝⍝ gap fallbacks "an earlier stop: a cell's value": sampling should accept batched shape vectors
d←•distribution "normal" ◇ ρ{d.sample ω}⍤1[1 2◇1 2]   ⍝ [2 1 2]ₓ

⍝ — Inverse •decompose multiplies SVD factors back into the matrix
"svd" •decompose⁻ "svd" •decompose 3 2ρ1 2 3 4 5 6
⍝ =>
[1 2◇3 4◇5 6]

⍝ — Inverse •decompose multiplies thin QR factors of a wide matrix back
"qr" •decompose⁻ "qr" •decompose 2 3ρ1 2 3 4 5 6
⍝ =>
[1 2 3◇4 5 6]

⍝ — Inverse •decompose multiplies a complex Cholesky factor by its conjugate transpose
"cholesky" •decompose⁻ "cholesky" •decompose 2 2ρ4 1j1 1j¯1 3
⍝ =>
[4 1j1◇1j¯1 3]

⍝ — Inverse •decompose rebuilds a matrix from complex eigenvalues and eigenvectors
"eigen" •decompose⁻ "eigen" •decompose 2 2ρ0 ¯1 1 0
⍝ =>
[0 ¯1◇1 0]

⍝ — Eigenvectors that aren't independent can't give back a defective matrix
"eigen" •decompose⁻ "eigen" •decompose 2 2ρ1 1 0 1
⍝ error: DOMAIN ERROR

⍝ — Inverse •decompose needs factors whose sizes agree
"qr" •decompose⁻ ["q":2 2ρ1 0 0 1;"r":3 3ρ1]
⍝ error: LENGTH ERROR

⍝ — Under writes back through the positions that ↕ selects
(10×)@↕ 1 2 3   ⍝ 10 20 30

⍝⍝ Compact integers and promotion

⍝ — The mean of machine integers uses floor division
avg←+/÷≢ ◇ avg [1 2 4]ₓ   ⍝ 2ₓ

⍝ —
+/ι4ₓ   ⍝ 6ₓ

⍝ —
×/1ₓ+ι4ₓ   ⍝ 24ₓ

⍝ —
[1 2]ₓ+.×[3 4]ₓ   ⍝ 11ₓ

⍝ —
⌊3r2   ⍝ 1ᵣ

⍝ —
⌈3r2   ⍝ 2ᵣ

⍝ —
|¯3ₓ   ⍝ 3ₓ

⍝ —
3ₓ⌊4ₓ   ⍝ 3ₓ

⍝ —
3ₓ⌈4ₓ   ⍝ 4ₓ

⍝ —
¯3ₓ|5ₓ   ⍝ ¯1ₓ

⍝ —
6ₓ∨4ₓ   ⍝ 2ₓ

⍝ —
6ₓ∧4ₓ   ⍝ 12ₓ

⍝ —
!20ₓ   ⍝ 2432902008176640000ₓ

⍝ —
5ₓ!10ₓ   ⍝ 252ₓ

⍝ —
2ₓ*10ₓ   ⍝ 1024ₓ

⍝ —
2ᵣ*¯1ₓ   ⍝ 1r2

⍝ —
2ₓ⊥[1 0 1]ₓ   ⍝ 5ₓ

⍝ —
≢[[1 2]ₓ;1r3 'a']   ⍝ 2ₓ

⍝ —
≢0ρ1ₓ   ⍝ 0ₓ

⍝ — Subtraction below i64 minimum wraps
¯9223372036854775808ₓ-1ₓ   ⍝ 9223372036854775807ₓ

⍝ — Multiplication above i64 maximum wraps
9223372036854775807ₓ×2ₓ   ⍝ ¯2ₓ

⍝ — In an array, a product above i64 maximum wraps, beside products that fit
[9223372036854775807 1 2]ₓ×2ₓ   ⍝ ¯2ₓ 2ₓ 4ₓ

⍝ — A keyed sum above i64 maximum wraps and keeps its keys
["a":9223372036854775807ₓ "b":1ₓ]+["a":1ₓ "b":2ₓ]   ⍝ ["a":¯9223372036854775808ₓ "b":3ₓ]

⍝ — A keyed difference below i64 minimum wraps, aligning keys that come in another order
["a":¯9223372036854775808ₓ "b":5ₓ]-["b":2ₓ "a":1ₓ]   ⍝ ["a":9223372036854775807ₓ "b":3ₓ]

⍝ — An exact sum remains exact at the i64 boundary
+/[9223372036854775807 1 ¯1]ₓ   ⍝ 9223372036854775807ₓ

⍝ — Ordinary division remains approximate, unlike explicit exact arithmetic
1÷3 + 1÷6   ⍝ 0.5

⍝ —
1ₓ+0.5   ⍝ 1.5

⍝ — Tally counts outer items regardless of nested numeric domains
≢[[1 2]ₓ;3 4]   ⍝ 2ₓ

⍝ —
≢"abc"   ⍝ 3ₓ

⍝ —
≢0ρ⊂1ₓ 2   ⍝ 0ₓ

⍝ —
=/⍬   ⍝ $t

⍝ —
≠/⍬   ⍝ $f

⍝ — An empty reduction by ∧ or ∨ on Booleans gives Booleans, as one by = or ≠ does, and so does an empty inner axis in ∨.∧
{(•storage ω).kind}¨[∧/[2 0]ρ$t ∨/[2 0]ρ$t ([2 0]ρ$t)∨.∧[0 3]ρ$t]   ⍝ "bool" "bool" "bool"

⍝ — Empty nested roll retains an exact vector prototype
↑¿0ρ⊂[1 2]ₓ   ⍝ [0 0]ₓ

⍝ — Machine integer arithmetic gives integer storage
v←[¯2 0 3]ₓ
x←[[1 2 6]ₓ÷[1 2 3]ₓ;ι3ₓ;1ₓ+[2 3]ₓ;10ₓ-[2 3]ₓ;[2 3]ₓ×4ₓ;[6 8]ₓ÷2ₓ;-[1 ¯2]ₓ;×[¯2 0 2]ₓ;(v>0)×v]
[x {(•storage ω).kind}¨x]
⍝ =>
[[[1 1 2]ₓ [0 1 2]ₓ [3 4]ₓ [8 7]ₓ [8 12]ₓ [3 4]ₓ [¯1 2]ₓ [¯1 0 1]ₓ [0 0 3]ₓ] 9ρ⊂"integer"]

⍝ — Truth values are Booleans, whatever the arguments
x←["ab"∊"b";~0 1;0 1⊼1 1;0 1⊽0 0] ◇ [x {(•storage ω).kind}¨x]   ⍝ [[[$f $t] [$t $f] [$t $f] [$t $f]];4ρ⊂"bool"]

⍝ — Structural functions keep machine storage. A rational prototype stays unbounded
x←[⌽ι3ₓ;1⌽ι3ₓ;5↑ι3ₓ;1↓ι3ₓ;[[2 0]]⌷ι3ₓ;1 0 1#ι3ₓ;1 0 1#⁻[1 2]ₓ;+\ι3ₓ;-¨ι3ₓ;[1 2]ₓ∪[2 3]ₓ;[1 2]ₓ∩[2]ₓ;
  2ₓ~[1]ₓ;,⊃[[1 2]ₓ 3ₓ];,⍉2 2ρι4ₓ;,(1ₓ+ι2ₓ)×⊗1ₓ+ι2ₓ;0ₓ@1ι3ₓ;{+/,ω}⌺3ι3ₓ;[2 2]ₓ⊤3ₓ;ρ2 3ρ1ₓ;ι0ₓ;ρ1ₓ;↑0ρ⊂1r2 1r3]
[x {(•storage ω).kind}¨x]
⍝ =>
[[[2 1 0]ₓ;[1 2 0]ₓ;[0 1 2 0 0]ₓ;[1 2]ₓ;[2 0]ₓ;[0 2]ₓ;[1 0 2]ₓ;[0 1 3]ₓ;[0 ¯1 ¯2]ₓ;[1 2 3]ₓ;[2]ₓ;
  [2]ₓ;[1 2 3 0]ₓ;[0 2 1 3]ₓ;[1 2 2 4]ₓ;[0 0 2]ₓ;[1 3 3]ₓ;[1 1]ₓ;[2 3]ₓ;⍬ₓ;⍬ₓ;[0 0]ᵣ];(21ρ⊂"integer"),⊂"mixed"]

⍝ — Machine arithmetic wraps past the i64 range
[9223372036854775807ₓ+1ₓ ¯9223372036854775808ₓ÷¯1ₓ -¯9223372036854775808ₓ |¯9223372036854775808ₓ 2ₓ*63ₓ]
5ρ¯9223372036854775808ₓ

⍝ — Machine arithmetic stays machine; unbounded results stay rational even when they fit i64
x←[(9223372036854775807ₓ+[1 0]ₓ)-1ₓ 9223372036854775808r1-[1 2]ₓ]
[x {(•storage ω).kind}¨x]
⍝ =>
[[9223372036854775807 9223372036854775806]ₓ [9223372036854775807ᵣ 9223372036854775806ᵣ];"integer" "mixed"]

⍝ — Roll gives each result the exactness of its bound. Iota gives exact results only for exact arguments
{(•storage ω).kind}¨[¿0ₓ;¿3ₓ 3;↑↑ι[2 3]ₓ;↑↑ι2 3]   ⍝ "float64" "mixed" "integer" "float64"

⍝ — An exact number beside an approximate one gives an approximate result
[0∨3ₓ 3ₓ∨0 1ₓ×3 3ₓ+0]   ⍝ 3 3 3 3

⍝⍝ Matrix division

⍝ — Matrix division of machine integers uses floating arithmetic
⌹2ₓ   ⍝ 0.5

⍝ — An exact overdetermined solve recovers the line y=1+2x
[3 5 7]ᵣ⌹[1 1◇1 2◇1 3]ᵣ   ⍝ [1 2]ᵣ

⍝ — A vector pseudoinverse divides by the squared norm
⌹[1 2]ₓ   ⍝ 0.2 0.4

⍝ — Exact matrix inversion handles a zero leading pivot
⌹[0 2◇1 0]ᵣ   ⍝ [0ᵣ 1ᵣ◇1r2 0ᵣ]

⍝ — Triangular float inversion preserves whole path counts
⌹[1 ¯1 0◇0 1 ¯1◇0 0 1]   ⍝ [1 1 1◇0 1 1◇0 0 1]

⍝ — Square complex solve with row pivoting
2j2 4⌹[0 1j1◇2 0]   ⍝ 2 2

⍝ — Inverting a zero-column matrix exchanges its dimensions
⌹3 0ρ0ₓ   ⍝ 0 3ρ0

⍝ — Solving for no unknowns preserves the number of right-hand sides
(3 2ρ1)⌹3 0ρ0   ⍝ 0 2ρ0

⍝ — The pseudoinverse of zero is zero
⌹0   ⍝ 0

⍝ — A singular matrix gives its pseudoinverse, the solution with the least norm
⌹2 2ρ1
⍝ =>
[0.25 0.25◇0.25 0.25]

⍝ — The exact solver gives the pseudoinverse of a singular matrix in rationals
⌹2 2ρ1ᵣ
⍝ =>
[1r4 1r4◇1r4 1r4]

⍝ — A wide exact system gives its solution with the least norm
[1 2]ᵣ⌹[1 0 1◇0 1 0]ᵣ
⍝ =>
[1r2 2ᵣ 1r2]

⍝ — A rank-deficient tall exact matrix gives its least-squares solution with the least norm
[3 6 9]ᵣ⌹[1 2◇2 4◇3 6]ᵣ
⍝ =>
[3r5 6r5]

⍝ — A rank-deficient tall float matrix gives its pseudoinverse, through the QR factorization that the SVD of a tall matrix starts from [atol=1e-18]
u←1+ι64 ◇ v←1+ι16 ◇ a←u×⊗v
⌹a
⍝ =>
(⍉(1+ι64)×⊗1+ι16)÷(+/(1+ι64)*2)×+/(1+ι16)*2

⍝ — A full-rank tall float matrix's pseudoinverse is a left inverse [atol=1e-12]
a←1○(1+ι64)×⊗1+ι16
(⌹a)+.×a
⍝ =>
(=⊗⍨ι16)×1.0

⍝ — Monadic -.× is the determinant, exact for exact numbers, and +.× the permanent
[-.×[1 2 3◇4 5 6◇7 8 10]ₓ +.×[1 2◇3 4]ₓ -.×[1j1 2◇3 4]]
⍝ =>
[¯3ₓ 10ₓ ¯2j4]

⍝ — Monadic f.g follows J's expansion on vectors, numbers, empty and tall matrices
⍝⍝⍝ allows declined "determinant: arguments that don't suit it": non-square arguments use the general expansion
⍝⍝⍝ allows declined "permanent: arguments that don't suit it": a non-square vector uses the general expansion
[-.×[1 2 3];+.×[1 2 3];-.×5;-.×0 0ρ0;-.×[1 2◇3 4◇5 6]]
⍝ =>
[2 6 5 1 0]

⍝ — Monadic f.g needs a matrix
-.×2 2 2ρι8ₓ
⍝ error: RANK ERROR

⍝ — Monadic f.g other than -.× expands at most 64 rows
+.×65 65ρ1
⍝ error: LIMIT ERROR

⍝ — Pure primitive bodies share the determinant form of -.×
{α-ω}.{α×ω}[1 2◇3 4]
⍝ =>
¯2

⍝ — •decompose's "lu" factors rebuild the matrix, and its options leave out vectors or complete QR
f←"lu" •decompose [1 2◇3 4]
["lu" •decompose⁻ f;f.p;ρ(["kind":"qr" "complete":$t]•decompose [1 2◇3 4◇5 6]).r;≢(["kind":"eigen" "vectors":$f]•decompose [2 1◇1 2]).values]
⍝ =>
[[1 2◇3 4] [1 0]ₓ [3 2]ₓ 2ₓ]

⍝ — Only svd and eigen can leave out their vectors
["kind":"qr" "vectors":$f]•decompose [1 2◇3 4]
⍝ error: DOMAIN ERROR

⍝ — Only qr has complete factors
["kind":"svd" "complete":$t]•decompose [1 2◇3 4]
⍝ error: DOMAIN ERROR

⍝ — lu's p must hold each position once
"lu" •decompose⁻ ["l":[1 0◇0 1] "u":[1 0◇0 1] "p":[0 0]]
⍝ error: DOMAIN ERROR

⍝ — $m is the machine epsilon of the session's float width, or of a width mark
[$m=2*¯52 $mₛ=2*¯23 $mₕ=2*¯10]
⍝ =>
$t $t $t

⍝ special-literals-width — A dfn's $m and $n keep the float width they were parsed at, as code already parsed keeps its numbers; an explicit width stays fixed
f←{•float [$m $n]}
•prefs ["float":32]
a←f 0
•prefs ["float":16]
[a;f 0;•float [$mₚ $nₚ]]
⍝ =>
[64 64 64]ₓ

⍝ special-literals-strength — $m and $n are strong floats; an ordinary literal takes the array's width
v←[1 2]ₛ ◇ {(•storage ω).kind}¨[v+0.5;v+$m;v+$n]
"float32" "float64" "float64"

⍝ —
⌹"ab"
⍝ error: DOMAIN ERROR

⍝ — A wide matrix gives its pseudoinverse
⌹2 3ρ1
⍝ =>
3 2ρ÷6

⍝ —
1 2⌹3 2ρ1
⍝ error: LENGTH ERROR

⍝ — Inverse applies to each matrix of a higher-rank argument
⌹1 1 1ρ1   ⍝ 1 1 1ρ1

⍝⍝ Under with positions, and stencil

⍝ — At applies reverse to the selected subarray, not each item separately
⌽@1 3ι5   ⍝ 0 3 2 1 4

⍝ — A keyed value aligns by key, as it does in assignment
x←["a":1 "b":2 "c":3] ◇ ["b":20 "a":10]@0 1 x   ⍝ ["a":10 "b":20 "c":3]

⍝ — Positions that name a key twice write there, keeping one of the two values
T←["a":1 "b":2] ◇ r←10 20@["a" "a"] T ◇ [r.a∊10 20 ; r.b]   ⍝ [$t 2]

⍝ —
10×@1 3ι5   ⍝ 0 10 2 30 4

⍝ — `[p]` picks out the positions where `p` of the argument is true
0ₓ@[1=2|] ι5ₓ   ⍝ [0 0 2 0 4]ₓ

⍝ — Predicate Under applies its function once to the selected collection
(+/)@[2≤]1 2 3 4   ⍝ 1 9 9 9

⍝ — A captured array must agree with the selected collection, not the original argument
a←10 20 30 ◇ {a+ω}@[0>]¯1 ¯2 3
⍝ error: LENGTH ERROR

⍝ — With `[p]` or positions, a left argument lines up with the right argument by position
10 20 30 +@[0>] ¯1 2 ¯3   ⍝ 9 2 27

⍝ —
10 20 30 +@[1 2] 1 2 3   ⍝ 1 22 33

⍝ —
10 20 +@[1 2] 1 2 3
⍝ error: LENGTH ERROR

⍝ — A keyed left argument lines up with the right argument by key
k←["a":1 "b":0] ◇ ["b":10 "a":20] +@[k⍨] ["a":1 "b":2]   ⍝ ["a":21 "b":2]

⍝ — A key that the left argument lacks reads the fill, and a key that only it has is ignored
k←["a":1 "b":1] ◇ ["a":20] +@[k⍨] ["a":1 "b":2]   ⍝ ["a":21 "b":2]

⍝ —
["b":10 "a":20 "c":30] +@[0 1] ["a":1 "b":2]   ⍝ ["a":21 "b":12]

⍝ — `[p]` lines up with the argument by axis names
m←["i":2 "j":3]ρι6ₓ ◇ -@[{4ₓ<+⌿ω}] m
(["i":2 "j":3]ρ0 ¯1 ¯2 3 ¯4 ¯5)ₓ

⍝ — A mask from `[p]` must have the argument's length
-@[{1 0}] 1 2 3
⍝ error: LENGTH ERROR

⍝ — A mask's 0 leaves an item unselected, and any other value selects it
(10×⊢)@[⊢] 0 2 1   ⍝ 0 20 10

⍝ — An empty selection from `[p]` doesn't run the function
(1 2 3+)@[0<] ¯1 ¯2   ⍝ ¯1 ¯2

⍝ — A cell whose key the mask lacks counts as NaN, and keeps its value
k←["a":1] ◇ -@[k⍨] ["b":4 "a":5]   ⍝ ["b":4 "a":¯5]

⍝ — A key that only the mask has is ignored
k←["a":1 "c":0] ◇ -@[k⍨] ["b":4 "a":5]   ⍝ ["b":4 "a":¯5]

⍝ — `@` writes as assignment does, so an exact value written among floats stays exact
⍕0ₓ@[0>] ¯4 9   ⍝ "0ₓ 9"

⍝ — Repeated replacement indices use the last supplied value
10 20@1 1ι3   ⍝ 0 20 2

⍝ — A matrix of indices gives the replacement function the same frame as ⌷
v←10 20 30 40
i←[0 3◇1 2]
([100 200◇300 400]+)@i v
⍝ =>
110 320 430 240

⍝ — Major-cell selection retains trailing axes after the index array's frame
{ω+2 2 1ρ100 200 300 400}@[0 3◇1 2] 1+4 2ρι8ₓ
[101 102◇303 304◇405 406◇207 208]

⍝ — An empty multidimensional index array leaves the argument unchanged
0@(0 2ρ0) ι4ₓ   ⍝ [0 1 2 3]ₓ

⍝ — Index arrays select along any axis, beside an atom or another index array, and a negative position counts back from the end. Evenly spaced positions, rising or falling, give the same items as any other
m←5 5ρι25ₓ
[[2ₓ [0 1 4]ₓ]⌷m ; [[¯1 0]ₓ 1ₓ]⌷m ; [[1 3]ₓ [¯1 ¯2]ₓ]⌷m ; [ι5ₓ]⌷ι5ₓ ; [⌽ι5ₓ]⌷10ₓ×ι5ₓ ; m.[[4 0]ₓ [0 4]ₓ]]
⍝ =>
[[10 11 14]ₓ [21 1]ₓ [9 8◇19 18]ₓ [0 1 2 3 4]ₓ [40 30 20 10 0]ₓ [20 4]ₓ]

⍝ — Writes through exact index arrays count a negative position back from the end, let a later write win, spread a single value, and combine in turn under modified assignment
x←ι6
y←ι4
z←ι4
x.[[1 ¯1 1 0]ₓ]←10 20 30 40
y.[[3 ¯4]ₓ]←9
z.[[2 2 ¯1]ₓ]+←1
[x;y;z]
⍝ =>
[40 30 2 3 4 20;9 1 2 9;0 1 4 4]

⍝ — Functional update leaves the original array unchanged
a←ι3ₓ
b←0@2 a
a   ⍝ [0 1 2]ₓ

⍝ — Stencil calls its operand with one argument, the window
(+⌺3 [1 2 3 4])≡[¯3]↕[1 2 3 4]   ⍝ $t

⍝ — A stencil takes an options record, and its windows read past the ends by the record's edge mode
+/⌺["size":3 "edge":"wrap"] 1 2 3 4   ⍝ 7 6 9 8

⍝ — A two-row stencil specification gives window size then movement
{+/,ω}⌺[[3]◇[2]]ι8   ⍝ 1 6 12 18

⍝ — A single stencil size varies the leading axis and retains whole rows
ρ⌺3 [2 3]ρι6ₓ   ⍝ 2 2ρ3ₓ

⍝ —
⊢⌺3ι1
⍝ error: DOMAIN ERROR

⍝ — An argument that's empty along a windowed axis gives an empty result
ρ({+/,ω}⌺1 3)0 5ρ0   ⍝ [0 5]ₓ

⍝ — An even size over an empty axis gives no windows
ρ({+/,ω}⌺4)⍬   ⍝ [0]ₓ

⍝ — Each result's shape comes from one call on a window of fill
ρ({2ρ+/,ω}⌺3)⍬   ⍝ [0 2]ₓ

⍝ — Padded windows over an empty axis give an empty frame
ρ¯3↕⍬   ⍝ [0 3]ₓ

⍝ —
⊢⌺0ι3
⍝ error: DOMAIN ERROR

⍝ —
⊢⌺⍬ι3ₓ
⍝ error: DOMAIN ERROR

⍝ —
⊢⌺1 1ι3
⍝ error: RANK ERROR

⍝ — An array of integers gives positions
0@[2 0 1]ι3   ⍝ 0 0 0

⍝ — Nested index paths select fields inside matrix items
G←2 3ρ[["ABC" 1] ["DEF" 2] ["GHI" 3] ["JKL" 4] ["MNO" 5] ["PQR" 6]]
[[[0 1] 0] [[1 2] 1]]ˢ⌷G   ⍝ "DEF" 6

⍝ — At replaces nested fields without replacing their containing items
G←2 3ρ[["ABC" 1] ["DEF" 2] ["GHI" 3] ["JKL" 4] ["MNO" 5] ["PQR" 6]]
H←("" '*'@[[[0 1] 0] [[1 2] 1]])G
[0⊃0 1⊃H;1⊃1 2⊃H]   ⍝ "" '*'

⍝ — At follows each path as Pick does: paths can differ in length, and one that goes on into an atom stops at it
(10×)@[[0 1] [1 0]] [[1 2] 3]   ⍝ [[1 20] 30]

⍝ — At's paths all end at items, or all at cells of one shape
(10×)@[[0 1] [1]] [1 2 3◇4 5 6]
⍝ error: LENGTH ERROR

⍝ — An empty selection leaves the argument as it is, without calling the function
{⎕←99 ◇ ω}@⍬ι3ₓ   ⍝ [0 1 2]ₓ

⍝⍝ Encode decode

⍝ —
60⊥3 13   ⍝ 193

⍝ —
2ₓ⊥[1 0 1 0]ₓ   ⍝ 10ₓ

⍝ — A leading zero radix retains the remaining quotient
[0 10]ₓ⊤125ₓ   ⍝ [12 5]ₓ

⍝ — Empty digits decode to zero
2⊥⍬   ⍝ 0

⍝ — An empty radix vector leaves no terms to decode
⍬⊥1   ⍝ 0

⍝ — A zero radix consumes the remainder, leaving zero for earlier digits
0 0 2⊤3   ⍝ 0 1 1

⍝ — Encode puts the digit axis after the value frame, including a zero-length digit axis
ρ(0ρ0)⊤2 2ρ1   ⍝ [2 2 0]ₓ

⍝ — Encode gives each value's digits along the last axis, for negative bases and values too
[¯10 10]ₓ⊤[123 ¯45 7]ₓ   ⍝ [¯8 3◇¯5 5◇0 7]ₓ

⍝ — A quotient beyond the integer range still gives exact digits
[7 ¯1]ₓ⊤[¯9223372036854775808 5]ₓ   ⍝ [1 0◇2 0]ₓ

⍝ — Approximate bases give approximate digits
x←10 10⊤[12 34]ₓ ◇ [x (•storage x).kind]   ⍝ [[1 2◇3 4];"float64"]

⍝ — Decode the same digits in binary and decimal
[[2]◇[10]]⊥1 0 1   ⍝ 5 101

⍝ —
2 3⊥1 2 3
⍝ error: LENGTH ERROR

⍝⍝ Pick and partition

⍝ — Pick descends through a matrix coordinate, a nested field, then a character index
1⊃0⊃1 0⊃2 3ρ[["ABC" 1] ["DEF" 2] ["GHI" 3] ["JKL" 4] ["MNO" 5] ["PQR" 6]]
'K'

⍝ — Empty coordinates can repeatedly pick an atom without changing it
(⍬↣⊃)⍣5⁝10   ⍝ 10

⍝ — An empty pick path returns the whole argument
⍬⊃1 2   ⍝ 1 2

⍝ — Negative Pick positions count from the end
¯1⊃10 20 30   ⍝ 30

⍝ — Each Pick coordinate counts from the end when negative
¯1 0⊃[1 2◇3 4]   ⍝ 3

⍝ — On an empty axis, Pick gives the fill for ¯1, as it does for 0
¯1⊃⍬   ⍝ 0

⍝ —
1⌷3 4ρι12ₓ   ⍝ [4 5 6 7]ₓ

⍝ — Squad with an axis selects a column rather than a row
1⌷₁ (3 4ρι12ₓ)   ⍝ [1 5 9]ₓ

⍝ — With an axis, a selector of coordinates lists every axis it covers, in any order, and its result takes the place of the first of them
a←2 3 4ρι24ₓ ◇ [[[0 1] [1 0]]ˢ(⌷₂ ₁)a;[[0 1] [1 2]]ˢ(⌷₀ ₂)a]   ⍝ [[4 1◇16 13]ₓ;[1 5 9◇14 18 22]ₓ]

⍝ — With an axis, a selector of coordinates that lists only its first axis has too few axes
[[0 1] [1 0]]ˢ(⌷₁)2 3 4ρι24ₓ
⍝ error: LENGTH ERROR

⍝ — Bracket indexing pairs arrays of positions at any rank
a←2 3 4ρι24ₓ ◇ a.[[0 1] [1 2]]   ⍝ [4 5 6 7◇20 21 22 23]ₓ

⍝ — Paired positions count from the end when negative
[1 2◇3 4].[[¯1 0] [¯1 ¯1]]   ⍝ 4 2

⍝ — Paired axes take the place of the first array, and : keeps its axis in place
a←2 3 4ρι24ₓ ◇ ρa.[[0 1] : [1 2]]   ⍝ [2 3]ₓ

⍝ — Paired arrays broadcast against each other
m←3 4ρι12ₓ ◇ m≡m.[[3 1]ρ0 1 2;[1 4]ρι4ₓ]   ⍝ $t

⍝ — Paired arrays of different lengths don't agree
m←3 4ρι12ₓ ◇ m.[[0 1] [0 1 2]]
⍝ error: LENGTH ERROR

⍝ — A selector whose items are coordinates reads the item at each
[[0 1] [1 0]]ˢ⌷[1 2◇3 4]   ⍝ 2 3

⍝ — Coordinates count from the end when negative
[[¯1 ¯1] [0 ¯1]]ˢ⌷[1 2◇3 4]   ⍝ 4 2

⍝ — A selector of short coordinates covers their axes, and squad crosses it with the next selector
a←2 3 4ρι24ₓ ◇ [[[0 1] [1 2]] [3 0]]⌷a   ⍝ [7 4◇23 20]ₓ

⍝ — Bracket indexing pairs a selector of coordinates with the next array
a←2 3 4ρι24ₓ ◇ a.[[[0 1] [1 2]] [3 0]]   ⍝ [7 20]ₓ

⍝ — Coordinates longer than the rank go on into the item they reach, as paths of Pick
(10 20◇30 40 50).[[[1 2] [0 0]]]   ⍝ 50 10

⍝ — Selective assignment writes at each coordinate
m←3 4ρι12ₓ ◇ m.[⍸m>9]←0ₓ ◇ m   ⍝ [0 1 2 3◇4 5 6 7◇8 9 0 0]ₓ

⍝ — Empty indices on both axes retain a rank-two empty result
ρ⍬ ⍬⌷3 4ρ0   ⍝ [0 0]ₓ

⍝ —
⍬⌷1   ⍝ 1

⍝ —
⌷1 2   ⍝ 1 2

⍝ — : takes a whole axis
[: 2]⌷3 4ρι12ₓ   ⍝ [2 6 10]ₓ

⍝ — Reverse has its own primitive
⌽₀[1 2◇3 4]   ⍝ [3 4◇1 2]

⍝ —
⌽[1 2◇3 4]   ⍝ [2 1◇4 3]

⍝ — Reverse keeps keys with their items
⌽"aa" "bb":1 2   ⍝ "bb" "aa":2 1

⍝ new-axis-shapes — ¯∞ inserts without consuming an axis, including on units
m←2 3ρι6ₓ ◇ ∧/[[1 2 3]≡ρ[¯∞ : :]⌷m;[2 1 3]≡ρ[: ¯∞ :]⌷m;[2 3 1]≡ρm.[∞ ¯∞];[1]≡ρ¯∞⌷7;[1]≡ρ¯∞⌷⍬ρ7]   ⍝ $t

⍝ rest-axis-selection — Rest can span several axes or none between explicit selectors
a←2 3 4ρι24ₓ ◇ [a.[1 ∞ 2];ρa.[¯∞ ∞ 0];a.[0 ∞ ¯∞ 1 2]]   ⍝ [[14 18 22]ₓ;[1 2 3]ₓ;[6]ₓ]

⍝ new-axis-selection — Paired indices, listed axes and Under use the same inserted axes
m←2 3ρι6ₓ ◇ [ρm.[[0 1] ¯∞ [1 2]];ρ([¯∞ :]⌷₁) m;(-@([: ¯∞ 1]⌷))m]   ⍝ [[2 1]ₓ [2 1 3]ₓ [0 ¯1 2◇3 ¯4 5]ₓ]

⍝ new-axis-paths — A path emits its index frame before suffixes traverse the ending cell
x←(10 20◇30 40 50)
p←[[1 2] [0 0]]
c←1 1ρ⊂[10 20◇30 40]
q←[[0 0 1]]
[ρ[¯∞ p]⌷x;ρ[p ¯∞]⌷x;[q ∞ ¯∞]⌷c]
⍝ =>
[[1 2]ₓ;[2 1]ₓ;1 2 1ρ30 40]

⍝ empty-path-cell-frame — Empty paths retain the nested ending cell from their prototype
x←[(2 3ρι6ₓ)] ◇ p←0↑[[0 0]] ◇ ρ[p ∞ ¯∞]⌷x   ⍝ [0 3 1]ₓ

⍝ named-coordinate-span — Even empty coordinates must fit after their named source axis
p←["b":0]ρ⊂0 0 0 ◇ [p]⌷["a":2 "b":2 "c":2]ρι8ₓ
⍝ error: INDEX ERROR

⍝ — Negative positions count from the end
¯1⌷10 20 30   ⍝ 30

⍝ —
¯2 ¯1⌷3 4ρι12ₓ   ⍝ 7ₓ

⍝ — An array of positions can mix signs
[[¯1 0]]⌷10 20 30   ⍝ 30 10

⍝ — Selective assignment through Reverse writes in reverse order
x←[1 2◇3 4]
⌽₀x ←[5 6◇7 8]
x   ⍝ [7 8◇5 6]

⍝ new-axis-writeback — An inserted axis changes the selection frame, not its targets
m←2 3ρι6ₓ
m.[¯∞ : 1]←1 2ρ[10 20]ₓ
T←["a":1]
[¯∞ "b"]⌷T ←2
[m;T]
⍝ =>
[[0 10 2◇3 20 5]ₓ;["a":1 "b":2]]

⍝ — Selective assignment through a negative position
x←10 20 30
x₋₁←9
x   ⍝ 10 20 9

⍝ —
¯4⌷10 20 30   ⍝ 0

⍝ — ∞ is a selector only as a whole item: inside an array of positions it's an invalid position, which reads the fill
[[1 ∞]]⌷10 20 30   ⍝ 20 0

⍝ —
⊆1 2   ⍝ ⊂1 2

⍝ —
⊆1   ⍝ ⊂1

⍝ — Nest leaves an already nested vector unchanged
⊆[1 2;3 4]   ⍝ [1 2;3 4]

⍝ — Partition starts on a positive rise, not every label change; zero omits an item
3 2 2 1 0 1⊆"abcdef"   ⍝ "abcd" "f"

⍝ — Axis-zero partition cuts blocks of rows and omits the zero-marked row
1 1 0 1⊆₀ (1+4 2ρι8ₓ)   ⍝ [[1 2◇3 4] [7 8◇]]

⍝ — No partition starts: retain a prototype with an empty selected axis
0⊂2 3ρ0   ⍝ 0ρ⊂(0 3ρ0)

⍝ — Partition counts remain visible even when the other axes are empty
1 0 1⊆₁ (0 3ρ0)   ⍝ [(0 1ρ0) (0 1ρ0)]

⍝ —
2⊃1 2   ⍝ 0

⍝ —
1 1⊃1 2   ⍝ 0

⍝ partition-atom —
1⊆3   ⍝ [[3]]

⍝ —
¯1⊂1 2
⍝ error: DOMAIN ERROR

⍝ —
1 0⊆1 2 3
⍝ error: LENGTH ERROR

⍝ —
1 2⌷1 2
⍝ error: INDEX ERROR

⍝ —
2⌷1 2   ⍝ 0

⍝ — A one-element partition marker extends over the whole vector
(,1)⊂"abcd"   ⍝ ,⊂"abcd"

⍝ — A unit partition label groups the whole vector
1⊆"abcd"   ⍝ ,⊂"abcd"

⍝ — A singleton label vector also extends over the whole argument
(,1)⊆"abcd"   ⍝ ,⊂"abcd"

⍝⍝ Grading

⍝ — Descending grade preserves the original order of ties
⍒2 1 2 1   ⍝ [0 2 1 3]ₓ

⍝ — Grade ignores comparison tolerance
⍋[1 (1+8E¯15) 1]   ⍝ [0 2 1]ₓ

⍝ — Fast combinations give what their parts give in turn: partial grades and sorts, ranks, and counts and folds under Key
•prefs ["seed":0]
v←¿1000ρ0
k←¿1000ρ7
b←0=¿1000ρ3
d←ι¯1000
z←v
z.[[3 500 999]]←$n
z.[[7 9]]←-0
[((10↑)∘⍋ k)≡({10↑⍋ω} k); ((¯10↑)∘⍒ k)≡({¯10↑⍒ω} k); ((10↑)∘< d)≡({10↑<ω} d); (¯10↑> d)≡({¯10↑>ω} d); ((5↑)∘⍋ z)≡({5↑⍋ω} z); ((¯5↑)∘⍋ z)≡({¯5↑⍋ω} z); ((10↑)∘⍋ v)≡({10↑⍋ω} v); (¯10↑< v)≡({¯10↑<ω} v); (↑> v)≡({↑>ω} v); ((3⌷)∘⍒ v)≡({3⌷⍒ω} v); (⍋⍋ v)≡({⍋ω}⍋v); (⍋⍒ v)≡({⍋ω}⍒v); (≢ᵘ⌸ k)≡({≢ω}⌸ k); k +/ᵘ⌸ v; (k ⌈⌿ᵘ⌸ v)≡(k {⌈⌿ω}⌸ v); (k ⌊/ᵘ⌸ b)≡(k {⌊/ω}⌸ b); (k +/ᵘ⌸ k)≡(k {+/ω}⌸ k)]
⍝ =>
•prefs ["seed":0] ◇ v←¿1000ρ0 ◇ k←¿1000ρ7
[$t;$t;$t;$t;$t;$t;$t;$t;$t;$t;$t;$t;$t;k {+/ω}⌸ v;$t;$t;$t]

⍝ selected-prefix-route — A prefix of a grade runs as a partial grade, which selects its items without grading the rest
⍝⍝⍝ route partial grade
5↑⍋ι¯1000   ⍝ [999 998 997 996 995]ₓ

⍝ selected-suffix-route — A suffix of a descending grade runs as a partial grade too
⍝⍝⍝ route partial grade
¯5↑⍒ι1000   ⍝ [4 3 2 1 0]ₓ

⍝ ranks-route — A grade of a grade runs as ranks
⍝⍝⍝ route ranks
⍋⍋5 3 9 1   ⍝ [2 1 3 0]ₓ

⍝ sorted-prefix-route — A prefix of a sort runs as a partial sort
⍝⍝⍝ route partial sort
3↑<ι¯1000   ⍝ 0 1 2

⍝ key-count-route — Counts under Key run as group counts
⍝⍝⍝ route group counts
≢ᵘ⌸ 2 0 2 1 2   ⍝ [3 1 1]ₓ

⍝ key-fold-route — A fold under Key runs as group folds
⍝⍝⍝ route group folds
2 0 2 1 2 +/ᵘ⌸ 1 2 3 4 5   ⍝ 9 2 4

⍝ expansion-routes — The determinant and permanent of a square matrix run as their own routes
⍝⍝⍝ route determinant
⍝⍝⍝ route permanent
[-.×[2 1◇1 3] ; +.×[2 1◇1 3]]   ⍝ 5 7

⍝ unsuited-routes — Partial grades and sorts decline a matrix, and ranks decline a keyed vector
⍝⍝⍝ allows declined "partial grade: arguments that don't suit it": a matrix's rows go through the general grade
⍝⍝⍝ allows declined "partial sort: arguments that don't suit it": a matrix's rows go through the general sort
⍝⍝⍝ allows declined "ranks: arguments that don't suit it": a keyed vector goes through the general grades
[(10↑)∘⍋ 30 4ρι120 ; ↑<[3 4◇1 2] ; ⍋⍋["a":30 "b":10 "c":20]]   ⍝ [[0 1 2 3 4 5 6 7 8 9]ₓ ; 1 2 ; [2 0 1]ₓ]

⍝ copied-fold-decline — A fold of a reversal that no call moves under declines the fused fold
⍝⍝⍝ allows declined "fused fold: a copy that no call moves under": a mapped fold reads the reversal in place
+/⌽ι100000   ⍝ 4999950000

⍝ — Numbers precede characters; complex numbers sort by real then imaginary part
⍋1j2 1 1j¯2 'a' 0   ⍝ [4 2 1 0 3]ₓ

⍝ — Mixed-domain grade does not round large exact integers through float
⍋9007199254740993ₓ 9007199254740992 9007199254740992ₓ   ⍝ [1 2 0]ₓ

⍝ — Equal-rank nested arrays compare ravelled contents before shape
⍋[[1 2◇3 4] [1 2 0 0◇]]   ⍝ [1 0]ₓ

⍝ — Monadic `<` sorts major cells up, keeping ties in their original order
<3 1 2 1   ⍝ 1 1 2 3

⍝ — Sorting a matrix reorders its rows
<[3 1◇1 2◇2 0]   ⍝ [1 2◇2 0◇3 1]

⍝ — Monadic `>` sorts down
>"b" "a" "c"   ⍝ "c" "b" "a"

⍝ — Sorting a record moves each key with its value
<["x":3 "y":1 "z":2]   ⍝ ["y":1 "z":2 "x":3]

⍝ — A unit has one item, so it is already sorted
<5   ⍝ 5

⍝ — Nested rank takes precedence over contents
⍋[[1 2◇] [1 2]]   ⍝ [1 0]ₓ

⍝ — Empty nested arrays sort by rank, then shape
⍋[0 5 2ρ0;0 3 4ρ0;0 1ρ"";⍬]   ⍝ [3 2 1 0]ₓ

⍝ — Empty-array prototypes do not break sorting ties
⍋[0ρ⊂1 2;0ρ0;0ρ""]   ⍝ [0 1 2]ₓ

⍝ — Structural order puts numbers before characters before nested arrays
⍋['z' [0 0] 100 'a']   ⍝ [2 3 0 1]ₓ

⍝ — Character vectors sort lexicographically, not by length first
⍋"ba" "aaa" "ab"   ⍝ [1 2 0]ₓ

⍝ — Equal numbers retain their order across numeric representations
⍋1ₓ 1 1j0   ⍝ [0 1 2]ₓ

⍝ — Interval index shares grade's ordering across numbers, characters and nested arrays
[1 'a' [1 2]]⍸[0 'b' [2 3]]   ⍝ [0 2 3]ₓ

⍝ — Interval lookup preserves exact distinctions beyond float's integer range
[9007199254740992 9007199254740993]ₓ⍸9007199254740992 9007199254740994
[1 2]ₓ

⍝ — Complex interval lookup uses real-then-imaginary ordering
1j¯1 1 1j1⍸1j¯2 1j0 1j2   ⍝ [0 2 3]ₓ

⍝ — Zero-width rows are stable ties, not an empty collection of rows
⍋3 0ρ0   ⍝ [0 1 2]ₓ

⍝ —
⍋⍬   ⍝ ⍬ₓ

⍝ — Custom collation puts unlisted characters last, retaining their order
"cba"⍋"azb?c"   ⍝ [4 2 0 1 3]ₓ

⍝ — A multidimensional collation array supplies successive collation keys
["AB"◇"BA"]⍋["BA"◇"AB"◇"BA"]   ⍝ [0 1 2]ₓ

⍝ —
⍋1
⍝ error: RANK ERROR

⍝ —
'a'⍋"ab"
⍝ error: RANK ERROR

⍝ —
"ab"⍒'a'
⍝ error: RANK ERROR

⍝ —
1 2⍋"ab"
⍝ error: DOMAIN ERROR

⍝ —
"ab"⍋1 2
⍝ error: DOMAIN ERROR

⍝ —
""⍋⍬
⍝ error: DOMAIN ERROR

⍝⍝ Float storage and kernels

⍝ —
1÷0 1   ⍝ ∞ 1

⍝ —
v←ι1000ₓ ◇ +/v+v   ⍝ 999000ₓ

⍝ —
×/1 2 3 4   ⍝ 24

⍝ — A generic non-associative reduction keeps right-to-left order
{α-2ₓ×ω}/[1 2 3]ₓ   ⍝ 9ₓ

⍝ —
+/[1 2 3]ₓ   ⍝ 6ₓ

⍝ — Structure keeps float storage, and an empty array takes its prototype's storage
{(•storage ω).kind}¨[⌽ι3;2 3ρι6;0 3ρ0;0ρ1ₓ]   ⍝ "float64" "float64" "float64" "integer"

⍝ — Fused calls across runs and parentheses, where one call joins two fused groups, across assignments, through a shared intermediate and through a long iteration, give the exact result. Under fusion's small sizes every call here fuses. The items are odd multiples of 1/32, so every result is exact. `t` sums a result scaled to integers and weighted by position, which a wrong or misplaced item changes. The last line reads ∞, ¯∞ and NaN through fused groups
key←997|(7×i×i)+3×i←ι256ₓ ◇ y←(1+2×16|⍋key)÷32 ◇ x←(4↑y),y
m←16 16ρx ◇ n←⌽m ◇ s←32•float m
t←{v←4096×64•float,ω ◇ +/(1ₓ+ι≢v)×⌊ₓv}
f←{0⌈1⌊0.5+1.25×ω-0.5}
g←{α×1-0.5×ω}
h←{0ₛ⌈1ₛ⌊0.5ₛ+1.25ₛ×ω-0.5ₛ}
k←{0⌈ 1⌊ 0.5+ 1.25× ω-0.5}
p←{((ω-0.5)×1.25)⌈0}
q←{(ω-0.5)×ω}
j←{(ω-0.5)×ω+0.5}
r←{(ω>0.5)+ω×2}
w←{(α-0.5ₛ)×ω+0.5}
c←{(ω×2)<ω+0.5}
d←{a←ω-0.5 ◇ a×a+1}
e←{t←ω×0.5 ◇ t×1-t}
v←{b←ω ◇ a←b+1 ◇ b←0 ◇ a}
[t f m;t m g n;t h s;t k m;t p m;t q m]
[t j m;t r m;t s w m;t c m]
[t d m;t e m;t v m;t {ω+0.5}⍣100 m]
sp←∞ ¯∞ $n 0.25 ◇ [j sp;r sp;c sp]
⍝ =>
[69625984 52478248 69625984 69625984 21641760 11645312]ₓ
[12677504 208482304 12677504 65130496]ₓ
[12677504 23126944 204177408 6806536192]ₓ
(∞ ∞ $n ¯0.1875◇∞ ¯∞ $n 0.5◇$f $f $f $t)

⍝ — Folds of fused calls, and both tines of a fork that fold one pending array, give the exact totals. Under fusion's small sizes every call here fuses. The items are odd multiples of 1/32, and the items of `y` sum to 128, so every fold is exact in any order. `t` sums a result scaled to integers and weighted by position
key←997|(7×i×i)+3×i←ι256ₓ ◇ y←(1+2×16|⍋key)÷32 ◇ x←(4↑y),y
m←16 16ρx ◇ s←32•float m
t←{v←4096×64•float,ω ◇ +/(1ₓ+ι≢v)×⌊ₓv}
[t +/0.5<m;t +⌿0.5<m;t ∨/m>0.95;t +/0⌈1⌊0.5+1.25×m-0.5;t ⌈⌿m-0.5;t +/0.5ₛ<s;t +/y×2;t +⌿s×2;t +/(m-0.5)×m+0.5]
[t (÷↢ +/) 0.5×y;t (⌈/-+/) 0.5×y;t (+/-+/) 0.5×y]
⍝ =>
[4608000 4272128 446464 4600800 252160 4608000 1048576 8830976 836000]ₓ
[541400 ¯260160 0]ₓ

⍝ — A fold leaves its program in a pending array, so a fork's other tine computes the array's items again. Each tine's total, and two separate folds of one expression, agree within the default tolerance
•prefs ["seed":7] ◇ y←¿1000000ρ0 ◇ [(+/÷+/) 0.5×y ; (+/÷+/) 0.5×y ; (+/0.5×y)÷+/0.5×y]   ⍝ 1 1 1

⍝ — A fold that a group reads computes first, before the group gathers the arrays that the fold reads: here `⌈/t` reads `t`, which the sum's group also reads and keeps as an output
v←0.5×ι300000
t←v×2
f←⌈/t
s←t÷f
+/t+s
⍝ =>
45000000000

⍝ — Float-array min/max uses ordinary promotion beside exact numbers and comparisons, including infinity and NaN lanes
x←¿160000ρ0 ◇ x.[[0 1 2 3]]←[∞ ¯∞ $n 0] ◇ [4↑x⌊0ₓ ◇ 4↑x⌈0ₓ ◇ 4↑x⌊x>0 ◇ 4↑x⌈$t]
[0 ¯∞ 0 0◇∞ 0 0 0◇1 ¯∞ 0 0◇∞ 1 1 1]

⍝ max-min-nan — Beside NaN, ⌈ and ⌊ give NaN or the other argument, which can vary by platform. A fold, scan, window, product, Key fold or repeated write gives NaN or the greatest or least of the items that aren't NaN, and never another number. `ok` takes a result and that result with each NaN left out. The items cover dyadic calls in either order, short and long folds and scans, a NaN at each place in a scan's group of four among rising items, columns, Key, seeded folds and scans, windows, rows, products, exact and mixed numbers, a place written more than once, and the long fold split into pieces that once gave 671743.5
ok←{∧/,(α≠α)∨α=ω}
m←64 64ρ0.5+ι4096
mx←m
mn←m
m₃ ₅←$n
mx₃ ₅←¯∞
mn₃ ₅←∞
q←1000 4ρ0.5+ι4000
qx←q
q₇ ₂←$n
qx₇ ₂←¯∞
p←100 20ρ0.5+ι2000
px←p
p₃ ₄←$n
px₃ ₄←¯∞
w←0.5+ι200
wx←w
w₁₀₀←$n
wx₁₀₀←¯∞
g←0.5+ι64
gx←g
g.[[9 14 19 24]]←$n
gx.[[9 14 19 24]]←¯∞
s←0.5+ι1000000
s₉₀₀₀₀₀←$n
s₉₀₀₀₀₁←1e9
h←3ρ0
h.[[0 0 0]]⌈←5 $n 3
x←1.5 4.5 $n 2.5
x.[[0]]←7ₓ
[($n⌈3) ok 3;(3⌈$n) ok 3;($n⌊3) ok 3;(3⌊$n) ok 3;(⌈/1 $n 3) ok 3;(⌊/1 $n 3) ok 1;(⌈/$n,ι15) ok 14;(⌈/(ι15),$n) ok 14;(⌈/$n $n) ok ¯∞;(⌈\$n 1 2) ok ¯∞ 1 2;(⌊\1 $n 3) ok 1 1 1;(⌈\$n,ι63) ok ¯∞,ι63;(⌈\g) ok ⌈\gx;(⌊\-g) ok ⌊\-gx;(⌈⌿[1 $n◇3 4]) ok 3 4;(⌈⌿m) ok ⌈⌿mx;(0 1 0 1 ⌈/ᵘ⌸ 1 $n 3 4) ok 3 4;(0 1 1 1 ⌈/ᵘ⌸ 1 4 $n 2) ok 1 4;(0⌈/$n 1 2) ok 2;(0⌈/$n,ι20) ok 19;(⌈/3↕1 $n 3 4 5) ok 3 4 5;(⌈/50↕w) ok ⌈/50↕wx;(⌈/⍤1 [1 $n 3◇4 5 6]) ok 3 6;(⌈/⍤1 q) ok ⌈/⍤1 qx;(⌈/⍤1 p) ok ⌈/⍤1 px;(⌈/⍤1 m) ok ⌈/⍤1 mx;([1 $n◇3 4]⌈.+2 2ρ0) ok [1 1◇4 4];(m⌈.+m) ok mx⌈.+mx;(m⌊.+m) ok mn⌊.+mn;(1ₓ⌈$n) ok 1;($n⌊1ₓ) ok 1;(⌈/1ₓ $n 2.5) ok 2.5;(⌈/s) ok 1e9;(⌊/s) ok 0.5;($n⌈/ι40) ok 39;($n⌈\ι300) ok ι300;h ok 5 0 0;(⌈\x) ok 7 7 7 7;(⌈/x) ok 7]
⍝ =>
$t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t $t

⍝ gather-partial-view — A gather that reads a pending array, and a view of part of it that destructuring gives, computes the array before the gather takes its work: within one root's group, and at a barrier whose roots are the array and a reader of the view
m←0.5×2 300000ρι600000
n←2×m
[a b]←n
e←(a+1)×0⌷n
[d f]←2×m
c←d+1
⎕←1
[+/e ; +/c]
⍝ =>
8999999999900000 45000150000
⍝ ⎕: 1

⍝ input-pending-argument — A trace's input computes a pending argument first, so a barrier whose roots are the argument and the trace's nodes runs them as one program
v←0.5×ι100000
a←{+/ω×ω}∂ v
⎕←1
(+/a)=+/2×v
⍝ =>
$t
⍝ ⎕: 1

⍝ — A structural glyph on a large array gives a pending copy, which later calls and folds read through, with a fill that no call computes
v←1.0×¿160000ρ1000
mm←160000 2ρv
iv←¿160000ρ100
cv←160000ρ"abc"
s←{s←ω+1 ◇ (2×⌽s)+s}
[(2×⌽v+1)≡⌽2×v+1; (2×1⌽v+1)≡1⌽2×v+1; (2×(10↓v)+1)≡10↓2×v+1; (2×⌽(v×2)+1)≡⌽2×(v×2)+1; (s v)≡(2×⌽v+1)+v+1; (2×1⌽⌽v+1)≡1⌽⌽2×v+1; ((⌽v)+mm)≡⌽₀ v+⌽₀ mm; (¯5↑2×160005↑v+1)≡5ρ0; (+/⌽v+1)=+/v+1; (+/(⌽v)×v)=+/v×⌽v; (+/,3↕v)=+/(¯2↓v)+(1↓¯1↓v)+2↓v; ((⌽iv)₀=iv₋₁)∧(⌽cv)₀=cv₋₁; ({+/⌽v×ω}∂1)=+/v]
⍝ =>
$t $t $t $t $t $t $t $t $t $t $t $t $t

⍝ — Structural reads of a pending matrix copy compose with it on both axes, and read what reading a stored copy reads
m←0.5+600 1000ρι600000ₓ ◇ t←2↓m ◇ [(⌽₀2↓m)≡⌽₀t; (400 500↑1 2↓2↓m)≡400 500↑1 2↓t; (3⌽2↓m)≡3⌽t; (¯600↑2↓m)≡¯600↑t; (⌽⌽₀2↓m)≡⌽⌽₀t]
$t $t $t $t $t

⍝ fusion:identical-reads — Matching expanding reads factor through their sources. Other reads keep their values, comparison results keep Boolean storage, named layouts survive, and fill positions still apply the function
x←(1+ι12)÷8
y←(13+ι12)÷8
m←["r":3 "c":4]ρx
n←["r":3 "c":4]ρy
[((3↕x)×3↕y)≡3↕x×y; ((2 2↕m)×2 2↕n)≡2 2↕m×n; ((⌽x)×⌽y)≡⌽x×y; ((3↕x)<3↕y)≡3↕x<y; (•storage (3↕x)<3↕y).kind; (14↑x)=14↑y]
⍝ =>
[$t;$t;$t;$t;"bool";(12ρ$f),2ρ$t]

⍝ — A transpose reads through a large take from an empty array, whose items are all fill
≢+/⍉2 30000 3↑2 0 3ρ0   ⍝ 3ₓ

⍝ — A chain of pending calls that reads a fresh array with each call computes its earlier calls once it would keep alive more than 8 times its largest array, while a chain that reads one named array again and again keeps it once and stays pending
N←131072
r←{ω+¿Nρ0}⍣16Nρ0.0
x←¿Nρ0
s←{ω+x}⍣16x
[((•memory r).bytes≤8×8×N) ((•memory s).bytes=8×N) (•storage s).pending]
⍝ =>
$t $t $t

⍝ fusion:plan-cache — Forcing plans each structure of program once and replays that plan on later forces' data. Each call gives its own result: the same program on new data, new positions through a copy, as strides and as a table, a new seed, and a new constant where a constant chooses the kernel
x←ι12
y←1 2 3 4 5 6 7 8 9 10 11 12
f←{+/ω×ω+1}
g←{+/2×x.[ω]}
h←{α+/ω×2}
k←{α⌊ω+0.5}
[f x ; f y ; g 2×ι6 ; g 1+2×ι6 ; g 3 1 4 1 5 9 ; g 2 7 1 8 2 8 ; 1 h x ; 100 h x]
[(3 k x)≡0.5 1.5 2.5,9ρ3 ; (7 k x)≡0.5 1.5 2.5 3.5 4.5 5.5 6.5,5ρ7]
⍝ =>
572 728 60 72 46 56 133 232
$t $t

⍝ fusion:comparison-operand — A call reads a pending comparison inside its program, as 1s and 0s, on either side of the call and in a dfn's recorded statement
v←(ι262144ₓ)÷262144
m←+/(v>0.5)#v
e←•explain "+/v×v>0.5"
f←{+/ω×ω>0.5}
[e.value=m; 0ₓ=≢e.forced.function; (+/(v>0.5)×v)=m; (f v)=m; (f v)=m]
⍝ =>
$t $t $t $t $t

⍝ fusion:shared-held — A pending array that a name also holds is computed by the group that reads it, as an output, which stores its items. No `stored` row appears, and the name then holds computed items
x←¿1000000ρ0
c←x-0.5
e←•explain "c×c+1"
[e.stored.reason ; e.fused.glyphs ; (•storage c).pending]
⍝ =>
[0ρ⊂"" ["-+×"] $f]

⍝ fusion:shared-fold — A fold over a shared computed array agrees with a later fold of the same source
x←¿1000000ρ0
c←x-0.5
e←•explain "+/c×c"
1e¯9>|1-e.value÷+/c×c
⍝ =>
$t

⍝ fusion:shared-copy — A call reading a computed array through a reversal agrees with a later read of the same source
y←¿1000000ρ0
c←2×y
e←•explain "y+⌽c"
e.value≡y+⌽c
⍝ =>
$t

⍝ fusion:shared-copy-chain — When a name holds a copy of a pending copy and their maps don't compose, the first fold computes the inner copy once, on its own. The next fold reads its computed items through the outer map
v←¿1000000ρ0
q←1000005↑1⌽v
a←•explain "+/q+1"
b←•explain "+/q+1"
[a.stored.items ; b.stored.items]
⍝ =>
[[1000000]ₓ ⍬ₓ]

⍝ fusion:named-view — A view that a name holds stays a view. A fold of named windows slides over their source, a fold of a named transpose reads through its map, and a call on named windows reads them through their map. None of them computes the view
u←¿2000ρ0
m←¿400 400ρ0
w←100↕u
t←⍉m
a←•explain "+/w"
b←•explain "+⌿t"
c←•explain "+/w×2"
(0ₓ=≢¨[a.forced.items b.forced.items c.forced.items]),(•storage w).pending,(•storage t).pending
⍝ =>
$t $t $t $t $t

⍝ fusion:mixed-parts — A fused group whose calls don't all compile gives the same values with its compiled parts as without them. A tolerant comparison, `*`, `⊛` and a select run on their usual kernels, and the calls around them compile together where two or more come one after another
x←0.001×ι3000 ◇ y←0.5+x ◇ [+/x×x>0.5 ; +/(*x-1)×2+x ; +/(⊛y)×x+1 ; +/(0.5<)⍚[⊢ *] x-0.25]
4373.249999999998 29170.24379630312 5622.586560814348 14079.141103069805

⍝ fusion:fixed-fold-copy — A fold of a pending copy of fixed integers that overflows keeps its wrapped totals at the fixed width, as the fold of the stored copy does
m←[300 300]ρ200ₓ₁ ◇ [(+/⍉m)≡+/(⍉m)+0ₓ₁ ; 3↑+/⍉m]   ⍝ [$t [96 96 96]ₓ₁]

⍝ fusion:shared-input — A filled copy of a computed array agrees with each corresponding prefix and suffix of the source
y←¿1000000ρ0
c←y-0.5
e←•explain "c+1000000↑500000↑c×2"
r←e.value
[(500000↑r)≡(500000↑c)+2×500000↑c ; (500000↓r)≡500000↓c]
⍝ =>
$t $t

⍝ fusion:narrowed-fold — A read of a few items of a pending array that a fold left computes only those items. The fork's right tine folds the array first
y←¿1000000ρ0 ◇ (•explain "(↑ , +/) 0.5×y").forced.items   ⍝ [1]ₓ

⍝ fusion:fixed-integers — Under dynamic kinds, a call on fixed integers defers, as a call on floats does, because its plan fixes its type. Its group wraps at the fixed width, as the interpreter does
w←(ι300000ₓ)ₓ₁
r←(w×2ₓ)+1ₓ
e←•explain "(w×2ₓ)+1ₓ"
[(•storage r).pending ; (•storage r).kind ; (1000↑r)≡((1000↑w)×2ₓ)+1ₓ ; e.fused.glyphs]
⍝ =>
[$t "uint8" $t ["×+"]]

⍝ fusion:ordinary-integers — Ordinary-integer and mixed float arithmetic agree before and after selecting a prefix
jv←ι300000ₓ ◇ r←jv×0.5 ◇ [(1000↑jv+1ₓ)≡1ₓ+1000↑jv ; (1000↑r)≡(1000↑jv)×0.5]
$t $t

⍝ fusion:booleans — A group holds Booleans as values: comparisons and the logical functions that read them run in one group
x←¿300000ρ0 ◇ e←•explain "~(x>0.5)∧x<0.7" ◇ [e.fused.glyphs ; e.value≡~(x>0.5)∧x<0.7 ; (•storage e.value).kind]
[["<>∧~"] $t "bool"]

⍝ fusion:labelled — A call on arrays with keys or axis names joins a group, as a call on plain arrays does. The group reads each array through the map that agreement gives, a missing key read as a fill, and the result keeps the agreement's keys and names
d←¿80000 2ρ0
k←"a" "b":₁ d
q←"a" "c":₁ d
n←["row":80000 "col":2]ρd
e←•explain "(k+q)×2"
f←•explain "+⌿n×n"
r←e.value
[e.fused.glyphs ; f.fused.glyphs ; ι₁r ; ([: "c"]⌷r)≡2×[: 1]⌷d ; ([: "b"]⌷r)≡2×[: 1]⌷d ; (ρf.value)≡["col":2] ; f.value≡["col":2]ρ+⌿d×d]
⍝ =>
[["+×"] ["×+⌿"] ["a" "b" "c"] $t $t $t $t]

⍝ fusion:contraction — A `+` fold along a named axis of a pending `×`, whose operands read their arrays through affine maps, runs as one product: `•explain` lists it as the combination `+.×`, and no group computes the grid of products. Axes that both operands read are batch axes, and a reversed index reads its rows through a negative stride. A fold along several adjacent axes contracts them all as one product
x←¿64 32ρ0
w←¿32 64ρ0
[r k c]←•index 64 32 64
e←•explain "+/⍠k⁝x.[r k]×w.[k c]"
q←¿4 32 32ρ0
v←¿4 32 32ρ0
[b t u j]←•index 4 32 32 32
bt←{α+.×⍉ω}²
y←¿64 8 4ρ0
z←¿8 4 64ρ0
[h g]←•index 8 4
f←•explain "+/⍠[h g]y.[r h g]×z.[h g c]"
[e.fast.function ; e.fused.glyphs ; e.value≡x+.×w ; (+/⍠j⁝q.[b t j]×v.[b u j])≡(q bt v) ; (+/⍠k⁝x.[⌽r k]×w.[k c])≡((⊂⌽ι64ₓ)⌷x)+.×w ; f.fast.function ; f.value≡(64 32ρy)+.×32 64ρz]
⍝ =>
[["+.×"] 0ρ⊂"" $t $t $t ["+.×"] $t]

⍝ fusion:contraction-gradient — `∂` through a contraction in index notation, along one axis or several, gives the gradient of the same product written tacitly. A cotangent that holds one value, as `+/,` gives, factors out of the gradient's fold, and no contraction declines
•prefs ["seed":0]
x←¿32 16ρ0
w←¿16 24ρ0
[r k c]←•index 32 16 24
y←¿32 4 4ρ0
z←4 4 24ρw
[h g]←•index 4 4
e←•explain "{+/,+/⍠kω.[r k]×w.[k c]}∂x"
[e.value ; {+/,+/⍠[h g]ω.[r h g]×z.[h g c]}∂y ; ∨/e.declined.route≡¨⊂"contraction"]
⍝ =>
•prefs ["seed":0]
x←¿32 16ρ0 ◇ w←¿16 24ρ0 ◇ y←¿32 4 4ρ0
[{+/,ω+.×w}∂x ; {+/,(32 16ρω)+.×w}∂y ; $f]

⍝ program-storage-order — A program stores a map in the order of a value that it reads in another order. In `b.[c]++/⍠kω.[r k]×w.[k c]`, named agreement puts `c` first, while the product holds `[r c]`. The sum and each map after it then store as `[r c]`, and a fold along `c` folds that order. Both gradients match the same models written tacitly, within the last bits that a fold's order can change.
x←0.1×8 4ρι32
w←0.01×4 6ρι24
b←0.1×ι6
v←0.1×ι6
[r k c]←•index 8 4 6
close←{(⌈/,|α-ω)≤1e¯12×⌈/,|ω}
[({+/,7○b.[c]++/⍠kω.[r k]×w.[k c]}∂x) close {+/,7○b+¹ω+.×w}∂x ; ({+/,+/⍠c⁝v.[c]×7○b.[c]++/⍠kω.[r k]×w.[k c]}∂x) close {+/,(7○b+¹ω+.×w)+.×v}∂x]
⍝ =>
$t $t

⍝ fusion:float-conversion — A width conversion of a pending float array, from `•float` or a width mark, joins the array's group as one more call. The group stores the converted items alone
x←¿300000ρ0
y←32ₓ •float x×2
z←32ₓ •float (1000↑x)×2
e←•explain "32ₓ •float x×2"
[(•storage y).pending ; (•storage y).kind ; (1000↑y)≡z ; e.fused.glyphs]
⍝ =>
[$t "float32" $t ["×"]]

⍝ fusion:gathered-cycle — An array that a grid reads through a transposed map and broadcasts along an outer axis, as `ω.[k e]` is over `n e k`, has one cycle of its items gathered once, in a fused group and in an eager call alike. Reading through the map instead walks every item. `walked` counts the items that a walk copies.
mu←¿[25 32]ρ0
close←{(⌈/,|α-ω)≤1e¯12×⌈/,|ω}
sq←{[[n e] k]←•index[ρα ≢ω] ◇ +/,⊼α.[n e]-ω.[k e]}
tq←{+/,⊼α(-¹)² ¹ω}
x←¿[1000 32]ρ0 ◇ y←¿[100 32]ρ0 ◇ walked←{e←•explain ω ◇ +/(e.declined.reason≡¨⊂"steps other than a forward run")#e.declined.items}
[(x sq mu) close x tq mu ; (y sq mu) close y tq mu ; walked "x sq mu" ; walked "y sq mu"]   ⍝ $t $t 800ₓ 800ₓ

⍝⍝ Numeric storage

⍝ dynamic-integer-fold-storage — Integer reductions compact their array result
r←+/[1 2 3◇4 5 6]ₓ ◇ ok←r≡[6 15]ₓ
[ok ; (•storage r).kind]   ⍝ [$t ; "integer"]

⍝ dynamic-integer-range-edges — The widths that operands' ranges choose hold every result: negation and magnitude of the 16-bit minimum, products across signs, a negated copy, a full-range difference, a floored quotient below the real quotient's range, and the 64-bit minimum, which wraps
v←[¯32768 32767]ₓ
[-[¯32768 5]ₓ ; |[¯32768 1]ₓ ; [¯300 200]ₓ×[300 ¯200]ₓ ; -⌽[¯32768 5]ₓ ; v-v ; [¯7 7]ₓ÷2ₓ ; |[¯9223372036854775808 1]ₓ]
⍝ =>
(32768 ¯5◇32768 1◇¯90000 ¯40000◇¯5 32768◇0 0◇¯4 3◇¯9223372036854775808 1)ₓ

⍝ dynamic-integer-fold-bounds — Fold and scan bounds hold sums at the 32-bit limit
[+/[30000 30000]ₓ ; +/65536ρ32767ₓ ; ¯1↑+\65536ρ32767ₓ ; +/65537ρ32767ₓ]   ⍝ [60000ₓ 2147418112ₓ [2147418112]ₓ 2147450879ₓ]

⍝ dynamic-integer-chain-range — A chain over positions takes its widths from the ranges it plans: negation and magnitude past the 16-bit range, and a sum of squares past 32 bits
x←¯32768ₓ+ι65536ₓ ◇ [⌈/-x ; ⌊/-x ; ⌈/|x ; +/x×x]   ⍝ [32768 ¯32767 32768 23456248070144]ₓ

⍝ dynamic-integer-repeated-writes — A modified assignment at a repeated place applies its function to the result of the one before, at a width that holds every result: sums, differences and products past 8 bits, and a second assignment into the widened array
h←3ρ0ₓ
h.[300ρ0ₓ]+←1ₓ
g←3ρ0ₓ
g.[300ρ1ₓ]-←1ₓ
k←2ρ1ₓ
k.[20ρ0ₓ]×←2ₓ
h.[300ρ0ₓ]+←1ₓ
[h ; g ; k]
⍝ =>
(600 0 0◇0 ¯300 0◇1048576 1)ₓ

⍝ — •storage's kind names the storage that holds an array's items
{(•storage ω).kind}¨[ι3ₓ;ι3;1j2 3;"abc";1ₓ 0.5;[1 2;3]]
"integer" "float64" "complex128" "character" "mixed" "mixed"

⍝ — Reading a pending array's shape, tally or binding leaves it pending for later calls to fuse with
y←1.5+¿200000ρ0
z←y
_←[≢y ≢ρz]
(•storage y).pending
⍝ =>
$t

⍝ fusion-viewed-result — A pending array keeps its layout where the program it holds reads its result under another shape, as a copy whose map doesn't split along the copy's axes lays out the map's own entries: here a map's cells read a gather by a matrix of positions, which a fold put back
x←[2 3◇4 5◇0 1] ◇ c←⊂₁ ₂[[0 1◇0 2◇1 2] [1]]⌷x ◇ [{|⌿ω}¨c ; {-⌿ω}¨c]   ⍝ [[,2 ; ,1 ; ,1] ; [,¯2 ; ,2 ; ,4]]

⍝ — Kernels and fused calls read reversed and composed copies at both float widths with the same values as computations before copying
check←{
  v←ω•floatι131072
  r←⌽v ◇ z←⌊r
  reversed←z≡⌽⌊v
  z←√r
  roots←z≡⌽√v
  z←2○r
  fused←z≡⌽2○v
  m←256 512ρv ◇ r←⌽₀m ◇ z←⌊r
  rows←z≡⌽₀⌊m
  q←⌽r ◇ z←⌊q
  composed←z≡⌽⌽₀⌊m
  [reversed roots fused rows composed]
}
check¨32 64   ⍝ [5ρ$t;5ρ$t]

⍝ — Selections of a few items read a pending copy through its chain of copies and leave it pending, even where a rotation's map doesn't compose with the selection's. A write into the copy computes it, and •explain records the write as ←
sel←{
  r←⌽ι262144ₓ ◇ q←1⌽r
  parts←[r.[0] ↑r r₁ r.[[0 5 9]] 2↑r ¯2↑r 0⊃r 2↑q ↑q]
  [parts≡[262143;262143;262142;262143 262138 262134;262143 262142;1 0;262143;262142 262141;262142] (•storage r).pending∧(•storage q).pending (•explain "r.[0]←1").forced.function≡["←"] ~(•storage r).pending]
}
sel 0   ⍝ 4ρ$t

⍝ — A read of a few items from a pending array gives the items that computing it whole gives
v←ι262144ₓ ◇ s←1+v ◇ [5↑1+v;3⊃2×v+1;5↑s]   ⍝ [1 2 3 4 5;8;1 2 3 4 5]

⍝ — Rank leaves a pending argument pending where its operand isn't one that runs on whole stacks of matrices, so the call fuses as it would without Rank
x←[4 256 256]ρ0.5 ◇ e←•explain "(-⍤2) x+1" ◇ [0ₓ=≢e.forced.function;e.value≡-x+1]   ⍝ $t $t

⍝ — `+.×` on a pending copy of windows, and its gradients, give what they give on a stored copy, and the copy stays pending
•prefs ["seed":0]
conv←{
  img←¿64 64 16ρ0 ◇ k←¿144 8ρ0
  w←[3844 144]ρ3 3↕img
  [w+.×k ; {+/,w+.×ω}∂k ; {+/,([3844 144]ρ3 3↕ω)+.×k}∂img ; (•storage w).pending]
}
conv 0
⍝ =>
•prefs ["seed":0]
img←¿64 64 16ρ0 ◇ k←¿144 8ρ0 ◇ wf←[3844 144]ρ(3 3↕img)+0
[wf+.×k ; {+/,wf+.×ω}∂k ; 0.5×{+/,(2×[3844 144]ρ3 3↕ω)+.×k}∂img ; $t]

⍝ fusion:reshaped-transpose-product — A product reads a reshaped pending transpose in its new matrix dimensions
x←[2 65536]ρι131072ₓ
y←65536ρ1
([2 65536]ρ⍉x)+.×y
⍝ =>
3221192704 5368676352

⍝ — Unselected backing values do not change whole-array numeric policy
v←(262144ρ1E20),∞ ◇ r←262144↑v
(•storage⌊r).kind   ⍝ "integer"

⍝ — A reshape reads its argument's items as a view
(•storage 2 3ρι6ₓ).view   ⍝ $t

⍝ — Under ∂, a value carries one tag for each ∂ that differentiates it, and keeps its primal's kind
a←0
k←""
_←{{a+←(•storage ω).active ◇ k⊢←(•storage ω).kind ◇ ω×ω}∂ω}∂ 2.5
[a k]
⍝ =>
2 "float64"

⍝ — An atom gives its own kind, including a rational, a big exact integer and a function
{(•storage ω).kind}¨[1ₓ 0.5 1j2 'a' 1r3 9223372036854775808ᵣ +]
"integer" "float64" "complex128" "character" "rational" "rational" "function"

⍝ — An empty array has the storage its prototype gives
{(•storage ω).kind}¨[⍬;⍬ₓ;"";0ρ⊂1 2]   ⍝ "float64" "integer" "character" "mixed"

⍝ — Joining compact arrays widens exact integers to floats, while writing a float into them leaves the others exact
{(•storage ω).kind}¨[0.5,ι3ₓ;⊃[[1 2]ₓ;0.5 1.5];0.5@1 ι3ₓ]   ⍝ "float64" "float64" "mixed"

⍝ — A complex number makes every number complex
{(•storage ω).kind}¨[1j2,0.5 1j2,ι2ₓ]   ⍝ "complex128" "complex128"

⍝ — A rational has no compact form, so its array stays mixed
{(•storage ω).kind}¨[0.5,1r3 1j2,1r3]   ⍝ "mixed" "mixed"

⍝ — Writing a float into integer storage leaves the other items exact, in mixed storage
x←ι3ₓ
x₁←0.5
(•storage x).kind   ⍝ "mixed"

⍝ — Writing an exact integer into float storage keeps it exact, in mixed storage
x←0.5 1.5
x₀←2ₓ
(•storage x).kind   ⍝ "mixed"

⍝ — A write keeps each number's exactness, whether the record came from a literal or from •json
r←["a":2ₓ "b":3ₓ]
j←•json "{""a"":2,""b"":3}"
r.b←2.5
j.b←2.5
[r j]
⍝ =>
[["a":2ₓ "b":2.5] ["a":2ₓ "b":2.5]]

⍝ — A new key's value keeps its exactness beside the others
r←["a":2ₓ] ◇ r.c←2.5 ◇ r   ⍝ ["a":2ₓ "c":2.5]

⍝ — A modified write through a selection follows the same rule in place: +← and ×← leave exact integers exact beside a float, keep one kind where the results share it, and leave a Boolean target mixed beside the number
x←[1 2 3]ₓ
y←[1 2 3]ₓ
z←[1 2 3]ₓ
b←$t $f $t
x.[[0 1]]+←0.5
y.[[0]]×←0.5
z.[[0]]+←1ₓ
b.[[0]]+←1
[x y z b]
⍝ =>
[1.5 2.5 3ₓ;0.5 2ₓ 3ₓ;[2 2 3]ₓ;2 $f $t]

⍝ — A write keeps a Boolean apart from other numbers, as a literal does, so either written among the other leaves the array mixed
m←3ρ$f
m.[[1]]←1
p←[1 2 0]ₓ
p.[[1]]←$t
[m p]
⍝ =>
[$f 1 $f;1ₓ $t 0ₓ]

⍝ — A write means the same whether the array is compact or mixed: a copy compacts mixed items that share a kind, a view keeps them mixed, and a later write gives the same on both
t←[2.5 2ₓ]
t₀←1ₓ
c←⌽t
v←,t
c₀←2.5
v₁←2.5
[c v]
⍝ =>
[2.5 1ₓ;1ₓ 2.5]

⍝⍝ Float widths

⍝ — •float converts to 32-bit floats, which keep their width through arithmetic with exact numbers and with each other
v←32 •float 0.1 0.2
{(•storage ω).kind}¨[v v+1ₓ v×v *v ⌊v v<0.2]   ⍝ "float32" "float32" "float32" "float32" "integer" "bool"

⍝ — Floats of two widths compute at the wider
v←32 •float 0.1 0.2
{(•storage ω).kind}¨[v+0.5ₚ;v,0.5ₚ;64 •float v]   ⍝ "float64" "float64" "float64"

⍝ — An exact operand rounds to the float width before the operation [rtol=0]
(32 •float 1.5)×16777217ₓ   ⍝ 25165824

⍝ — Comparison at 32 bits is exact, after an exact operand rounds to the width. A weak literal rounds to the width too, while a strong 64-bit float compares at 64 bits
[(32 •float 0.1)=1r10 (32 •float 0.1)=0.1ₚ (32 •float 0.1)=0.1]   ⍝ $t $f $t

⍝ — A search at 32 bits reads an exact needle at that width
x←32 •float 16777216
(x,x)ι16777217ₓ   ⍝ 0ₓ

⍝ — Infinite power stops when two 32-bit results lie within 4 units in the last place, and keeps the width
(•storage (2○⍣∞) 32 •float 1).kind   ⍝ "float32"

⍝ — Sines and cosines beyond the reach of the kernels' fast reduction take the exact reduction, even beside smaller arguments
(1○1e22 ¯1e22 0.5),2○1e22   ⍝ ¯0.8522008497671888 0.8522008497671888 0.479425538604203 0.523214785395139

⍝ — A 32-bit sine beyond that reach keeps its width
1○32•float 3e6   ⍝ ¯0.87849003ₛ

⍝ — The sine of ¯0 is ¯0, and the cosine of 0 is exactly 1
[÷1○¯0 0=1-2○0]   ⍝ ¯∞ $t

⍝ — The tangent of an infinity is NaN, a real number, as the sine's and the cosine's are
(3○∞ ¯∞),(1○∞),2○¯∞   ⍝ $n $n $n $n

⍝ — Writing a Boolean or an exact number into 32-bit storage leaves it mixed, and the other items stay 32-bit
x←32 •float 0.5 1.5
y←x
x₀←$t
y₀←2ₓ
{(•storage ω).kind}¨[x;y;y₁]   ⍝ "mixed" "mixed" "float32"

⍝ — Writing a 64-bit float into 32-bit storage widens it
x←32 •float 0.5 1.5
x₀←0.25ₚ
(•storage x).kind   ⍝ "float64"

⍝ — •float converts nested arrays too
{(•storage ω).kind}¨(32 •float [1ₓ 0.5;⊂1 2])   ⍝ "float32" "mixed"

⍝ — Monadic •float gives the width of its argument's floats, as a number that dyadic •float takes. Exact numbers give the default width, and a nested array its widest float
[•float 32•float 0.5;•float [1j2]ₛ;•float [1 2]ₓ;•float [32•float 0.5;⊂16•float 1 2]]   ⍝ [32 32 64 32]ₓ

⍝ — A constant at an array's width
x←16•float 1 2
(•storage x×(•float x)•float 0.5).kind   ⍝ "float16"

⍝ — Monadic •float takes numbers
•float "a"
⍝ error: DOMAIN ERROR

⍝ — Under ∂, •float converts a tangent with its primal. A gradient keeps its primal's width, whatever width the function computes at
g←{+/16•float ω×ω}∂ 32•float 1 2 3
(g≡32•float 2 4 6)∧"float32"≡(•storage g).kind   ⍝ $t

⍝ — Under ∂, a float constant in a rule takes the argument's float width, so the derivative of `π` keeps 32-bit floats
(•storage {πω}∂1.5ₛ).kind   ⍝ "float32"

⍝ — ₛ and ₚ mark a float's width, and after a list's closing bracket they mark every number in it
{(•storage ω).kind}¨[1.5ₛ 1.5ₚ [1 2]ₛ [1ₓ 2]ₚ ⍬ₛ []ₛ]   ⍝ "float32" "float64" "float32" "float64" "float32" "float32"

⍝ — •literal⁻ marks every float with its width, so the text reads back at either default width
•literal⁻ [1.5 2.5]ₛ   ⍝ "[1.5 2.5]ₛ"

⍝ — ₛ, ₚ and ₕ mark the width of a complex number's parts, after the number or after a list. ₕ gives 32-bit parts
{(•storage ω).kind}¨[[2j3]ₛ [2j3]ₚ [2j3]ₕ [1j2 3]ₛ]   ⍝ "complex64" "complex128" "complex64" "complex64"

⍝ — ₓ doesn't mark a complex number
2j3ₓ
⍝ error: SYNTAX ERROR

⍝ — Display marks complex numbers whose parts aren't of the default width once after the list
⎕←[1j2 3]ₛ
[1j2 3]ₛ
⍝ ⎕: [1ⱼ2 3]ₛ

⍝ — •literal⁻ marks the width of complex numbers' parts once after the list
•literal⁻¨[[1j2 3]ₛ;1j2 3]   ⍝ "[1ⱼ2 3]ₛ" "[1ⱼ2 3]ₚ"

⍝ — •float rounds complex numbers' parts to the width, and 16 bits gives 32-bit parts
{(•storage ω).kind}¨[64•float [1j2]ₛ;32•float [1j2];16•float [1j2]]   ⍝ "complex128" "complex64" "complex64"

⍝ — Complex numbers beside floats compute at the wider width, and exact numbers take the complex numbers' width
{(•storage ω).kind}¨[[2j3]ₛ×1.5ₚ [2j3]ₛ×1.5ₛ [2j3]ₛ×1.5ₕ [2j3]ₛ×2ₓ]   ⍝ "complex128" "complex64" "complex64" "complex64"

⍝ — Joining complex numbers to floats gives the wider width
{(•storage ω).kind}¨[[1j2]ₛ,0.5ₛ [1j2]ₛ,0.5ₚ [1j2]ₛ,ι2ₓ [1j2]ₛ,[1j2]]   ⍝ "complex64" "complex128" "complex64" "complex128"

⍝ — A complex result from reals displays its parts' width
√¯4ₛ   ⍝ 0j2ₛ

⍝ — A complex result from reals has parts of the reals' width
{(•storage ω).kind}¨[√[¯4]ₛ √[¯4] √[¯4]ₕ]   ⍝ "complex64" "complex128" "complex64"

⍝ — Complex functions keep the width of the parts
{(•storage ω).kind}¨[1○[1j2]ₛ *[0j1]ₛ ⊛[0j1]ₛ [2j1]ₛ*[0.5j1]ₛ +\[1j2 3j4]ₛ]   ⍝ "complex64" "complex64" "complex64" "complex64" "complex64"

⍝ — Absolute value gives real storage. Complex arithmetic keeps its parts' width when imaginary parts cancel
{(•storage ω).kind}¨[|[3j4]ₛ [1j2]ₛ×[1j¯2]ₛ]   ⍝ "float32" "complex64"

⍝ — A fold keeps the width of complex numbers
+/[1j2 3j4]ₛ   ⍝ 4j6ₛ

⍝ — ₕ and 16 •float give 16-bit floats
{(•storage ω).kind}¨[1.5ₕ;[1 2]ₕ;⍬ₕ;16 •float 0.5]   ⍝ "float16" "float16" "float16" "float16"

⍝ — 16-bit floats keep their width beside exact numbers and widen beside 32-bit floats
v←16 •float 0.1 0.2
{(•storage ω).kind}¨[v+1ₓ v×v *v v+(32 •float 1)]   ⍝ "float16" "float16" "float16" "float32"

⍝ — Each 16-bit operation rounds its result to 16 bits [rtol=0]
(16 •float 0.1)+(16 •float 0.2)   ⍝ 0.2998047ₕ

⍝ — +/, +\ and +.× on 16-bit floats keep 32-bit totals, where a 16-bit total would stop growing at 256
x←16 •float 4096ρ0.1
[+/x ¯1⌷+\x x+.×(16 •float 4096ρ1)]   ⍝ [409.5 409.5 409.5]ₕ

⍝ — A 16-bit matrix product stays 16-bit
,(16 •float [1 2◇3 4])+.×(16 •float [5 6◇7 8])   ⍝ [19 22 43 50]ₕ

⍝ — Writing into mixed storage keeps it mixed
x←'a' 1ₓ 2ₓ
x₀←0ₓ
(•storage x).kind   ⍝ "mixed"

⍝ — Rearranging or combining mixed storage keeps it mixed while its items need it
m←1ₓ 0.5 2ₓ
{(•storage ω).kind}¨[⌽m;2↑m;4↑m;1 0 1 1#⁻m;1 0ˢ⌷m;2 1ρm;⍉2 1ρm;m,m;m⍪m;1⌽m;∪m;m~,2ₓ;↑⊂m;∊⊂m;↑↓2 2ρm;↑1 1 0⊆m;0⊃⊂m]
⍝ =>
17ρ⊂"mixed"

⍝ — A copy of mixed storage whose items one dtype holds is compact, as a literal of those items is
{(•storage ω).kind}¨[1 0 1#1ₓ 0.5 2ₓ;1↓'a' 1ₓ 2ₓ;(1↓'a' 1ₓ 2ₓ),3ₓ]   ⍝ "integer" "integer" "integer"

⍝ — Arithmetic builds fresh storage from its results
(•storage 1ₓ×1↓'a' 1ₓ 2ₓ).kind   ⍝ "integer"

⍝ — Monadic ⌊ and × give exact integers
{(•storage ω).kind}¨[⌊0.5 1.5;×¯2.5 0 3.5]   ⍝ "integer" "integer"

⍝ — Monadic ⌊ on 32-bit floats gives exact integers, which widen past 32 bits when they need to
⌊32•float 1.5 3E9 ¯2.5   ⍝ [1 3000000000 ¯3]ₓ

⍝ — Exact integers joined with a 32-bit infinity give 32-bit floats
((ι3ₓ),32•float∞)₃   ⍝ ∞ₛ

⍝ — Infinities of two widths join as floats of the wider width
(•storage (32•float∞),∞ₚ).kind   ⍝ "float64"

⍝ — Matrix division on 32-bit floats computes and gives 32-bit floats
(32•float 3 4)⌹32•float[1 1◇0 2]   ⍝ [1 2]ₛ

⍝ — Beside exact integers, an infinity makes joined arrays floats and gathered items mixed. A floor saturates it to an integer
{(•storage ω).kind}¨[⌊1.5 ∞;(ι3ₓ),∞;∞,ι3ₓ;(ι3ₓ),2ρ∞;{ω=1?∞;ω}¨ι3ₓ]
"integer" "float64" "float64" "float64" "mixed"

⍝ — Written among exact integers, an infinity leaves them exact, in mixed storage
x←ι3ₓ
x₁←∞
(•storage x).kind   ⍝ "mixed"

⍝ — Arithmetic with an infinity gives floats
{(•storage ω).kind}¨[0.5,∞ ¯∞;(ι3ₓ)+∞]   ⍝ "float64" "float64"

⍝ — Under keyed agreement, a missing entry reads as its own array's fill
["a":1ₓ "b":∞]⌊["a":2ₓ "c":∞]   ⍝ ["a":1ₓ "b":0 "c":0]

⍝ — Written items keep each number's exactness, and only floats widen, to complex. An infinity's `ₓ` form saturates to an integer
{(•storage ω).kind}¨[1ₓ 2ₓ;1ₓ 0.5;1j2 0.5;1ₓ 1j2;1ₓ 1r2;[1ₓ 0.5];[1 0 1]ₓ;[1 ∞]ₓ;[0.5 1j2]]
"integer" "mixed" "complex128" "mixed" "mixed" "mixed" "integer" "integer" "complex128"

⍝ —
{(•storage ω).kind}¨[[1ₓ 2ₓ◇0.5 1.5] ["a":1ₓ "b":0.5]]   ⍝ "mixed" "mixed"

⍝ — Names written in brackets keep their values' exactness
a←2ₓ
b←0.5
(•storage [a b]).kind   ⍝ "mixed"

⍝ — Results computed item by item keep each number's exactness, as written items do. Kernels on compact storage give compact results
x←1ₓ 0.5
{(•storage ω).kind}¨[1×x;1ₓ×x;{ω}¨x;¿6ₓ 7;{ω=0?0.5;ω}¨ι3ₓ;1ₓ×ι3ₓ]
⍝ =>
"float64" "mixed" "mixed" "mixed" "mixed" "integer"

⍝ — JSON arrays take the import rule, and JSON objects read as a literal of their fields does
{(•storage ω).kind}¨[•json "[1,1.5]";•json "[1.5,9007199254740993]";•json "{""a"":1,""b"":2}";•json "{""a"":1,""b"":2.5}"]
"float64" "mixed" "integer" "mixed"

⍝ import-shared-texts — `•csv` and `•json` store each distinct text once; Unicode round trips make fresh text buffers for the comparison
v←1000ρ"abcdefghij" "klmnopqrst"
c←(•csv •csv⁻ ["s":v]).s
j←•json •json⁻ v
{(•memory ω).bytes<(•memory {•ucs •ucs ω}¨ω).bytes}¨[c j]
⍝ =>
$t $t

⍝ — CSV columns take the same import rule
nl←•ucs 10
{(•storage ω).kind}¨•csv "i,f,m",nl,"1,2.5,9007199254740993",nl,"2,3,1.5"
⍝ =>
"i" "f" "m":"integer" "float64" "mixed"

⍝⍝ Static kinds

⍝ — An item of complex storage stays complex under both kinds, even with no imaginary part
z←0j1 1j0×1
d←(•storage z₁).kind
•prefs ["kinds":"static"]
s←(•storage z₁).kind
•prefs ["kinds":"dynamic"]
[d s]
⍝ =>
"complex128" "complex128"

⍝ — A weak seed takes the width of the items that it folds or scans, as a weak atom beside them does
v←32•float 1 2 3 ◇ {(•storage ω).kind}¨[2.5+/v;2.5+\v]
"float32" "float32"

⍝ — A float or complex literal is weak, as NumPy treats a Python scalar: beside an array or a strong number it takes their float width. A literal with a width marker is strong, and so is an item taken from an array. Two weak numbers keep their own width
v←32•float 1.5 2.5 ◇ w←1.5 2.5 ◇ {(•storage ω).kind}¨[v×2.5;v×2.5ₚ;v×w₀;v₀×2.5;v×0j1;2.5×3.5]
"float32" "float64" "float64" "float32" "complex64" "float64"

⍝ — Each gives the same kinds whether it calls its function once on all cells or once for each cell, where weak and strong numbers meet
⍝⍝⍝ allows declined "batching: the batch pref is off": this case deliberately compares batched and separate calls
v←32•float 1.5 2.5
w←1.5 2.5
k←{(•storage ω).kind}
a←[k {ω×2.5}¨v;k {+/ω×v}¨w]
•prefs ["batch":$f]
b←[k {ω×2.5}¨v;k {+/ω×v}¨w]
•prefs ["batch":$t]
[(a≡b) a]
⍝ =>
[$t ["float32" "float64"]]

⍝ — A float computed from exact numbers alone is weak, and so are the numbers that ⍎ reads. •json reads strong numbers
v←32•float 1.5 2.5 ◇ {(•storage ω).kind}¨[v×√2ₓ;v×⍎"2.5";v×•json "2.5"]
"float32" "float32" "float64"

⍝ — A weak number compares at the width of the array beside it, and a modified assignment of one keeps the array's width
v←32•float 0.1 0.2
e←v=0.1
v₀+←2.5
[e (•storage v).kind]
⍝ =>
[[$t $f] "float32"]

⍝ — A weak number written into an array, catenated with one or added by union takes the array's width, as in arithmetic. A strong number widens the array, and a weak complex number beside 32-bit floats gives 64-bit complex numbers
v←32•float 1.5 2.5
k←{(•storage ω).kind}
[k v,2.5;k 2.5⍪v;k v∪3.5;k v,2.5ₚ;k v,0j1;k {w←v ◇ w.[[0]]←2.5 ◇ w}0;k {w←v ◇ w.[[0]]←2.5ₚ ◇ w}0;k {2.5}@[0] v]
⍝ =>
"float32" "float32" "float32" "float64" "complex64" "float32" "float64" "float32"

⍝ — An array built from items, such as a list in brackets or a map's results, gives a weak number the width of the strong floats among them, wherever it sits, and Each's two routes agree. A strong 64-bit float widens the array. Where the items stay mixed, a weak number becomes strong, so a copy keeps its width
v←32•float 1.5 0.5 2.5
k←{(•storage ω).kind}
f←{[k {ω>1?2.5;ω}¨v;k {ω>1?ω;2.5}¨v]}
a←f 0
•prefs ["batch":$f]
b←f 0
•prefs ["batch":$t]
x←[0.1 v₀ "a"]
[k [v₀ 2.5];k [2.5 v₀];a≡b;a;k [2.5 v₀ (64•float 1)];k ¯1↓x;(¯1↓x)₀≡x₀]
⍝ =>
["float32" "float32" $t ["float32" "float32"] "float64" "float64" $t]

⍝ — A comparison of 32-bit floats with a number counts the same on every route, compiled parts included, which read the number as a constant
x←32•float 0.1×ι8 ◇ [+/x>0.25 ; +/x≥0.25 ; +/x>0.5 ; +/x<0.1]
[5 5 2 1]ₓ

⍝ — Under static kinds, an integer array computes at the wider of its storage width and the int width, so a 64-bit array under the int pref at 32 wraps at 64 bits
a←[4000000000 2]ₓ
•prefs ["kinds":"static" "int":32]
r←[a×a +/a×a (•storage a×a).kind]
•prefs ["kinds":"dynamic" "int":64]
r
⍝ =>
[[¯2446744073709551616 4]ₓ ¯2446744073709551612ₓ "int64"]

⍝ — Under static kinds, √ fuses, because its kernel keeps NaN where dynamic kinds would rerun on complex numbers. ∂ gives a NaN tangent outside the domain
y←¿1000000ρ0
•prefs ["kinds":"static"]
r←[(•explain "+/√y-0.5").fused.glyphs;{+/√ω}∂4 ¯1 9]
•prefs ["kinds":"dynamic"]
r
⍝ =>
("-√+/"◇0.25 $n (÷6))

⍝ — A root of degree 0 or ±∞ is a DOMAIN error under dynamic kinds and NaN under static kinds, on scalars and arrays alike. A negative degree gives the reciprocal of the root
c←"0√8" "↑0√8 8" "∞√8" "↑∞ 2√8 8" "¯2√8" "↑¯2 2√8 8" "¯3√¯8" "↑¯3 3√¯8 ¯8"
g←{"DOMAIN"::'D' ◇ ⍎ω}
d←g¨c
•prefs ["kinds":"static" "float":64]
s←g¨c
•prefs ["kinds":"dynamic"]
[d s]
⍝ =>
('D' 'D' 'D' 'D' (÷√8) (÷√8) ¯0.5 ¯0.5◇$n $n $n $n (÷√8) (÷√8) ¯0.5 ¯0.5)

⍝⍝ Unicode conversion

⍝ — Case folding pervades nested text, keeps a final sigma and leaves numbers unchanged
•c 42 "Pete" "Πέτρος"   ⍝ 42 "pete" "πέτρος"

⍝ — A matrix converts each character on its own, and keeps one whose uppercase has several characters
1•c ["aBc"◇"Σςß"]   ⍝ ["ABC"◇"ΣΣß"]

⍝ — Strings convert with full mappings, which can change their length
1•c "straße"   ⍝ "STRASSE"

⍝ — Folding makes strings that differ only in case equal
•c "Straße" "STRASSE" "οδοσ" "ΟΔΟΣ"   ⍝ "strasse" "strasse" "οδος" "οδος"

⍝ — A singleton selector of any rank is accepted for case folding
[[¯3]◇]•c "ίσως"   ⍝ "ίσως"

⍝ — Case conversion preserves an empty nested character prototype
•c 2 0ρ⊂"Ab"   ⍝ 2 0ρ⊂"  "

⍝ — System names are case-insensitive and may be bound to ordinary names
u←•UcS ◇ u ["Aι"◇"λ😀"]   ⍝ [65 953◇955 128512]ₓ

⍝ —
•ucs [65 953◇955 128512]ₓ   ⍝ ["Aι"◇"λ😀"]

⍝ — Code-point conversion preserves an empty character array's shape
•ucs 2 0ρ""   ⍝ 2 0ρ0ₓ

⍝ — Empty numeric input converts to a character prototype
•ucs 0 3ρ0   ⍝ 0 3ρ""

⍝ —
"UTF-8"•ucs "Æ😀"   ⍝ [195 134 240 159 152 128]ₓ

⍝ —
["UTF-8" 0]•ucs 195 134 240 159 152 128   ⍝ "Æ😀"

⍝ — UTF-16 encodes an astral character as a surrogate pair
"UTF-16"•ucs "A😀"   ⍝ [65 55357 56832]ₓ

⍝ — UTF-16 decodes a surrogate pair into one character
"UTF-16"•ucs 65 55357 56832   ⍝ "A😀"

⍝ — An enclosed encoding name is accepted; UTF-32 retains one unit per character
"UTF-32"ˢ•ucs "A😀"   ⍝ [65 128512]ₓ

⍝ —
"UTF-32"•ucs 65 128512   ⍝ "A😀"

⍝ — Encoding a character returns a byte vector
"UTF-8"•ucs 'A'   ⍝ [65]ₓ

⍝ — Decoding one byte returns a character vector
"UTF-8"•ucs 65   ⍝ "A"

⍝ —
"UTF-16"•ucs ⍬   ⍝ ""

⍝ —
0•c 'a'
⍝ error: DOMAIN ERROR

⍝ —
1 2•c 'a'
⍝ error: DOMAIN ERROR

⍝ —
•ucs ¯1
⍝ error: DOMAIN ERROR

⍝ — Surrogates are not Unicode scalar values
•ucs 55296
⍝ error: DOMAIN ERROR

⍝ — Unicode code points stop at 10FFFF
•ucs 1114112
⍝ error: DOMAIN ERROR

⍝ —
•ucs 1.5
⍝ error: DOMAIN ERROR

⍝ — Mixed numeric and character input has no single conversion direction
•ucs 65 'B'
⍝ error: DOMAIN ERROR

⍝ — An empty array of strings gives an empty list of code-point vectors
•ucs 0ρ⊂"ab"   ⍝ 0ρ⊂⍬ₓ

⍝ — Encoding labels are case-sensitive
"utf-8"•ucs 'a'
⍝ error: DOMAIN ERROR

⍝ — Reject an overlong UTF-8 encoding of zero
"UTF-8"•ucs 192 128
⍝ error: DOMAIN ERROR

⍝ —
"UTF-8"•ucs 256
⍝ error: DOMAIN ERROR

⍝ — A lone high surrogate is invalid UTF-16
"UTF-16"•ucs 55357
⍝ error: DOMAIN ERROR

⍝ — UTF-16 code units must fit in 16 bits
"UTF-16"•ucs 65536
⍝ error: DOMAIN ERROR

⍝ —
"UTF-8"•ucs 2 2ρ'a'
⍝ error: RANK ERROR

⍝ — Signed-byte mode is explicitly outside basedpl's Unicode interface
["UTF-8" 83]•ucs "abc"
⍝ error: UNSUPPORTED

⍝⍝ Character and string literals

⍝ — A single-quoted character is an atom
ρ'a'   ⍝ ⍬ₓ

⍝ — Double quotes make a vector, even for one character
ρ"a"   ⍝ [1]ₓ

⍝ — The quote character needs no escaping inside single quotes
•ucs '''   ⍝ 39ₓ

⍝ — Apostrophes need no escaping inside double quotes
≢"it's"   ⍝ 4ₓ

⍝ — A doubled double quote is one quote character
≢"say ""hi"""   ⍝ 8ₓ

⍝ — The empty string
ρ""   ⍝ [0]ₓ

⍝ — A strand of strings holds each string as one item, so each is one key
("x" "y":1 2).y   ⍝ 2

⍝ — A strand of characters is one string
'x' 'y'   ⍝ "xy"

⍝ — A comment mark inside a string is an ordinary character
≢"it's ⍝ here"   ⍝ 11ₓ

⍝ — Single quotes around several characters
'ab'
⍝ error: SYNTAX ERROR

⍝ — Empty single quotes make the same empty character vector
''   ⍝ ""

⍝ — An unclosed string
"abc
⍝ error: SYNTAX ERROR

⍝ — Strings print in double quotes, and characters in single quotes
⎕←"ab" "cd"
⎕←'x' 1
⎕←''' "a""b"
⎕←"aa" "bb":"x" 'y'
⎕←"" "a"
0
⍝ =>
0
⍝ ⎕: "ab" "cd"\n'x' 1\n''' "a""b"\n["aa":"x" "bb":'y']\n"" "a"

⍝⍝ Character arithmetic

⍝ —
'a'+3   ⍝ 'd'

⍝ —
3ₓ+'a'   ⍝ 'd'

⍝ —
'd'-3r1   ⍝ 'a'

⍝ —
'd'-'a'   ⍝ 3ₓ

⍝ —
"012"-'0'   ⍝ [0 1 2]ₓ

⍝ —
"ab" "CD"+1   ⍝ "bc" "DE"

⍝ — Character offsets follow leading-axis agreement
["abc"◇"def"]+1 2   ⍝ ["bcd"◇"fgh"]

⍝ —
""+3   ⍝ ""

⍝ — Empty character subtraction has an exact numeric prototype
""-'a'   ⍝ ⍬ₓ

⍝ — Character offsets operate on code points, including astral characters
'😀'-1   ⍝ '🗿'

⍝ —
1-'a'
⍝ error: DOMAIN ERROR

⍝ —
'a'+'b'
⍝ error: DOMAIN ERROR

⍝ —
'a'×2
⍝ error: DOMAIN ERROR

⍝ —
'a'+∞
⍝ error: DOMAIN ERROR

⍝ —
'a'+1j1
⍝ error: DOMAIN ERROR

⍝ —
'a'+1r2
⍝ error: DOMAIN ERROR

⍝ — Character arithmetic rejects rather than skips the surrogate gap
(•ucs 55295)+1
⍝ error: DOMAIN ERROR

⍝ — Character arithmetic cannot advance beyond the Unicode range
(•ucs 1114111)+1
⍝ error: DOMAIN ERROR

⍝ — Character arithmetic cannot move below code point zero
(•ucs 0)-1
⍝ error: DOMAIN ERROR

⍝ — A pending reversal or drop of characters computes through its source
[(⌽"abc")<"bbb";(1↓"abcd")+1]   ⍝ [$f $f $t;"cde"]

⍝ — A key that a character argument lacks reads a space
("xx" "yy" "zz":"abc")-("yy" "zz":"ab")   ⍝ "xx" "yy" "zz":[65 1 1]ₓ

⍝ — An inner product counts equal characters through their code points
"abc"+.="abd"   ⍝ 2ₓ

⍝ — `○` in an inner product reads its exact codes and its floats at their joined kind, and gives what each pairing gives
x←[1 2◇2 1]ₓ ◇ y←[0.5 0.25◇0.25 0.5] ◇ (x+.○y)≡x{+/α○ω}⍤1⍤1 2⍉y   ⍝ $t

⍝⍝ Characters nesting and empty fill

⍝ — System functions use ordinary binding and composition
upper←1↣•c ◇ •ucs∘upper "aZ"   ⍝ [65 90]ₓ

⍝ — System names resolve when executed
f←{•missing ω} ◇ 1   ⍝ 1

⍝ — A system name includes its entire word
•c_unknown2 "abc"
⍝ error: VALUE ERROR

⍝ — System functions are read-only
•c←+
⍝ error: SYNTAX ERROR

⍝ — Brackets can hold system functions
fs←[•ucs •c] ◇ (0⍚fs)'A'   ⍝ 65ₓ

⍝ —
$a   ⍝ "ABCDEFGHIJKLMNOPQRSTUVWXYZ"

⍝ —
$d   ⍝ "0123456789"

⍝ —
3↑$a   ⍝ "ABC"

⍝ — Alphabet constants are read-only
$a←"abc"
⍝ error: SYNTAX ERROR

⍝ — basedpl has fixed origin zero, not a mutable index-origin variable
•io←0
⍝ error: VALUE ERROR

⍝ —
'abc
⍝ error: SYNTAX ERROR

⍝ — A double-quoted string spans lines, with one newline for each line ending and its indentation kept
•ucs "a
  b"   ⍝ [97 10 32 32 98]ₓ

⍝ —
1.5↑1 2
⍝ error: DOMAIN ERROR

⍝ —
¯1ρ2
⍝ error: DOMAIN ERROR

⍝ —
1000000001ρ1
⍝ error: LIMIT ERROR

⍝ —
'a'   ⍝ 'a'

⍝ —
"界λ"   ⍝ "界λ"

⍝ —
"can't"   ⍝ "can't"

⍝ —
""   ⍝ ""

⍝ —
⍬   ⍝ ⍬

⍝ — Disclosing an empty numeric vector returns its zero prototype
↑⍬   ⍝ 0.0

⍝ —
↑⊂1 2   ⍝ 1.0 2.0

⍝ — An empty nested vector retains its first item's shape as prototype
↑0ρ[[1 2] [3 4 5]]   ⍝ 0.0 0.0

⍝ — Taking from empty text fills with spaces
3↑""   ⍝ "   "

⍝ — Negative overtake pads on the left
¯4↑1 2   ⍝ 0.0 0.0 1.0 2.0

⍝ —
2↓"abcd"   ⍝ "cd"

⍝ —
¯2↓"abcd"   ⍝ "ab"

⍝ —
5↓"ab"   ⍝ ""

⍝ —
0ρ"abc"   ⍝ ""

⍝ — Reshaping empty text uses its character prototype
3ρ""   ⍝ "   "

⍝ — An empty shape produces a scalar from the first element
⍬ρ1 2   ⍝ ⊂1.0

⍝ — Numeric negation of empty text yields an empty numeric result
-""   ⍝ ⍬

⍝ — Direct division on empty text makes no element calls
1÷""   ⍝ ⍬

⍝ —
"ab"=1 2   ⍝ $f $f

⍝ —
"abc"="axc"   ⍝ $t $f $t

⍝ — Characters order by code point
'a'<'b'   ⍝ $t

⍝ — A mixed array compares each pair of items, characters included
'a' 1<'b' 0   ⍝ $t $f

⍝ —
"ab"≥"ba"   ⍝ $f $t

⍝ — The maximum and minimum of characters are characters
"abc"⌈"bab"   ⍝ "bbc"

⍝ —
'a'⌊'b'   ⍝ 'a'

⍝ — Numbers order before characters, whatever their values
[3<'a';3<(•ucs 0);3⌈'a';3⌊'a']   ⍝ [$t;$t;'a';3]

⍝ character-kind-integer — Selecting a number by kind preserves every integer bit in either order
[(9007199254740993ₓ⌊'a')=9007199254740993ₓ;('a'⌊9007199254740993ₓ)=9007199254740993ₓ]   ⍝ $t $t

⍝ character-kind-float — Selecting a float preserves its fractional part
[(2.5⌊'a')=2.5;('a'⌊2.5)=2.5]   ⍝ $t $t

⍝ character-kind-boolean — Selecting a Boolean returns a Boolean
[($t⌊'a')≡$t;('a'⌊$t)≡$t]   ⍝ $t $t

⍝ character-kind-truth — Kind ordering does not require the numerical input to fit an integer
1e300<'a'   ⍝ $t

⍝ character-kind-derivative — A selected numeric argument has the identity's derivative
[{ω⌊'a'}∂1000;{'a'⌊ω}∂1000]   ⍝ 1 1

⍝ — A compact array against characters takes the order of its kind
[1 2 3>"abc";"ab"⌊5 6]   ⍝ [$f $f $f;5 6]

⍝ — A mixed array orders each pair of items by kind first
'a' 2<1 'b'   ⍝ $f $t

⍝ —
'a' 2⌊1 'b'   ⍝ 1 2

⍝ — An exact fraction orders before a character, and the minimum keeps it exact
1r3⌊'a'   ⍝ 1r3

⍝ — An empty maximum of numbers and characters has a character prototype
⍬⌈""   ⍝ ""

⍝ —
+"abc"   ⍝ "abc"

⍝ —
+""   ⍝ ""

⍝ — An atomic index retrieves a character vector
1⌷"abc" "def" "ghi"   ⍝ "def"

⍝ —
gg←2 3 4 5 ◇ 9,gg₁,3 4   ⍝ 9 3 3 4

⍝ — Split into rows; each further split encloses the resulting vector or scalar
↓↓↓2 2ρι4ₓ   ⍝ (⊂⊂[[0 1] [2 3]])ₓ

⍝ — Reduction returns the accumulated vector
+/[[1 2] [3 4]]   ⍝ 4 6

⍝ —
[[1 2] [3 4]]+10   ⍝ [[11 12] [13 14]]

⍝ —
0 3ρ⍬   ⍝ 0 3ρ0

⍝ — An empty exact array keeps an exact fill
↑0↑1ₓ   ⍝ 0ₓ

⍝ — A string can hold parentheses, braces, a lamp and a diamond
≢"({⍝◇})"
6ₓ

⍝⍝ Matrix axes scan and cell assembly

⍝ —
+/2 3ρι6ₓ   ⍝ [3 12]ₓ

⍝ —
+⌿2 3ρι6ₓ   ⍝ [3 5 7]ₓ

⍝ — Subtraction scan accumulates from left to right
-\1 2 3   ⍝ 1 ¯1 ¯4

⍝ — Subtraction scans of long lanes and along the leading axis match the dfn scan
v←1+ι20
m←[4 20]ρv
z←v+0j1×v
[(-\v)≡{α-ω}\v;(5-\v)≡5{α-ω}\v;(-\m)≡{α-ω}\m;(-⍀m)≡{α-ω}⍀m;(-\z)≡{α-ω}\z]
⍝ =>
$t $t $t $t $t

⍝ — Float scan retains left-to-right accumulation through cancellation
+\1E100 ¯1E100 1   ⍝ 1E100 0 1

⍝ — A dfn scan uses the same left-to-right order as primitive scan
{α+ω}\1E100 ¯1E100 1   ⍝ 1E100 0 1

⍝ — Dyadic scan starts from a seed and omits the seed from its result
10-\1 2 3   ⍝ 9 7 4

⍝ —
100+\10 20   ⍝ 110 130

⍝ —
10ₓ-\[1 2 3]ₓ   ⍝ [9 7 4]ₓ

⍝ — A seeded scan of a number still applies the operand once
2+\5   ⍝ 7

⍝ — Trailing-axis scan takes one seed per row
10 20 (+\⍤0 1) 2 3ρι6ₓ   ⍝ [10 11 13◇23 27 32]

⍝ — Leading-axis scan takes one seed per column
⍉ 10 20 30 (+\⍤0 1) ⍉2 3ρι6ₓ   ⍝ [10 21 32◇13 25 37]

⍝ — Rank pairs row seeds for scan with an axis
10 20 ({α+ω}\₀⍤0 1) 2 3ρι6ₓ   ⍝ [10 11 13◇23 27 32]

⍝ — Growing scan accumulators remain nested, without mix-style padding
⍝⍝⍝ allows itemwise "item lanes": a scan with growing nested results builds each prefix in order
{α,ω}\1 2 3   ⍝ [1 [1 2] [1 2 3]]

⍝ — A seed participates in every growing accumulator
0{α,ω}\1 2 3   ⍝ [[0 1] [0 1 2] [0 1 2 3]]

⍝ — An empty seeded scan makes no operand calls
10{1÷0}\⍬   ⍝ ⍬

⍝ — An unseeded singleton scan makes no operand calls
{1÷0}\,5   ⍝ ,5

⍝ — Empty scan rows retain their frame and shape
10 20+\2 0ρ0   ⍝ 2 0ρ0

⍝ — Three empty rows reduce to three identities
+/3 0ρ0   ⍝ 0 0 0

⍝ — No rows gives no reduction results
+/0 3ρ0   ⍝ ⍬

⍝ —
+\2 3ρι6ₓ   ⍝ [0 1 3◇3 7 12]ₓ

⍝ —
+⍀2 3ρι6ₓ   ⍝ [0 1 2◇3 5 7]ₓ

⍝ native-scan-lanes — Bulk comparisons on numbers and Booleans cross chunks and keep lane starts, seeds and inverse heads
m←[17 503]ρ3ₓ|ι8551ₓ ◇ b←m=1
[(<\m)≡{α<ω}\m (<⍀m)≡{α<ω}⍀m (0.5<⍀m)≡0.5{α<ω}⍀m (+⍀⁻+⍀m)≡m (1ₓ<\b)≡1ₓ{α<ω}\b (¯1ₓ≥⍀b)≡¯1ₓ{α≥ω}⍀b (0.5≠\b)≡0.5{α≠ω}\b ($t<⍀b)≡$t{α<ω}⍀b]
⍝ =>
$t $t $t $t $t $t $t $t

⍝ seeded-comparison-scan-kinds — A seeded comparison scan gives Booleans on every route
[0ₓ=\0 2 0ₓ ; 0=\$t $f $t]   ⍝ ($t $f $t◇$f $t $t)

⍝ — A sum of zeros is 0 at each float width, as is an empty sum
x←16•float -3ρ0 ◇ [+/ -3ρ0; +/x; +/16•float⍬]   ⍝ 0 0 0

⍝ —
+\0 3ρ0   ⍝ 0 3ρ0

⍝ — Mix pads shorter cells to the longest cell
⊃[[1 2] [3 4 5]]   ⍝ [1 2 0◇3 4 5]

⍝ — Mix pads an atomic cell rather than extending its value
⊃[1 [2 3]]   ⍝ [1 0◇2 3]

⍝ — A row without keys takes the keys of the rows that have them
["c":1 "d":3◇8 ∞]   ⍝ ["c":1 "d":3◇"c":8 "d":∞]

⍝ — Mix keeps the keys that its keyed cells agree on
⊃[10 20;["a":1 "b":2]]   ⍝ ["a":10 "b":20◇"a":1 "b":2]

⍝ — Rows give no keys when a row needs padding
["a":1 "b":2◇10 20 30]   ⍝ [1 2 0◇10 20 30]

⍝ — Mix keeps the axis name that its named cells agree on, as catenate does
ρ⊃[(["i":2]ρ1 2);10 20]   ⍝ [2 "i":2]ₓ

⍝ — Empty mix uses the retained cell prototype to determine its trailing shape
⊃0ρ[[1 2] [3 4 5]]   ⍝ 0 2ρ0

⍝ —
⊃⊂1 2   ⍝ 1 2

⍝ — Empty nested reduction uses a conforming identity
+/0ρ[[1 2] [3 4]]   ⍝ 0 0

⍝ — Empty character sum uses the numeric addition identity
+/""   ⍝ 0

⍝ — Leading-axis replicate keeps the selected matrix row
1 0#2 3ρι6ₓ   ⍝ [0 1 2◇]ₓ

⍝ — Each accumulator retains the whole vector seed
(,10)+\1 2 3   ⍝ [,11 ,13 ,16]

⍝ — Each lane starts with the same whole seed
10 20 30+\2 3ρι6ₓ
2 3ρ[[10 20 30] [11 21 31] [13 23 33] [13 23 33] [17 27 37] [22 32 42]]

⍝ — An empty scan makes no calls with its array seed
10 20 30+\2 0ρ0   ⍝ 2 0ρ0

⍝ — A named first-axis reduction reduces along the first axis
m←2 3ρι6ₓ
r←⌿
+r m   ⍝ [3 5 7]ₓ

⍝ — The operand observes successive left accumulators in order
f←{⎕←[α ω] ◇ α-ω} ◇ f\1 2 3
1 ¯1 ¯4
⍝ ⎕: 1 2\n¯1 3

⍝ — Seeded scan exposes the seed as the first left argument
r←10{⎕←[α ω] ◇ α-ω}\1 2 3
9 7 4
⍝ ⎕: 10 1\n9 2\n7 3

⍝⍝ Structural slices and brackets

⍝ — Brackets round one item make a one-item vector, even when nested
[[1 2 3]]   ⍝ ,⊂1 2 3

⍝ — A named operator takes a grouped operand through the ordinary binding rule
p←⍣ ◇ (1↣+)p(ι3ₓ) 0   ⍝ 0 1 2

⍝ — Functions inside brackets are values, including trains
fs←[+÷≢] ◇ (0⍚fs)2 4 9   ⍝ 2 4 9÷3

⍝ — Items in brackets use the surrounding dfn's arguments
{[α+ω]}⍨3   ⍝ ,6

⍝ — A one-item vector evaluates its contents once
[⎕←3]
,3
⍝ ⎕: 3

⍝ — Index selects from a disclosed enclosure
v←⊂1 2 3 ◇ 1⌷↑v   ⍝ 2

⍝ — Empty brackets write an empty vector
[]   ⍝ ⍬

⍝ —
⍉[1 2 3◇4 5 6]   ⍝ [1 4◇2 5◇3 6]

⍝ —
⌽[1 2 3◇4 5 6]   ⍝ [3 2 1◇6 5 4]

⍝ —
⌽₀[1 2 3◇4 5 6]   ⍝ [4 5 6◇1 2 3]

⍝ — Rotate each row by its own count
1 2⌽[1 2 3◇4 5 6]   ⍝ [2 3 1◇6 4 5]

⍝ — Catenating a vector to a matrix appends one element per row
[1 2 3◇4 5 6],8 9   ⍝ [1 2 3 8◇4 5 6 9]

⍝ —
1 2↑[1 2 3◇4 5 6]   ⍝ [1 2◇]

⍝ — Negative multidimensional overtake pads before the retained bottom-right cells
¯3 ¯2↑[1 2 3◇4 5 6]   ⍝ [0 0◇2 3◇5 6]

⍝ —
1 ¯1↓[1 2 3◇4 5 6]   ⍝ [4 5◇]

⍝ — Taking a matrix from a number pads rather than repeating it
2 3↑7   ⍝ [7 0 0◇0 0 0]

⍝ —
1 0⌷[1 2 3◇4 5 6]   ⍝ 4

⍝ —
[: 1]⌷[1 2 3◇4 5 6]   ⍝ 2 5

⍝ —
[1 :]⌷[1 2 3◇4 5 6]   ⍝ 4 5 6

⍝ —
[[2 0]]⌷10 20 30   ⍝ 30 10

⍝ — The axis operand ends at the space before an array literal
+/⍠0 [1 2 3◇4 5 6]   ⍝ 5 7 9

⍝ — A named reduction accepts the same axis operand
s←+/ ◇ s⍠0 [1 2 3◇4 5 6]   ⍝ 5 7 9

⍝ — Repeated transpose axes select the diagonal of a rectangular matrix
0 0⍉[1 2 3◇4 5 6]   ⍝ 1 5

⍝ — A short transpose list leaves the remaining axes in order after the named ones, as in BQN
2⍉2 3 4ρι24ₓ
(3 4 2ρ0 12 1 13 2 14 3 15 4 16 5 17 6 18 7 19 8 20 9 21 10 22 11 23)ₓ

⍝ — The inverse of a short transpose list restores the argument
2⍉⁻2⍉2 3 4ρι24ₓ   ⍝ 2 3 4ρι24ₓ

⍝ transpose:names — Forward transpose routes to positions, not existing axis names
["w" "b" "h"]⍉["b":2 "h":3 "w":4]ρι24ₓ
⍝ error: DOMAIN ERROR

⍝ transpose:inverse-names — Inverse transpose lists source axes in output order
x←["b":2 "h":3 "w":4]ρι24ₓ
["w" 0 "h"]⍉⁻x
⍝ =>
2 0 1⍉⁻["b":2 "h":3 "w":4]ρι24ₓ

⍝ transpose:split — Split one input axis, then route its factors independently
[0 [2 2;1 3]]⍉2 6ρι12ₓ
⍝ =>
0 2 1⍉2 2 3ρι12ₓ

⍝ transpose:inverse — A bound split permutation has a genuine inverse
x←2 3 4ρι24ₓ
f←[0 2 [1 2;3 ∞]]⍉
(f⁻f x)≡x   ⍝ $t

⍝ transpose:attention — Declared names label both sides of a bound split-and-route function
x←["b":2 "t":3 "d":8]ρι48ₓ
f←["b":0 "t":2 "d":["h":1 2;"f":3 ∞]]⍉
[ρf x;(f⁻f x)≡x;ρ+/⍠"h" f x]
⍝ =>
[["b":2 "h":2 "t":3 "f":4]ₓ $t ["b":2 "t":3 "f":4]ₓ]

⍝ transpose:patches — Named factors can be reordered and merged by an output pattern
images←["b":1 "h":4 "w":6 "c":2]ρι48ₓ
f←["b":0 "h":["i":1 ∞;"y":3 2] "w":["j":2 ∞;"x":4 3] "c":5]⍉
y←f images
[ρy (f⁻y)≡images ρ["b" "patch":["i" "j"] "pixel":["y" "x" "c"]]⍉⁻y]
⍝ =>
[["b":1 "i":2 "j":2 "y":2 "x":3 "c":2]ₓ $t ["b":1 "patch":4 "pixel":12]ₓ]

⍝ transpose:merge — The inverse can omit factor sizes supplied by its input
[0 [2 1]]⍉⁻0 2 1⍉2 2 3ρι12ₓ
⍝ =>
2 6ρι12ₓ

⍝ transpose:merge-names — Merging named axes preserves only untouched axis names
x←["b":2 "h":3 "p":4]ρι24ₓ
["b" ["h" "p"]]⍉⁻x
⍝ =>
["b":2 12]ρι24ₓ

⍝ transpose:named-arrays — A named array in the left argument names its axis, as a string does, alone or in a merge
x←["i":2 "k":2 "j":3]ρι12ₓ
i←ι["i":2] ◇ k←ι["k":2] ◇ j←ι["j":3]
[j⍉⁻x [[i k]]⍉⁻x]
⍝ =>
x←["i":2 "k":2 "j":3]ρι12ₓ
["j"⍉⁻x [["i" "k"]]⍉⁻x]

⍝ transpose:partial — A grouped partial map fills unused axes in order
[[1 2;0 ∞]]⍉6 4ρι24ₓ
⍝ =>
1 0 2⍉2 3 4ρι24ₓ

⍝ transpose:metadata — Untouched axes keep their position keys when another splits
x←"a" "b":2 6ρι12ₓ
[0 [2 2;1 ∞]]⍉x
⍝ =>
"a" "b":0 2 1⍉2 2 3ρι12ₓ

⍝ transpose:bad-product — Split dimensions must exactly factor the source axis
[[0 2;1 2]]⍉ι6ₓ
⍝ error: LENGTH ERROR

⍝ transpose:bad-size — Inverse transpose checks supplied factor sizes
[[0 2;1 ∞]]⍉⁻3 2ρι6ₓ
⍝ error: LENGTH ERROR

⍝ transpose:ambiguous — Zero times an inferred factor does not determine that factor
[[0 0;1 ∞]]⍉⍬
⍝ error: DOMAIN ERROR

⍝ transpose:under — Under writes back through inverse transpose, which moves and merges axes without dropping items
x←["b":2 "h":3 "w":4]ρι24ₓ
[((10×)@(2 0 1⍉⁻) x)≡10×x ((10×)@(["b" ["h" "w"]]⍉⁻) x)≡10×x (⌽@(["w" "b" "h"]⍉⁻) x)≡(⌽⍠"h")x]   ⍝ $t $t $t

⍝ transpose:repeated-name — A key cannot give a name that another result axis has
["w":0]⍉["b":2 "h":3 "w":4]ρι24ₓ
⍝ error: DOMAIN ERROR

⍝ — A negative replicate count replaces its item with fills
2 ¯1 1#10 20 30   ⍝ 10 10 0 30

⍝ — Inverse replicate gives a fill for a zero or negative count
2 0 ¯1 1#⁻10 10 0 30   ⍝ 10 0 0 30

⍝ — Expansion uses character fill for inserted positions
1 0 1#⁻"ab"   ⍝ "a b"

⍝ — Negative positions count from the end
¯1⌷1 2   ⍝ 2

⍝ —
¯3⌷1 2   ⍝ 0

⍝ —
1.5⌷1 2   ⍝ 0

⍝ — Omitted trailing axes select the whole cell
0⌷[1 2◇3 4]   ⍝ 1 2

⍝ —
+/⍠0.5 [1 2◇3 4]
⍝ error: DOMAIN ERROR

⍝ — A dfn's separators don't split the surrounding matrix
[: 0]⌷[{ω=0?1;ω+2}0 3◇4 5]   ⍝ 1 4

⍝ — Reversing twice, flipping twice, transposing twice and splitting then mixing give back the argument
{[⌽⌽ω ⌽₀⌽₀ω ⍉⍉ω ⊃↓ω]}¨[0 3;3 0;2 3;2 2 3]ρ¨⊂ι12ₓ
{4ρ⊂ω}¨[0 3;3 0;2 3;2 2 3]ρ¨⊂ι12ₓ

⍝⍝ Pervasive math

⍝ — Complex floor uses Gaussian-integer cells, not independent component floors
⌊1.5j0.5   ⍝ 1j1

⍝ —
|3 ¯3 3j4   ⍝ 3 3 5

⍝ — Residue follows the divisor's sign, including fractional divisors
2 10 ¯2.5|7 ¯13 8   ⍝ 1 7 ¯2

⍝ — Zero residue-base returns the argument unchanged
0 3|¯2 6   ⍝ ¯2 0

⍝ — Residue by one integer takes that integer's sign across the whole integer range
x←[¯7 7 0 ¯9223372036854775808 9223372036854775807]ₓ
[3ₓ|x ¯3ₓ|x 4ₓ|x ¯1ₓ|x]
⍝ =>
[[2 1 0 1 1]ₓ [¯1 ¯2 0 ¯2 ¯2]ₓ [1 3 0 0 3]ₓ [0 0 0 0 0]ₓ]

⍝ — Ceiling of a float is an exact integer
⌈¯2.3 0.1 3   ⍝ [¯2 1 3]ₓ

⍝ — Floor clamps a finite float beyond i64 to the nearest integer limit
⌊2*70   ⍝ 9223372036854775807ₓ

⍝ — Floor saturates an infinity to the 64-bit limits
⌊1.5 ∞ ¯∞   ⍝ [1 9223372036854775807 ¯9223372036854775808]ₓ

⍝ — Signum of a float is an exact integer
×¯2.5 0 ∞   ⍝ [¯1 0 1]ₓ

⍝ — A count still rejects a fraction outside tolerance
ι2.5
⍝ error: DOMAIN ERROR

⍝ —
2 3⌊3 2   ⍝ 2 2

⍝ —
2 3⌈3 2   ⍝ 3 3

⍝ —
2 ¯2 0*3 3 0   ⍝ 8 ¯8 1

⍝ —
2ᵣ*¯3ₓ   ⍝ 1r8

⍝ —
2r3|7r3   ⍝ 1r3

⍝ —
⌊¯4r3   ⍝ ¯2ᵣ

⍝ —
⌈¯4r3   ⍝ ¯1ᵣ

⍝ — The logarithm of zero and zero to a negative power are infinities
[⊛0 0*¯1]   ⍝ ¯∞ ∞

⍝ —
13○1
⍝ error: DOMAIN ERROR

⍝ —
0j1⌊2
⍝ error: DOMAIN ERROR

⍝ — Exponential, logarithm, pi times and circle functions
[*1 2⊛32 π1 1○⁻1]   ⍝ 2.718281828459045 5 3.141592653589793 1.5707963267948966

⍝ — A negative number to a fractional power is complex
¯4*0.5   ⍝ 0j2

⍝ — Complex floor and ceiling
[⌊3.3j2.5 ⌈3.3j2.5]   ⍝ 3j2 3j3

⍝ — Euler's identity holds within tolerance
*π0j1   ⍝ ¯1

⍝ — The gcd of NaN and any real is NaN
[$n∨3.5 3.5∨$n $n∨$n 0∨$n $n∧2.5]   ⍝ $n $n $n $n $n

⍝⍝ Search depth and random

⍝ — Monadic `∩` keeps each distinct major cell that occurs more than once, in order of first appearance
∩"mississippi"   ⍝ "isp"

⍝ — Duplicate rows of a matrix are its duplicate items
∩[1 2◇3 4◇1 2]   ⍝ 1 2ρ1 2

⍝ — Monadic `#` gives each run's length and the cell that repeats
#"aaabcc"   ⍝ [[3 1 2]ₓ "abc"]

⍝ — The runs of a matrix are runs of equal rows
#[1 2◇1 2◇3 4]   ⍝ [[2 1]ₓ [1 2◇3 4]]

⍝ — `#/` rebuilds the argument from its runs
#/#"mississippi"   ⍝ "mississippi"

⍝ — `#⁻` decodes runs, so it inverts `#`
#⁻#"mississippi"   ⍝ "mississippi"

⍝ — A unit encodes with a rank-0 length, so `#⁻` gives the unit back
#⁻#5   ⍝ 5

⍝ — Any other one-number length replicates
#⁻ 3 5   ⍝ 5 5 5

⍝ — A keyed leading axis adds the key of every position, which `#⁻` attaches again
#⁻#["x":1 "y":1 "z":2]   ⍝ ["x":1 "y":1 "z":2]

⍝ — Under `#` changes the runs and decodes them again
(2×)@(0⊃)@# "aab"   ⍝ "aaaabb"

⍝ — An empty argument has no runs
#⍬   ⍝ [⍬ₓ ⍬]

⍝ — Monadic `⍷` gives each distinct major cell's positions, in the order of `∪`
⍷"abca"   ⍝ (0 3◇1◇2)ₓ

⍝ — On a keyed axis, the positions are keys
⍷["x":1 "y":2 "z":1]   ⍝ ("x" "z"◇"y")

⍝ — An empty argument has no groups
⍷⍬   ⍝ 0ρ⊂⍬ₓ

⍝ — Positions count along the whole axis, also in a group much smaller than the axis
1⊃⍷(300ρ0),1 1   ⍝ [300 301]ₓ

⍝ — A large search never matches a character with its code point
(97ₓ+ι8ₓ)ι36ρ"abcdefgh"   ⍝ 36ρ8ₓ

⍝ — A large index-of of exact values applies no tolerance
(ι300ₓ)ι1000000000000001r1000000000000000   ⍝ 300ₓ

⍝ — Without does not apply tolerance to all-exact values
[1 2]ₓ~[1000000000000001r1000000000000000]   ⍝ [1 2]ₓ

⍝ — Each empty row matches the first empty row
(3 0ρ0)ι2 0ρ0   ⍝ [0 0]ₓ

⍝ — A matrix of empty rows still has one unique major cell
≠3 0ρ0   ⍝ $t $f $f

⍝ — Where repeats a position according to its count
⍸0 1 0 2   ⍝ [1 3 3]ₓ

⍝ — Interval index ignores comparison tolerance at interval boundaries
1 2⍸1-1E¯15   ⍝ 0ₓ

⍝ — Depth of an empty nested array comes from its prototype
≡0ρ[[1 2] 3]   ⍝ 2ₓ

⍝ — Not-match distinguishes an atom from a singleton vector
1≢,1   ⍝ $t

⍝ — Match compares numeric value across exact and approximate domains
1ₓ≡1   ⍝ $t

⍝ — Empty numeric prototypes match across exact and approximate domains
(0ρ1ₓ)≡⍬   ⍝ $t

⍝ —
ι,3   ⍝ 0 1 2

⍝ — Union retains duplicates within either argument
1 1∪2 2   ⍝ 1 1 2 2

⍝ — A vector pattern does not fit a unit search target
(,1)⍷1   ⍝ $f

⍝ shared-classes — Items that share a few strings, as a selection makes them, class as the same strings held as arrays of their own do, for `=`, `∪`, `≠` and Key, beyond the items read before a search of arrays of their own gives up
s←{"S",⍕ω}¨ι7ₓ
k←[2000ρ[3 1 4 1 5 6 2 0]ₓ]⌷s
d←{ω,""}¨k
∧/[(=k)≡=d ; (∪k)≡∪d ; (≠k)≡≠d ; (k{≢ω}⌸ι≢k)≡d{≢ω}⌸ι≢d ; (∪k)≡[[3 1 4 5 6 2 0]]⌷s]
⍝ =>
$t

⍝ native-row-ranks — Narrow row keys grade stably and ordinal ranks invert that grade
m←[3 0◇1 2◇3 0◇2 1]ₓ
[⍋m ⍋⍋m]   ⍝ [[1 3 0 2]ₓ [2 0 3 1]ₓ]

⍝ — An empty pattern still cannot exceed the target on another axis
(2 0ρ0)⍷1 3ρ1   ⍝ 1 3ρ$f

⍝ — Rank-zero iota contains one enclosed empty coordinate
ι⍬   ⍝ ⊂⍬

⍝ — Iota applies to each row of a matrix, padding the results with fill to a common shape
ι[2 3◇1 1]ₓ   ⍝ ⊃[ι[2 3]ₓ;[2 3]ₓ↑ι[1 1]ₓ]

⍝ — Where on the number 0 retains an empty-coordinate prototype
⍸0   ⍝ 0ρ⊂⍬ₓ

⍝ —
3¿2
⍝ error: DOMAIN ERROR

⍝ —
¿¯1
⍝ error: DOMAIN ERROR

⍝ —
⍸¯1
⍝ error: DOMAIN ERROR

⍝ atom-search —
[2ι2 3;1 2 3∊2;2⍸1 2 3]   ⍝ [[0 1]ₓ;$f $t $f;[0 1 1]ₓ]

⍝ —
(2 3ρ0)ι1 2
⍝ error: LENGTH ERROR

⍝ —
(2 2ρ1)~1
⍝ error: RANK ERROR

⍝ — Unsorted boundaries give a count, not an error
2 1⍸1   ⍝ 2ₓ

⍝ — Empty results of exact functions keep an exact fill
↑¨[⌊0ρ1ₓ ⌈0ρ1ₓ |0ρ1ₓ !0ρ1ₓ 2ₓ*0ρ1ₓ]   ⍝ [0 0 0 0 0]ₓ

⍝ — Roll gives whole numbers below its argument, exact only for an exact argument
{[ρω ∧/(ω<9)∧ω=⌊ω (•storage ω).kind]}¨[¿100ρ9 ¿100ρ9ₓ]
[[[100]ₓ $t "float64"] [[100]ₓ $t "integer"]]

⍝ — Deal gives distinct whole numbers below its right argument
{[ρω ≢∪ω ∧/(ω<52)∧ω=⌊ω (•storage ω).kind]}¨[13¿52 13ₓ¿52ₓ]
[[[13]ₓ 13ₓ $t "float64"] [[13]ₓ 13ₓ $t "integer"]]

⍝ — Roll of zero gives floats strictly between 0 and 1
x←¿100ρ0 ◇ ∧/(0<x)∧x<1   ⍝ $t

⍝⍝ Each commute and reduction

⍝ — When no call gives a result, every item is `⍬`
{}¨1 2   ⍝ ⍬ ⍬

⍝ — Rank assembles the same `⍬` results
({}⍤0) 1 2   ⍝ 2 0ρ0

⍝ — Each on an empty argument gives a system function's result prototype without running it
≢•signal¨0ρ⊂"DOMAIN"   ⍝ 0ₓ

⍝ — Each on an empty argument draws nothing from a generator
g←•rand 1
a←g.roll 6
g←•rand 1
_←g.roll¨0ρ⊂6
a=g.roll 6   ⍝ $t

⍝ — Empty each calls Pick on prototypes to determine numeric fill
⍬⊃¨⊂1 2 3   ⍝ ⍬

⍝ — Prototype-mode Pick also works through a dfn
⍬{α⊃ω}¨⊂1 2 3   ⍝ ⍬

⍝ — Prototype-mode Pick can supply character fill for an out-of-range positive index
f←{100⊃"abc"} ◇ f¨⍬   ⍝ ""

⍝ — Prototype mode survives nested helper calls
pick←{α⊃ω}
wrap←{α pick ω}
⍬ wrap¨ ⊂"abc"   ⍝ ""

⍝ — Prototype mode also passes through a defined operator
op←{⍶ ω} ◇ {100⊃"abc"}op ¨⍬   ⍝ ""

⍝ — A composed operand derives character fill in empty each
⍬(⊃↢⊢)¨⊂"abc"   ⍝ ""

⍝ — Commute preserves prototype-mode Pick
1 2 3ˢ⊃⍨¨⍬   ⍝ ⍬

⍝ — Empty Pick-each retains the selected nested vector's shape
⍬⊃¨⊂[[1 2] [3 4 5]]   ⍝ 0ρ⊂0 0

⍝ — An empty-path prototype selects the whole right-hand vector
(0ρ⊂⍬)⊃¨⊂1 2 3   ⍝ 0ρ⊂0 0 0

⍝ — The requested nested item, not always the first, determines result fill
1⊃¨0ρ⊂[[1 2] [3 4 5]]   ⍝ 0ρ⊂0 0 0

⍝ — Named functions and operators retain their grammatical roles
e←¨
sum←+/
sum e [[1 2] [3 4 5]]   ⍝ 3 12

⍝ — Nested each applies singleton reduction to each numeric leaf
+/¨¨[[1 2] [3 4]]   ⍝ [[1 2] [3 4]]

⍝ — Selfie with an array operand creates a constant function
2⍨3   ⍝ 2

⍝ —
2-⍨5   ⍝ 3

⍝ — Oversized windows have an empty frame
+/3↕1 2   ⍝ ⍬

⍝ — Reduce adjacent-row windows along their window axis
+/₁ (2↕2 3ρι6ₓ)   ⍝ [3 5 7◇]ₓ

⍝ —
-/⍬   ⍝ 0

⍝ —
÷/⍬   ⍝ 1

⍝ — Empty minimum reduction has positive infinity as identity
⌊/⍬   ⍝ ∞

⍝ — Empty Each calls a dfn operand on the zero prototype. When that call fails, the result is empty with prototype 0, as in J
{ω÷'a'}¨⍬   ⍝ ⍬

⍝ — Dyadic empty Each does the same
1{α÷'a'}¨⍬   ⍝ ⍬

⍝ — Each with a pervasive function gives the same result as the function, here `÷⍬`
÷¨⍬   ⍝ ⍬

⍝ — Dyadic Each with a pervasive function gives the same result as `1÷⍬`
1÷¨⍬   ⍝ ⍬

⍝ — An array operand acts as a constant function
2¨3   ⍝ 2

⍝ —
f←2¨ ◇ f 1 2 3   ⍝ 2 2 2

⍝ —
f←2↣3 ◇ f 1   ⍝ 3

⍝ —
f←+⍥3 ◇ f 10   ⍝ 3

⍝ — Prototype mode accepts negative Pick positions
¯1⊃¨0ρ⊂1 2 3   ⍝ ⍬

⍝ — Negative Pick positions are valid through a dfn in prototype mode
¯1{α⊃ω}¨0ρ⊂1 2 3   ⍝ ⍬

⍝ — Outer and Inner product call their operands in prototype mode for an empty result, as Each does, and Inner also for an empty contraction
[⍬{5⊃ω}⊗0ρ⊂1 2;(0 2ρ⊂1 2)+.{5⊃ω}(2 3ρ⊂1 2);(2 0ρ⊂1 2)+.{5⊃ω}(0 3ρ⊂1 2)]   ⍝ [0 0ρ0;0 3ρ0;2 3ρ0]

⍝ —
+/0↕5
⍝ error: RANK ERROR

⍝ — Prototype-mode partial Pick retains trailing axes
⍬⊃¨⊂2 3ρι6ₓ   ⍝ (0ρ⊂0 0 0)ₓ

⍝ — Oversized windows have an empty frame
+/4↕1 2   ⍝ ⍬

⍝ — Oversized windows have an empty frame
+/3↕⍬   ⍝ ⍬

⍝ —
2+\1 2   ⍝ 3 5

⍝ — Empty maximum reduction has negative infinity as identity
⌈/⍬   ⍝ ¯∞

⍝ — Empty each makes one observable call to determine its prototype
r←{⎕←7 ◇ ω}¨⍬
⍬
⍝ ⎕: 7

⍝ — Dyadic empty each passes the extended left value and right prototype
1{⎕←[α ω] ◇ 0}¨⍬
⍬
⍝ ⎕: 1 0

⍝ — A call under Each that gives no result contributes `⍬` beside the other results
{ω=2?;ω}¨1 2 3   ⍝ 1 ⍬ 3

⍝ — Pick in an empty Each's prototype call selects by structure, so a missing position gives no error. The call's output shows.
f←{⎕←7 ◇ 100⊃"abc"} ◇ ≢f¨⍬
0ₓ
⍝ ⎕: 7

⍝ — A failing prototype call's output still shows
{⎕←8 ◇ 1÷'a'}¨⍬
⍬
⍝ ⎕: 8

⍝⍝ Each, Rank, stencil and outer product operands

⍝ — Each keeps a keyed frame's keys
{ω×2}¨["a":1 "b":2]   ⍝ ["a":2 "b":4]

⍝ — Rank keeps the keys of its frame
{+/ω}⍤1"x" "y":[1 2◇3 4]   ⍝ ["x":3 "y":7]

⍝ — Each pairs keyed arguments by key, whatever order each holds its keys in
["a":1 "b":2] {ω×2}¨ ["b":10 "a":20]   ⍝ ["a":40 "b":20]

⍝ — Rank pairs keyed frames by key, whatever order each holds its keys in
["a":1 "b":2]({ω×2}⍤0)["b":10 "a":20]   ⍝ ["a":40 "b":20]

⍝ — A shorter frame extends over the other argument's trailing frame axis
1 2 3 {α+ω}¨ [10 20◇30 40◇50 60]   ⍝ [11 21◇32 42◇53 63]

⍝ — A frame axis of length 1 extends to the other argument's length
[1 2 3◇] {α+ω}¨ [10 20 30◇40 50 60]   ⍝ [11 22 33◇41 52 63]

⍝ — Each inside an Each operand maps each cell's items
{{ω+1}¨ω}¨[1 2;3 4 5]   ⍝ [2 3;4 5 6]

⍝ — A guard on the cell picks each cell's body
{ω<0?0;ω}¨¯1 2 ¯3   ⍝ 0 2 0

⍝ — A guard calls only the selected body for each cell, so √ sees no negative cell and the kind stays real
{ω<0?0;√ω}¨¯4 9 ¯1 16   ⍝ 0 3 0 4

⍝ — Later guards select the remaining cells' bodies
{ω<0?0;ω>10?10;ω}¨¯5 3 20 7 ¯1   ⍝ 0 3 10 7 0

⍝ — Locals assigned before a guard reach the selected body for each cell
{x←ω×2 ◇ x>3?x;x+100}¨ι6ₓ   ⍝ 100 102 4 6 8 10

⍝ — A predicate may give the numbers 0 and 1
{2|ω?ω×3;ω÷2}¨ι8ₓ   ⍝ 0 3 1 9 2 15 3 21

⍝ — A called dfn's guard selects its body for each cell
{g←{ω>2?ω×10;ω} ◇ g ω}¨ι5   ⍝ 0 1 2 30 40

⍝ — A guard in Rank
({(+/ω)>4?+/ω;0}⍤1)[3 2]ρι6   ⍝ 0 5 9

⍝ — A search against each cell's own haystack runs as one call on the batch. The haystack's bytes and the needle's wider integer search at one width
m←[4 3]ρ2ₓ 5ₓ 2ₓ 7ₓ 1ₓ 5ₓ 3ₓ 3ₓ 9ₓ 5ₓ 5ₓ 0ₓ ◇ {ωι5ₓ}⍤1 m   ⍝ [1 2 3 0]ₓ

⍝ — Each cell's needles searched in its own haystack
m←[4 3]ρ2ₓ 5ₓ 2ₓ 7ₓ 1ₓ 5ₓ 3ₓ 3ₓ 9ₓ 5ₓ 5ₓ 0ₓ ◇ {ωιω}⍤1 m   ⍝ [0 1 0◇0 1 2◇0 0 2◇0 0 2]ₓ

⍝ — Membership of the same needles in each cell's own haystack
m←[4 3]ρ2ₓ 5ₓ 2ₓ 7ₓ 1ₓ 5ₓ 3ₓ 3ₓ 9ₓ 5ₓ 5ₓ 0ₓ ◇ {(5ₓ 3ₓ 8ₓ)∊ω}⍤1 m   ⍝ [$t $f $f◇$t $f $f◇$f $t $f◇$t $f $f]

⍝ — A search against each cell's own haystack makes no fallback [batched]
m←[4 3]ρ2ₓ 5ₓ 2ₓ 7ₓ 1ₓ 5ₓ 3ₓ 3ₓ 9ₓ 5ₓ 5ₓ 0ₓ ◇ (•explain "{ωι5ₓ}⍤1 m").fallbacks.reason   ⍝ 0ρ⊂""

⍝ — A guard in an outer product
+/(ι3ₓ){α>ω?α;ω×10}⊗ι3ₓ   ⍝ 30 31 24

⍝ — A guard in a stencil
({(+/ω)>6?1;0}⌺3)ι6ₓ   ⍝ 0 0 0 1 1 1

⍝ — A stencil over a keyed axis makes a batched try, because its windows have no keys [batched]
V←"aa" "bb" "cc":1 2 3 ◇ (•explain "{x←•time 0 ◇ +/ω}⌺3 V").fallbacks.reason   ⍝ ["an effect"]

⍝ — A guard in an Each over keys
{ω>20?ω;-ω}¨["a":10 "b":30 "c":5]   ⍝ ["a":¯10 "b":30 "c":¯5]

⍝ — Sides whose cells differ in kind fall back, with each cell's own result
{ω>2?ω>3;ω}¨ι5ₓ   ⍝ [0ₓ 1ₓ 2ₓ $f $t]

⍝ — Sides whose cells differ in shape fall back, with each cell's own result
{ω>2?ω ω;0}¨ι5ₓ   ⍝ [0ₚ 0ₚ 0ₚ [3 3]ₓ [4 4]ₓ]

⍝ — A constant scalar that isn't an atom stays a scalar in each cell
{⍬ρ5}¨ι3ₓ   ⍝ [⊂5 ⊂5 ⊂5]

⍝ — A guard stops batching before per-cell recursion [batched]
(•explain "{ω<2?ω;(∇ω-1)+∇ω-2}¨ι8ₓ").fallbacks.reason   ⍝ ["a cell's value"]

⍝ — A side that writes to a binding of an enclosing frame gives each cell's own result
{n←0 ◇ g←{ω>2?n+←1;0} ◇ r←g ω ◇ n}¨ι5ₓ   ⍝ 0 0 0 1 1

⍝ — A guard observes its cell before the selected body updates its enclosing binding [batched]
(•explain "{n←0 ◇ g←{ω>2?n+←1;0} ◇ r←g ω ◇ n}¨ι5ₓ").fallbacks.reason   ⍝ ["a cell's value"]

⍝ — A guarded draw falls back and draws only for cells taking that body [batched]
e←•explain "{ω>0?¿ω;0}¨0 3 0 5" ◇ [1ₓ=≢e.fallbacks.reason;∧/e.value<1⌈0 3 0 5]   ⍝ $t $t

⍝ — A dfn whose guard caught an error in some cells of a batched run batches again on later calls, because the stop depended on the cells' data [batched]
f←{"DOMAIN"::¯1 ◇ ω○0.5} ◇ r←f¨1 2 13
(•explain "f¨1 2 3").fallbacks.reason   ⍝ 0ρ⊂""

⍝ — Windows with one specification for every cell, and a cell's shape, run on the batch's whole: a batch's cells share one shape [batched]
m←4 6ρι24 ◇ t←2 3 4ρι24
[({["size":3;"edge":"wrap"]↕ω}⍤1 m)≡4 6 3ρ["size":1 3;"edge":"wrap"]↕m ; ({(×/ρω)ρω}⍤2 t)≡2 12ρt ; (•explain "{3↕ω}⍤1 m").fallbacks.reason,(•explain "{(×/ρω)ρω}⍤2 t").fallbacks.reason]
⍝ =>
[$t $t 0ρ⊂""]

⍝ — A record built in a batched run holds a batch for each entry, so Rank and Each whose results are records batch [batched]
v←ι4
[{["a":ω "b":2×ω]}⍤0 v ; (•explain "{[""a"":ω ""b"":2×ω]}⍤0 v").fallbacks.reason,(•explain "{[""a"":ω ""b"":2×ω]}¨v").fallbacks.reason]
⍝ =>
[([0 1 2 3;"a" "b"]:[0 0◇1 2◇2 4◇3 6]) 0ρ⊂""]

⍝ — A map over arrays with named axes makes a batched call. The run's frame carries no names, so names pair only between cells, as separate calls on cells pair them, and the result keeps the frame's names [batched]
en←["date":300 "ticker":4]ρι1200
w←["ticker":4]ρ1 2 3 4
u←["date":4]ρ5 6 7 8
e←•explain "{+/ω×w}⍤1 en"
[ρe.value ; 0ₓ=≢e.fallbacks.reason ; ~"batching"ˢ∊e.declined.route ; ρ{ω+u}⍤1 en ; (2↑e.value)≡["date":2]ρ(+/w×0 1 2 3),+/w×4 5 6 7]
⍝ =>
[["date":300]ₓ $t $t [300 "ticker":4 4]ₓ $t]

⍝ — Join, bracket indexing, membership and match on cells with named axes batch, as they do on plain cells. The frame's names leave the run, so names on cell axes pair as calls on cells pair them, and each result matches the run without batching [batched]
en←["date":6 "ticker":4]ρι24
w←["ticker":4]ρ1 2 3 4
u←["date":4]ρ5 6 7 8
cs←"{ω,w}⍤1 en" "{ω,u}⍤1 en" "{ω.[2]}⍤1 en" "{ω∊3 7 11}⍤1 en" "{ω≡w}⍤1 en"
unbatched←{•prefs ["batch":$f] ◇ r←⍎ω ◇ •prefs ["batch":$t] ◇ r}
[{(⍎ω)≡unbatched ω}¨cs ; 0ₓ=≢∊{(•explain ω).fallbacks.reason}¨cs ; ρ¨⍎¨cs]
⍝ =>
[[$t $t $t $t $t] $t ("date":6 "ticker":8◇"date":6 8◇"date":6◇"date":6 "ticker":4◇"date":6)ₓ]

⍝ — A write from the inner operand to a binding of the outer operand stops the widening, and the inner map calls its operand once for each of its cells inside the outer run [batched]
s←2 3 4ρι24 ◇ x←"{n←0 ◇ {n+←ω}¨ω ◇ n}⍤1 s"
•prefs ["batch":$f] ◇ r←⍎x ◇ •prefs ["batch":$t]
[r≡⍎x ; (•explain x).fallbacks.reason]   ⍝ [$t ["a write"]]

⍝ — A dyadic `f.g` with dfn operands inside a batched run runs its own code, whose calls of `f` and `g` route again [batched]
s←2 3 3ρι18 ◇ m←3 3ρι9
unbatched←{•prefs ["batch":$f] ◇ r←⍎ω ◇ •prefs ["batch":$t] ◇ r}
same←{e←•explain ω ◇ e.value≡unbatched ω}
same¨"{ω +.{α×ω} ⍉ω}⍤2 s" "{ω {α+ω}.× m}⍤2 s" "{1 +.{α×ω} ω}⍤1 s"   ⍝ $t $t $t

⍝ — Each and an outer product batch over a nested array whose items are arrays of one shape and kind, as Rank does over the array that holds them, and give every cell a scalar argument's item, as calls on each item do [batched]
⍝⍝⍝ route batching
r←⊂¹[300 8]ρι2400ₓ ◇ unbatched←{•prefs ["batch":$f] ◇ x←⍎ω ◇ •prefs ["batch":$t] ◇ x}
batches←{e←•explain ω ◇ ∧/[e.value≡unbatched ω ; 0ₓ=≢e.fallbacks.reason ; ~"batching"ˢ∊e.declined.route]}
batches¨"{ω+1ₓ}¨r" "{+/ω}¨r" "{ωι5ₓ}¨r" "r {+/α×ω}⊗ 1 2" "1 2 3ˢ {≢α}⊗ 10 20 30"   ⍝ $t $t $t $t $t

⍝ batch-nested-cell-geometry — A recorded Each keeps each item's own shape when equal-sized cells become ragged and equal-sized again
f←{{+/ω}¨ω} ◇ [f [[1 2] [3 4]]; f [[1 2 3] [4 5]]; f [[1 2 3] [4 5 6]]]   ⍝ [3 7;6 9;6 15]

⍝ batch-nested-cell-keys — Each keeps its named frame and its children's keys when equal native cells join for batching
r←["row":2]ρ[["a":1 "b":2] ["a":3 "b":4]] ◇ ({ω+1}¨r)≡["row":2]ρ[["a":2 "b":3] ["a":4 "b":5]]   ⍝ $t

⍝ cohort-paired-shapes: Dyadic Each keeps scalar items, nested items and leading-frame broadcasting.
⍝⍝⍝ route batching
v←[1 2] [3] [4 5] [6] ◇ x←[10 20] [30] [40 50] [60]
[(10 20 30 40{α+ω}¨v)≡[[11 12] [23] [34 35] [46]] ; (x{α+ω}¨v)≡[[11 22] [33] [44 55] [66]] ; (10 20{α+ω}¨2 2ρv)≡2 2ρ[[11 12] [13] [24 25] [26]]]   ⍝ $t $t $t

⍝ cohort-row-projections: Key and dyadic Each select whole numeric cells without changing their order or kind.
k←2ₓ 1ₓ 2ₓ 3ₓ 1ₓ 3ₓ ◇ m←6 3ρι18ₓ ◇ a←k{α + +/ω}⌸m
v←[1 2] [3] [4 5] [6] ◇ rows←⊂¹4 3ρ0.25+ι3 ◇ b←v{+/(⌈/α)+ω}¨rows
[a≡[5 23◇13 40◇33 51]ₓ;b≡9.75 12.75 18.75 21.75;(•storage a).kind]   ⍝ [$t $t "integer"]

⍝ — Each over ragged cells, arrays of one rank and kind with different shapes, runs pervasive calls, reductions, scans, grades, shapes, rotations, takes, drops and character conversion once on the cells' leaf, by each cell's own shape, giving what calls on each item give [batched]
⍝⍝⍝ route batching
v←[1 2] [3 4 5] ⍬
s←"ab" "cde" ""
m←(2 2ρι4) (3 2ρ10+ι6)
[{-ω}¨v ; 1 2 3 {α+ω}¨ v ; {ω×ω}¨v ; {+/ω}¨v ; {+\ω}¨v ; ×\¨v ; ≢¨s ; ρ¨s ; ⌽¨s ; 2↑¨s ; ¯1↓¨s ; •ucs¨s ; ⍒¨s ; ⌽₀¨m ; 1↓¨m ; ⍒¨m]
⍝ =>
([¯1 ¯2] [¯3 ¯4 ¯5] ⍬◇[2 3] [5 6 7] ⍬◇[1 4] [9 16 25] ⍬◇3 12 0◇[1 3] [3 7 12] ⍬◇[1 2] [3 12 60] ⍬◇2ₓ 3ₓ 0ₓ◇[2]ₓ [3]ₓ [0]ₓ◇"ba" "edc" ""◇"ab" "cd" "  "◇"a" "cd" ""◇[97 98]ₓ [99 100 101]ₓ ⍬ₓ◇[1 0]ₓ [2 1 0]ₓ ⍬ₓ◇[2 3◇0 1] [14 15◇12 13◇10 11]◇[2 3◇] [12 13◇14 15]◇[1 0]ₓ [2 1 0]ₓ)

⍝ — Any other call on ragged cells runs once for each cell, its results joining as ragged cells; an inner map over a ragged cell, and a result kind that differs from cell to cell, fall back to a call on each item [batched]
s←"ab" "cde" "" ◇ w←[4 9] [¯1 16] ◇ [{ω,ω}¨s ; {{0}¨ω}¨s ; {√ω}¨w]
⍝ =>
("abab" "cdecde" ""◇[0 0] [0 0 0] ⍬◇[2 3] [0ⱼ1 4])

⍝ map-constant-fields — Each keeps the returned record's array-valued fields whole
{["x":ω "text":"ab"]}¨1 2   ⍝ [["x":1 "text":"ab"] ["x":2 "text":"ab"]]

⍝ — An operand whose result holds ragged cells beside other values, such as a strand of a string and its length, joins its cells as nested cells, with no fallback [batched]
⍝⍝⍝ route batching
s←"ab" "cde" "" ◇ {ω (≢ω)}¨s   ⍝ ("ab" 2ₓ◇"cde" 3ₓ◇"" 0ₓ)

⍝ — Mix and enlist of an array that holds a map's batches among its items run once on the cells, where each cell's own call gives that result: atoms that join as their strand, and arrays of one shape and kind
⍝⍝⍝ route batching
[(2 3ρι6){⊃[α ω]}¨2 3ρ0.5 ; (8+2 2 2ρι8){∊[α ω]}⍤2(2 2 2ρι8)]
⍝ =>
[[[0 0.5] [1 0.5] [2 0.5]◇[3 0.5] [4 0.5] [5 0.5]] [8 9 10 11 0 1 2 3◇12 13 14 15 4 5 6 7]]

⍝ — Mix of arrays whose kinds differ under a map joins them by Mix's own rule, as floats, in one batched call
⍝⍝⍝ route batching
r←(8+2 2 2ρι8ₓ){⊃[α ω]}⍤2(2 2 2ρι8ₓ) ◇ [ρr ; +/,r ; (•storage r).kind]   ⍝ [[2 2 2 2]ₓ 120 "float64"]

⍝ — A strand that a map's operand returns keeps an enclosed scalar as one item beside its batched atoms
{[ω 1ˢ]}¨1 2 3   ⍝ (1 ⊂1◇2 ⊂1◇3 ⊂1)

⍝ map-ragged-held — A ragged batch held in a strand gives each cell its own items, so a pick from `[α,ω]` reads that cell's values
"xy" {⊃[α,ω] [ω]}¨ ["ab" "cde"]   ⍝ (["xab"◇] ["ab"]◇["ycde"◇] ["cde"])

⍝ map-ragged-branches — Each over a tree's ragged cells draws each cell's branch from its own rows
h←{[0 0]ₓ≡ρω?ω; mask←∧\' '=↑↓⌽ωᵀ ◇ ⊃[⌽α,mask#'│'],↓⌽ωᵀ}
a←⊃,↓"[∘]"
b←3 7ρ" bcdefg"
"┌└" h¨ [b a]
⍝ =>
[["│││┌"◇"    "◇"bbb "◇"ccc "◇"ddd "◇"eee "◇"fff "◇"ggg "] ["└"◇"["◇"∘"◇"]"]]

⍝ map-ragged-output — A cell that prints a value read from a ragged batch prints that cell's own value
{x←⊃[ω] ◇ ⎕←x ◇ x}¨["ab" "cde"]
[["ab"◇] ["cde"◇]]
⍝ ⎕: ab\ncde

⍝ map-ragged-destructure — Destructuring a ragged cell inside Each binds that cell's own items
{[a b]←ω ◇ ⎕←a ◇ b}¨[["x" "yz"] ["pqr" "s"]]
"yz" "s"
⍝ ⎕: "x"\n"pqr"

⍝ map-ragged-inner-map — A map inside the cell, after a read of a ragged batch's items, leaves the stop that the read recorded to the enclosing run, so each cell counts its own items
{x←⊃[ω] ◇ ≢¨x}¨["ab" "cde"]   ⍝ [[1 1◇]ₓ [1 1 1◇]ₓ]

⍝ — Rank encloses each row as a nested item in mixed storage
r←⊂¹[1000 300]ρ1.5+ι300000
[ρr ; ρ↑r ; (•storage r).kind ; (↑r)≡1.5+ι300]   ⍝ [[1000]ₓ ; [300]ₓ ; "mixed" ; $t]

⍝ — A system function that acts stops a batched run for an effect, even on a constant [batched]
(•explain "{x←•time 0 ◇ ω}¨ι3ₓ").fallbacks.reason   ⍝ ["an effect"]

⍝ — So does one on a constant inside the operand [batched]
(•explain "{x←•ucs ""a"" ◇ ω}¨ι3ₓ").fallbacks.reason   ⍝ 0ρ⊂""

⍝ — So does a system function's inverse [batched]
(•explain "{•json⁻ ω}¨1 2").fallbacks.reason   ⍝ 0ρ⊂""

⍝ — Each cell then gets its own result
{•json⁻ ω}¨1 22   ⍝ "1.0" "22.0"

⍝ — A write to a name outside the map stops a batched run [batched]
n←0
(•explain "{n+←1 ◇ ω}¨1 2").fallbacks.reason   ⍝ ["a write"]

⍝ — A guard that would catch an error stops a batched run [batched]
(•explain "{""DOMAIN""::¯1 ◇ ω○0.5}¨1 2 13").fallbacks.reason   ⍝ ["a caught error"]

⍝ — A system function's inverse writes each cell's literal
{•literal⁻ ω}¨1 2 3   ⍝ "1ₚ" "2ₚ" "3ₚ"

⍝ — Each cell's literal has its own length
{≢•literal⁻ ω}¨1 22 333   ⍝ [2 3 4]ₓ

⍝ — The inverse of ⍎ writes each cell's literal too
{⍎⁻ ω}¨1 2 3   ⍝ "1ₚ" "2ₚ" "3ₚ"

⍝ — ⍎ of each cell's text stops the batched run, because each cell holds its own code [batched]
(•explain "{⍎ω}⍤1⁝2 3ρ""1+1""").fallbacks.reason   ⍝ ["a cell's value"]

⍝ — Each cell's floor gives an integer: an infinity saturates to the 64-bit limit
{⌊ω}¨1.5 ∞ 2.5   ⍝ [1 9223372036854775807 2]ₓ

⍝ — A batched run takes square roots of exact integers, because every cell gives floats [batched]
(•explain "{√ω}¨4ₓ 9ₓ").fallbacks.reason   ⍝ 0ρ⊂""

⍝ — A strand of the cell's values gives each cell a vector
{ω (2×ω)}¨1 2 3   ⍝ [1 2;2 4;3 6]

⍝ — Rank mixes each cell's strand into a row
{[ω 2×ω]}⍤0⁝1 2 3   ⍝ [1 2◇2 4◇3 6]

⍝ — A fold over a strand of the cell's values
{+/[ω (2×ω) 3]}¨1 2   ⍝ 6 9

⍝ — A result that doesn't depend on the cell is every cell's result
{7}¨1 2 3   ⍝ 7 7 7

⍝ — Rank mixes a result that doesn't depend on the cell into each row
{1 2}⍤0"abc"   ⍝ [1 2◇1 2◇1 2]

⍝ — Each cell gives the same empty vector
{⍬}¨1 2   ⍝ ⍬ ⍬

⍝ — A power count that comes from the cell
{2×⍣ω 1}¨0 1 2 3   ⍝ 1 2 4 8

⍝ — An axis that comes from the cell
{+/⍠ω [1 2◇3 4]}¨0 1   ⍝ [4 6;3 7]

⍝ — Each cell joins itself
{ω,ω}⍤1[1 2◇3 4]   ⍝ [1 2 1 2◇3 4 3 4]

⍝ — Atoms from the same cell join into a vector
{ω,2×ω}¨1 2 3   ⍝ [1 2;2 4;3 6]

⍝ — A vector that every cell shares joins each cell
{0 0,ω}⍤1[1 2◇3 4]   ⍝ [0 0 1 2◇0 0 3 4]

⍝ — An atom joins each matrix cell as a column
{ω,0}⍤2[[1 2◇3 4]◇[5 6◇7 8]]   ⍝ [[1 2 0◇3 4 0]◇[5 6 0◇7 8 0]]

⍝ — Each cell's sum joins the cell, which has one more axis
{(+/ω),ω}⍤1[1 2◇3 4]   ⍝ [3 1 2◇7 3 4]

⍝ — `⍪` joins each cell along its first axis
{ω⍪0}⍤2[[1 2◇3 4]◇[5 6◇7 8]]   ⍝ [[1 2◇3 4◇0 0]◇[5 6◇7 8◇0 0]]

⍝ — `⊣` gives its left argument, which every cell shares
{0⊣ω}¨1 2 3   ⍝ 0 0 0

⍝ — A rotation count that comes from the cell
{ω⌽1 2 3}¨0 1 2   ⍝ [1 2 3;2 3 1;3 1 2]

⍝ — Each cell's transpose
{⍉ω}⍤2[[1 2 3◇4 5 6]◇[7 8 9◇10 11 12]]   ⍝ [[1 4◇2 5◇3 6]◇[7 10◇8 11◇9 12]]

⍝ — Replicate along each cell's first axis
{1 0 2#ω}⍤1[1 2 3◇4 5 6]   ⍝ [1 3 3◇4 6 6]

⍝ — Decode each cell
{2⊥ω}⍤1[1 0 1◇1 1 1]   ⍝ 5 7

⍝ — Rank joins each pair of cells in one call where both arguments have the same frame
[1 2◇3 4] ,⍤1 [5 6◇7 8]   ⍝ [1 2 5 6◇3 4 7 8]

⍝ — A batched run joins and transposes cells without falling back [batched]
(•explain "{ω,⍉ω}⍤2⁝2 2 2ρ0.5").fallbacks.reason   ⍝ 0ρ⊂""

⍝ — Each passes a scalar's item to every cell
1 2{α+≢ω}¨⊂10 20   ⍝ 3 4

⍝ — A grade inside a batched run orders each cell's own items
{⍋⍤1 ω}⍤2⁝2 3 2ρ3 2 1 4 2 1 5 6 4 5 6 4   ⍝ [[1 0◇0 1◇1 0]◇[0 1◇0 1◇1 0]]ₓ

⍝ — A batched run multiplies each cell's matrices as one stack
{ω+.×ω}⍤2⁝2 2 2ρ1 2 3 4 5 6 7 8   ⍝ [[7 10◇15 22]◇[67 78◇91 106]]

⍝ — A batched run multiplies a matrix that every cell shares by each cell's vector as one product
W←[2 3]ρι6 ◇ {W+.×ω}⍤1⁝[4 3]ρι12   ⍝ [5 14◇14 50◇23 86◇32 122]

⍝ — Rank applies or-and to each pair of a stack's Boolean matrices
b←[2 2 2]ρ$t $f $f $t $t $t $f $t ◇ b∨.∧⍤2 b   ⍝ [[$t $f◇$f $t]◇[$t $t◇$f $t]]

⍝ — Rank counts equal items for each pair of a stack's exact matrices
k←[2 2 3]ρ3 1 4 1 5 9 2 6 5 3 5 8ₓ ◇ k+.=⍤2⍉⍤2 k   ⍝ [[3 0◇0 3]◇[3 0◇0 3]]ₓ

⍝ — A stack of unbounded exact products computes each matrix beyond 64 bits
j←[2 2 2]ρ(2ᵣ*40ₓ) ◇ j+.×⍤2 j   ⍝ [2 2 2]ρ2ᵣ*81ₓ

⍝ product-stack-frames — Stacks of matrices pair their frames as Rank does: a frame of 1 repeats against a frame of 5
(1 2 2ρι4)+.×⍤2⁝5 2 2ρι20   ⍝ [5 2 2]ρ2 3 6 11 6 7 26 31 10 11 46 51 14 15 66 71 18 19 86 91

⍝ — A batched run takes each cell's determinant as one stack
{-.×ω}⍤2⁝2 2 2ρ1 2 3 4 5 6 7 8   ⍝ ¯2 ¯2

⍝ — A batched run divides each cell by a matrix that every cell shares
{ω⌹2 2ρ2 0 0 2}⍤2⁝2 2 2ρ2 4 6 8 2 2 2 2   ⍝ [[1 2◇3 4]◇[1 1◇1 1]]

⍝ — A batched run stops where one cell's share of a large constant alone would hold too many items [batched]
x←1100000ρ0.5
(•explain "{+/x×ω}¨1 2 3 4 5").fallbacks.reason   ⍝ ["too many items"]

⍝ — A batched run whose constants, repeated for every cell, would hold too many items runs on chunks of cells instead [batched]
x←256ₓ+ι128ₓ ◇ c←256ₓ+ι67ₓ
(•explain "{+/(x-ω)×x-ω}¨c").fallbacks.reason   ⍝ 0ρ⊂""

⍝ — Chunks of cells give what the run over cells gives, cell by cell
x←256ₓ+ι128ₓ
c←256ₓ+ι67ₓ
f←{+/(x-ω)×x-ω}
a←f¨c
•prefs ["batch":$f] ◇ a≡f¨c   ⍝ $t

⍝ — A chunk whose later call repeats a larger constant starts the chunks over, with smaller chunks
x←256ₓ+ι64ₓ
y←256ₓ+ι128ₓ
c←256ₓ+ι131ₓ
f←{(+/y×ω)++/x-ω}
a←f¨c
•prefs ["batch":$f] ◇ a≡f¨c   ⍝ $t

⍝ — Chunked draws repeat after reseeding the same spelling, but a successive read uses a fresh stream
•prefs ["seed":7]
x←256ₓ+ι128ₓ
c←256ₓ+ι67ₓ
f←{(+/x-ω)+¿100}
a←f¨c
•prefs ["seed":7]
b←f¨c
repeated←a≡b
d←f¨c
repeated∧~(a≡d)
⍝ =>
$t

⍝ — An inner product with draws repeats after reseeding the same spelling, but a successive read uses a fresh stream
•prefs ["seed":7] ◇ m←2 3ρι6 ◇ a←m +.{α×¿100} ⍉m
•prefs ["seed":7]
b←m +.{α×¿100} ⍉m
repeated←a≡b
c←m +.{α×¿100} ⍉m
repeated∧~(a≡c)
⍝ =>
$t

⍝ — A short constant, repeated for every cell, still batches [batched]
(•explain "{ω×1 2 3 4 5}¨0.5+ι1000ₓ").fallbacks.reason   ⍝ 0ρ⊂""

⍝ — A count that comes from the cell inside a strand stops the batched run [batched]
(•explain "{[ω 1]↑2 2ρι4ₓ}¨1 2").fallbacks.reason   ⍝ ["a cell's value"]

⍝ — A kernel that reads a number from the cell, which no rule for batches covers, stops the batched run [batched]
(•explain "{⊤[ω 1]}¨1 2").fallbacks.reason   ⍝ ["no batch rule"]

⍝ — Each cell selects at positions of its own, by `⌷`, `⊃` and bracket indexing, from an array that every cell shares or from its own cell
i←2 0 1 0
m←[1 2 3◇4 5 6◇7 8 9◇10 11 12]
[{ω⌷10 20 30}¨i ; i {α⊃ω}⁰ ¹ m ; {[ω 2]⌷m}¨i ; i {ω.[α]}⁰ ¹ m ; {ω.[[0 2]]}⍤1 m ; i(⌷⍤0 1)m]
⍝ =>
[30 10 20 10 ; 3 4 8 10 ; 9 3 6 3 ; 3 4 8 10 ; [1 3◇4 6◇7 9◇10 12] ; 3 4 8 10]

⍝ — A NaN position reads a fill in each cell that holds one
q←[0 2◇1 $n◇2 2◇$n 0] ◇ m←[1 2 3◇4 5 6◇7 8 9◇10 11 12] ◇ q {ω.[α]}¹ ¹ m   ⍝ [1 3◇5 0◇9 9◇0 10]

⍝ — Selections at each cell's own positions make no fallback [batched]
i←2 0 1 0
m←[1 2 3◇4 5 6◇7 8 9◇10 11 12]
(•explain "[{ω⌷10 20 30}¨i ; i {α⊃ω}⁰ ¹ m ; {[ω 2]⌷m}¨i ; i {ω.[α]}⁰ ¹ m ; {ω.[[0 2]]}⍤1 m]").fallbacks.reason
⍝ =>
0ρ⊂""

⍝ — In a batched map, `∂` through a selection at each cell's own positions sends each cell's gradient to those positions
q←[0 2◇1 $n◇2 2◇$n 0] ◇ m←[1 2 3◇4 5 6◇7 8 9◇10 11 12] ◇ q {a←α ◇ {+/ω.[a]×1 2}∂ω}¹ ¹ m   ⍝ [1 0 2◇0 1 0◇0 0 3◇2 0 0]

⍝ — `∂` of a running maximum and of a selection at each cell's own positions makes no fallback in a batched map [batched]
q←[0 2◇1 $n◇2 2◇$n 0] ◇ m←[1 2 3◇4 5 6◇7 8 9◇10 11 12] ◇ (•explain "[{{+/⌈\ω}∂ω}⍤1 m ; q {a←α ◇ {+/ω.[a]×1 2}∂ω}¹ ¹ m]").fallbacks.reason   ⍝ 0ρ⊂""

⍝ — Each cell writes at positions of its own, or at positions every cell shares, by Under and by selective assignment, into its own cell or into an array that every cell shares
i←2 0 1 0
m←[1 2 3◇4 5 6◇7 8 9◇10 11 12]
[{1@[ω] 3ρ0}⍤0 i ; i {(-)@[α] ω}⁰ ¹ m ; {(2×)@[0 2] ω}⍤1 m ; {x←ω ◇ x₀←99 ◇ x}⍤1 m ; {v←3ρ0 ◇ v.[ω]←1 ◇ v}⍤0 i]
⍝ =>
[[0 0 1◇1 0 0◇0 1 0◇1 0 0] [1 2 ¯3◇¯4 5 6◇7 ¯8 9◇¯10 11 12] [2 2 6◇8 5 12◇14 8 18◇20 11 24] [99 2 3◇99 5 6◇99 8 9◇99 11 12] [0 0 1◇1 0 0◇0 1 0◇1 0 0]]

⍝ cell-write-fill — A NaN position writes nothing in a mapped update
[{(-)@[ω]1 2 3}¨[0 $n] ; {v←1 2 3 ◇ v.[ω]+←10 ◇ v}¨[0 $n]]
⍝ =>
[[¯1 2 3;1 2 3];[11 2 3;1 2 3]]

⍝ — Writes at each cell's own positions, or at positions every cell shares, make no fallback [batched]
i←2 0 1 0
m←[1 2 3◇4 5 6◇7 8 9◇10 11 12]
(•explain "[{1@[ω] 3ρ0}⍤0 i ; i {(-)@[α] ω}⁰ ¹ m ; {(2×)@[0 2] ω}⍤1 m ; {x←ω ◇ x₀←99 ◇ x}⍤1 m ; {v←3ρ0 ◇ v.[ω]←1 ◇ v}⍤0 i]").fallbacks.reason
⍝ =>
0ρ⊂""

⍝ — A write that a batch can't hold, which mixes a cell's items or writes inside a nested item, gives each cell's own result
i←2 0 1 0
m←[1 2 3◇4 5 6◇7 8 9◇10 11 12]
n←[1 2 3;4 5 6]
f←{[{'a'@[0] ω}⍤1 m ; {x←n ◇ (1⊃x).[ω]←0 ◇ x}¨i]}
a←f 0
•prefs ["batch":$f]
b←f 0
•prefs ["batch":$t]
[a≡b ; 0⌷0⌷a]
⍝ =>
[$t ; 'a' 2 3]

⍝ — Cells whose results differ in shape
{ιω}¨1 2 3   ⍝ [[0];0 1;0 1 2]

⍝ — Each cell writes to an outer name in turn
a←0
{a+←ω}¨1 2 3
a   ⍝ 6

⍝ — Each cell writes selectively to an outer array in turn
c←0 0
r←{([[0]]⌷c)+←1 ◇ ω×2}¨ι5ₓ
c   ⍝ 5 0

⍝ — Each cell appends in place to an outer array in turn
a←⍬
r←{a,←1 ◇ ω×2}¨ι5ₓ
a   ⍝ 1 1 1 1 1

⍝ — Each cell displays in turn
{⎕←ω}¨1 2
1 2
⍝ ⎕: 1\n2

⍝ — A system function runs on each cell
{•json⁻ ω}¨1 2   ⍝ "1.0" "2.0"

⍝ — Each cell of a map reads the fill at a position outside its axis
{ω⊃10 20}¨0 5   ⍝ 10 0

⍝ — A map inside `∂` makes one batched call: the batch rules take each call first, and their calls on whole arrays reach the `∂` rules
m←[2 3]ρι6 ◇ {+/{+/ω×ω}⍤1ω}∂ m   ⍝ [0 2 4◇6 8 10]

⍝ — A map inside `∂` records no fallback [batched]
(•explain "{+/{+/ω×ω}⍤1ω}∂ [2 3]ρι6ₓ").fallbacks.reason   ⍝ 0ρ⊂""

⍝ — A stencil inside `∂` whose kernel is the parameter: each offset's gradient sums its windows' items
{k←ω ◇ +/, {+/,k×ω}⌺[3 3] 4 4ρι16ₓ}∂ 3 3ρ0   ⍝ [45 66 54◇84 120 96◇81 114 90]

⍝ — A product of stacks of matrices inside `∂` takes the `∂` rule for `+.×` matrix by matrix
s←[2 2 2]ρι8ₓ ◇ {+/,ω(+.×⍤2)ω}∂ s   ⍝ [2 2 2]ρ3 7 5 9 19 23 21 25

⍝ — A shared matrix's gradient sums its products with every matrix of the stack
s←[2 2 2]ρι8ₓ ◇ {M←ω ◇ +/,s(+.×⍤2)M}∂ [2 2]ρ1 0 0 1   ⍝ [12 12◇16 16]

⍝ — A stack with a shorter frame pairs with the product's frame from the front, and its gradient sums over the frame axes it lacks
c←[2 3 2 2]ρ1 ◇ {M←ω ◇ +/,c(+.×⍤2)M}∂ [2 2 2]ρ0   ⍝ [2 2 2]ρ6

⍝ — The same pairing holds when the differentiated stack is the product's left factor
c←[2 3 2 2]ρι24ₓ ◇ {+/,ω(+.×⍤2)c}∂ [2 2 2]ρ0.5   ⍝ [[27 39◇27 39]◇[99 111◇99 111]]

⍝ — Determinants of a stack of matrices inside `∂` take the `∂` rule for `-.×` matrix by matrix
s←[2 2 2]ρι8ₓ ◇ {+/-.×⍤2ω}∂ s+0.5   ⍝ [2 2 2]ρ3.5 ¯2.5 ¯1.5 0.5 7.5 ¯6.5 ¯5.5 4.5

⍝ — Inverses of a stack of matrices inside `∂` take the `∂` rule for `⌹` matrix by matrix
s←[2 2 2]ρι8ₓ ◇ {+/,⌹⍤2ω}∂ s+0.5   ⍝ [2 2 2]ρ¯0.5 0.5 0.5 ¯0.5 ¯0.5 0.5 0.5 ¯0.5

⍝ — A stack of matrices inside `∂` records no fallback [batched]
(•explain "s←[2 2 2]ρι8 ◇ {+/,ω(+.×⍤2)ω}∂ s").fallbacks.reason   ⍝ 0ρ⊂""

⍝ — `∂` inside the operand differentiates each cell on its own
{{ω×ω}∂ ω}¨1 2 3   ⍝ 2 4 6

⍝ — `∂` with respect to each row under Rank differentiates each row on its own
{{+/ω×ω}∂ ω}⍤1⁝2 3ρι6ₓ   ⍝ [0 2 4◇6 8 10]

⍝ — `∂` with respect to a batch of rows makes one batched call, with no fallback [batched]
(•explain "{{+/ω×ω}∂ ω}⍤1⁝2 3ρι6ₓ").fallbacks.reason   ⍝ 0ρ⊂""

⍝ — A Jacobian under Rank, one for each row
{{ω*2 3}∂ω}⍤1[2 2]ρ1 2 3 4   ⍝ [2 2 2]ρ2 0 0 12 6 0 0 48

⍝ — A Jacobian under Rank with more results than numbers, one for each row
{{(ω*2),+/ω}∂ω}⍤1[2 2]ρ1 2 3 4   ⍝ [2 3 2]ρ2 0 0 4 1 1 6 0 0 8 1 1

⍝ — A Jacobian under Rank whose tangent reads a value of the row, which the map made before the Jacobian's run over unit seeds widened it
{{(ω×ω)×⊗1 1 1}∂ω}⍤1[2 2]ρ1 2 3 4   ⍝ [2 2 3 2]ρ2 0 2 0 2 0 0 4 0 4 0 4 6 0 6 0 6 0 0 8 0 8 0 8

⍝ — A nested `∂` under Rank gives each row's second derivatives
{{{ω*3}∂ω}∂ω}⍤1[2 2]ρ1 2 3 4   ⍝ [2 2 2 2]ρ6 0 0 0 0 0 0 12 18 0 0 0 0 0 0 24

⍝ — Each row is also the left argument of `∂`'s function
{ω {α×+/ω*2}∂ ω}⍤1[2 2]ρ1 2 3 4   ⍝ [2 2 2]ρ2 4 4 8 18 24 24 32

⍝ — A row catenated with a constant, over enough rows that the batched call's records grow with the rows
+/,{{+/(ω,1)*2}∂ω}⍤1[8 2]ρι16ₓ   ⍝ 240

⍝ — Reshape, replicate and index under `∂` in a map move each row's derivative with its items
m←[2 3]ρι6ₓ ◇ [{{+/,(2 2ρω)*2}∂ω}⍤1 m;{{+/(1 0 2#ω)*2}∂ω}⍤1 m;{{+/([[2 0 2]]⌷ω)*2}∂ω}⍤1 m]   ⍝ [[0 2 4◇12 8 10] [0 0 8◇6 0 20] [0 0 8◇6 0 20]]

⍝ — A fold along an axis under `∂` in a map
{{+/,+/₀2 2ρω×ω}∂ω}⍤1[2 4]ρι8ₓ   ⍝ [0 2 4 6◇8 10 12 14]

⍝ — An item read twice under `∂` in a map accumulates both derivatives
{{+/([[0 0 1]]⌷ω)*2}∂ω}⍤1[2 3]ρι6ₓ   ⍝ [0 2 0◇12 8 0]

⍝ — An attached rule inside Each under an outer `∂` uses the rule, which here differs from the function's body
w←{ω×2} ◇ w∂←{α×10} ◇ {+/w¨ω}∂ 1 2 3   ⍝ 10 10 10

⍝ — A Jacobian with more results than numbers, and a row catenated with a constant, make one batched call with no fallback [batched]
m←[2 2]ρ1 2 3 4 ◇ [(•explain "{{(ω*2),+/ω}∂ω}⍤1 m").fallbacks.reason;(•explain "{{+/(ω,1)*2}∂ω}⍤1 m").fallbacks.reason]   ⍝ [0ρ⊂"" 0ρ⊂""]

⍝ batch-ad-shared-frame — Gradients and Hessians keep independent rows when an argument has a unit frame
w←[1 2◇3 4] ◇ x←1 2ρ10 20 ◇ [w {a←α ◇ {+/a×ω}∂ω}¹ ¹ x ; w {a←α ◇ {+/a×⊼ω}∂∂ω}¹ ¹ x]   ⍝ [[1 2◇3 4] ; 2 2 2ρ2 0 0 4 6 0 0 8]

⍝ — `∂` inside the operand refuses complex cells, as it refuses a complex argument outside a map
{{ω×ω}∂ ω}¨1j1 2j1
⍝ error: UNSUPPORTED

⍝ — `∂` inside the operand refuses character cells, as it refuses a character argument outside a map
{⊢∂ω}¨"ab"
⍝ error: DOMAIN ERROR

⍝ — Dot access reads each cell's record
{ω.a}¨[["a":1 "b":2];["a":3 "b":4]]   ⍝ 1 3

⍝ — Selective assignment changes each cell's local copy
{x←ω ◇ x₀←9 ◇ x}¨[1 2;3 4]   ⍝ [9 2;9 4]

⍝ — A loss mapped over the rows of `X` has the gradient of the same loss written with `+.×`
X←[3 2]ρ0.1×ι6ₓ
loss←{th←ω ◇ +/{⊼1○+/th×ω}⍤1X}
loss∂ 0.5 ¯0.25
⍝ =>
X←[3 2]ρ0.1×ι6ₓ ◇ {+/⊼1○X+.×ω}∂ 0.5 ¯0.25

⍝ — Per-example gradients under Rank match the closed form
X←[3 2]ρ0.1×ι6ₓ
f←{+/⊼1○ω}
({f∂ ω}⍤1 X)≡2×(1○X)×2○X   ⍝ $t

⍝ — A Hessian–vector product through the mapped loss matches the one through `+.×`
X←[3 2]ρ0.1×ι6ₓ
loss←{th←ω ◇ +/{⊼1○+/th×ω}⍤1X}
lossw←{+/⊼1○X+.×ω}
hv←{+/1 2×loss∂ ω}
hvw←{+/1 2×lossw∂ ω}
(hv∂ 0.5 ¯0.25)≡hvw∂ 0.5 ¯0.25   ⍝ $t

⍝ — A stencil steps a Game of Life glider
life←{s←+/,ω ◇ (s=3ₓ)∨(1 1⌷ω)∧s=4ₓ}
g←[$f $t $f $f◇$f $f $t $f◇$t $t $t $f◇$f $f $f $f]
life⌺3 3g
⍝ =>
[$f $f $f $f◇$t $f $t $f◇$f $t $t $f◇$f $t $f $f]

⍝ — An outer product's result has the left argument's axes, then the right's
[1 2◇3 4] {α×ω}⊗ 10 100   ⍝ 2 2 2ρ10 100 20 200 30 300 40 400

⍝ stage-fold-rows — A dfn folds each row from the right, with each stage called on every row at once
m←[3 4]ρι12ₓ
{α-ω}/m   ⍝ [¯2 ¯2 ¯2]ₓ

⍝ stage-fold-columns — A dfn folds each column from the bottom
m←[3 4]ρι12ₓ
{α-ω}⌿m   ⍝ [4 5 6 7]ₓ

⍝ stage-fold-seed — A seed is each row's right argument at the first stage
m←[3 4]ρι12ₓ
100{α-ω}/m   ⍝ 98 98 98

⍝ stage-scan-rows — A dfn scans each row from the left
m←[3 4]ρι12ₓ
{α-ω}\m
⍝ =>
[0 ¯1 ¯3 ¯6◇4 ¯1 ¯7 ¯14◇8 ¯1 ¯11 ¯22]ₓ

⍝ stage-scan-seed — A seeded dfn scan down the columns
m←[3 4]ρι12ₓ
100{α-ω}⍀m
⍝ =>
[100 99 98 97◇96 94 92 90◇88 85 82 79]

⍝ stage-rank — A dfn fold or scan inside Rank runs on each cell's row, stage by stage
m←[3 4]ρι12ₓ
({{α-ω}/ω}⍤1 m) ({{α-ω}\ω}⍤1 m)
⍝ =>
[¯2 ¯2 ¯2;[0 ¯1 ¯3 ¯6◇4 ¯1 ¯7 ¯14◇8 ¯1 ¯11 ¯22]]ₓ

⍝ stage-matrix-cells — A dfn fold of each matrix cell folds every row of the cell
({{α-ω}/ω}⍤2)[2 3 4]ρι24ₓ   ⍝ ([2 3]ρ¯2)ₓ

⍝ stage-seed-each — A seed that differs from cell to cell
m←[3 4]ρι12ₓ
{ω{α-ω}/m}¨10 20   ⍝ [8 8 8;18 18 18]

⍝ stage-inner — A dfn on either side of an inner product
a←[2 3]ρι6ₓ
b←[3 2]ρι6ₓ
(a {α-ω}.× b) (a +.{α-ω} b)   ⍝ [[6 7◇12 16]ₓ;[¯3 ¯6◇6 3]ₓ]

⍝ stage-inner-vectors — A dfn inner product of two vectors is an atom
1 2 3 {α-ω}.{α×ω} 4 5 6   ⍝ 12

⍝ stage-array-results — A dfn fold that returns arrays gives each row's result as an item
{α ω}/[2 3]ρι6ₓ   ⍝ [[0 [1 2]];[3 [4 5]]]ₓ

⍝ stage-effect-order — A dfn with output folds row by row, in the order of calls without batching
{⎕←α ◇ α-ω}/[2 3]ρι6ₓ   ⍝ [1 4]ₓ
⍝ ⎕: 1ₓ\n0ₓ\n4ₓ\n3ₓ

⍝⍝ Composition rank and dyadic operators

⍝ — A named Atop operator derives a sum-of-iota function
c←∘
sum←+/cι
sum¨2 4 6   ⍝ 1 6 15

⍝ — Dyadic Before reshapes the right argument to the left argument's shape
"abc"ρ↣ρ'z'   ⍝ "zzz"

⍝ — Before combines matrix rows as imaginary and real components
0j1↣×↣+⌿[1 2 3◇4 5 6]   ⍝ 4j1 5j2 6j3

⍝ — Naming Before and reduction preserves their binding
b←↣
r←⌿
0j1 b × b + r [1 2 3◇4 5 6]
⍝ =>
4j1 5j2 6j3

⍝ — After chains bind before reduction derives its function
-↢+↢×/1 2 3   ⍝ 0

⍝ — Rank assembles differently sized iota cells with padding
ι⍤0 [1 3 2]   ⍝ [0 0 0◇0 1 2◇0 1 0]

⍝ — Empty rank application uses an operand prototype call to determine cell shape
{ι3ₓ}⍤1 [0 2]ρ0   ⍝ (0 3ρ0)ₓ

⍝ — A dyadic defined operator can take two array operands
op←{⍶+⍹×ω} ◇ (2 op 3)4   ⍝ 14

⍝ — A dyadic defined operator can compose two function operands
op←{⍶ ⍹ ω} ◇ (+/opι)4   ⍝ 6

⍝ — Operator operands retain access to their active lexical frame
f←{k←3 ◇ g←{k+ω} ◇ op←{⍶ ⍹ ω} ◇ (+ op g)ω} ◇ f4   ⍝ 7

⍝ —
+⍤⍬(3)
⍝ error: LENGTH ERROR

⍝ —
+⍤0.5(3)
⍝ error: DOMAIN ERROR

⍝ — Rank ∞ gives the operand the whole argument
m←[1 2 3◇4 5 6] ◇ m (+⌿×)⍤1 ∞ [1 2 3]   ⍝ 14 32

⍝ — With ranks 1 ∞, the matrix-vector product also multiplies matrices
m←[1 2 3◇4 5 6] ◇ m (+⌿×)⍤1 ∞ [1 10◇2 20◇3 30]   ⍝ [14 140◇32 320]

⍝ — Rank ∞ clamps to the argument's rank, and ¯∞ to rank 0
m←[1 2◇3 4] ◇ [(⊂⍤∞ m) ≡ ⊂m;(⊂⍤¯∞ m) ≡ ⊂⍤0 m]   ⍝ $t $t

⍝ — Empty rank application exposes its single prototype call
{⎕←ω ◇ ι3ₓ}⍤0⍬
(0 3ρ0)ₓ
⍝ ⎕: 0

⍝ — Over transforms the right argument before the left
f←{⎕←ω ◇ ω} ◇ 2 +⍥f 3
5
⍝ ⎕: 3\n2

⍝⍝ Key and power

⍝ — Key groups right-hand values using the left-hand labels
1 1 2{+/ω}⌸10 20 30   ⍝ 30 30

⍝ key-cohort-order: Groups of equal lengths can batch while retaining the original order and kind.
⍝⍝⍝ route batching
k←2ₓ 1ₓ 2ₓ 3ₓ 1ₓ ◇ v←10ₓ 20ₓ 30ₓ 40ₓ 50ₓ
r←k{α + +/ω}⌸v ◇ s←{α + +/ω}⌸k
[r;s;(•storage r).kind;(•storage s).kind]   ⍝ [[42 71 43]ₓ [4 6 6]ₓ "integer" "integer"]

⍝ key-cohort-draw-order: A reordered try rolls back draws before calling the groups in order.
k←2ₓ 1ₓ 2ₓ 3ₓ 1ₓ ◇ v←10ₓ 20ₓ 30ₓ 40ₓ 50ₓ ◇ f←{α+¿1000000ₓ}
•prefs ["seed":7 "batch":$f] ◇ a←k f⌸v ◇ x←¿1000000ₓ
•prefs ["seed":7 "batch":$t] ◇ b←k f⌸v ◇ y←¿1000000ₓ
[a≡b;x=y]   ⍝ $t $t

⍝ route-rational-groups — Grouped sums retain exact rational values
⍝⍝⍝ allows declined "group folds: arguments that don't suit it": rational groups keep arbitrary-precision arithmetic
⍝⍝⍝ allows itemwise "key groups": each exact group runs one fold
⍝⍝⍝ allows itemwise "item lanes": rational folds use exact arithmetic
[1 1 2](+/ᵘ⌸)1ᵣ2 1ᵣ3 1ᵣ4   ⍝ 5ᵣ6 1ᵣ4

⍝ — Empty Key retains the operand's result-cell shape
{ι3ₓ}⌸⍬   ⍝ (0 3ρ0)ₓ

⍝ — An empty Key whose operand fails on the prototypes gives an empty result, as Each's operand does
{÷0}⌸⍬   ⍝ ⍬

⍝ — Predicate power tests the next iterate after each step
1 +⍣{α>4}ˢ 0   ⍝ 5

⍝ — Power accepts a singleton-vector stopping result
(+↢1)⍣{,α=3}ˢ0   ⍝ 3

⍝ — A stopping result may have any rank but must contain one Boolean
(+↢1)⍣{1 1ρα=3}ˢ0   ⍝ 3

⍝ —
2↣×⍣0⁝3   ⍝ 3

⍝ — A vector's keys reach the operand as its items, as Each passes them
"ab" "cd" "ab"{α≡"ab"}⌸1 2 3   ⍝ $t $f

⍝ —
{[α ω]}⌸7
⍝ error: RANK ERROR

⍝ —
1 2⊢⌸3 4 5
⍝ error: LENGTH ERROR

⍝ —
(+↢1)⍣{1 1}ˢ0
⍝ error: LENGTH ERROR

⍝ —
(+↢1)⍣{⍬}ˢ0
⍝ error: LENGTH ERROR

⍝ — Empty Key calls the operand with an empty group retaining the value-cell shape
r←⍬ {⎕←ρω ◇ ι3ₓ}⌸ 0 2ρ0
(0 3ρ0)ₓ
⍝ ⎕: [0 2]ₓ

⍝ — Zero iterations never call the operand
{⎕←7 ◇ ω}⍣0⁝3
3
⍝ ⎕:

⍝ — Power propagates an operand's no-result return
{}⍣1⁝3   ⍝ {}0

⍝⍝ Products

⍝ — Inner product may reduce with catenate rather than a pervasive function
1 2 3,.-3 3ρ4 5 6   ⍝ [[¯3 ¯2 ¯1] [¯4 ¯3 ¯2] [¯5 ¯4 ¯3]]

⍝ — This fork enumerates leading-axis indices and selects each major cell
ι∘≢⌷⊗⊂ 2 3 3ρι18ₓ
[[0 1 2◇3 4 5◇6 7 8] [9 10 11◇12 13 14◇15 16 17]]ₓ

⍝ —
(2 3ρι6ₓ)+.×3 2ρι6ₓ   ⍝ [10 13◇28 40]ₓ

⍝ — Native inner products keep right-fold order and comparisons can be either operand
a←[1 2 4◇8 16 32] ◇ b←[2 3◇5 7◇11 13]
[(a-.×b)≡a{α-ω}.{α×ω}b (a<.+b)≡a{α<ω}.{α+ω}b (a+.>b)≡a{α+ω}.{α>ω}b]
⍝ =>
$t $t $t

⍝ — Contractions carry the right tail across chunks, give a contraction of one item the kind of a longer one, as a fold of one item does, and wrap integer overflow
a←ι4103ₓ ◇ b←4103ρ1
[(a-.×b)≡a{α-ω}.{α×ω}b ([9223372036854775807 9223372036854775807]ₓ)+.×[2 2]ₓ (•storage ((,2)+.>(,1))).kind]
⍝ =>
[$t ¯4ₓ "integer"]

⍝ — An empty contraction fills every result cell with the reduction identity
(2 0ρ0)+.×0 3ρ0   ⍝ 2 3ρ0

⍝ — Singleton extension also applies along the contracted axis
(,2)+.×1 2 3   ⍝ 12

⍝ — A small product and the same product inside a large one agree, a NaN term included, though rustymath computes the small one by a direct loop and the large one on its tiled kernels
v←ι16
v₀←$n
a←4 4ρv
B←64 64↑b←4 4ρι16
pad←{(α,4 60ρω)⍪60 64ρω}
hi←[4 4]↑(a pad ¯∞)⌈.+B
lo←[4 4]↑(a pad ∞)⌊.+B
[(a⌈.+b)≡hi;(a⌊.+b)≡lo]
⍝ =>
$t $t

⍝ — Named outer-product operator
outer←⊗
times←×
1 2 times outer 3 4   ⍝ [3 4◇6 8]

⍝ — Parenthesized outer-product operator
1 2 +(⊗) 10 20   ⍝ [11 21◇12 22]

⍝ — Outer product accepts composed operands
1 2 (-∘+)⊗ 10 20   ⍝ [¯11 ¯21◇¯12 ¯22]

⍝ — Commute follows outer-product derivation
-⊗⍨1 2   ⍝ [0 ¯1◇1 0]

⍝ — Empty outer product preserves both argument frames
⍬ +⊗ 7 8   ⍝ 0 2ρ0

⍝ —
1 2+.×1 2 3
⍝ error: LENGTH ERROR

⍝ — Empty outer product makes one prototype call using the first right item
r←⍬ {⎕←[α ω] ◇ α+ω}⊗ 7 8
0 2ρ0
⍝ ⎕: 0 7

⍝ — Empty inner-product frames still derive fill through the real operand path
r←(0 2ρ0)+.{⎕←[α ω] ◇ α×ω}2 3ρι6ₓ
0 3ρ0ₚ
⍝ ⎕: 0 0ₓ\n0 1ₓ\n0 2ₓ\n0 3ₓ\n0 4ₓ\n0 5ₓ

⍝⍝ Complex arithmetic and roundtrips

⍝ — Empty complex product has multiplicative identity one. https://docs.dyalog.com/20.0/programming-reference-guide/introduction/complex-numbers/
×/0#1j2   ⍝ 1

⍝ — Iota accepts a complex representation only when its imaginary part is zero
ι3j0   ⍝ 0 1 2

⍝ — Complex literals, with exponents and the uppercase J alias
[1j2 1J2 ¯.5j2E¯1 1E2j¯4E¯1 1j¯0 ¯0j2]   ⍝ 1j2 1j2 ¯0.5j0.2 100j¯0.4 1 0j2

⍝ — Complex arithmetic
[1j2+3j4 1j2-3j4 1j2×3j4 1j2×1j¯2 1j2÷3j4 +1j2 -1j2 ×3j4 ÷1j2]
4j6 ¯2j¯2 ¯5j10 5 0.44j0.08 1j¯2 ¯1j¯2 0.6j0.8 0.2j¯0.4

⍝ — An exact number combines with a complex number as a float
[1r2+1j2 1j2-1r2 2ₓ÷0j1 1j2÷2ₓ]   ⍝ 1.5j2 0.5j2 0j¯2 0.5j1

⍝ — Reductions and dfns use the same complex arithmetic
sum←+/
f←{ω×+ω}
[sum 1j2 3j4;-/1j2 3j4 5j6;f 3j4]
⍝ =>
4j6 3j4 25

⍝ — A complex result displays its zero imaginary part
⍕¨[1j2×1j¯2 ¯0j2 1j2+3j4 +1j2]   ⍝ "5ⱼ0" "¯0ⱼ2" "4ⱼ6" "1ⱼ¯2"

⍝ — Written items keep their own kinds
{(•storage ω).kind}¨1ₓ 0.5 1j2   ⍝ "integer" "float64" "complex128"

⍝ — Empty complex results have a float fill
[↑0#1j2 ↑1j2+0#1ₓ +/0#1j2]   ⍝ 0 0 0

⍝ — Arithmetic retains complex storage when imaginary parts cancel
{(•storage ω).kind}¨[1j2 2×1j¯2 2;1j2 2×1j2 2]   ⍝ "complex128" "complex128"

⍝ — A real part too small to change 1 still changes the smaller part of √(1+z²), √(1-z²) and √(z²-1). Complex-step differentiation reads 4○'s derivative at 0.4, 0.4÷√1.16, from its imaginary part
1e200×[(∨4○0.4j1e¯200)₁ (∨0○1e¯200j0.4)₁ (∨(4○⁻)1e¯200j0.4)₀]   ⍝ 0.3713906763541037 ¯0.3713906763541037 0.3713906763541037

⍝ — Reals whose results are complex for some items give what each item gives alone
[⊛¯1 2.5;2√¯4 9.5;1○⁻2 0.5]   ⍝ [(⊛¯1),⊛2.5 (2√¯4),2√9.5 (1○⁻2),1○⁻0.5]

⍝ — Complex storage holds infinities as reals, and an infinity equals only itself
[1j2 2 ∞ ∞=5 2 5 ∞;1j2 ∞=∞ 1j2]   ⍝ [[$f $t $f $t];[$f $f]]

⍝⍝ Complex comparison errors and recovery

⍝ — A complex literal requires an imaginary component
1ⱼ
⍝ error: SYNTAX ERROR

⍝ —
1j¯
⍝ error: SYNTAX ERROR

⍝ —
1j2E¯
⍝ error: SYNTAX ERROR

⍝ — Exact suffixes cannot be attached to a complex component
1j2ₓ
⍝ error: SYNTAX ERROR

⍝ — Complex components use approximate literals, not exact integers
1ₓj2
⍝ error: SYNTAX ERROR

⍝ — Complex components cannot use rational-literal syntax
1r2j3
⍝ error: SYNTAX ERROR

⍝ —
1j2j3
⍝ error: SYNTAX ERROR

⍝ — Complex parts can be infinite
[1j1E309 1E309j1 1E308j1E308+1E308j1E308]   ⍝ 1j∞ ∞j1 ∞j∞

⍝ —
÷0j0   ⍝ ∞

⍝ — Counts require exactly zero imaginary part, without tolerance
ι1j1E¯15
⍝ error: DOMAIN ERROR

⍝ —
1j2#3
⍝ error: DOMAIN ERROR

⍝ — Complex numbers have no pervasive ordering, even against themselves
1j2<1j2
⍝ error: DOMAIN ERROR

⍝ —
1j2≤2
⍝ error: DOMAIN ERROR

⍝ —
2>1j2
⍝ error: DOMAIN ERROR

⍝ —
2≥1j2
⍝ error: DOMAIN ERROR

⍝ — Output before a complex error still shows
⎕←1j2 ◇ 1j2<0
⍝ error: DOMAIN ERROR
⍝ ⎕: 1ⱼ2

⍝⍝ Exact literals arithmetic and roundtrips

⍝ — Brackets marked ₓ read each integer's digits exactly
[9007199254740993 384307168202282325 ¯3]ₓ≡9007199254740993ₓ 384307168202282325ₓ ¯3ₓ   ⍝ $t

⍝ group-literal-precision — A group's mark parses digits at its own precision, not the default float width
•prefs ["float":32]
r←[[9007199254740993]ₓ₈≡,9007199254740993ₓ₈;[1.234567890123456]ₚ≡,1.234567890123456ₚ]
•prefs ["float":64]
r
⍝ =>
$t $t

⍝ — A mark on inner brackets covers only them
[[1 2]ₓ 3]   ⍝ [1ₓ 2ₓ;3]

⍝ — Marked literal brackets use the same floor conversion as other values
[1.5 2]ₓ   ⍝ [1 2]ₓ

⍝ — After brackets that hold anything but literals, ₓ is ⌊
x←1.5 ◇ [x 2]ₓ   ⍝ [1 2]ₓ

⍝ — Empty marked brackets are the exact empty vector
1↑[]ₓ   ⍝ [0]ₓ

⍝ — A closing bracket inside a string doesn't end marked brackets
[1 "]" 2]ₓ   ⍝ [1ₓ;"]";2ₓ]

⍝ — ⍕ writes an exact vector in bracket form
⍕[1 ¯2]ₓ   ⍝ "[1 ¯2]ₓ"

⍝ — An empty format spec, ⍬ or '', gives ⍕'s text without the markers of numbers' kinds
[⍬⍕[1 ¯2]ₓ;''⍕2 2ρι4ₓ;⍬⍕"ab" 3ₓ;⍬⍕["a":1ₓ];⍬⍕2 1ρ32•float 1.5 2.5]
⍝ =>
["1 ¯2" ["0 1"◇"2 3"] " ab  3" "[""a"":1]" ["1.5"◇"2.5"]]

⍝ — ₓ after rows marks every number in them exact
(0 1◇2 3)ₓ   ⍝ [[0 1]ₓ [2 3]ₓ]

⍝ — One approximate operand makes division approximate, even when the other is exact
1ₓ÷2   ⍝ 0.5

⍝ —
1r4+0.5   ⍝ 0.75

⍝ —
1r0
⍝ error: DOMAIN ERROR

⍝ —
0r0
⍝ error: DOMAIN ERROR

⍝ — Integer division by zero saturates: n÷0ₓ gives the integer limit of n's sign, and 0ₓ÷0ₓ gives 0ₓ
[1ₓ÷0ₓ ÷0ₓ ¯1ₓ÷0ₓ 0ₓ÷0ₓ]   ⍝ [9223372036854775807 9223372036854775807 ¯9223372036854775808 0]ₓ

⍝ — A bare rational suffix means denominator one
1ᵣ   ⍝ 1r1

⍝ —
1r¯
⍝ error: SYNTAX ERROR

⍝ — An exact-number suffix floors a decimal literal, as `nₓ` is `⌊ₓn`
1.5ₓ
1ₓ

⍝ — An exact-number suffix floors a literal in exponent notation, as `nₓ` is `⌊ₓn`
1E2ₓ
100ₓ

⍝ —
1r2.5
⍝ error: SYNTAX ERROR

⍝ —
1r2ₓ   ⍝ 0ₓ

⍝ —
1ₓ2
⍝ error: SYNTAX ERROR

⍝ — Exact literals and arithmetic normalise rationals
[42ₓ 42r1 2r4 1r¯2 ¯1r¯2 ¯0ₓ 1ₓ÷3ₓ 1r3+1r6 6ₓ÷3ₓ 1r3-1r6 2r3×3r4 +2r3 -2r3 ×¯2r3 ×0ₓ ÷2r3 ÷¯2r3 2r3÷¯1r3]
[42ₓ 42ᵣ 1ᵣ2 ¯1ᵣ2 1ᵣ2 0ₓ 0ₓ 1ᵣ2 2ₓ 1ᵣ6 1ᵣ2 2ᵣ3 ¯2ᵣ3 ¯1ᵣ 0ₓ 3ᵣ2 ¯3ᵣ2 ¯2ᵣ]

⍝ — Reductions and dfns keep exact values exact, and exact integers subtract exactly beyond 2*53
sum←+/
add←{α+ω}
[+/1r3 1r6;sum 1r3 1r6;add/1r3 1r6;-/[1 2 3]ₓ;9007199254740993ₓ-9007199254740992ₓ]
⍝ =>
[1ᵣ2 1ᵣ2 1ᵣ2 2ₓ 1ₓ]

⍝ — Display text reads back as the same exact number
⍎¨⍕¨[42r1 2r4 1r¯2 ¯0ₓ ÷¯2r3]   ⍝ [42ᵣ 1r2 ¯1r2 0ₓ ¯3r2]

⍝ — A whole rational omits its denominator
⍕42r1   ⍝ "42ᵣ"

⍝ — An approximate number makes the result approximate
{(•storage ω).kind}¨[1r3+1÷6 1÷6+0 1ₓ÷2 1÷2ₓ]   ⍝ "float64" "float64" "float64" "float64"

⍝⍝ Exact arrays prototypes and counts

⍝ — Empty exact sum retains an exact additive identity
+/0#1r3   ⍝ 0ᵣ

⍝ — Empty exact product retains an exact multiplicative identity
×/0#1r3   ⍝ 1ᵣ

⍝ — Shape returns exact dimensions even for approximate data
ρ2 3ρ0.5   ⍝ [2 3]ₓ

⍝ — An atom's shape is an empty exact vector
ρ42   ⍝ ⍬ₓ

⍝ — Tally counts rows, so a zero-row matrix has tally zero
≢0 3ρ0.5   ⍝ 0ₓ

⍝ — Nested element shapes do not affect the outer shape
ρ[1r3 [1.5 2]]   ⍝ [2]ₓ

⍝ — Iota follows an exact argument's numeric domain
ι3ₓ   ⍝ [0 1 2]ₓ

⍝ —
ι3r2
⍝ error: DOMAIN ERROR

⍝ — A negative exact length counts down
ι¯3ₓ   ⍝ [2 1 0]ₓ

⍝ —
ι1000000001ₓ
⍝ error: LIMIT ERROR

⍝ —
ι999999999999999999999ₓ
⍝ error: LIMIT ERROR

⍝ —
1r2#3
⍝ error: DOMAIN ERROR

⍝ — Written items keep their own kinds, including a big exact integer
{(•storage ω).kind}¨9007199254740993ₓ 0.5 1r3   ⍝ "integer" "float64" "rational"

⍝ — An empty result of exact numbers has an exact fill
[0ₓ#1r3 1ₓ+0#1r3]   ⍝ [⍬ᵣ;⍬ᵣ]

⍝ — An approximate number gives an approximate fill
↑1+0#1r3   ⍝ 0

⍝ — Replicate copies a rational
2ₓ#1r3   ⍝ 1r3 1r3

⍝⍝ Range

⍝ — A range counts up from its start to its end
2↦5   ⍝ 2 3 4 5

⍝ — A lower end counts down
5↦2   ⍝ 5 4 3 2

⍝ — Equal ends give one item
3↦3   ⍝ [3]

⍝ — Steps of 1 stop before passing an end that isn't whole
0.5↦3   ⍝ 0.5 1.5 2.5

⍝ — Each item is the start plus an exact count, so an exact start gives exact items
(•storage 1ₓ↦5).kind   ⍝ "integer"

⍝ — An approximate start gives floats whatever the end
(•storage 1↦5ₓ).kind   ⍝ "float64"

⍝ — Characters count through code points
'e'↦'a'   ⍝ "edcba"

⍝ — Monadic range counts from 1 to its argument
↦4ₓ   ⍝ [1 2 3 4]ₓ

⍝ — A negative argument counts down from ¯1
↦¯3   ⍝ ¯1 ¯2 ¯3

⍝ — Zero gives an empty range
↦0   ⍝ ⍬

⍝ — Each item of a vector gives a range, and shorter ranges are padded
↦2 3   ⍝ [1 2 0◇1 2 3]

⍝ — A range can't mix a character and a number
'a'↦5
⍝ error: DOMAIN ERROR

⍝⍝ Exact and tolerant comparisons

⍝ —
1 2≤2 1   ⍝ $t $f

⍝ — An empty exact comparison has an exact fill
↑1ₓ=0#1ₓ   ⍝ $f

⍝ — A comparison between integers and a whole float gives what comparing them with the integer it stands for gives
j←[¯3 ¯1 0 1 3 1000 ¯1000]ₓ
[j=3◇j<3◇3≤j◇j≠¯1◇j>0◇j≥¯1000]
⍝ =>
[$f $f $f $f $t $f $f
 $t $t $t $t $f $f $t
 $f $f $f $f $t $t $f
 $t $f $t $t $t $t $t
 $f $f $f $t $t $t $f
 $t $t $t $t $t $t $t]

⍝ — Booleans compare with a whole float as the integers 0 and 1
[$t $f]=1   ⍝ $t $f

⍝ — Integer comparisons stay exact beyond float precision, including in fused code; a float operand still rounds those integers
•prefs ["mathish":$f] ◇ j←9007199254740992ₓ+ι65536ₓ ◇ w←1ₓ+ι65536ₓ
(+/w×j=9007199254740993ₓ) (+/w×9007199254740993ₓ=j) (+/w×j=9007199254740992)   ⍝ [2 2 3]ₓ

⍝ — A residue of integers by a whole float gives floats, the residues by the integer it stands for
[3|[¯7 ¯1 0 1 7 2147483647]ₓ◇¯3|[¯7 ¯1 0 1 7 2147483647]ₓ]
⍝ =>
[2 2 0 1 1 1
 ¯1 ¯1 0 ¯2 ¯2 ¯2]

⍝ — A float reads the 64-bit integer 9007199254740995 as 9007199254740996, so its residue by a whole float is the float residue
3|[9007199254740995]ₓ   ⍝ [0]

⍝ — With Mathish mode off, a residue whose quotient passes the float's precision is the exact remainder of the floats, from 0 towards the divisor
•prefs ["mathish":$f] ◇ [3|1e20 1e21 7 ; ¯7|1e300 ¯1e300 7]
⍝ =>
[1 1 1 ; ¯6 ¯1 0]

⍝ — A residue scan of integers from a whole float seed gives floats, the scan from the integer it stands for
7|\[3 10 4 ¯5]ₓ   ⍝ 3 1 0 ¯5

⍝⍝ Errors and evaluation order

⍝ — Output produced before an error is retained
⎕←7 ◇ 1÷'a'
⍝ error: DOMAIN ERROR
⍝ ⎕: 7

⍝ — The right argument prints before the left argument
(⎕←1)+(⎕←2)
3
⍝ ⎕: 2\n1

⍝ —
ι1.5
⍝ error: DOMAIN ERROR

⍝ — Iota respects the generated-element limit
ι1000000001ₓ
⍝ error: LIMIT ERROR

⍝ —
missing
⍝ error: VALUE ERROR

⍝ — A lowered primitive body shares its primitive's empty-reduction identity
{α-ω}/ι0ₓ
⍝ =>
0ₓ

⍝ — Division by zero follows IEEE
[1÷0 ÷0 ¯1÷0]   ⍝ ∞ ∞ ¯∞

⍝ —
1ₑ
⍝ error: SYNTAX ERROR

⍝ — A negative exponent uses high minus, not the subtraction glyph
1ₑ-2
⍝ error: SYNTAX ERROR

⍝ —
¯
⍝ error: SYNTAX ERROR

⍝ — A left argument with no right argument makes a left section
(2+)3   ⍝ 5

⍝ —
)
⍝ error: SYNTAX ERROR

⍝ —
(2+3
⍝ error: SYNTAX ERROR

⍝ —
1 2+3 4 5
⍝ error: LENGTH ERROR

⍝ — A negative length counts down
ι¯2ₓ   ⍝ [1 0]ₓ

⍝ —
2+2   ⍝ 4.0

⍝⍝ Operator categories and singleton replicate

⍝ — A right-operand reference classifies a definition as a dyadic operator
op←{⍹ ω} ◇ (+op-)3   ⍝ ¯3

⍝ — Operand references in a nested definition do not classify the outer dfn
outer←{inner←{⍹ ω} ◇ 1} ◇ outer0   ⍝ 1

⍝ — Dyalog 20: operators acquire their function operand before binding the next operator.
+⍨¨/1 2 3   ⍝ 6

⍝ — Commute changes subtraction's scan recurrence to next minus accumulator
-⍨\1 2 3   ⍝ 1 1 2

⍝ — Named operators bind in the same order as their glyphs
each←¨
fold←/
+⍨ each fold 1 2 3   ⍝ 6

⍝ — Each and reduction bind to self-reshape, producing repeated-dimensional cells
ρ⍨¨/3#⊂ι4ₓ   ⍝ [⍬ρ0;,1;2 2ρ2;3 3 3ρ3]ₓ

⍝⍝ Singleton agreement and empty counts

⍝ — Shared Dyalog cases; additional leading/unit-axis broadcasting is tested separately.
(,2)+3 4   ⍝ 5 6

⍝ —
3 4+,2   ⍝ 5 6

⍝ — A number plus a singleton preserves the vector shape
2+,3   ⍝ ,5

⍝ — A singleton count extends over an empty argument without creating items
(,2)#ι0ₓ   ⍝ ⍬ₓ

⍝ — Empty counts replicate a singleton into an empty result
(ι0ₓ)#,3   ⍝ ⍬

⍝ —
(,2)+ι0ₓ   ⍝ ⍬

⍝ — A large valid count is harmless when the result contains no elements
1000001#ι0ₓ   ⍝ ⍬ₓ

⍝ — Replicate checks that counts are whole even with an empty right argument
0.5#ι0ₓ
⍝ error: DOMAIN ERROR

⍝ —
2 3#1 2 3
⍝ error: LENGTH ERROR

⍝ —
1000000001#1
⍝ error: LIMIT ERROR

⍝ —
99999999999999999999ₓ#1
⍝ error: LIMIT ERROR

⍝⍝ Real infinities

⍝ —
∞   ⍝ ∞

⍝ —
∞+3   ⍝ ∞

⍝ —
3÷∞   ⍝ 0

⍝ —
÷¯∞   ⍝ 0

⍝ — Signum of an infinity is an exact integer
×∞ ¯∞   ⍝ [1 ¯1]ₓ

⍝ — Approximate reduction overflow produces real infinity
+/1E308 1E308   ⍝ ∞

⍝ —
×/1E308 1E308   ⍝ ∞

⍝ —
1E308×2 3   ⍝ ∞ ∞

⍝ — An overflowing real literal is infinity rather than a parse error
1E999   ⍝ ∞

⍝ —
*1000   ⍝ ∞

⍝ —
⊛∞   ⍝ ∞

⍝ —
*¯∞   ⍝ 0

⍝ —
2*∞   ⍝ ∞

⍝ —
!171   ⍝ ∞

⍝ —
⌊∞ ¯∞   ⍝ [9223372036854775807 ¯9223372036854775808]ₓ

⍝ —
["a":1 2]+["a":1 2 3]
⍝ error: LENGTH ERROR

⍝ —
|¯∞   ⍝ ∞

⍝ — Empty exact minimum still needs the non-rational identity infinity
⌊/0ρ0ₓ   ⍝ ∞

⍝ — Empty exact maximum uses negative infinity
⌈/0ρ0ₓ   ⍝ ¯∞

⍝ — Minimum retains a finite exact value even beyond float range
∞⌊10ᵣ*1000ₓ   ⍝ 10ᵣ*1000ₓ

⍝ — Minimum against infinity keeps an exact integer exact
3ₓ⌊∞   ⍝ 3ₓ

⍝ — Maximum against negative infinity preserves an exact fraction
¯∞⌈1r3   ⍝ 1r3

⍝ —
∞=∞ ¯∞ 1   ⍝ $t $f $f

⍝ — Infinity exceeds any finite exact integer without converting that integer to float
∞>10ᵣ*1000ₓ   ⍝ $t

⍝ — Reversing comparison arguments retains the finite-versus-infinite distinction
(10ᵣ*1000ₓ)<∞   ⍝ $t

⍝ —
∞=1j2   ⍝ $f

⍝ —
∞∊1 2 ∞   ⍝ $t

⍝ —
∞ ¯∞ι¯∞ ∞ 0   ⍝ [1 0 2]ₓ

⍝ — Grade orders a huge finite integer between the two infinities
⍋[∞ 10ᵣ*1000ₓ ¯∞]   ⍝ [2 1 0]ₓ

⍝ —
∪∞ ∞ ¯∞   ⍝ ∞ ¯∞

⍝ —
⍕∞ ¯∞   ⍝ "∞ ¯∞"

⍝ — Format and execute round-trip both real infinities
⍎⍕∞ ¯∞   ⍝ ∞ ¯∞

⍝ — Exponential formatting keeps the infinity symbol within the field
3 ¯2⍕∞   ⍝ "∞  "

⍝ —
3 2⍕¯∞   ⍝ " ¯∞"

⍝ —
(10ᵣ*1000ₓ)+∞   ⍝ ∞

⍝ —
(•explain "-@[0>] ¯1 ¯2 ¯3 4 5 6 7 8 9 10").fast.rule   ⍝ ["masked select"]

⍝ —
(•explain "*@[0>] ¯1 ¯2 ¯3 ¯4 ¯5 ¯6 ¯7 8 9 10").fast.rule   ⍝ ["masked select"]

⍝ — Monadic f.g differentiates only as -.×
{+.×ω}∂ [1 2◇3 4]
⍝ error: UNSUPPORTED

⍝ — ⊥ differentiates with respect to its digits and its base, a scalar or a mixed radix, and a single digit extends to the base's length
[{10⊥ω}∂ 1 2 3; {24 60 60⊥ω}∂ 1 2 3; {ω⊥1 2 3}∂ 10; {ω⊥1 2 3}∂ 24 60 60; {⊥ω}∂ 1 0 1; {10 10 10⊥ω}∂ 2]
⍝ =>
[100 10 1; 3600 60 1; 22; 0 60 62; 4 2 1; 111]

⍝ — •decompose⍤2 gives each matrix of a stack what it gives that matrix alone: a Hermitian matrix's real eigenvalues, beside a rotation's complex ones
s←2 2 2ρ2 1 1 2 0 ¯1 1 0
e←"eigen"•decompose⍤2 s
[(0⌷e)≡("eigen" •decompose 0⌷s);(1⌷e)≡("eigen" •decompose 1⌷s)]
⍝ =>
$t $t

⍝ — Stacked •decompose⍤2 keeps factor columns compact through column projection, slicing, mix, and selective assignment
a←0.5×2 3 2 2ρ1 2 3 4 2 1 1 3 4 1 2 5 3 2 5 1 1 4 2 3 5 2 1 4
d←"qr"•decompose⍤2 a ◇ q←d.[∞;"q"] ◇ r←d.[∞;"r"]
m←d ◇ m.[0;0;"q"]←0×m.[0;0;"q"]
md←(•memory d).bytes ◇ z←0↑d ◇ dep←≡d ◇ mz←(•memory d).bytes ◇ s←1↑d
[(1ₑ¯12>⌈/,|((⊃q)+.×⍤2 ⊃r)-a); (⊃s.[∞;"q"])≡1↑⊃q; md=2×(•memory a).bytes; mz=md+32ₓ; (•memory q).bytes=(•memory a).bytes; (dep=2ₓ)∧(ρz)≡0 3 2; (•storage 6 2ρd).view; (m.[0;0;"q"]≡0×d.[0;0;"q"])∧d.[0;0;"q"]≡(⊃q).[0;0;∞]]
⍝ =>
$t $t $t $t $t $t $t $t

⍝ — •storage gives a record: the storage's kind, whether the items wait in a pending call, whether the value reads another array's items, and how many ∂ levels' tags it carries
•storage 1.5 2.5   ⍝ ["kind":"float64" "pending":$f "view":$f "active":0ₓ]

⍝ — A first read of a few items from a computed pending array is selective, even when a name holds it [unfused]
v←ι262144
s←1+v
items←{(•explain ω).forced.items}
[(items "5↑1+v")≡[5]ₓ;(items "3⊃2×v+1")≡[1]ₓ;(items "5↑s")≡[5]ₓ]
⍝ =>
$t $t $t

⍝ — `+.×` reads a pending copy of windows a block of rows at a time without forcing it, and its gradients force nothing and scatter nothing [unfused]
conv←{
  img←¿64 64 16ρ0 ◇ k←¿144 8ρ0
  w←[3844 144]ρ3 3↕img
  e←•explain "{+/,w+.×ω}∂k" ◇ ei←•explain "{+/,([3844 144]ρ3 3↕ω)+.×k}∂img"
  [0ₓ=≢e.forced.function 0ₓ=≢ei.forced.function 0ₓ=≢ei.accumulations.items]
}
conv 0   ⍝ 3ρ$t

⍝ — An infinity's count saturates past the largest array
[2 ∞]ₓ↑2 3ρι6ₓ
⍝ error: LIMIT ERROR

⍝ — Floor of a large float clamps at the integer limit
⌊2*70   ⍝ 9223372036854775807ₓ

⍝ — No automatic promotion: integer `*` with a negative exponent floors, as integer `÷` does
2ₓ*¯3ₓ   ⍝ 0ₓ

⍝ — A guard observing a cell's value stops batching [batched]
(•explain "{ω<0?0;√ω}¨¯4 9 ¯1 16").fallbacks.reason   ⍝ ["a cell's value"]

⍝ — A dfn whose batched run stopped on a count from its cell skips the batched try on later calls [batched]
f←{2(×⍣ω)1} ◇ r←f¨ι5ₓ
(•explain "f¨ι5ₓ").fallbacks.reason   ⍝ ["an earlier stop: a cell's value"]

⍝ — A dfn whose batched run stopped on a call with no rule for batches skips the batched try on later calls whose arguments have the same kinds and cell shapes [batched]
f←{∪ω} ◇ r←f⍤1⁝2 3ρι6ₓ
(•explain "f⍤1⁝2 3ρι6ₓ").fallbacks.reason   ⍝ ["an earlier stop: no batch rule"]

⍝ — The same dfn tries a batched run again on cells of another shape [batched]
f←{∪ω} ◇ r←f⍤1⁝2 3ρι6ₓ
(•explain "f⍤1⁝2 4ρι8ₓ").fallbacks.reason   ⍝ ["no batch rule for ∪"]

⍝ — A map inside a batched run widens the run: its operand runs once on the cells of both maps, and reads the outer operand's bindings at those cells [batched]
s←2 3 4ρι24 ◇ img←3 6 6ρι108 ◇ w←3 3ρ1
unbatched←{•prefs ["batch":$f] ◇ r←⍎ω ◇ •prefs ["batch":$t] ◇ r}
widens←{e←•explain ω ◇ ∧/[e.value≡unbatched ω ; 0ₓ=≢e.fallbacks.reason ; ~"batching"ˢ∊e.declined.route]}
widens¨"{{+/ω×ω}⍤1 ω}⍤2 s" "{{+/,ω×w}⌺[3 3] ω}⍤2 img" "{{{ω+1}¨ω}⍤1 ω}⍤2 s" "{{ω+1}¨[ω;ω+1]}¨1 2 3"   ⍝ $t $t $t $t

⍝ — A nested guard reads the outer row's captured sum after falling back to per-cell calls
s←2 3 4ρι24 ◇ f←{k←+/ω ◇ {ω<5?k;ω}¨ω}⍤1
r←f s ◇ •prefs ["batch":$f]
r≡f s   ⍝ $t

⍝ — A system function that doesn't act runs once for each cell inside a batched run [batched]
⍝⍝⍝ route batching
⍝⍝⍝ gap itemwise "batch cells": character conversion should process the batch together
(•explain "{•ucs ω}¨""abc""").fallbacks.reason   ⍝ 0ρ⊂""

⍝ — Cells whose system-function results don't stack into one array fall back [batched]
(•explain "{•json⁻ ω}¨1 22").fallbacks.reason   ⍝ ["no batch rule"]

⍝ — ⍕ of a cell stops a batched run for an effect [batched]
(•explain "{⍕ω}¨ι3ₓ").fallbacks.reason   ⍝ ["an effect"]

⍝ — ⍕ of a strand that holds a cell stops a batched run for an effect too [batched]
(•explain "{⍕[ω 1]}¨ι3ₓ").fallbacks.reason   ⍝ ["an effect"]

⍝ — A range to ∞ ends past the largest array
1↦∞
⍝ error: LIMIT ERROR

⍝ —
(10ₓ*1000ₓ)+∞   ⍝ ∞

⍝ — Hyperbolic tangent has limit one at positive infinity
7○∞   ⍝ 1

⍝ — Magnitude, real part and imaginary part of negative real infinity
(|¯∞),∨¯∞   ⍝ ∞ ¯∞ 0

⍝ — Principal Lambert W has limit infinity
×↢*⍨⁻∞   ⍝ ∞

⍝ — Complex numbers can have infinite parts. A number with no imaginary part is real
[∞+1j2 1j∞ ∞j0]   ⍝ ∞j2 1j∞ ∞

⍝ —
ι∞
⍝ error: DOMAIN ERROR

⍝ —
∞ρ1
⍝ error: DOMAIN ERROR

⍝ —
∞#1
⍝ error: DOMAIN ERROR

⍝ —
¿∞
⍝ error: DOMAIN ERROR

⍝ —
1○∞   ⍝ $n

⍝ — An infinite matrix entry gives NaN, as LU and the SVD do
⌹1 1ρ∞
⍝ =>
1 1ρ$n

⍝ — Folds follow IEEE too
[+/∞ ¯∞;×/0 ∞]   ⍝ [$n $n]

⍝ —
∞∧2
⍝ error: DOMAIN ERROR

⍝ — The gamma function gives an infinity at a float pole; a negative machine integer saturates to the largest integer
[!¯1 !¯2ₓ]   ⍝ [∞ 9223372036854775807ₓ]

⍝⍝ Dfn defaults, results, predicates and error guards

⍝ — A default left argument applies only when none is given
f←{α←2 ◇ α+ω} ◇ f3   ⍝ 5

⍝ — A given left argument skips the default's expression
f←{α←1÷0 ◇ α+ω} ◇ 10 f 3   ⍝ 13

⍝ — A final assignment's value is the result, and statements before the last run without returning
f←{a←1} ◇ [f 0;1+f 0;{f ω ◇ 2}0]   ⍝ 1 2 2

⍝ — An empty dfn gives no result
{}0   ⍝ {}0

⍝ — A dfn whose predicates all fail raises an error
{a←1 ◇ 0?2}0
⍝ error: DOMAIN ERROR

⍝ — Output inside a dfn shows, and its value is the result
{⎕←7}0
7
⍝ ⎕: 7

⍝ — A guard catches only the kinds it names
[{"DOMAIN"::7 ◇ 1÷ω}'a' {"VALUE" "DOMAIN"::8 ◇ missingname}0 {"DOMAIN"::7 ◇ "VALUE"::8 ◇ 1÷ω}'a' {"DOMAIN"::a←7 ◇ 1÷ω}'a']   ⍝ 7 8 7 7

⍝ — A default left argument can be a function
{α←+ ◇ α 4}0   ⍝ 4

⍝ — An inner dfn's default ignores the outer left argument
10{g←{α←2 ◇ α+ω} ◇ g ω}3   ⍝ 5

⍝ — A dfn that ends in an assignment works inside a train
{f←{a←1} ◇ (+f+)3}0   ⍝ 1

⍝ — A predicate is a one-item Boolean of any rank, within tolerance
g←{ω?7;9} ◇ [g ,1;g 1 1ρ0;g 1 1 1ρ1;g 1.000000000000001]   ⍝ 7 9 7 7

⍝ — No result can't be assigned or used as an argument
x←{}0
⍝ error: VALUE ERROR

⍝ —
1+{}0
⍝ error: VALUE ERROR

⍝ — An error guard for other error kinds passes the error on
{"VALUE"::7 ◇ 1÷ω}'a'
⍝ error: DOMAIN ERROR

⍝ — A body can hold several predicates, and runs on only while each holds
[{1?1?2}0 {1?0?2;3}0]   ⍝ 2 3

⍝ — A body without a predicate must be last, because it always returns
{1;2}0
⍝ error: SYNTAX ERROR

⍝ — A predicate must be one Boolean
{ω?7;9}1 1
⍝ error: LENGTH ERROR

⍝ —
{ω?7;9}⍬
⍝ error: LENGTH ERROR

⍝ —
{ω?7;9}⊂,1
⍝ error: DOMAIN ERROR

⍝ —
{ω?7;9}'a'
⍝ error: DOMAIN ERROR

⍝ —
{ω?7;9}2
⍝ error: DOMAIN ERROR

⍝ — Without a left argument, α drops out, along with any call on it, and out of lists and strands. An inner dfn has its own α
[10{g←{α+ω} ◇ g ω}3 {(2×α)-ω}3 {[α ω]}3 {α ω}3]   ⍝ [3 ¯3 [3] 3]

⍝ — An absent α can't be a value
{x←α}3
⍝ error: VALUE ERROR

⍝ — A guard catches an error that •signal raises
[{"SYNTAX"::7 ◇ •signal "SYNTAX"}0;{"INDEX"::7 ◇ •signal "INDEX"}0;{"RANK"::7 ◇ •signal "RANK"}0;{"LENGTH"::7 ◇ •signal "LENGTH"}0;
 {"VALUE"::7 ◇ •signal "VALUE"}0;{"LIMIT"::7 ◇ •signal "LIMIT"}0;{"DOMAIN"::7 ◇ •signal "DOMAIN"}0]
⍝ =>
7ρ7

⍝ — A handler can call a function
f←{•signal "LENGTH"}
g←{ω+1}
{∞::g ω ◇ f ω}3   ⍝ 4

⍝ — A signalled error that no guard names passes on
{"DOMAIN"::7 ◇ •signal "LENGTH"}0
⍝ error: LENGTH ERROR

⍝ — An error in a handler passes on
{∞::•signal "LENGTH" ◇ ÷'a'}0
⍝ error: LENGTH ERROR

⍝ —
{∞::1÷'a' ◇ 1÷ω}'a'
⍝ error: DOMAIN ERROR

⍝ — •signal takes a kind's name, not a number
•signal 11
⍝ error: DOMAIN ERROR

⍝ — Any other one-word name is a kind of its own, in upper case
•signal "unknown"
⍝ error: UNKNOWN ERROR

⍝ — A kind is one word, without ERROR
•signal "DOMAIN ERROR"
⍝ error: DOMAIN ERROR

⍝ — The left argument is the message, as text
0 •signal "DOMAIN"
⍝ error: DOMAIN ERROR

⍝ — $e is the caught error, with its kind and message
{∞::$e.kind $e.message ◇ "too big" •signal "LENGTH"}0   ⍝ "LENGTH" "too big"

⍝ — $e gives the line and column where the error happened
{∞::[$e.line $e.column] ◇ 2+1÷ω}'a'   ⍝ [1 30]ₓ

⍝ — $e exists only in a handler
$e
⍝ error: VALUE ERROR

⍝ — A dfn in a handler sees its $e, and its own guard binds its own
[{∞::{$e.kind}0 ◇ ÷'a'}0 {∞::{∞::$e.kind ◇ •signal "RANK"}0 ◇ ÷'a'}0]   ⍝ "DOMAIN" "RANK"

⍝ — A guard catches a kind of the program's own, named in any case
{"NOTFOUND"::$e.message ◇ "no user" •signal "notfound"}0   ⍝ "no user"

⍝ — Signalling $e again keeps its kind and message, and a left argument replaces the message
[{∞::$e.message ◇ {∞::•signal $e ◇ "first" •signal "LENGTH"}0}0 {∞::$e.message ◇ {∞::"second" •signal $e ◇ ÷'a'}0}0]   ⍝ "first" "second"

⍝ — ∞ doesn't catch an unsupported feature
{∞::0 ◇ •signal "UNSUPPORTED"}0
⍝ error: UNSUPPORTED

⍝ — A guard that names INTERRUPT catches it
{"INTERRUPT"::$e.kind ◇ •signal "INTERRUPT"}0   ⍝ "INTERRUPT"

⍝ — A guard takes names or ∞, not numbers
{11::0 ◇ ÷'a'}0
⍝ error: DOMAIN ERROR

⍝ — A handler sees names assigned after its guard
{∞::fresh ◇ fresh←1 ◇ 1÷ω}'a'   ⍝ 1

⍝ — A predicate must be 0 or 1
{2?1;0}0
⍝ error: DOMAIN ERROR

⍝ — A dfn can't return a function that uses its local names
{x←2 ◇ {x+ω}}0
⍝ error: DOMAIN ERROR

⍝ — A predicate's body can give a function
f←{1?+;0}0 ◇ 2 f 3   ⍝ 5

⍝ — A handler is an expression, including an output assignment, and runs only on an error
f←{∞::⎕←1} ◇ f0   ⍝ {}0

⍝⍝ Lexical frames, recursion, predicates and error guards

⍝ — A false predicate moves on to the next body. Dyalog 20.0.53963.0, IO=1, CT=1E¯14, DIV=0.
{ω=0?;3}1   ⍝ 3

⍝ — A predicate that ends its body gives no result, which addition rejects
1+{ω=0?;3}0
⍝ error: VALUE ERROR

⍝ — Name lookup follows lexical nesting, not the caller's local bindings
outer←{x←10 ◇ read←{x} ◇ caller←{x←99 ◇ read ω} ◇ caller0}
outer0   ⍝ 10.0

⍝ — A derived function sees later changes to its active lexical binding
outer←{x←2 ◇ f←{x+ω} ◇ apply←{⍶ ω} ◇ g←f apply ◇ x←3 ◇ g4}
outer0   ⍝ 7.0

⍝ — A local defined operator accepts an array operand
outer←{offset←{⍶+ω} ◇ (2 offset)3} ◇ outer0   ⍝ 5.0

⍝ — An array operand captures its value at derivation, not its name
offset←{⍶+ω}
a←2
kept←a offset
a←9
kept3   ⍝ 5.0

⍝ — Recursion through del uses the current dfn
fact←{ω=0?1;ω×∇ω-1} ◇ fact6   ⍝ 720.0

⍝ — Mutually recursive local functions resolve definitions introduced later
outer←{even←{ω=0?1;odd ω-1} ◇ odd←{ω=0?0;even ω-1} ◇ even ω}
outer8   ⍝ 1.0

⍝ — A read before a dfn's own assignment of a name sees the outer binding
x←1 ◇ f←{y←x ◇ x←2 ◇ y+x} ◇ f 0   ⍝ 3

⍝ — Assigning a local from the outer name of the same name leaves the outer one unchanged
x←1 ◇ f←{x←x+10 ◇ x} ◇ (f 0),x   ⍝ 11 1

⍝ — Execute binds a local that the dfn never assigns in its own text
f←{ω>0?(⍎"q←5") ◇ q;0} ◇ f 1   ⍝ 5

⍝ — Execute rebinds a local that the dfn assigns in its own text
f←{x←1 ◇ ⍎"x←2" ◇ x} ◇ f 0   ⍝ 2

⍝ — A name that execute binds in a dfn hides the global from a closure inside it
x←1 ◇ f←{h←{x} ◇ ⍎"x←2" ◇ h 0} ◇ f 0   ⍝ 2

⍝ — A name that a dfn assigns only in a body that didn't run is unbound for •nc and •nl
f←{ω>0?slotted←1;[•nc "slotted";•nl 2]} ◇ f 0   ⍝ [0ₓ 0ρ⊂""]

⍝ — α is never found in an outer frame
f←{α} ◇ g←{f ω} ◇ 1 g 2
⍝ error: VALUE ERROR

⍝ — A callee's error reaches the caller's guard, and the handler sees the caller's locals as they were at the error
bad←{1÷ω}
guarded←{x←10 ◇ ∞::x ◇ x←20 ◇ bad ω}
guarded 'a'   ⍝ 20.0

⍝ — A failing handler is inactive while it runs, allowing the earlier guard to catch it
guarded←{∞::7 ◇ ∞::1÷'a' ◇ 1÷ω} ◇ guarded 'a'   ⍝ 7.0

⍝ — A true predicate that ends its body returns no result
{ω=0?;3}0   ⍝ {}0

⍝ — An empty error handler catches the error and returns no result
{∞:: ◇ 1÷'a'}0   ⍝ {}0

⍝ — A final predicate that ends its body also returns no result
{ω=0?}0   ⍝ {}0

⍝ — Output is not rolled back by a guard.
guarded←{∞::7 ◇ ⎕←2 ◇ 1÷ω} ◇ guarded 'a'
7
⍝ ⎕: 2

⍝⍝ Enclose

⍝ — Enclosing a vector produces rank zero
≢ρ⊂1 2 3   ⍝ 0ₓ

⍝ — Disclosing recovers the vector
↑⊂1 2 3   ⍝ 1 2 3

⍝⍝ Binder limits and single execution

⍝ — Groups execute once, right to left; the left read sees the right assignment
x←1 ◇ (⎕←x)+⎕←x←2
4
⍝ ⎕: 2\n2

⍝ — Reduction calls its derived operand exactly once per step
apply←{⍶ ω}
f←{⎕←ω ◇ ω}
(f apply)/1 2 3
⍝ =>
3
⍝ ⎕: 3\n3

⍝ — A whole strand binds as one array operand
offset←{+/⍶+ω} ◇ (1 2 offset)3   ⍝ 9

⍝⍝ Pervasive functions and reduction

⍝ — A dfn's reduction calls its body from the right
{α-ω+0}/1 2 3   ⍝ 2

⍝ — Reduction remains right-associated
-/1 2 3   ⍝ 2

⍝ — A quotient whose running quotients leave the normal range folds item by item, from the right
÷/256ρ1e200 1 1 1e200   ⍝ 1

⍝ — A difference whose running totals leave 64 bits folds exactly, from the right
-⌿[3 2]ρ[9223372036854775807 1 ¯1 1 ¯1 1]ₓ   ⍝ [9223372036854775807 1]ₓ

⍝ — Empty sum uses the additive identity
+/ι0ₓ   ⍝ 0ₓ

⍝ — Empty product uses the multiplicative identity
×/ι0ₓ   ⍝ 1ₓ

⍝ — Reduction of an atom preserves it
+/7   ⍝ 7

⍝ —
1 2 3+10   ⍝ 11 12 13

⍝ —
10-1 2 3   ⍝ 9 8 7

⍝ —
1 2+3 4   ⍝ 4 6

⍝ — Tally of a singleton vector is exact
≢,7   ⍝ 1ₓ

⍝ — An atom has an empty shape vector
ρ7   ⍝ ⍬ₓ

⍝ — Unit extension over an empty vector remains empty
2ₓ+ι0ₓ   ⍝ ⍬ₓ

⍝ —
2×3+4   ⍝ 14.0

⍝ —
(2×3)+4   ⍝ 10.0

⍝ —
10-3-2   ⍝ 9.0

⍝ —
¯2+5   ⍝ 3.0

⍝ —
2×-3+4   ⍝ ¯14.0

⍝ —
2+-3   ⍝ ¯1.0

⍝ —
--2   ⍝ 2.0

⍝ —
8÷4÷2   ⍝ 4.0

⍝ —
+¯2   ⍝ ¯2.0

⍝ —
×¯9   ⍝ ¯1ₓ

⍝ —
×0   ⍝ 0ₓ

⍝ —
×3   ⍝ 1ₓ

⍝ —
÷4   ⍝ 0.25

⍝ —
1.5+.5   ⍝ 2.0

⍝ —
¯.5×2   ⍝ ¯1.0

⍝ —
1E¯2+2e¯2   ⍝ 0.03

⍝ — Unary calls its function monadically with one argument or two, as f⊢ does
[-ᵘ3;10-ᵘ3;10(-⊢)3]   ⍝ ¯3 ¯3 ¯3

⍝ — First retrieves the function that a unit made with ˢ holds
f←↑-ˢ ◇ 2 f 3   ⍝ ¯1.0

⍝ — A parenthesis inside a comment does not affect grouping
(2×3) + 4 ⍝ comment )
10.0

⍝ —
¯0   ⍝ 0.0

⍝ — Comments alone produce no result
⍝ only a comment
{}0

⍝ — Empty input produces no result
   ⍝ {}0

⍝ — Display keeps negative zero
⎕←¯0
¯0
⍝ ⎕: ¯0

⍝ —
⎕←¯2
¯2
⍝ ⎕: ¯2

⍝⍝ Executing binding gate

⍝ — Reduction calls a named dfn through the ordinary function path
add←{α+ω} ◇ add/1 2 3   ⍝ 6

⍝ — A named fork computes sum divided by tally
avg←+/÷≢ ◇ avg2 4 9   ⍝ 5

⍝ — A defined operator invokes its function operand
apply←{⍶ ω} ◇ (-apply)3   ⍝ ¯3

⍝ — A defined operator may instead use an array operand
offset←{⍶+ω} ◇ (2 offset)3   ⍝ 5

⍝ — Names in a dfn resolve at call time, permitting a later definition
inc←{later ω}
later←{1+ω}
inc4   ⍝ 5

⍝ — A caller's local name does not shadow the callee's global binding
x←10
read←{x}
caller←{x←99 ◇ read ω}
caller0   ⍝ 10

⍝ — A named reduction retains its dfn operand
add←{α+ω}
total←add/
total1 2 3   ⍝ 6

⍝ —
{2×ω}3   ⍝ 6

⍝ —
1 0 1#2 4 6   ⍝ 2 6

⍝ — Fork evaluates the right arm before the left arm
f←{⎕←1 ◇ ω}
h←{⎕←2 ◇ ω}
t←f+h
t3
⍝ =>
6
⍝ ⎕: 2\n1

⍝ — A nested dfn can be defined and called within the active outer frame
outer←{inner←{ω} ◇ inner ω} ◇ outer1   ⍝ 1

⍝⍝ Array literals and completeness

⍝ — A trailing semicolon leaves an empty item, which is an error
[42;]
⍝ error: SYNTAX ERROR

⍝ — A leading semicolon leaves an empty item, which is an error
[;42]
⍝ error: SYNTAX ERROR

⍝ — Repeated semicolons leave an empty item, which is an error
[1;;2]
⍝ error: SYNTAX ERROR

⍝ — A line break inside brackets counts as a space
[
1
2
]   ⍝ 1 2

⍝ — Matrix literals pad shorter rows with fill
[1 2◇[3]]   ⍝ 2 2ρ1 2 3 0

⍝ — A one-cell matrix literal retains rank two
[[42]◇]   ⍝ 1 1ρ42

⍝ — Unit rows are rank-0 cells, so they stack into a vector
[1◇2]   ⍝ 1 2

⍝ — Dfn statements and comments do not split the enclosing literal's rows
[
({a←ω+1 ◇ a}2 3) ◇ ⍝ first row
5
]
⍝ =>
2 2ρ3 4 5 0

⍝ — List items evaluate left to right and may refer to earlier assignments
[a←2 a+3]   ⍝ 2 5

⍝ — Semicolon-separated items keep their strands whole
[1 2;3 4]   ⍝ [[1 2] [3 4]]

⍝ — Explicit output exposes list items' left-to-right evaluation order
[⎕←1 ⎕←2]
1 2
⍝ ⎕: 1\n2

⍝⍝ Based values, mapping and selection

⍝ —
⍬⍉3   ⍝ 3

⍝ —
3ˢ+4   ⍝ ⊂7

⍝ —
≢1 2 3   ⍝ 3ₓ

⍝ —
≢¨[1 2 3;4 5]   ⍝ [3 2]ₓ

⍝ —
+/1 2 3   ⍝ 6

⍝ —
{α+ω}/1 2 3   ⍝ 6

⍝ — A one-item reduction returns the item without calling its operand
f←{1÷0} ◇ [f/3;f/⊂3;f/,3;f⌿⊂⊂3;f/⊂2 3]   ⍝ [3 3 3 3ˢ [2 3]]

⍝ —
1 2 3+.×4 5 6   ⍝ 32

⍝ —
{ω}⍤0 [1 2 3]   ⍝ 1 2 3

⍝ —
↑2 3ρι6ₓ   ⍝ [0 1 2]ₓ

⍝ —
1⊃2 3ρι6ₓ   ⍝ [3 4 5]ₓ

⍝ —
1 2⊃2 3ρι6ₓ   ⍝ 5ₓ

⍝ —
2⊃1⊃[10 20;30 40 50]   ⍝ 50

⍝ —
(3 4ρι12ₓ).[0 2;1 3]   ⍝ [1 11]ₓ

⍝ —
↑⍬   ⍝ 0

⍝ —
↑0 3ρ0   ⍝ 0 0 0

⍝ —
a←2 3ρι6ₓ
(1⊃a)←7ₓ 8ₓ 9ₓ
a   ⍝ [0 1 2◇7 8 9]ₓ

⍝ —
a←2 3ρι6ₓ
(1 2⊃a)←9ₓ
a   ⍝ [0 1 2◇3 4 9]ₓ

⍝ —
a←[[1 2] [3 4]]
(1⊃0⊃a)←9
a   ⍝ [[1 9] [3 4]]

⍝ —
a←3
a.[]←4
a   ⍝ 4

⍝ —
v←3 4 ◇ v₀²+v₁²   ⍝ 25

⍝ — A subscript after a space selects from the whole run before it
x←1 2 ◇ [2 3 ₁;x+1 ₁]   ⍝ 3 3

⍝ subscript-coordinates — Spaced subscripts select one coordinate, also inside lists and from call results
a←2 3ρι6 ◇ [a₁ ₂;[a₁ ₂];(+⁝a)₁ ₂]   ⍝ [5 [5] 5]

⍝ subscript-boundaries — Touching digits name one index; parentheses keep nested selections separate
a←ι13 ◇ n←[[0 1 2] [3 4 5]] ◇ [a₁₂;(n₁)₂]   ⍝ 12 5

⍝ subscript-axes — On functions, numeric subscripts are axes, including derived functions and functions in records and lists
m←2 3ρι6
cube←2 3 4 5ρι120
f←⌽
rows←+/₁
ops←["flip":⌽]
fs←[⌽ ⌽]
axes←0 1
make←{["v":ω]}
[⌽₀m ≡ ⌽⍠0⁝m;f₋₁m ≡ f⍠¯1⁝m;rows⁝m ≡ +/⍠1⁝m;(+/₂ ₃)cube ≡ (+/⍠[2 3])cube;ops.flip₁m ≡ (1⍚fs)m;(+/⍠axes₁)m ≡ rows⁝m;make.v₁m ≡ m;((1⍚fs)₀)m ≡ ⌽⍠0⁝m]
⍝ =>
8ρ$t

⍝ subscript-category — Rebinding a name from a function to an array changes axes into selection when a dfn replays
f←⌽
m←2 3ρι6
choose←{f₁}
g←choose 0
r←g m
f←10 20
[r ≡ ⌽⍠1⁝m;20=choose⁝0]
⍝ =>
$t $t

⍝ subscript-exact-name — After a name or an expression in parentheses, ₓ floors the array to exact integers, as ⌊ₓ does
x←3.7 ¯2.5 ◇ [xₓ;(x+0.5)ₓ]   ⍝ [[3 ¯3]ₓ [4 ¯2]ₓ]

⍝ subscript-floor-positions — ι of a count floored by ₓ gives exact positions
n←4.5 ◇ ιnₓ   ⍝ [0 1 2 3]ₓ

⍝ subscript-exact-function — After a function, ₓ floors its results to exact integers, under either kinds
c←"⌊ₓ 3.7 ¯2.5" "⌈ₓ 3.7 ¯2.5" "×ₓ 3.7 ¯2.5 0" "7 ¯7 7.5÷ₓ2" "7ₓ ¯7ₓ÷ₓ2ₓ" "(+/)ₓ 1.5 2.25"
d←⍎¨c
•prefs ["kinds":"static"]
s←⍎¨c
•prefs ["kinds":"dynamic"]
[d s]
⍝ =>
([3 ¯3]ₓ [4 ¯2]ₓ [1 ¯1 0]ₓ [3 ¯4 3]ₓ [3 ¯4]ₓ 3ₓ◇[3 ¯3]ₓ [4 ¯2]ₓ [1 ¯1 0]ₓ [3 ¯4 3]ₓ [3 ¯4]ₓ 3ₓ)

⍝ subscript-exact-errors — Real-to-integer conversion floors and saturates under both kinds: NaN gives 0, and values beyond the int range give its nearest endpoint. Dynamic results use i64; static results use the int width. A non-real complex input is a DOMAIN error.
c←"⌊ₓ $n" "⌊ₓ ∞" "1÷ₓ0" "⌊ₓ 1j2" "⌊ₓ 1e20" "⌊ₓ 1.5 $n ¯∞"
g←{"DOMAIN"::'D' ◇ ⍎ω}
d←g¨c
•prefs ["kinds":"static" "int":64]
s←g¨c
•prefs ["int":32]
t←g¨c
•prefs ["kinds":"dynamic"]
[d s t]
⍝ =>
(0ₓ 9223372036854775807ₓ 9223372036854775807ₓ 'D' 9223372036854775807ₓ [1 0 ¯9223372036854775808]ₓ◇0ₓ 9223372036854775807ₓ 9223372036854775807ₓ 'D' 9223372036854775807ₓ [1 0 ¯9223372036854775808]ₓ◇0ₓ 2147483647ₓ 2147483647ₓ 'D' 2147483647ₓ [1 0 ¯2147483648]ₓ)

⍝ subscript-exact-routes — ⌊ₓ, ⌈ₓ and ÷ₓ compute in one pass and give what ₓ gives on the plain result, as ×ₓ does through it. Integer ÷ floors under both kinds
v←¯3.5 ¯0.5 0 0.5 2.999999999999999 1E15+0.5
b←(1ₓ+2ₓ*60ₓ),¯7ₓ
f←{[(⌊ₓv)≡⊢ₓ⌊v ; (⌈ₓv)≡⊢ₓ⌈v ; (×ₓv)≡⊢ₓ×v ; (v÷ₓ0.1)≡⊢ₓv÷0.1 ; b÷ₓ3ₓ]}
d←f 0
•prefs ["kinds":"static"]
s←f 0
•prefs ["kinds":"dynamic"]
[d s]
⍝ =>
($t $t $t $t [384307168202282325 ¯3]ₓ◇$t $t $t $t [384307168202282325 ¯3]ₓ)

⍝ subscript-exact-integers — ÷ₓ of fixed integers floors the exact quotient and gives an ordinary integer, so `¯32768ₓ₂÷ₓ¯1ₓ₂` is `32768ₓ`. A zero divisor saturates, as `ₓ` does: n÷0ₓ gives the largest integer of n's sign, and 0ₓ÷0ₓ gives 0ₓ
c←"[¯7 7 ¯1 0]ₓ₂÷ₓ[2 ¯2 3 ¯5]ₓ₂" "[¯7 7 ¯1 0]ₓ₄÷ₓ[2 ¯2 3 ¯5]ₓ₄" "[200 255 0]ₓ₁÷ₓ[3 255 7]ₓ₁" "[¯32768 7]ₓ₂÷ₓ¯1ₓ₂" "[¯2147483648 7]ₓ₄÷ₓ[¯1 2]ₓ₄" "[0 4 ¯6]ₓ₂÷ₓ[0 2 4]ₓ₂" "[5 4]ₓ₄÷ₓ[0 2]ₓ₄"
⍎¨c
⍝ =>
[[¯4 ¯4 ¯1 0]ₓ;[¯4 ¯4 ¯1 0]ₓ;[66 1 0]ₓ;[32768 ¯7]ₓ;[2147483648 3]ₓ;[0 2 ¯2]ₓ;[9223372036854775807 2]ₓ]

⍝ subscript-width — After a function, ₕ, ₛ or ₚ makes its results floats of that width. After an array, as after an expression in parentheses, it converts the array, as •float does
x←1.5 ◇ {(•storage ⍎ω).kind}¨"(-)ₛ 3" "xₛ" "(x+1)ₕ" "(2ₓ)ₚ"
"float32" "float32" "float16" "float64"

⍝ subscript-join-names — Between two items, ⱼ, ₑ and ᵣ join them as one term: xⱼy is x+y×0ⱼ1, xₑy is x×10*y and xᵣy is the exact quotient of xₓ by yₓ, also under static kinds
x←3
y←2
•prefs ["kinds":"static"]
s←xᵣy
•prefs ["kinds":"dynamic"]
[xⱼy xₑy xᵣy s]
⍝ =>
[3ⱼ2 300 3ᵣ2 3ᵣ2]

⍝ subscript-join-literal-left — A literal before ⱼ, ₑ or ᵣ gives what the all-literal form gives
n←3 ◇ [2ₑn 1ᵣn 1ⱼn 1ᵣ(n) (1)ᵣn]   ⍝ [2ₑ3 1ᵣ3 1ⱼ3 1ᵣ3 1ᵣ3]

⍝ subscript-join-items — Subscripts and dot paths bind before ⱼ, ₑ or ᵣ joins, the left item takes its superscripts, a superscript after the right item applies to the term, and ₑ joins before ⱼ
v←10 20 30
T←["a":1 "b":2]
x←1
y←2
[v₁ⱼT.b xⱼy² x²ⱼy xⱼyₑ1]
⍝ =>
[20ⱼ2 ¯3ⱼ4 1ⱼ2 1ⱼ20]

⍝ subscript-join-function — ⱼ, ₑ and ᵣ join two arrays, not a function
f←- ◇ fⱼ1
⍝ error: SYNTAX ERROR

⍝ subscript-join-path-function — A dot path to a function is a function there too
m←["f":-] ◇ (m.f)ⱼ1
⍝ error: SYNTAX ERROR

⍝ —
[[1 3] [2 4]]ι⊂1 3   ⍝ 0ₓ

⍝ —
v←10 20 30 ◇ [1⌷v [⊂1]⌷v [,1]⌷v]   ⍝ [20 20ˢ (,20)]

⍝ —
a←[[1 2] [3 4]]
(a₁)₀←9
a   ⍝ [[1 2] [9 4]]

⍝ —
a←[[1 2] [3 4]]
a₁,←5
a   ⍝ [[1 2] [3 4 5]]

⍝ —
a←[[1 2] [3 4]]
a₁←5 6 7
a   ⍝ [[1 2] [5 6 7]]

⍝ — Replace a function array as a whole, then name and call a selected function
fs←[+ ×]
fs←[+ -]
f←fs₁
3 f 2   ⍝ 1

⍝ —
fs←[+ ×]
fs₁←-
f←fs₁
3 f 2   ⍝ 1

⍝ —
1 3ι2   ⍝ 2ₓ

⍝ —
1 3ι⊂2   ⍝ 2ₓ

⍝ —
1 3⍸2   ⍝ 1ₓ

⍝ —
1 3⍸⊂2   ⍝ 1ₓ

⍝ —
2∊1 2 3   ⍝ $t

⍝ —
2ˢ∊1 2 3   ⍝ $t

⍝ —
1 3 (1⍨=⍸) 0 1 2 3 4   ⍝ $f $t $t $f $f

⍝ —
{ω∊1 3}¨ι4ₓ   ⍝ $f $t $f $t

⍝ —
(2 2ρι4ₓ)ι2 3   ⍝ 1ₓ

⍝ —
1 3ι⍬   ⍝ ⍬ₓ

⍝ —
[⌽2 ⍉⊂2 ⍬↑2 ⍬↓⊂2]   ⍝ [2 2ˢ 2 2ˢ]

⍝ —
2⍷2   ⍝ $t

⍝⍝ Seeded reduction

⍝ — A reduction seed is the final right argument
10-/1 2 3   ⍝ ¯8

⍝ — Each matrix lane starts with the same reduction seed
10+/2 3ρι6ₓ   ⍝ 13 22

⍝ — Rank pairs each row with its own seed
10 20 (+/⍤0 1) 2 3ρι6ₓ   ⍝ 13 32

⍝ — Empty reduction returns the whole seed without calling the operand
[[1 2] [3 4]]{1÷0}/⍬   ⍝ [[1 2] [3 4]]

⍝ — Seeded reduction follows a nested path
tree←[[10 20] [30 [40 50]]] ◇ tree⊃/⌽1 1 0   ⍝ 40

⍝ — A scalar seed remains distinct from an atom
10ˢ+/1 2 3   ⍝ ⊂16

⍝ — Whole-seed scan follows a path and retains its intermediate arrays
[[10 20] [30 40]] ⊃⍨\ 0 1   ⍝ [[10 20] 20]

⍝ sized-seed-wide — Native and dfn folds promote through the same wide seed
s←0ₓ₈ ◇ v←[200 200 200]ₓ₁ ◇ [s+/v;s{α+ω}/v]   ⍝ [600 600]ₓ₈

⍝ sized-seed-kind — The total retains its fixed type for later arithmetic
v←[200 200 200]ₓ₁ ◇ (0ₓ₂+/v)+32767ₓ   ⍝ ¯32169ₓ₂

⍝ sized-seed-ordinary — Ordinary array items make a seeded total ordinary
v←0ₓ₈+/[200 200 200]ₓ ◇ [(•storage v).kind;v]   ⍝ ["integer";600ₓ]

⍝ sized-seed-narrow — A narrower seed does not narrow the input
0ₓ₁+/[200 200 200]ₓ₈   ⍝ 600ₓ₈

⍝ sized-sum-ordinary — Removing fixedness gives ordinary integer arithmetic
v←[200 200 200]ₓ₁ ◇ +/vₓ   ⍝ 600ₓ

⍝ sized-lone-lane — A lane of one item keeps the fixed integer kind that longer lanes' division computes
v←÷/[2 1]ρ[5 4]ₓ₁ ◇ [(•storage v).kind;v]   ⍝ ["uint8";[5 4]ₓ₁]

⍝ sized-index — Group a fixed conversion before indexing its result
v←1 2 3 ◇ (vₓ₁)₂   ⍝ 3ₓ₁

⍝ sized-width — The complete subscript digit run must name a supported byte width
3ₓ₁₆
⍝ error: SYNTAX ERROR

⍝ sized-arithmetic — Fixed widths promote, wrap, and remain visible after arithmetic
[(•storage 255ₓ₁+1ₓ).kind;255ₓ₁+(1ₓ+0ₓ);1ₓ₁+2ₓ₂]   ⍝ ["uint8";0ₓ₁;3ₓ₂]

⍝ sized-literal-operations — Literal and bound powers and increment preserve the fixed width
a←16ₓ₁ ◇ [16ₓ₁²;a²;≥255ₓ₁]   ⍝ [0 0 0]ₓ₁

⍝ sized-negative-power — Integer `*` with a negative exponent floors at every width, as integer `÷` does
2ₓ₂*¯1ₓ₂   ⍝ 0ₓ₂

⍝ sized-comparison-values — Comparisons use values without requiring a weak integer to fit
v←[200 100]ₓ₁ ◇ [v<300ₓ;v=¯1ₓ;200ₓ₁<300ₓ]   ⍝ [$t $t;$f $f;$t]

⍝ sized-weak — A weak literal widens a fixed type only as far as its value needs
[1ₓ₁+256ₓ ; 1ₓ₂+32768ₓ ; 1ₓ₄+2147483648ₓ]   ⍝ [257ₓ₂ 32769ₓ₄ 2147483649ₓ₈]

⍝ sized-weak-routes — A weak literal takes the same type beside a fixed atom as beside a fixed array
[1ₓ+3ₓ₁ ; 1ₓ+[3]ₓ₁ ; 300ₓ+3ₓ₁ ; 300ₓ+[3]ₓ₁]   ⍝ [4ₓ₁ [4]ₓ₁ 303ₓ₂ [303]ₓ₂]

⍝ sized-construction — The widest fixed item determines the vector's type in either order
[(•storage [0ₓ₁ 256ₓ 0ₓ₈]).kind;(•storage [0ₓ₈ 256ₓ 0ₓ₁]).kind;(•storage [256ₓ 0ₓ₁ 0ₓ₈]).kind]   ⍝ ["int64";"int64";"int64"]

⍝ sized-array — Ordinary integer arrays retain ordinary arithmetic
v←0ₓ₁+[256ₓ] ◇ [(•storage v).kind;v]   ⍝ ["integer";[256]ₓ]

⍝ sized-array-exact — A large ordinary integer array keeps exact arithmetic
0ₓ₈+[9007199254740993ₓ]   ⍝ [9007199254740993]ₓ

⍝ sized-bool — Boolean arrays promote into the fixed type
v←255ₓ₁+[$t $f] ◇ [(•storage v).kind;v]   ⍝ ["uint8";[0 255]ₓ₁]

⍝ sized-fold-scan — Native reductions and scans retain the selected width
v←[200 200]ₓ₁ ◇ [(•storage +/v).kind;+/v;+\v]   ⍝ ["uint8";144ₓ₁;[200 144]ₓ₁]

⍝ sized-unfix — Removing fixedness leaves the original array unchanged
v←[200 200]ₓ₁ ◇ u←vₓ ◇ [(•storage v).kind;(•storage u).kind;+/u]   ⍝ ["uint8";"integer";400ₓ]

⍝ sized-modify — Modified assignment wraps fixed values, promotes widths and honors strong ordinary operands
a←[255]ₓ₁
a₀+←1ₓ
b←[255]ₓ₁
b₀+←↑[0]ₓ
c←[255]ₓ₁
c₀+←1ₓ₂
[(•storage a).kind;a;(•storage b).kind;b;(•storage c).kind;c]   ⍝ ["uint8";[0]ₓ₁;"integer";[255]ₓ;"int16";[256]ₓ₂]

⍝ sized-divide — Integer division floors at the fixed width
[(•storage 4ₓ₁÷2ₓ₁).kind;7ₓ₁÷2ₓ₁]   ⍝ ["uint8";3ₓ₁]

⍝ sized-structure — Extraction, fill and heterogeneous construction retain fixed widths
[(•storage ↑[1 2]ₓ₄).kind;(•storage 1↑[]ₓ₄).kind;(•storage (1ₓ₁,'a')₀).kind]   ⍝ ["int32";"int32";"uint8"]

⍝ sized-grade — Mixed fixed, ordinary and floating values use the numeric order
⍋[3ₓ₁ 1ₓ 2.5]   ⍝ [1 2 0]ₓ

⍝ sized-empty — Ordinary operands determine the same empty result kind in either order
[(•storage ([]ₓ₁+[]ₓ)).kind;(•storage ([]ₓ+[]ₓ₁)).kind]   ⍝ ["integer";"integer"]

⍝ sized-empty-types — Empty calls retain the normal integer or floating result kind
v←[]ₓ₁ ◇ [(•storage ⌊v).kind;(•storage v÷1ₓ).kind;(•storage v+1ₓ).kind]   ⍝ ["uint8";"uint8";"uint8"]

⍝ sized-inner — Ring products wrap, but Boolean-product counts remain ordinary
r←[200 200]ₓ₁+.×[200 200]ₓ₁ ◇ [(•storage r).kind;r;(300ρ1ₓ₁)+.=(300ρ1ₓ₁)]   ⍝ ["uint8";128ₓ₁;300ₓ]

⍝ sized-inner-matrices — Matrix products of fixed integers wrap as repeated + and × do, at the wider operand's width, even where the exact sums pass 64 bits
p←{(α+.×ω)≡α{+/α×ω}⍤1⍤1 2⍉ω}
a←(5 5ρ37ₓ×ι25ₓ)ₓ₁
b←(5 5ρ¯911ₓ×ι25ₓ)ₓ₂
c←(6 6ρ2000000000ₓ+ι36ₓ)ₓ₄
[a p a;a p b;c p c;(•storage a+.×b).kind]
⍝ =>
[$t;$t;$t;"int16"]

⍝ sized-inner-widened — A matrix product of conversions of narrower arrays to wider fixed integers, or of f16 arrays to f32, gives what it gives on stored copies of them, which `0ₓ+` makes
w←{(α+.×ω)≡(0ₓ+α)+.×0ₓ+ω}
u←(30 30ρ37ₓ×ι900ₓ)ₓ₁
s←(30 30ρ30000ₓ-67ₓ×ι900ₓ)ₓ₂
h←16•float 30 30ρ0.01×ι900
[(uₓ₄) w uₓ₄;(uₓ₂) w uₓ₂;(sₓ₄) w sₓ₄;(32•float h) w 32•float h;(•storage (uₓ₄)+.×uₓ₄).kind]
⍝ =>
[$t;$t;$t;$t;"int32"]

⍝ sized-inner-ordinary — Ordinary array items keep inner products ordinary
v←[3 3]ₓ₈ ◇ r←[200 200]ₓ₁+.∧vₓ ◇ [(•storage r).kind;r]   ⍝ ["integer";1200ₓ]

⍝ boolean-product-counts — A sum over any function of Booleans counts, as `+/` of the function's results does. `p` and `q` hold the rows and columns that each item of the product pairs
b←[1 0 1◇1 1 0◇0 0 0]=1 ◇ c←[1 1◇0 1◇1 0]=1
p←b.[3 2ρ0 0 1 1 2 2;∞] ◇ q←(⍉c).[3 2ρ0 1;∞]
(b+.∧c)≡[2 1◇1 2◇0 0]ₓ   ⍝ $t
[(b+.∧c)≡+/p∧q ; (b+.∨c)≡+/p∨q ; (b+.⊼c)≡+/p⊼q ; (b+.⊽c)≡+/p⊽q ; (b+.=c)≡+/p=q ; (b+.≠c)≡+/p≠q ; (b+.<c)≡+/p<q ; (b+.≤c)≡+/p≤q ; (b+.>c)≡+/p>q ; (b+.≥c)≡+/p≥q ; (b+.⌊c)≡+/p⌊q ; (b+.⌈c)≡+/p⌈q ; (b+.×c)≡+/p×q]   ⍝ 13ρ$t
x←b.[0;∞] ◇ y←c.[∞;0] ◇ [(x+.∧y)≡+/x∧y ; (x+.⌊y)≡+/x⌊y ; (x+.∨y)≡+/x∨y]   ⍝ 3ρ$t

⍝ sized-each — Direct, Each and Rank-zero calls use the same strong array items
a←255ₓ₁ ◇ b←[1 256]ₓ ◇ [(a+b)≡a+¨b;(a+b)≡a(+⍤0)b;(•storage a+↑b).kind;a+b]   ⍝ [$t;$t;"integer";[256 511]ₓ]

⍝ sized-domain — Nonnumeric atoms cannot be converted to fixed integers
'a'ₓ₁
⍝ error: DOMAIN ERROR

⍝ sized-bounded — Results that can't exceed a fixed argument keep its width
[ι3ₓ₁;↦3ₓ₁;5ₓ₁↦2ₓ₁;⨸12ₓ₁;<[3 1 2]ₓ₁;(2 2ₓ)ₓ₁⊤3ₓ₁]   ⍝ [[0 1 2]ₓ₁;[1 2 3]ₓ₁;[5 4 3 2]ₓ₁;[2 2 3]ₓ₁;[1 2 3]ₓ₁;[1 1]ₓ₁]

⍝ sized-random — Roll and deal draw fixed integers below a fixed bound
[(•storage ¿[3 3]ₓ₁).kind;(•storage 2ₓ¿5ₓ₁).kind]   ⍝ ["uint8";"uint8"]

⍝ sized-ring — Decode, polynomial evaluation, the determinant and the permanent wrap at the fixed width, as repeated + and × do
b←(9ρ1ₓ)ₓ₁ ◇ m←(2 2ρ[16 0 0 16]ₓ)ₓ₁ ◇ [2ₓ⊥b;⊥b;([0 0 1]ₓ)ₓ₁⌻16ₓ₁;-.×m;+.×m]   ⍝ [255 255 0 0 0]ₓ₁

⍝ sized-overflow — gcd, lcm and binomial coefficients wrap at the fixed width where a result doesn't fit, on numbers and arrays alike, as + and × do
[200ₓ₁∧199ₓ₁ ; [200 3]ₓ₁∧[199 4]ₓ₁ ; ¯32768ₓ₂∨0ₓ₂ ; 100ₓ₁!200ₓ₁]   ⍝ [120ₓ₁ [120 12]ₓ₁ ¯32768ₓ₂ 104ₓ₁]

⍝ sized-no-kernel — A function with no kernel at the fixed width gives what static kinds give at that width
[(•storage ○[1]ₓ₁).kind;!6ₓ₁]   ⍝ ["complex64";208ₓ₁]

⍝ sized-join — Catenation, union and appends give a weak integer the fixed width, widened as far as its value needs, while an item of a bracket literal is strong
u←[0 1]ₓ₁
x←u
x,←9ₓ
y←u
y,←300ₓ
[u,9ₓ;9ₓ⍪u;u∪9ₓ;x;u,300ₓ;u∪300ₓ;y;(•storage ⊃[u;9ₓ]).kind;(•storage (9ₓ∪u)).kind]
⍝ =>
[[0 1 9]ₓ₁;[9 0 1]ₓ₁;[0 1 9]ₓ₁;[0 1 9]ₓ₁;[0 1 300]ₓ₂;[0 1 300]ₓ₂;[0 1 300]ₓ₂;"integer";"integer"]

⍝ sized-join-weak — Joining widens a fixed type for a weak literal
[0 1]ₓ₁,¯1ₓ   ⍝ [0 1 ¯1]ₓ₂

⍝ sized-fold-is-its-calls — A fold by `*` of fixed-width integers wraps at each call, as the dyadic calls do
*/[2 4 4]ₓ₁   ⍝ 1ₓ₁

⍝ power-fold-widens — Folds and scans by `*` of ordinary integers widen as the dyadic calls do
[*/[4 4]ₓ ; */[300 2]ₓ ; */[2 4 4]ₓ ; *\[300 2]ₓ ; *\[2 4 4]ₓ]   ⍝ [256ₓ 90000ₓ 0ₓ [300 90000]ₓ [2 16 65536]ₓ]

⍝ sized-write-weak — A weak integer widens the fixed array when written
x←[0 1]ₓ₁ ◇ x₀←300ₓ ◇ [(•storage x).kind;x]   ⍝ ["int16";[300 1]ₓ₂]

⍝ sized-approximate — Matrix division, polar, Lambert W, the inverses of `π`, `×⍨` and `∨`, and the derivatives of `!` and `π` give fixed integers floats, or complex numbers with parts, of the width their division gives, on atoms, arrays and empty arrays alike
[(•storage ⌹(2 2ρ[2 1 1 3]ₓ)ₓ₁).kind;(•storage ⌹(2 2ρ[2 1 1 3]ₓ)ₓ₈).kind;(•storage ∧[3 4]ₓ₁).kind;(•storage {2ₓ₁!ω}∂5ₓ₁).kind;(•storage {2ₓ₁!ω}∂[5 6]ₓ₁).kind;(•storage (×↢*)⁻ 3ₓ₂).kind;(•storage (×↢*)⁻ [3]ₓ₂).kind;(•storage (×↢*)⁻ 0ρ3ₓ₂).kind;(•storage {!ω}∂3ₓ₁).kind;(•storage {πω}∂3ₓ₁).kind;(•storage π⁻ 3ₓ₁).kind;(•storage ×⍨⁻ 9ₓ₁).kind;(•storage ∨⁻[1 2]ₓ₁).kind]
⍝ =>
["float32";"float64";"float32";"float32";"float32";"float32";"float32";"float32";"float32";"float32";"float32";"float32";"complex64"]

⍝ sized-roll-zero — A roll of fixed integers gives integers, so a bound of 0, which rolls a float, is a DOMAIN error
¿[0 3]ₓ₁
⍝ error: DOMAIN ERROR

⍝⍝ Axis-key dictionaries and assignment

⍝ axis-dictionary — One string names a whole array; atomic selection returns that stored array
T←"price" "qty":[1 2 3;4 5 6]
[≢T;ρT;0⊃T;"qty"⌷T;ρ"qty"⌷T;ι₀T]
⍝ =>
[2ₓ;[2]ₓ;1 2 3;4 5 6;[3]ₓ;"price" "qty"]

⍝ axis-function-value — Stored functions keep their predicates
T←["sign":{ω<0?¯1;1}] ◇ T.sign¨¯2 3   ⍝ ¯1 1

⍝ axis-empty — Empty labelled axes retain their key lists
T←⍬:⍬ ◇ [≢T;ρι₀T;T≡⍬;T≡T;2ρT]
[0ₓ;[0]ₓ;$t;$t;0 0]

⍝ axis-duplicate — Labels are unique within an axis
"aa" "aa":1 2
⍝ error: DOMAIN ERROR

⍝ axis-length — Key lists match axis lengths
"aa" "bb" "cc":2 3ρι6ₓ
⍝ error: LENGTH ERROR

⍝ axis-key-type — Keys are strings, or a position's own number to leave that position unnamed
["aa" 1:3 4;"b":5]   ⍝ ["aa":3 4 "b":5]

⍝ —
"aa" 1:3 4   ⍝ ["aa":3 4]

⍝ —
0 1:3 4   ⍝ 3 4

⍝ —
1 0:3 4
⍝ error: DOMAIN ERROR

⍝ axis-pick-batch — Picking one key at a time may repeat extracted values
T←"price" "qty":[1 2 3;4 5 6]
[{ω⊃T}¨"qty" "price";{ω⊃T}¨"price" "price"]
⍝ =>
[[4 5 6;1 2 3] [1 2 3;1 2 3]]

⍝ axis-nested — Nested lookups use axis-local names
T←["name":"Ann" "addr":"city":"Paris" "items":[["name":"pen"] ["name":"ink"]]]
["city"⊃"addr"⊃T "name"⊃1⊃"items"⊃T T.addr.city]
⍝ =>
"Paris" "ink" "Paris"

⍝ axis-selection-repeat — Repeating a keyed position drops the selected axis's keys
[["aa" "aa"]]⌷"aa" "bb":1 2   ⍝ 1 1

⍝ axis-missing — Reading a missing key reads the fill, as a position outside the axis does
"missing"⌷"aa":1   ⍝ 0

⍝ axis-assignment-alignment — Keyed RHS aligns to selection and ignores extra keys [mixed]
T←"price" "qty":[1 2 3;4 5 6]
T.[["price" "qty"]]←"qty" "extra" "price":7 9 8
T   ⍝ "price" "qty":8 7

⍝ axis-assignment-position — Unkeyed RHS assigns by position
T←"price" "qty":[1 2 3;4 5 6]
T.[["qty" "price"]]←[10 20;30]
T   ⍝ "price" "qty":[30;10 20]

⍝ axis-assignment-scalar — Unit selection replaces a value; vector selection aligns its retained axis
T←"aa" "bb":1 2
T.["aa"]←"bb" "aa":8 9
T.["bb"]+←10
T   ⍝ ["aa":["bb":8 "aa":9] "bb":12]

⍝ axis-assignment-singleton — A one-position vector selection aligns the RHS by key
T←"aa" "bb":1 2
T.[,⊂"aa"]←"bb" "aa":8 9
T   ⍝ "aa" "bb":9 2

⍝ axis-assignment-missing — Every selected key must occur in a keyed replacement
T←"aa" "bb":1 2 ◇ T.[["aa" "bb"]]←"aa":5
⍝ error: INDEX ERROR

⍝ axis-assignment-repeat — An assignment that selects a keyed position twice writes there, keeping one of its values
T←"aa" "bb":1 2 ◇ T.[[0 0]]←5 6 ◇ [T.aa∊5 6 ; T.bb]   ⍝ [$t 2]

⍝ axis-nested-write — Pick and dot replace stored values without changing other copies
T←["n":1 "addr":"city":"Paris"]
("n"⊃T)←5
T.n+←1
("city"⊃"addr"⊃T)←"Rome"
U←T
U.addr.city←"Oslo"
[T U.addr.city]
⍝ =>
[["n":6 "addr":"city":"Rome"] "Oslo"]

⍝ axis-nested-index-write — Dot indexing after a dotted value updates inside it
T←"v":1 2 3
T.v.[1]←9
T.v.[2]+←1
T   ⍝ "v":1 9 4

⍝ axis-dot-insert — Plain dot and Pick updates append to keyed vectors
T←⍬:⍬
T.a←1
("b"⊃T)←"c":2
T.b.d←3
T   ⍝ ["a":1 "b":["c":2 "d":3]]

⍝ axis-modified-missing — Modified assignment at a missing key appends it from the fill, as `x←x f y` does
T←"a":1 ◇ T.b+←2 ◇ T   ⍝ ["a":1 "b":2]

⍝ axis-path-create — Plain assignment through a dot path or a Pick path creates missing records
T←"n":1
T.style.color←"red"
T.style.width←2
T.a.b.c←3
["a" "b" "d"]⊃T ←4
["p" "q"]⊃T ←5
T
⍝ =>
["n":1 "style":["color":"red" "width":2] "a":["b":["c":3 "d":4]] "p":["q":5]]

⍝ axis-path-nonrecord — A path cannot descend into a value that is not a record
T←"a":1 ◇ T.a.y←2
⍝ error: RANK ERROR

⍝ axis-bracket-insert — New names append in selector order, including keyed RHS alignment
T←"aa":1
T.["bb"]←2
T.[["cc" "aa" "dd"]]←30 10 40
U←⍬:⍬
U.[["xx" "yy"]]←"yy" "xx":2 1
[T U]
⍝ =>
[("aa" "bb" "cc" "dd":10 2 30 40) ("xx" "yy":1 2)]

⍝ axis-nested-bracket-insert — Append within a dotted container
T←"addr":"city":"Paris"
T.addr.["zip"]←"75"
T   ⍝ ["addr":["city":"Paris" "zip":"75"]]

⍝ axis-modified-bracket-missing — Modified assignment to a missing key appends it, holding `f` of the fill
T←"aa":1 ◇ T.["bb"]+←2 ◇ T   ⍝ ["aa":1 "bb":2]

⍝ axis-numeric-no-insert — Out-of-range numeric coordinates do not append: the write skips them
T←"aa":1 ◇ T₁←5 ◇ T   ⍝ ["aa":1]

⍝ axis-new-repeat — An assignment that names a new key twice appends it once, keeping one of its values
T←"aa":1 ◇ T.[["zz" "zz"]]←1 2 ◇ [≢T ; T.zz∊1 2]   ⍝ [2ₓ ; $t]

⍝ axis-rename — Reattach edited axis selectors to rename keys
T←"price" "qty":1 2
K←ι₀T
K₀←"cost"
K:T   ⍝ "cost" "qty":1 2

⍝ axis-nested-agreement — Nested keyed values align their own axes
("p":"xx" "yy":1 2)+("p":"yy":10)   ⍝ "p":"xx" "yy":1 12

⍝ axis-nested-broadcast — Enclosure broadcasts within each stored array
T←"price" "qty":[1 2 3;4 5 6]
[T+⊂10 20 30;10×T;+/T;+/¨T;≢¨T]
⍝ =>
[("price" "qty":[11 22 33;14 25 36]);("price" "qty":[10 20 30;40 50 60]);5 7 9;("price" "qty":6 15);("price" "qty":[3 3]ₓ)]

⍝ axis-filter — Filtering and ordering retain the selected labels
Q←"aa" "bb" "cc":10 20 5
[1 0 1#Q;1⌽Q;1↓Q;¯1↑Q;[⍋Q]⌷Q;[[2 0]]⌷Q]
⍝ =>
[("aa" "cc":10 5) ("bb" "cc" "aa":20 5 10) ("bb" "cc":20 5) ("cc":5) ("cc" "aa" "bb":5 10 20) ("cc" "aa":5 10)]

⍝ axis-overtake — Padding a keyed axis leaves the new positions unnamed
3↑"aa" "bb":1 2   ⍝ ["aa":1 "bb":2 0]

⍝ axis-expand — Expand leaves inserted positions unnamed
1 0 1#⁻("aa" "bb":1 2)   ⍝ ["aa":1 0 "bb":2]

⍝ axis-scan — Scan retains labels along its accumulated axis
+\("aa" "bb" "cc":1 2 3)   ⍝ "aa" "bb" "cc":1 3 6

⍝ axis-cat-duplicate — Catenate does not merge duplicate labels
("aa" "bb":1 2),("bb" "cc":20 30)
⍝ error: DOMAIN ERROR

⍝ axis-cat-plain — An unkeyed part of a joined axis leaves its positions unnamed
("aa" "bb":1 2),5   ⍝ ["aa":1 "bb":2 5]

⍝ axis-each — Each receives stored values and aligns outer axes
T←"price" "qty":[1 2 3;4 5 6]
[1⌷¨T ("aa" "bb":1 2){[α ω]}¨("bb":3)]
⍝ =>
[("price" "qty":2 5) ("aa" "bb":[1 0;2 3])]

⍝ axis-match-position — Match ignores labelled-axis order; positional access observes it
A←"aa" "bb":1 2
B←"bb" "aa":2 1
[A≡B A₀≡B₀]   ⍝ $t $f

⍝ axis-sets — Set operations compare values, retaining selected labels
A←"aa" "bb":1 2
B←"aa" "bb" "cc":1 9 3
[A∊B;("xx":9)∊B;A∩B;A~B;A∪("cc":3);∪"aa" "bb" "cc":1 1 2]
⍝ =>
[("aa" "bb":[$t $f]) ("xx":$t) ("aa":1) ("bb":2) ("aa" "bb" "cc":1 2 3) ("aa" "cc":1 2)]

⍝ axis-search-cells — Frame names return positions. Keyed cells match by key in any order, and an unkeyed cell matches them by position
M←["alice" "bob";"price" "qty"]:[10 2◇20 4]
[Mι"bob"⌷M;Mι⌽"bob"⌷M;Mι20 4]
⍝ =>
"bob" "bob" "bob"

⍝ axis-set-rank — Set functions compare major cells at any rank, so a keyed matrix's union with itself is the matrix
M←"aa" "bb":2 2ρι4ₓ ◇ M∪M   ⍝ "aa" "bb":2 2ρι4ₓ

⍝⍝ Libraries

⍝ — Signed 8-bit integers
[int:]←•load "lib/numeric.bpl"
8 int 0 127 128 255   ⍝ 0 127 ¯128 ¯1

⍝ — Normal random array shape
[NormRand:]←•load "lib/numeric.bpl"
ρNormRand2 3   ⍝ [2 3]ₓ

⍝ — Phinary decoding
[phinary:]←•load "lib/numeric.bpl"
1e¯12>|42-phinary"10100010.00100001"   ⍝ $t

⍝ — Associative scan along the last axis
[ascana:]←•load "lib/array.bpl"
+ascana [1 2 3◇4 5 6]   ⍝ [1 3 6◇4 9 15]

⍝ — Associative scan of a vector of strings
[ascan:]←•load "lib/array.bpl"
,ascan "ab" "cd" "ef"   ⍝ "ab" "abcd" "abcdef"

⍝ — Unwrap line breaks
[unwrap:]←•load "lib/string.bpl"
unwrap "abc",(•ucs 10),"def"   ⍝ "abc def"

⍝ — Parent-first traversal
[trav:]←•load "lib/tree.bpl"
t←[1 [2 ,4 ,5] ,3]
⍬{α,↑ω}trav{1↓ω}t   ⍝ 1 2 4 5 3

⍝ — Children-first traversal
[ravt:]←•load "lib/tree.bpl"
t←[1 [2 ,4 ,5] ,3]
⍬{α,↑ω}ravt{1↓ω}t   ⍝ 4 5 2 3 1

⍝⍝ CSV

⍝ — Headers key compact, independently inferred columns
nl←•ucs 10 ◇ •csv "price,qty",nl,"10.5,2",nl,"20.0,4"
["price":10.5 20;"qty":[2 4]ₓ]

⍝ — Inference is per column; numeric-looking text stays text in a mixed column
nl←•ucs 10 ◇ •csv "id,note",nl,"001,001",nl,"002,no"
["id":1 2;"note":"001" "no"]ₓ

⍝ — A text type preserves identifiers, including quoted numeric fields
src←"id,n", (•ucs 10), """00123"",5"
["types":["id":""]] •csv src
⍝ =>
["id":,⊂"00123" "n":,5ₓ]

⍝ — Empty numeric cells become NaN. Entirely empty columns are text
nl←•ucs 10 ◇ •csv "a,b,c",nl,"1,1.5,",nl,",,"
["a":[1 $n] "b":[1.5 $n] "c":["" ""]]

⍝ — Custom markers and fill, with types given by position
nl←•ucs 10
src←"a,b",nl,"NA,NA",nl,"3,yes"
["missing":"NA" "fill":¯1ₓ "types":[0ₓ ""]] •csv src
⍝ =>
"a" "b":[¯1 3;"" "yes"]ₓ

⍝ — A fill takes its column's type wherever it keeps its value there. One that doesn't makes the column floats
nl←•ucs 10 ◇ t←"a,b",nl,"1,x",nl,",y",nl,"3,z"
[(["fill":0]•csv t).a ; (["fill":0.5]•csv t).a]
⍝ =>
[[1 0 3]ₓ ; 1 0.5 3]

⍝ csv-column-fills — Integer fills preserve integer columns, per-column fills override them, and floats keep NaN. The same sentinels write as missing cells
nl←•ucs 10 ◇ src←"id,count,price,note",nl,"1,2,1.0,x",nl,",,,"
opts←["ifill":0 "fills":["id":¯1 "note":"unknown"]]
T←opts•csv src ◇ encoded←opts•csv⁻T ◇ [T.id;T.count;T.price;T.note;(opts•csv encoded)≡T]
⍝ =>
[[1 ¯1]ₓ;[2 0]ₓ;1 $n;"x" "unknown";$t]

⍝ csv-fill-defaults — ifill overrides the general numeric fill only in integer columns
nl←•ucs 10 ◇ T←["fill":9 "ifill":0 "types":["f":0]]•csv "i,f",nl,"2,2",nl,"," ◇ [T.i;T.f]   ⍝ [[2 0]ₓ;2 9]

⍝ csv-empty-fills — An all-missing column remains text unless types declares it integer
nl←•ucs 10 ◇ ["ifill":0 "types":["b":0ₓ]]•csv "a,b",nl,",",nl,","   ⍝ ["a":["" ""] "b":[0 0]ₓ]

⍝ csv-ordered-fills — Headerless fills use column order, as types does
nl←•ucs 10 ◇ ["header":$f "ifill":7 "fills":[0 "unknown"]]•csv "1,x",nl,","   ⍝ [[1 0]ₓ;"x" "unknown"]

⍝ csv-numeric-fill — A text fill cannot change numeric inference
["missing":"NA" "fills":["a":"missing"]]•csv 'a',(•ucs 10),'1',(•ucs 10),"NA"
⍝ error: DOMAIN ERROR

⍝ csv-text-fill — A numeric fill cannot change text inference
["fills":["a":0]]•csv 'a',(•ucs 10),'x'
⍝ error: DOMAIN ERROR

⍝ csv-integer-fill — ifill must be whole
["ifill":0.5]•csv 'a',(•ucs 10),'1'
⍝ error: DOMAIN ERROR

⍝ csv-boolean-fill — Boolean types do not use the integer fill
["ifill":0 "types":["a":$f]]•csv "a,b",(•ucs 10),"1,2",(•ucs 10),",3"
⍝ error: DOMAIN ERROR

⍝ — In •json, a fill of 0 or 1 beside Booleans is a Boolean. Any other fill makes the array floats
[["fill":0]•json "[true,null]" ; ["fill":2]•json "[true,null]"]
[$t $f ; 1 2]

⍝ — A typed array whose items keep their own kinds converts item by item
(["types":["x":0ₓ]]•json "{""x"":[true,2]}").x   ⍝ [1 2]ₓ

⍝ — The types option gives each column it names the type of a number. Each value, and the fill at a missing cell, keeps itself in that type
nl←•ucs 10 ◇ T←["types":["id":0ₓ₈ "p":0ₛ "f":$f] "fill":0]•csv "id,p,f",nl,"3000000000,1.5,1",nl,",2,0" ◇ [T.id ; (•storage T.p).kind ; T.f]
⍝ =>
[[3000000000 0]ₓ₈ ; "float32" ; $t $f]

⍝ — In •json, every array that a field named in types holds takes its type, at any depth
J←["types":["a":0ₓ₁]]•json "{""a"":[1,2],""b"":{""a"":[3]}}" ◇ [J.a ; J.b.a]   ⍝ [[1 2]ₓ₁ ; [3]ₓ₁]

⍝ — A value that doesn't keep itself in the type that types gives its column is a DOMAIN error
["types":["a":0ₓ₁]]•csv 'a',(•ucs 10),"300"
⍝ error: DOMAIN ERROR

⍝ — Under the default NaN fill, a column that types makes integer can't hold a missing cell
["types":["a":0ₓ₈]]•csv "a,b",(•ucs 10),"1,2",(•ucs 10),",3"
⍝ error: DOMAIN ERROR

⍝ — A types entry that names no column is a DOMAIN error
["types":["zz":0ₓ₈]]•csv 'a',(•ucs 10),'1'
⍝ error: DOMAIN ERROR

⍝ — Headerless input and locale-specific numeric spelling
nl←•ucs 10
src←"1.234,5;2",nl,"2.000;3"
["header":0 "separator":';' "decimal":',' "thousands":'.'] •csv src
⍝ =>
[1234.5 2000;[2 3]ₓ]

⍝ — Quoting, doubled quotes, embedded newline and Unicode
nl←•ucs 10
•csv "note",nl,"""a,b""",nl,"""say """"hi""""""",nl,"""λ",nl,"😀"""
⍝ =>
"note":["a,b" "say ""hi""" 'λ',(•ucs 10),'😀']

⍝ — Whitespace is preserved unless trimming is requested
nl←•ucs 10
src←'n',nl," 2 "
[•csv src;("trim":1) •csv src]
⍝ =>
[("n":,⊂" 2 ") ("n":,2ₓ)]

⍝ — Empty input
•csv ""   ⍝ 0ρ⊂""

⍝ — Header-only input retains empty columns
•csv "a,b"   ⍝ "a" "b":[0ρ⊂"";0ρ⊂""]

⍝ — An integer beyond i64 reads as its nearest float
•csv 'n',(•ucs 10),"9223372036854775808"
"n":,9.223372036854776ₑ18

⍝ — Float promotion must not round large exact integers
•csv 'n',(•ucs 10),"9007199254740993",(•ucs 10),"1.5"
"n":9007199254740993ₓ 1.5

⍝ — Export and import retain numeric domains, strings and headers
T←["price":10.5 20;"qty":[2 4]ₓ;"note":"a,b" "say ""hi"""]
•csv •csv⁻ T
⍝ =>
["price":10.5 20;"qty":[2 4]ₓ;"note":"a,b" "say ""hi"""]

⍝ — Export uses CSV minus signs and no exact suffix
•csv⁻ "n":[¯2 3]ₓ   ⍝ 'n',(•ucs 10),"-2",(•ucs 10),'3',•ucs 10

⍝ — Infinity remains a number unless fill is explicitly configured
T←"n":1ₓ ∞ ◇ [•csv⁻ T;("fill":∞) •csv⁻ T]
['n',(•ucs 10),'1',(•ucs 10),"inf",•ucs 10;'n',(•ucs 10),'1',(•ucs 10),"""""",•ucs 10]

⍝ — Export dialect and CRLF
T←"n":,1234.5
["separator":';' "decimal":',' "thousands":'.' "eol":(•ucs 13 10)] •csv⁻ T
⍝ =>
'n',(•ucs 13 10),"1.234,5",•ucs 13 10

⍝ — Duplicate headers
•csv "a,a"
⍝ error: DOMAIN ERROR

⍝ — Inconsistent record width
•csv "a,b",(•ucs 10),'1'
⍝ error: LENGTH ERROR

⍝ — A column that types makes numeric rejects invalid nonmissing text
["types":["a":0]] •csv 'a',(•ucs 10),"no"
⍝ error: DOMAIN ERROR

⍝ — A vector of types needs one for each column, in order
["types":[""]] •csv "a,b"
⍝ error: LENGTH ERROR

⍝ — Unknown option
("seperator":';') •csv "a,b"
⍝ error: DOMAIN ERROR

⍝ — Export requires equal-length column vectors
•csv⁻ "a" "b":[1 2;,3]
⍝ error: LENGTH ERROR

⍝ — Export rejects nested cells
•csv⁻ "a":,⊂1 2
⍝ error: DOMAIN ERROR

⍝ — Quote-free export errors when a field needs quoting
("quote":"") •csv⁻ "a":,⊂"x,y"
⍝ error: DOMAIN ERROR

⍝ — Escape characters round-trip inside quoted text
T←"note":,⊂"a\b""c"
opts←["escapechar":'\' "doublequote":0]
csv←opts •csv⁻ T
opts •csv csv   ⍝ "note":,⊂"a\b""c"

⍝⍝ JSON

⍝ — JSON objects become keyed vectors; arrays retain nesting and integer exactness
•json "{""name"":""Ann"",""values"":[1,2.5,[3,4]]}"
["name":"Ann" "values":[1ₓ 2.5 [3 4]ₓ]]

⍝ — A vector of JSON texts gives a vector of values
•json ["1" "[2]"]   ⍝ [1ₓ [2]ₓ]

⍝ — Beside null, which defaults to NaN, Booleans read as the floats 1 and 0
•json "[true,false,null]"   ⍝ 1 0 $n

⍝ — Explicit null fill works recursively in both directions
fill←"fill":¯1ₓ
fill •json⁻ fill •json "{""x"":[null,2]}"
⍝ =>
"{""x"":[null,2]}"

⍝ — Import reads an integer beyond i64 as its nearest float, beside float syntax
•json "[9223372036854775809,1.0,1e2]"
9.223372036854776ₑ18 1 100

⍝ — Large exact integers export without rounding
•json⁻ 9223372036854775808ᵣ   ⍝ "9223372036854775808"

⍝ — JSON true and false read as Booleans and write back unchanged
•json⁻ •json "[true,false]"   ⍝ "[true,false]"

⍝ — Empty objects, arrays and strings retain their distinct meanings
•json⁻ •json "[{},[],""""]"   ⍝ "[{},[],""""]"

⍝ — JSON strings remain strings, including one-character strings
•json⁻ •json "[""a"","""",[""b"",""c""]]"
"[""a"","""",[""b"",""c""]]"

⍝ — Ordinary matrices export as nested JSON arrays
•json⁻ [1 2◇3 4]ₓ   ⍝ "[[1,2],[3,4]]"

⍝ — Keyed axes export as object levels
•json⁻ "row":"col" "val":[1 2]ₓ
"{""row"":{""col"":1,""val"":2}}"

⍝ — Unkeyed scalar arrays export their contents
•json⁻ ⊂2ₓ   ⍝ "2"

⍝ — Duplicate object members follow the JSON library's last-value rule
•json "{""name"":1,""name"":2}"   ⍝ "name":2ₓ

⍝ — Malformed JSON gives a located error
•json "[1 2]"
⍝ error: DOMAIN ERROR

⍝ — Out-of-range float input reads as an infinity, not as a missing value
•json "1e999"   ⍝ ∞

⍝ — JSON5 adds comments, trailing commas, single quotes, unquoted keys, hexadecimal numbers and Infinity
•json "{a: [1, 0x1F,], b: 'x', c: -Infinity}  // done"   ⍝ ["a":[1 31]ₓ "b":"x" "c":¯∞]

⍝ — JSON5's NaN reads as NaN, not as a missing value
•json "[1, NaN]"   ⍝ [1 $n]

⍝ — Infinity requires explicit fill on export
•json⁻ ∞
⍝ error: DOMAIN ERROR

⍝ — Rationals that aren't whole have no JSON number representation
•json⁻ 1r3
⍝ error: DOMAIN ERROR

⍝ — Complex values have no JSON number representation
•json⁻ 1j2
⍝ error: DOMAIN ERROR

⍝ — Functions have no JSON representation
•json⁻ [+ -]
⍝ error: DOMAIN ERROR

⍝ — LZW repeated-code expansion and capped dictionary
[packZ:]←•load "lib/dyalog.bpl"
[0 packZ packZ "aaaaaa";0 packZ 1 packZ "abababab"]
⍝ =>
"aaaaaa" "abababab"

⍝ — LZW dictionary
[packZ:]←•load "lib/dyalog.bpl" ◇ ¯3 packZ "aba"
["a "◇"b "◇"ab"◇"ba"]

⍝ — LZW alphabet exceeds code width
[packZ:]←•load "lib/dyalog.bpl" ◇ 1 packZ "abc"
⍝ error: DOMAIN ERROR

⍝ — Absolute-year calendar layout
[cal:]←•load "lib/dyalog.bpl" ◇ ρcal2025
[33 66]ₓ

⍝ — Unification substitutes repeated variables on either side
[unify:]←•load "lib/dyalog.bpl"
"xy" unify ['f' 3 'y';'f' 'x' 'x']
⍝ =>
'f' 3 3

⍝ — Unification rejects cyclic substitution
[unify:]←•load "lib/dyalog.bpl" ◇ 'x' unify ['x';'f' 'x']
⍝ error: DOMAIN ERROR

⍝ — Unification rejects distinct constants
[unify:]←•load "lib/dyalog.bpl" ◇ 'x' unify ['f' 1;'f' 2]
⍝ error: DOMAIN ERROR

⍝ — Unification rejects different term shapes
[unify:]←•load "lib/dyalog.bpl" ◇ 'x' unify ['f' 1;'f' 1 2]
⍝ error: LENGTH ERROR

⍝ — Repeating rational carry and fractional normalization
[ratsum:]←•load "lib/dyalog.bpl"
rs←"0123456789"ratsum
["<0|0|3>"rs"<0|0|6>" "<0|0.5|0>"rs"<0|0.5|0>"]
⍝ =>
"<0|1|0>" "<0|1|0>"

⍝ — Repeating rational negation and binary carry
[ratsum:]←•load "lib/dyalog.bpl"
[("0123456789"ratsum)"<0|1|0>" "<0|1|0>"("01"ratsum)"<0|1|0>"]
⍝ =>
"<9|9|0>" "<0|10|0>"

⍝ — Repeating rational invalid input
[ratsum:]←•load "lib/dyalog.bpl"
"<0|1|0>"("0123456789"ratsum)"<0||0>"
⍝ =>
⍝ error: DOMAIN ERROR

⍝ — Append a field through a record selected by dot indexing
rows←[("aa":1) ("bb":2)]
rows.[1].cc←3
rows   ⍝ [["aa":1] ["bb":2 "cc":3]]

⍝⍝ Name inspection

⍝ — Name classes follow lexical bindings, including operators
x←7
f←+
op←¨
fold←/
•nc "x" "f" "op" "fold" "absent" "bad name"
⍝ =>
[2 3 4 4 0 ¯1]ₓ

⍝ — A glyph and a system name both name a function, and an unknown system name is undefined
•nc "+" "•json" "•bogus"   ⍝ [3 3 0]ₓ

⍝ — Each row of a character matrix is one name, as each string of an array of strings is
•nc ["•c"◇"•r"]   ⍝ [3 3]ₓ

⍝ — Name lists are sorted, filtered by prefix and class
zeta←1
mean←{+/ω}
member←+
"me" •nl 3   ⍝ "mean" "member"

⍝ — The nearest binding determines the visible class
x←1
f←{x←+ ◇ local←2 ◇ [•nc "x";•nl 2]}
f0   ⍝ [3ₓ;,⊂"local"]

⍝ — Expunging a local reveals its outer binding; handles retain definitions
x←1
f←{x←2 ◇ erased←•ex "x" ◇ x}
kept←f
•ex "f"
kept0   ⍝ 1

⍝ — Erasure is idempotent and protects implicit/system names
x←1 ◇ •ex "x" "x" "bad name" "$a" "ω"
[1 1 0 0 0]ₓ

⍝ — Source retains the definition, while derived functions use APL display
f←{ω+1}
plus←+
•src "f" "plus"   ⍝ "{ω+1}" "+"

⍝ — Batch inspection retains its frame and its empty result type
[ρ•nc ["aa" "bb"◇"cc" "dd"];•nc 0ρ⊂"";•src 0ρ⊂""]
[[2 2]ₓ ⍬ₓ 0ρ⊂""]

⍝ — Inspection maps over names at any depth
•nc ["a" ["b" "c"]]   ⍝ [0ₓ [0 0]ₓ]

⍝ — An empty list of names gives an empty result
•nc ⍬   ⍝ ⍬ₓ

⍝ — Values have no function source
x←1 ◇ •src "x"
⍝ error: DOMAIN ERROR

⍝ — Undefined source is a value error
•src "absent"
⍝ error: VALUE ERROR

⍝ — Listing rejects unsupported classes
•nl 9
⍝ error: DOMAIN ERROR

⍝⍝ Numeric text input

⍝ — Validity and values; minus is accepted without evaluating expressions
•vfi "12 nope -3 1.5 1+2"
[[1 0 1 1 0]ₓ;12 0 ¯3 1.5 0]

⍝ — Preserve numeric domains, signed exponents, fractions and complex components
•vfi "+2 3ₓ -4ₓ 1r3 -2r-3 1e-2 1j-2 ∞ -∞"
[9ρ1ₓ;2 3ₓ ¯4ₓ 1r3 2r3 0.01 1j¯2 ∞ ¯∞]

⍝ — An invalid field's zero takes the other values' type where it keeps its value there
•vfi "2ₓ nope"   ⍝ [[1 0]ₓ;[2 0]ₓ]

⍝ — Invalid fractions, malformed numbers and code remain invalid fields. The text NaN is a valid number, as Rust reads it
•vfi "1r0 1x2 . NaN ⎕←7"
[[0 0 0 1 0]ₓ [0 0 0 $n 0]]

⍝ — Explicit separators retain empty fields as valid zero
",;" •vfi ",3.9;2.4,,76,"
[6ρ1ₓ;0 3.9 2.4 0 76 0]

⍝ — Explicit separators trim whitespace but do not split on it
'◇' •vfi "1 ◇ 2 3 ◇ 4 "
[[1 0 1]ₓ;1 0 4]

⍝ — Default whitespace splitting and empty result domains
[•vfi ' ';•vfi "";•vfi '2',(•ucs 9 10),'3']
[[⍬ₓ 0ρ0] [⍬ₓ 0ρ0] [[1 1]ₓ;2 3]]

⍝ — Empty separator list treats its input as one field
"" •vfi "1 2"
[[0]ₓ ,0]

⍝ — Numeric arrays are not text
•vfi 1 2
⍝ error: DOMAIN ERROR

⍝⍝ Timing

⍝ — •time t gives the seconds since t, for each item
t←•time 0 ◇ [0≤•time t;ρ•time 2 3ρt;(•storage •time t).kind]   ⍝ [$t;[2 3]ₓ;"float64"]

⍝ — F •time x gives each function's fastest time per call, in the shape and keys of F [unfused]
T←["sum":+/] •time ι10ₓ
[0≤T.sum;(•storage T).kind;ρ ([1 0]ρ[+/]) •time ι10ₓ;ρ ⍬ •time 1]
⍝ =>
[$t "float64" [1 0]ₓ [0]ₓ]

⍝ time-pending — `F •time x` computes each result in full, the items that a pending result defers included
v←¿1000000ρ0 ◇ ↑5<1E6×[{ω×2}]•time v   ⍝ $t

⍝ — The left argument holds functions
1 2 •time 3
⍝ error: DOMAIN ERROR

⍝⍝ Dates

⍝ — •time 0 is the current moment, in seconds since the Unix epoch
1714990830<•time 0   ⍝ $t

⍝ — •date reads RFC 3339, a date and time with no offset, and a date alone
•date "2024-05-06T10:20:30+02:00" "1970-01-01T00:00:01.5" "1970-01-02"   ⍝ 1714983630 1.5 86400

⍝ — •date⁻ writes each moment's fields, which •date reads back
R←•date⁻ 0 1714990830
[R.year;R.weekday;R.iso_week;•date R]
⍝ =>
[[1970 2024]ₓ;[4 1]ₓ;[1 19]ₓ;0 1714990830]

⍝ — A pattern reads and writes text, and a locale names months and days
["pattern":"%A %e %B" "locale":"de_DE"] •date⁻ 1714990830   ⍝ "Montag  6 Mai"

⍝ — A pattern also reads text
"%d/%m/%Y" •date "06/05/2024"   ⍝ 1714953600

⍝ — The zone option places text with no offset
["zone":3600] •date "2024-05-06T10:20:30"   ⍝ 1714987230

⍝ — Under a bound pattern, a moment changes in its own text
(86400+)@("%Y-%m-%d"↣•date) "2024-12-31"   ⍝ "2025-01-01"

⍝ — Text that no pattern matches
•date "May 6"
⍝ error: DOMAIN ERROR

⍝ — A record needs a year
•date ["month":5]
⍝ error: DOMAIN ERROR

⍝⍝ Paths and the filesystem

⍝ — •path splits paths into parts, and •path⁻ joins them
P←•path "a/b.tsv" "c" ◇ [P.parent;P.extension;•path⁻ P]   ⍝ [["a" ""];["tsv" ""];"a/b.tsv" "c"]

⍝ — The absolute option joins a relative path to the working directory
(["absolute":1] •path "a/b").parent≡•path⁻ ["parent":(•host "cwd") "stem":"a"]   ⍝ $t

⍝ — •readdir lists a directory, its subdirectories with recurse, and entries that match a glob
•mkdir testpath,"/s"
(testpath,"/a.txt") •nput "hi"
(testpath,"/s/b.txt") •copy testpath,"/a.txt"
[(•readdir testpath).name (["recurse":1] •readdir testpath).name (["recurse":1 "glob":"*.txt"] •readdir testpath).name]
⍝ =>
[["a.txt" "s"] ["a.txt" "s" "b.txt"] ["a.txt"]]

⍝ — •metadata describes each path, including a missing one
testpath •nput "hello"
M←•metadata testpath (testpath,"x")
[M.kind M.len M.readable M.target]
⍝ =>
[["file" "none"] [5 0]ₓ [$t $f] ["" ""]]

⍝ — •copy copies a directory with everything in it
•mkdir testpath,"/s"
(testpath,"/s/b") •nput "x"
(testpath,"/t") •copy testpath,"/s"
(•readdir testpath,"/t").name   ⍝ ["b"]

⍝ — •rename moves an entry, and •remove removes it
d←•mkdir testpath
(d,"/a") •nput "x"
(d,"/b") •rename d,"/a"
n←(•readdir d).name
•remove d,"/b"
[n ≢(•readdir d).path]   ⍝ [["b"];0ₓ]

⍝ — A unique directory stays until removed, and recurse removes a directory's contents
u←["unique":1] •mkdir testpath
k←(•metadata u).kind
["recurse":1] •remove testpath
[k (•metadata testpath).kind]
⍝ =>
[["dir"] ["none"]]

⍝ — A unique directory's name starts with the prefix option
u←["unique":1 "prefix":"run"] •mkdir testpath
"run"≡3↑(•path u).name   ⍝ $t

⍝ — The prefix option needs unique
["prefix":"run"] •mkdir testpath
⍝ error: DOMAIN ERROR

⍝ — Removing a directory that isn't empty needs recurse
•mkdir testpath,"/s" ◇ •remove testpath
⍝ error: IO ERROR

⍝⍝ Standard input

⍝ — Reference sessions have no standard input, so reading ⎕ or •nget "-" is an error
⎕
⍝ error: IO ERROR

⍝ —
•nget "-"
⍝ error: IO ERROR

⍝⍝ Constants and data

⍝ — A free name in an operator's operand is data, so each call reads its current value
k←2
f←{(k↣×)ω}
a←f 1 2
k←3
[a ; f 1 2]   ⍝ [2 4 ; 3 6]

⍝ — A dfn operator gives each literal operand its own result, in any order of calls
ap←{⍶ ω} ◇ [(2↣×) ap 1 2 ; (3↣×) ap 1 2 ; (2↣×) ap 1 2]
[2 4 ; 3 6 ; 2 4]

⍝ — A count that a free name holds is read at each call, beside a literal count
n←3
a←{ω×2}⍣n⁝1
n←4
[a ; {ω×2}⍣n⁝1 ; {ω×2}⍣3⁝1]   ⍝ 8 16 8

⍝ — An axis given as an argument applies to its own call
s←{+/⍠α⁝ω}
m←[2 3]ρι6
[0 s m ; 1 s m ; 0 s m]
⍝ =>
[3 5 7 ; 3 12 ; 3 5 7]

⍝ — A dfn reads the current scalar argument on each call
f←{ω+α}
v←1.5 2.5
e←•explain "[1 f v ; 2 f v ; 3 f v]"
e.value
⍝ =>
[2.5 3.5 ; 3.5 4.5 ; 4.5 5.5]

⍝ — A count taken from a length stays correct when a dfn runs again at another length, then at the first
f←{((≢ω)-1)↑ω}
[f 1 2 3 ; f 1 2 3 4 5 ; f 1 2 3]
⍝ =>
[1 2 ; 1 2 3 4 ; 1 2]

⍝ — ∂ of a dfn whose count comes from a length gives correct gradients at two lengths
g←{+/(((≢ω)-1)↑ω)×2}
[g∂1 2 3 ; g∂1 2 3 4 5]
⍝ =>
[2 2 0 ; 2 2 2 2 0]

⍝ — A map whose cells give results of lengths that depend on their values stays correct when a dfn runs again at another length, then at the first
h←{+/¨{ιω}¨ω}
[h [1 2 3]ₓ ; h [1 2 3 4 5]ₓ ; h [1 2 3]ₓ]
⍝ =>
[[0 1 3]ₓ ; [0 1 3 6 10]ₓ ; [0 1 3]ₓ]

⍝ scalar-fold-cells — A fold of one atom applies its seed once; Each and AD keep that cell boundary
[+/2;1+/2;1-/2;2×/2;+/¨2 3;+\¨2 3;{+/ω}∂2;{+/+/¨[ω ω]}∂2]   ⍝ [2;3;1;4;2 3;2 3;1;2]

⍝⍝ Recording numeric checks

⍝ agenda:checked-refill — Checked cases stay compact when cached arguments change between lengths in one class; an unpicked integer division or indexed read must not run
f←{(0≤)⍚[1ₓ÷ ⊢] ω} ◇ g←{(0≤)⍚[{5⊃ω} ⊢] ω} ◇ x←¯1ₓ-ι10ₓ
[f x ; fι3ₓ ; g x ; gι3ₓ]   ⍝ [10ρ¯1ₓ ; ι3ₓ ; 10ρ¯6ₓ ; ι3ₓ]

⍝ product:tensor-leading — Inner product contracts the first axis of a higher-rank right argument, not its final matrix cell
m←2 3 4ρι24ₓ ◇ [1 2]ₓ+.×m   ⍝ [24 27 30 33◇36 39 42 45◇48 51 54 57]ₓ

⍝ agenda:unpicked-shape — A speculative whole-array shape error must not run a case that no cell picks
f←1 2 3+ ◇ (0<)⍚[⊢ f]¯1 ¯2   ⍝ ¯1 ¯2

⍝ — The actual compacted call still checks the shape of a picked case
f←1 2 3+ ◇ (0<)⍚[⊢ f]¯1 2 3
⍝ error: LENGTH ERROR

⍝ whole-cell-native-match — Match retains cell shape and tolerance when a recording is refilled at a different cell length
f←{{ω≡2 3}⍤1 ω} ◇ [f [0 1◇2 3];f [0 1 2◇2 3 4]]   ⍝ [$f $t;$f $f]

⍝ whole-cell-native-match-layout — Match keeps keyed alignment, empty prototypes and character cells
a←["a":1 "b":2◇"a":3 "b":4] ◇ [{ω≡["b":2 "a":1]}⍤1 a;{ω≡0ρ0}⍤1 (2 0ρ0);{ω≡"ab"}⍤1 ["ab"◇"ac"]]   ⍝ [$t $f;$t $t;$t $f]

⍝ weak-infinity-exact — Bare infinity bounds preserve exact numbers and exact array kinds
hi←∞ ◇ lo←¯∞ ◇ [3ₓ⌊hi;lo⌈1ᵣ3]   ⍝ [3ₓ;1ᵣ3]

⍝ weak-infinity-arrays — Broadcasting a symbolic bound does not promote exact cells
v←[1 2 3]ₓ ◇ [v⌊∞;¯∞⌈v;v<∞;∞>v;(∞⌈v)⌊3ₓ]   ⍝ [[1 2 3]ₓ;[1 2 3]ₓ;[$t $t $t];[$t $t $t];[3 3 3]]

⍝ weak-infinity-replay — Formal inputs distinguish symbolic bounds, floats and integers in the existing kind key
f←{3ₓ⌊ω} ◇ [f∞;f 4ₛ;f¯∞;f 2ₓ]   ⍝ [3ₓ;3ₛ;¯∞;2ₓ]

⍝ weak-infinity-unbounded — A finite rational stays below infinity even beyond every native float
n←10ᵣ*400ₓ ◇ [n<∞;n=∞;∞≤n;¯∞<-n]   ⍝ [$t $f $f $t]

⍝ weak-infinity-select — Neither order-only selection converts a huge exact operand
[∞⌊10ᵣ*400ₓ;¯∞⌈1ᵣ3]   ⍝ [10ᵣ*400ₓ;1ᵣ3]

⍝ weak-infinity-float — Explicit float conversion and computed IEEE infinity still promote
[3ₓ⌊∞ₛ;3ₓ⌊*1000;3ₓ⌊∞ₐ;(∞⌈1ₓ₁)⌊3ₓ]   ⍝ [3ₛ;3;3;3]

⍝ weak-infinity-half — A call that computes 16-bit floats in 32 bits reads a bound as a bound, on numbers as on arrays
•prefs ["float":16]
r←[3ₓ⌊∞;[3 4]ₓ⌊∞;[3ₓ [4ₓ 5ₓ]]⌊∞]
•prefs ["float":64]
r
⍝ =>
[3ₓ [3 4]ₓ [3ₓ [4 5]ₓ]]

⍝ weak-infinity-static — Static calls preserve exact arrays and their ordinary empty prototypes
•prefs ["kinds":"static"] ◇ f←{ω⌊∞} ◇ [f[1 2]ₓ;f(0ρ0ₓ)]   ⍝ [[1 2]ₓ;0ρ0ₓ]

⍝ whole-cell-native-gather-ad — A framed native gather and its transpose share the same selection relationship
i←[2 0]ₓ ◇ f←{+/i{α⊃ω}⁰ ¹ω}
g←{a←ω ◇ +/{[ω 1ₓ]⌷a}¨[0 0]ₓ}
[f∂[1 2 3◇4 5 6];g∂[1 2◇3 4]]   ⍝ [[0 0 1◇1 0 0];[0 2◇0 0]]

⍝ modified-repeat-generic — Each call sees the previous result at its target, in target order
x←1 2 3 ◇ calls←⍬ ◇ f←{calls,←α ◇ α+ω}
x.[[1 1 0]]f←10 20 30
[x;calls]   ⍝ [31 32 3;2 12 1]

⍝ modified-fill-generic — Fill positions and empty selections do not call the modifier
x←1 2 ◇ calls←⍬ ◇ f←{calls,←α ◇ α+ω}
(4↑x)f←1 ◇ (0↑x)f←1
[x;calls]   ⍝ [2 3;1 2]

⍝ modified-nested-repeat — Repeated selections preserve the enclosing array
x←[1 2;3 4 5] ◇ x.[[0 0]]{α+ω+0}←1 ◇ x   ⍝ [3 4;3 4 5]

⍝ modified-alias-repeat — Equal shared children are distinct write targets
c←1 2
x←[c c]
x.[[0 0]]{α+ω+0}←1
[x;c]
⍝ =>
[[3 4;1 2];1 2]

⍝ modified-whole-child — A whole selected child receives one call and may change shape
a←[1 2;3 4 5] ◇ (↑a){α,ω}←6 ◇ a   ⍝ [1 2 6;3 4 5]


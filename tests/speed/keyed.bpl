⍝⍝ setup
side←256 size 32
n←side×side
v←¿nρ0
w←¿nρ0
m←[side side]ρv
rka←•literal⁻¨ιn
rkb←•literal⁻¨ιn
ra←rka:v
rb←rkb:w
f←"svd"•decompose m
h←"eigen"•decompose m+⍉m
⍝⍝ copies
⍝ Arithmetic on two keyed vectors whose keys are equal but were built separately, as the same 65,536 texts made twice.
⍝ Expected: 14 copies: 1.5 for the addition, as `v+w`, and 12.5 to compare the two key vectors on every call. Each pair of names takes two reads through pointers and a `memcmp` call. Comparing such short names item by item took 52% more instructions.
⍝ On 30 October 2026 `ra+2×ra`, whose operands share one key object, cost 1.62 on macOS.
⍝ Fresh calls compare ordered key labels. Pending execution retains the resulting maps; key unions are not cached.
ra+rb
⍝⍝: 28	25	33	instructions macos 58.717 linux 42.47	allocated macos 8.096 linux 8.096

⍝ `"svd"•decompose⁻ f` costs a 256×256 product plus four passes. On CI it measured 90.5 when `m+.×m` measured 79.6. Its expected cost used to take the product from rustymath's `linalg::PlusTimes`, 21 copies on Linux, a figure that basedpl's single-threaded product doesn't reach.
"svd"•decompose⁻ f
⍝⍝: 26	85	160	instructions macos 35.999 linux 106.351	allocated macos 32.058 linux 48.308

⍝⍝⍝ held macos 76.5: about a third of its macOS time is our own code, building vectors and rustymath's LU (`profile`, 29 October 2026)
"eigen"•decompose⁻ h
⍝⍝: 81	240	390	instructions macos 138.5 linux 344.501	allocated macos 75.37 linux 130.776


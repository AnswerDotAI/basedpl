# `•glyphs`: Glyph catalogue

`•glyphs ⍬` returns a record with two fields:

- `symbols`: one record per named glyph. Each has the `glyph`, its `name` and `kind`, its `monad` and `dyad` names, `monad_rank` and `dyad_ranks`, its simplified and traditional `hanzi`, and its [keyboard](../keyboard.md) `shortcut`. In a shortcut, `" h"` means Alt-h and `" o c"` means Alt-o then c.
- `bar`: the language bar in button order, as in the [playground](../playground.md). Each button has a `glyph` and an ordered list of `choices`. Tapping the button inserts its glyph if the list is empty, or opens its menu otherwise. For example, `⇄` opens the arrows menu with `←` first. A choice can insert several characters, such as `⁻³`.

Editors can read the catalogue once. To get it as JSON, use `•json⁻•glyphs ⍬`.

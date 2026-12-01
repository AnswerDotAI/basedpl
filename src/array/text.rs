//! Text forms of values: `⍕` formatting, and source text that reads back.

use super::*;
use crate::transform::Plain;
use rustymath::buffer::View;

/// Text as a double-quoted string literal.
pub(crate) fn quoted(text: &str) -> String { format!("\"{}\"", text.replace('"', "\"\"")) }

fn excerpt(len: usize, limit: usize, edges: usize) -> impl Iterator<Item = Option<usize>> {
    let tail = edges.min(limit / 2);
    let (head, end) = if len > limit { (limit - tail, len - tail) } else { (len, len) };
    (0..head).map(Some).chain((head < end).then_some(None)).chain((end..len).map(Some))
}

/// Whether `test` holds for a character of source text outside brackets, parentheses, braces and quotes.
fn outside(text: &str, test: impl Fn(char) -> bool) -> bool {
    let (mut depth, mut chars) = (0, text.chars());
    while let Some(c) = chars.next() {
        match c {
            '[' | '(' | '{' => depth += 1,
            ']' | ')' | '}' => depth -= 1,
            // A string ends at a quote that isn't doubled.
            '"' => {
                while let Some(c) = chars.next() {
                    if c != '"' { continue; }
                    if chars.clone().next() != Some('"') { break; }
                    chars.next();
                }
            }
            // A character literal is one character between quotes, which may itself be a quote or a space.
            '\'' => { chars.nth(1); }
            c if depth == 0 && test(c) => return true,
            _ => (),
        }
    }
    false
}

/// Whether source text has a space or a `:` outside brackets, parentheses, braces and quotes.
fn needs_group(text: &str) -> bool { outside(text, |c| matches!(crate::symbols::canonical(c), ' ' | ':')) }

impl Value {
    /// `⍕`'s text for this value. Numbers show their kind's markers where `el.marks` is set, as monadic `⍕` shows them.
    pub(crate) fn formatted(&self, el: Elide) -> Result<Self, ErrorKind> {
        if self.is_unit() {
            if let Value::Function(f) = self.at(0) { let text = f.to_string(); return Self::characters([text.chars().count()], text.chars().collect()); }
        }
        let el = el.items_of(self);
        // A keyed array formats as its display text, so its keys stay visible.
        let keyed = self.has_keys();
        if !keyed && matches!(self.prototype(), Value::Character(_)) && self.elements().all(|e| matches!(e, Value::Character(_))) { return Ok(self.clone()); }
        let numeric = matches!(self.prototype(), Value::Number(_)) && self.all_numbers();
        if !numeric && !keyed { return self.formatted_cells(el); }
        let (shape, text) = if !keyed && self.shape().len() > 1 {
            // One line per row, without blank lines between planes, as the result keeps the leading axes. Numbers that share a marked kind write each matrix as a bracketed literal with one mark.
            let rank = self.shape().len();
            let (width, rows) = crate::display::table(self, el, false);
            let lines = match self.mark(el) {
                Some(m) => crate::display::bracketed(rows, &self.shape()[..rank - 1], 1, m), None => rows.into_iter().flat_map(|(_, lines)| lines).collect()
            };
            let width = lines.iter().map(|line| line.chars().count()).max().unwrap_or(width);
            let mut shape = self.shape().to_vec();
            *shape.last_mut().unwrap() = width;
            (shape, lines.iter().map(|line| format!("{line:<width$}")).collect())
        } else if el.marks && !keyed && self.len() >= 2 && self.mark(el).is_some() {
            // A vector whose numbers share a marked kind writes as it displays, with one mark after its brackets.
            let text = self.source(el);
            (vec![text.chars().count()], text)
        } else if !keyed {
            // Other numbers join with spaces, whatever form the value displays in.
            use fmt::Write;
            let mut text = String::new();
            for (i, e) in self.elements().enumerate() {
                if i > 0 { text.push(' '); }
                let Value::Number(n) = e else { unreachable!("every item is a number") };
                let n = el.shown_number(&n);
                if el.marks { write!(text, "{n}") } else { write!(text, "{n:#}") }.unwrap();
            }
            (vec![text.chars().count()], text)
        } else {
            let text = crate::display::plain(self, el);
            let lines: Vec<_> = text.split('\n').collect();
            if lines.len() == 1 { (vec![text.chars().count()], text) } else {
                let width = lines.iter().map(|s| s.chars().count()).max().unwrap();
                let joined = lines.iter().map(|s| format!("{s}{}", " ".repeat(width - s.chars().count()))).collect();
                (vec![lines.len(), width], joined)
            }
        };
        generated_len(&shape)?;
        let mut chars = Vec::with_capacity(text.chars().count());
        chars.extend(text.chars());
        Self::characters(shape, chars)
    }

    fn formatted_cells(&self, el: Elide) -> Result<Self, ErrorKind> {
        use crate::display::{Cell, Style, grid};
        if self.is_empty() { return Self::empty([0], Value::Character(char::FILL)); }
        let rank = self.shape().len();
        let columns = self.shape().last().copied().unwrap_or(1);
        let (mut size, mut matrix, mut rows) = (0, rank > 1, Vec::new());
        for start in (0..self.len()).step_by(columns) {
            let mut cells = Vec::with_capacity(columns);
            for item in self.items(start..start + columns) {
                let text = item.clone().formatted(el)?;
                size += text.len();
                generated_len(&[size])?;
                matrix |= text.shape().len() > 1;
                cells.push(Cell::formatted(text.formatted_rows()?, &item));
            }
            rows.push((0, cells));
        }
        let (width, rows) = grid(columns, rows, Style::PerColumn);
        // Each matrix of cells is one plane of lines. A higher rank keeps its leading axes, and every plane is as tall as the tallest.
        let planes: Vec<Vec<String>> = rows.chunks(if rank > 2 { self.shape()[rank - 2] } else { rows.len() }).map(<[_]>::concat).collect();
        let height = planes.iter().map(Vec::len).max().unwrap();
        let shape = if rank > 2 { [&self.shape()[..rank - 2], &[height, width]].concat() } else if matrix { vec![height, width] } else { vec![width] };
        let mut chars = Vec::with_capacity(generated_len(&shape)?);
        for plane in planes {
            chars.extend(plane.iter().flat_map(|line| line.chars()));
            chars.extend(std::iter::repeat_n(' ', (height - plane.len()) * width));
        }
        Self::characters(shape, chars)
    }

    /// The rows of a character array, with a blank row before each one that starts a new plane.
    fn formatted_rows(&self) -> Result<Vec<Vec<char>>, ErrorKind> {
        let columns = self.shape().last().copied().unwrap_or(1);
        generated_len(&[self.shape().iter().rev().skip(1).product(), columns.max(1)])?;
        let char_at = |i| match self.at(i) { Value::Character(c) => c, _ => unreachable!("a formatted array holds characters") };
        let mut lines = Vec::new();
        for (breaks, _, spots) in crate::display::rows(self.shape(), None, None) {
            lines.extend(std::iter::repeat_n(vec![' '; columns], breaks));
            lines.push(spots.iter().map(|spot| match *spot { crate::display::Spot::At(i) => char_at(i), crate::display::Spot::Gap(c) => c }).collect());
        }
        Ok(lines)
    }

    /// Source text that reads back as the value. Strings are quoted, and arrays use bracket notation.
    pub fn literal(&self) -> String { self.source(Elide::NONE) }

    /// Whether the value is a function or an operator, or holds one at any depth, including as an empty array's prototype.
    pub(crate) fn holds_function(&self) -> bool {
        match self {
            Self::Function(_) | Self::Operator(_) => true,
            Self::Array(_) => match self.as_items() {
                Items::Values(items) => items.iter().any(Self::holds_function) || (items.is_empty() && self.prototype().holds_function()), _ => false
            },
            _ => false,
        }
    }

    /// Source text for the value, with large arrays elided as `el` says. Elided text doesn't read back.
    pub(crate) fn source(&self, el: Elide) -> String {
        match self.displayed() {
            Plain::Number(n) => el.number(n),
            Plain::Character(c) if c.is_control() => format!("{}ucs {}", el.notation.glyph("•"), c as u32),
            Plain::Character(c) => format!("'{c}'"),
            Plain::Function(f) => {
                let text = f.text(el, &mut 1000);
                // A native that a factory made, such as a generator's `roll` or a `•canvas` drawing function, has no spelling that reads back.
                if f.system_function().is_some_and(|s| s.entry.is_none()) { return format!("⟨{text}⟩"); }
                if text.contains(' ') { format!("({text})") } else { text }
            }
            Plain::Operator(op) => { let text = op.text(el); if text.contains(' ') { format!("({text})") } else { text } }
            Plain::Array(_) => {
                let el = el.items_of(self);
                if self.shows_names(el) { return self.named_literal(el); }
                let edges = if self.shape().len() == 1 { el.last(self.shape()) } else { el.edges(self.shape()) };
                if self.is_string(el.display) { return quoted(&self.elided_text(el)); }
                if let Some(s) = crate::keyed::name(self) {
                    return format!(
                        "{}{}ucs {}", el.notation.glyph(","), el.notation.glyph("•"), s.chars().map(|c| (c as u32).to_string()).collect::<Vec<_>>().join(" ")
                    );
                }
                if self.is_empty() && !self.has_keys() { return self.empty_literal(el); }
                let mark = self.mark(el);
                match self.shape().len() {
                    0 => Self::enclosed_literal(&self.at(0), el),
                    1 if let Some(m) = mark => format!("[{}]{m}", self.bracket_items(Self::unmarked_item, el, edges)), 1 => self.vector_literal(el, edges),
                    _ if self.has_keys() => self.keyed_literal(el),
                    _ if let Some(m) = mark => format!("{}{m}", self.block_literal(Self::unmarked_item, el, edges)),
                    _ => self.block_literal(Self::item, el, edges)
                }
            }
        }
    }

    /// The items display shows of a vector, with `None` for the gap that `edges` leaves.
    fn shown(&self, edges: Option<usize>) -> impl Iterator<Item = Option<Value>> + '_ { positions(self.len(), edges).map(|i| i.map(|i| self.at(i))) }

    /// A string preview, counting multiline text in lines and each shown line in characters.
    pub(crate) fn elided_text(&self, el: Elide) -> String {
        let text = crate::keyed::name(self).expect("a character vector");
        let lines: Vec<_> = text.split('\n').collect();
        let multiline = lines.len() > 1;
        let columns = el.columns.min(if multiline { usize::MAX } else { el.limit });
        excerpt(lines.len(), if multiline { el.limit } else { usize::MAX }, el.edges).map(|line| {
            let Some(line) = line else { return "⋮".to_string() };
            let chars: Vec<_> = lines[line].chars().collect();
            excerpt(chars.len(), columns, el.edges).map(|i| match i {
                Some(i) if chars[i].is_control() => chars[i].escape_default().to_string(), Some(i) => chars[i].to_string(), None => "…".to_string()
            }).collect::<String>()
        }).collect::<Vec<_>>().join("\n")
    }

    /// Text for each shown item of a vector, written by `item`, with `…` for the gap that `edges` leaves.
    pub(crate) fn shown_items(&self, edges: Option<usize>, item: impl Fn(Value) -> String) -> Vec<String> {
        self.shown(edges).map(|e| e.map_or_else(|| "…".into(), &item)).collect()
    }

    /// An array of rank 2 or more in array notation, one major cell at a time, with `item` writing each item. `edges` elides positions on every axis of the whole array.
    fn block_literal(&self, item: fn(&Self, Elide) -> String, el: Elide, edges: Option<usize>) -> String {
        let Ok(cells) = self.cells(self.shape().len() - 1) else { return crate::display::plain(self, el) };
        let rows: Result<Vec<String>, ErrorKind> =
            positions(cells.len(), edges).map(|i| i.map_or(Ok("…".into()), |i| Ok(cells.get(i)?.row(item, el, edges)))).collect();
        match rows {
            // One major cell needs a trailing `◇`, or it reads back as that cell alone.
            Ok(rows) if rows.len() == 1 => format!("[{}◇]", rows[0]),
            Ok(rows) => format!("[{}]", rows.join("◇")),
            Err(_) => crate::display::plain(self, el),
        }
    }

    /// One numeric marker for a nonempty array whose items share a kind. Float widths obey `el.plain`.
    pub(crate) fn mark(&self, el: Elide) -> Option<&'static str> {
        if self.is_empty() { return None; }
        let (kind, fixed) = self.shown_kind()?;
        el.kind_marker(kind, fixed)
    }
    /// The dtype and fixedness shared by the items, independent of compact or mixed storage. A carrier shows its template's kind.
    pub(crate) fn shown_kind(&self) -> Option<(rustymath::buffer::DType, bool)> {
        let held = self.template();
        match held.as_items() {
            Items::Values(items) => super::storage::compact_dtype(items, Widening::Items),
            items => items.dtype().map(|dtype| (dtype, items.fixed_width().is_some())),
        }
    }
    /// A number of an array that `mark` marks, without its own marker.
    fn unmarked_item(&self, el: Elide) -> String { let Self::Number(n) = self else { unreachable!("compact storage holds numbers") }; el.unmarked(n) }
    /// Whether a shown item is complex with a nonzero imaginary part, so shown zero imaginary parts can be omitted (`Elide::items_of`).
    pub(crate) fn keeps_complex(&self, el: Elide) -> bool {
        match self.as_items() {
            Items::Compact(View::Complexes(v)) => el.any_shown(self, |i| v.get(i).im != 0.0),
            Items::Values(items) => el.any_shown(self, |i| matches!(&items[i], Value::Number(n) if n.as_complex().is_some_and(|z| z.im != 0.0))),
            Items::Compact(_) | Items::Fixed(_) => false,
        }
    }
    /// The value as one item inside brackets. Text with a space between its runs, or with a `:` that would read as a key, needs parentheses.
    pub(crate) fn item(&self, el: Elide) -> String { let text = self.source(el); if needs_group(&text) { format!("({text})") } else { text } }
    /// The value as an operator's operand, which is one item. Text with anything other than literals outside brackets, as in `⊂3` or `0 3ρ0`, needs parentheses.
    pub(crate) fn operand(&self, el: Elide) -> String {
        let text = self.source(el);
        let literal = |c: char| {
            c.is_ascii_digit() || " ¯.∞".contains(c) || crate::symbols::canonical(c) == '⍬' || crate::symbols::dollar(c).is_some()
                || crate::number::subscript(c)
        };
        if outside(&text, |c| !literal(c)) { format!("({text})") } else { text }
    }

    /// Source text for a scalar holding `content`: `ˢ` after a function, and `⊂` before anything else.
    fn enclosed_literal(content: &Value, el: Elide) -> String {
        match content { Self::Function(f) => format!("{}ˢ", f.right_text(el, &mut 1000)), _ => format!("{}{}", el.notation.glyph("⊂"), content.item(el)) }
    }

    /// Whether text shows any of the value's axis names.
    pub(crate) fn shows_names(&self, el: Elide) -> bool { self.axis_names().iter().any(|n| el.name(n).is_some()) }
    /// Key `i` of `axis` as display text shows it, with a hidden name shortened as `Elide::shown` shortens it.
    pub(crate) fn shown_key(&self, axis: usize, i: usize, el: Elide) -> Option<String> {
        self.keys(axis)?.names().get(i)?.as_deref().map(|k| el.shown(k).into_owned())
    }

    /// An array with named axes: its keyed shape reshapes the array without names. Reshape keeps position keys.
    fn named_literal(&self, el: Elide) -> String {
        let shape: Vec<_> = self.axis_names().iter().zip(self.shape())
            .map(|(n, len)| el.name(n).map_or_else(|| len.to_string(), |n| format!("{}:{len}", quoted(&n)))).collect();
        format!("[{}]{}{}", shape.join(" "), el.notation.glyph("ρ"), self.clone().with_axis_names(vec![]).unwrap().source(el))
    }

    /// An array of rank 2 or more with keys: a key list for each axis, applied to the array without keys. A position stands for each missing key.
    fn keyed_literal(&self, el: Elide) -> String {
        let edges = el.edges(self.shape());
        let lists: Vec<_> = self.shape().iter().enumerate().map(|(axis, &len)| {
            let keys: Vec<_> = positions(len, edges)
                .map(|i| i.map_or_else(|| "…".into(), |i| self.shown_key(axis, i, el).map_or_else(|| i.to_string(), |k| quoted(&k)))).collect();
            match keys.len() { 0 => el.notation.glyph("⍬").into(), 1 => format!("[{}]", keys[0]), _ => keys.join(" ") }
        }).collect();
        format!("[{}]:{}", lists.join(";"), self.unkeyed().source(el))
    }

    /// Whether plain display shows the vector as a strand: a vector of two or more numbers, characters or strings. Exact integers show in brackets instead.
    pub(crate) fn is_strand(&self, el: Elide) -> bool {
        matches!(self, Self::Array(_)) && self.shape().len() == 1 && self.len() >= 2 && !self.has_keys() && !self.shows_names(el) && !self.is_string(el.display)
            && !matches!(self.shown_kind(), Some((rustymath::buffer::DType::Integer(_), _))) && match self.as_items() {
                Items::Values(items) => {
                    items.iter().all(|e| matches!(e, Self::Number(_)) || matches!(e, Self::Character(c) if !c.is_control()) || e.is_string(el.display))
                }
                Items::Compact(View::Characters(cs)) => cs.iter().all(|c| !c.is_control()),
                _ => true,
            }
    }

    /// An empty array: `⍬` or `""` for a simple vector, and otherwise its shape reshaping its prototype.
    fn empty_literal(&self, el: Elide) -> String {
        let prototype = self.prototype();
        match (self.shape(), &prototype) {
            ([_], Self::Number(n)) if n.as_bool().is_some() => format!("0{}{}", el.notation.glyph("ρ"), el.notation.glyph(crate::number::FALSE_NAME)),
            ([_], Self::Number(n)) if n.is_exact() => format!("{}{}", el.notation.glyph("⍬"), Elide::NONE.marker(n).unwrap_or_default()),
            ([_], Self::Number(n)) => format!("{}{}", el.notation.glyph("⍬"), el.marker(n).unwrap_or_default()),
            ([_], Self::Character(_)) => "\"\"".into(),
            (shape, _) => {
                let shape: Vec<_> = shape.iter().map(ToString::to_string).collect();
                let fill = if matches!(prototype, Self::Array(_)) { Self::enclosed_literal(&prototype, el) } else { prototype.source(el) };
                format!("{}{}{fill}", shape.join(" "), el.notation.glyph("ρ"))
            }
        }
    }
    fn vector_literal(&self, el: Elide, edges: Option<usize>) -> String {
        // An empty record keeps its keyed axis, which `[]` would lose.
        if self.keys(0).is_some() && self.is_empty() { let z = el.notation.glyph("⍬"); return format!("{z}:{z}"); }
        if self.keys(0).is_none() && self.len() >= 2 && self.elements().all(|e| e.is_row(el)) {
            let mark = self.elements().map(|e| e.mark(el)).reduce(|a, b| if a == b { a } else { None }).flatten();
            let item = if mark.is_some() { Self::unmarked_item } else { Self::item };
            let rows = self.shown_items(edges, |e| e.bracket_items(item, el, el.edges(e.shape()))).join("◇");
            return format!("({rows}){}", mark.unwrap_or_default());
        }
        format!("[{}]", self.bracket_items(Self::item, el, edges))
    }

    /// A vector's items as they appear between brackets, each written by `item`, with `…` for the gap that `edges` leaves.
    fn bracket_items(&self, item: fn(&Self, Elide) -> String, el: Elide, edges: Option<usize>) -> String {
        let items: Vec<_> = positions(self.len(), edges).map(|i| {
            i.map_or_else(
                || "…".into(), |i| self.shown_key(0, i, el).map_or_else(|| item(&self.at(i), el), |k| format!("{}:{}", quoted(&k), item(&self.at(i), el))))
        }).collect();
        items.join(" ")
    }

    /// Whether the value prints as one row of `(a◇b)`: a vector with items, other than a string.
    fn is_row(&self, el: Elide) -> bool {
        matches!(self, Self::Array(_)) && self.shape().len() == 1 && !self.is_empty() && crate::keyed::name(self).is_none() && !self.shows_names(el)
    }

    /// A major cell as one part of array notation: a vector's items side by side, a higher rank in its own notation, or one item. A row with one item needs its own brackets, because a single item would be a cell by itself. `edges` elides the whole array's positions.
    fn row(&self, item: fn(&Self, Elide) -> String, el: Elide, edges: Option<usize>) -> String {
        if self.shape().len() == 1 && !self.has_keys() && !self.is_string(el.display) {
            if self.len() == 1 { return format!("[{}]", item(&self.at(0), el)); }
            self.shown_items(edges, |e| item(&e, el)).join(" ")
        } else if self.shape().len() > 1 && !self.has_keys() { self.block_literal(item, el, edges) }
        else { item(self, el) }
    }

    /// Whether this value is a character vector. Source excludes control characters other than a newline.
    pub(crate) fn is_string(&self, display: bool) -> bool {
        if !matches!(self, Self::Array(_)) || self.shape().len() != 1 { return false; }
        let printable = |c: &char| display || !c.is_control() || *c == '\n';
        match self.as_items() {
            Items::Compact(View::Characters(chars)) => display || chars.iter().all(printable),
            Items::Values(items) => !items.is_empty() && items.iter().all(|v| matches!(v, Self::Character(c) if printable(c))), _ => false
        }
    }
}

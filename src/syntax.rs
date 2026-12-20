use crate::name::{Name, is_implicit};
use crate::{
    At, Described, Error, ErrorKind, Number, Source, Span, Value,
    number::{Arithmetic, DENOMINATOR, EXPONENT, IMAGINARY, MARKS, Mark, Math, Numeric, SUFFIXES, Suffix, subscript},
    primitive::{Builtin, OperatorKind, Primitive, Superscript}, symbols::{canonical, dollar}
};
use rustymath::{buffer::{DType, FloatWidth}, error::Kind};
use std::{iter::Peekable, str::CharIndices, sync::{Arc, OnceLock, atomic::{AtomicU64, Ordering::Relaxed}}};

/// The two numeric postfix scripts share digit strands and binding, then use Index/Axis or Power/Rank.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum ScriptKind { Sub, Super }
impl ScriptKind {
    pub(crate) fn operator(self) -> OperatorKind { match self { Self::Sub => OperatorKind::Axis, Self::Super => OperatorKind::Rank } }
    pub(crate) fn text(self, indices: &Value) -> String {
        let (digits, minus) = match self { Self::Sub => (SUBSCRIPT_DIGITS, '₋'), Self::Super => (SUPERSCRIPT_DIGITS, '⁻') };
        indices.as_items().integers().expect("parsed numeric scripts contain integers").iter().map(|n| {
            n.to_string().chars().map(|c| if c == '-' { minus } else { digits.chars().nth(c.to_digit(10).unwrap() as usize).unwrap() }).collect::<String>()
        }).collect::<Vec<_>>().join(" ")
    }
}

#[derive(Clone, Debug)]
pub(crate) enum NodeKind {
    Literal(Value),
    /// A host-supplied item: callable atoms keep their grammatical category, and its storage stays native.
    Embedded(Value),
    Function(Builtin),
    Operator(OperatorKind),
    /// A name. `true` marks a read of a dfn's local, `ω` or `α` after which nothing in the dfn reads or assigns the name (`release`). That read moves the value out of the frame.
    Name(Name, bool),
    /// A system name that the system table doesn't hold, which is a VALUE error when evaluated. A known system name is a `Function`, as a glyph is.
    System(String),
    Assign,
    Output,
    ErrorGuard,
    Group(Vec<Node>),
    /// A run of nodes with no spaces between them, evaluated before its neighbours.
    Run(Vec<Node>),
    /// Numeric scripts: subscripts select arrays or set function axes; superscripts raise arrays to powers or set function ranks.
    Script(ScriptKind, Value),
    /// `ⱼ`, `ₑ` or `ᵣ` between two items, as in `xⱼy`, which binding joins into one term once dot access and subscripts are bound.
    Joiner(Joiner),
    /// `T.(expr)`, which dot access builds: the second node evaluated with the keys of the first as names.
    Scope(Box<Node>, Box<Node>),
    /// An array literal. `record`: at least one item is `key:value`, and the items build one keyed vector.
    ArrayLiteral(Arc<ArrayLiteral>),
    Dfn(Arc<Definition>),
}

/// How an array literal is written.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum ListForm {
    /// `[a b]`: each cell is one item.
    Items,
    /// `[1 2◇3 4]`: each cell is a major cell of the result.
    Cells,
    /// `(4◇4 5)`: each cell is a row, and each row is one item.
    Rows,
}

#[derive(Clone, Debug)]
pub(crate) struct ArrayLiteral { pub cells: Vec<Vec<Node>>, pub form: ListForm, pub record: bool, pub constant: Option<OnceLock<(Numeric, Value)>> }

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub(crate) enum DefinitionKind { Function, MonadicOperator, DyadicOperator }

/// A dfn's or an operator's definition. Its calls fill two caches that live on the definition, one per definition, as JAX's `jit` caches per function: what maps remember of a stopped batched run (`remembered`), and the programs that `∂` traces (`programs`).
#[derive(Debug)]
pub(crate) struct Definition {
    pub bodies: Vec<Vec<Statement>>, pub span: Span, pub kind: DefinitionKind, locals: &'static [Name], remembered: AtomicU64,
    programs: crate::program::trace::Programs, admitted: Option<Primitive>, display: Option<String>
}
impl Definition {
    /// Source-like display of host syntax. Opaque native items are labelled, never forced or serialized as source.
    pub(crate) fn text(&self) -> &str { self.display.as_deref().unwrap_or_else(|| self.span.text()) }
    fn embedded_text(bodies: &[Vec<Statement>], span: &Span) -> Option<String> {
        let mut parts = Vec::new();
        for statement in bodies.iter().flatten() {
            visit(&statement.nodes, false, false, &mut |node, _, _| {
                if let NodeKind::Embedded(value) = &node.kind {
                    let text: String = match value {
                        Value::Function(f) => node.kind.primitive().map(|p| p.glyph().into())
                            .or_else(|| f.system_function().and_then(|s| s.entry.map(|e| e.name().into()))).unwrap_or_else(|| "⟪function⟫".into()),
                        Value::Operator(_) => "⟪operator⟫".into(), _ => "⟪array⟫".into()
                    };
                    parts.push((node.span.range.clone(), text));
                }
            });
        }
        if parts.is_empty() { return None; }
        parts.sort_by_key(|(range, _)| range.start);
        let (mut text, mut at) = (String::new(), span.range.start);
        for (range, item) in parts {
            text.push_str(&span.source.text[at..range.start]);
            text.push_str(&item);
            at = range.end;
        }
        text.push_str(&span.source.text[at..span.range.end]);
        Some(text)
    }
    /// The names that the definition could assign, sorted, which each of its calls keeps in slots.
    pub fn locals(&self) -> &'static [Name] { self.locals }
    /// What maps remember of a stopped batched run of this definition, as `batch::tried` encodes it: nothing, every later call, or the arguments whose later tries it skips (`transform::Cause::kept`).
    pub fn remembered(&self) -> u64 { self.remembered.load(Relaxed) }
    /// Records what maps remember of a stopped batched run of this definition.
    pub fn remember(&self, memory: u64) { self.remembered.store(memory, Relaxed) }
    /// The programs that `∂` of this definition builds, and the argument signatures whose traces stopped (`program`).
    pub(crate) fn programs(&self) -> &crate::program::trace::Programs { &self.programs }
    /// The primitive this definition is, where it's `{α p ω}` (`admitted`): computation takes it as that primitive, with its algebraic and floating-point freedoms. Display keeps the definition's text.
    pub(crate) fn admitted(&self) -> Option<Primitive> { self.admitted }
}

/// The primitive that a definition is, where its one body is one expression `α p ω` of a primitive `p`. An absent `α` drops out, so the definition is `p` with either valence.
fn admitted(bodies: &[Vec<Statement>]) -> Option<Primitive> {
    let [body] = bodies else { return None };
    let [Statement { nodes, kind: StatementKind::Expression, .. }] = body.as_slice() else { return None };
    let mut nodes = nodes.as_slice();
    while let [Node { kind: NodeKind::Run(inner) | NodeKind::Group(inner), .. }] = nodes { nodes = inner; }
    let [Node { kind: NodeKind::Name(Name::ALPHA, _), .. }, Node { kind, .. }, Node { kind: NodeKind::Name(Name::OMEGA, _), .. }] = nodes else { return None; };
    kind.primitive()
}

fn definition_kind(bodies: &[Vec<Statement>]) -> DefinitionKind {
    let mut kind = DefinitionKind::Function;
    for statement in bodies.iter().flatten() {
        // Nested definitions classify their own bodies.
        visit(&statement.nodes, false, false, &mut |node, _, nested| {
            kind = kind.max(match &node.kind {
                NodeKind::Name(Name::RIGHT_OPERAND, _) if !nested => DefinitionKind::DyadicOperator,
                NodeKind::Name(Name::LEFT_OPERAND, _) if !nested => DefinitionKind::MonadicOperator, _ => DefinitionKind::Function
            })
        });
    }
    kind
}

/// The names that a definition's statements could assign, sorted: each name in a target outside nested definitions (`visit`). A call gives each a slot. Some name a modified assignment's function, or the array that a selective assignment selects from, and their slots stay empty.
fn locals(bodies: &[Vec<Statement>]) -> &'static [Name] {
    let mut names = Vec::new();
    for statement in bodies.iter().flatten() {
        visit(&statement.nodes, false, false, &mut |node, target, nested| {
            if let NodeKind::Name(name, _) = &node.kind && target && !nested { names.push(*name) }
        });
    }
    names.retain(|name| name.implicit().is_none());
    names.sort_unstable();
    names.dedup();
    crate::name::kept(&names)
}

macro_rules! child_nodes {
    ($kind:expr, $single:path, $literal:ident => $cells:expr, $visit:expr) => {{
        let mut visit = $visit;
        match $kind {
            NodeKind::Group(nodes) | NodeKind::Run(nodes) => visit(nodes, false),
            NodeKind::ArrayLiteral($literal) => {
                for nodes in $cells {
                    visit(nodes, false);
                }
            }
            NodeKind::Scope(root, body) => {
                visit($single(root), false);
                visit($single(body), true);
            }
            _ => {}
        }
    }};
}

/// Calls `f` on each node, preserving assignment targets and marking nested definitions and keyed scope bodies as nested contexts.
fn visit(nodes: &[Node], target: bool, nested: bool, f: &mut dyn FnMut(&Node, bool, bool)) {
    let end = nodes.iter().rposition(|n| matches!(n.kind, NodeKind::Assign)).unwrap_or(0);
    for (i, node) in nodes.iter().enumerate() {
        let target = target || i < end;
        f(node, target, nested);
        child_nodes!(&node.kind, std::slice::from_ref, literal => &literal.cells, |inner: &[Node], scoped| visit(inner, target, nested || scoped, f));
        if let NodeKind::Dfn(definition) = &node.kind { for statement in definition.bodies.iter().flatten() { visit(&statement.nodes, false, true, f); } }
    }
}

/// Marks each read of a local, `ω` or `α` after which nothing in the definition reads or assigns the name. That read moves the value out of the frame (`Bindings::take`), so a pending array that only the reader then holds joins the reader's program (`fusion::Pending::gathered`). Where a statement reads the name more than once, the read that runs last is the one marked (`mark_last`). A name that a nested definition or an error handler mentions is never released. Nothing is released in a definition that reads names by text, through `⍎`, `•nc`, `•nl`, `•src`, `•ex` or `•explain`.
fn release(bodies: &mut [Vec<Statement>], locals: &[Name]) {
    let mut by_text = false;
    // The names that a nested definition, an error handler or a later statement mentions.
    let mut later = Vec::new();
    for statement in bodies.iter().flatten() {
        visit(&statement.nodes, false, false, &mut |node, _, nested| match &node.kind {
            NodeKind::Function(Builtin::Primitive(Primitive::Execute)) => by_text = true,
            NodeKind::Function(Builtin::System(entry)) => by_text |= matches!(entry.name(), "•nc" | "•nl" | "•src" | "•ex" | "•explain"),
            NodeKind::Embedded(Value::Function(f)) => {
                by_text |= node.kind.primitive() == Some(Primitive::Execute)
                    || f.system_function().is_some_and(|s| matches!(s.name, "•nc" | "•nl" | "•src" | "•ex" | "•explain"))
            }
            NodeKind::Name(name, _) if nested => later.push(*name),
            _ => {}
        });
        if let StatementKind::ErrorGuard { index } = statement.kind {
            visit(&statement.nodes[index + 1..], false, false, &mut |node, _, _| {
                if let NodeKind::Name(name, _) = &node.kind { later.push(*name) }
            });
        }
    }
    if by_text { return; }
    for statement in bodies.iter_mut().flatten().rev() {
        let (mut reads, mut targets) = (Vec::new(), Vec::new());
        visit(&statement.nodes, false, false, &mut |node, target, nested| {
            let NodeKind::Name(name, _) = &node.kind else { return };
            if nested { return; }
            if target { targets.push(*name) } else if !reads.contains(name) { reads.push(*name) }
        });
        let releases = |name: &Name| locals.binary_search(name).is_ok() || matches!(*name, Name::OMEGA | Name::ALPHA);
        for &name in reads.iter().filter(|&name| releases(name) && !targets.contains(name) && !later.contains(name)) {
            let _ = mark_last(&mut statement.nodes, name);
        }
        later.extend(reads.into_iter().chain(targets));
    }
}

/// Marks the read of `name` in `nodes` that runs last, and says whether `nodes` read it at all, or gives `Err` and marks nothing where the order isn't known. A node list runs right to left, so that read is in the leftmost node that reads the name. A bracket's items run left to right, so within a bracket it's in the rightmost item that reads the name. Within a term that a dot, a subscript or a joiner joins, the root evaluates first where it holds an array (`Binder::members`), and is an inner product's operand where it's a function. Only binding knows which, so a term that reads the name twice gives `Err`.
fn mark_last(nodes: &mut [Node], name: Name) -> Result<bool, ()> {
    let reads = |node: &Node| {
        let mut found = false;
        visit(std::slice::from_ref(node), false, false, &mut |n, _, _| found |= matches!(n.kind, NodeKind::Name(m, _) if m == name));
        found
    };
    let Some(i) = nodes.iter().position(reads) else { return Ok(false) };
    let joins = |kind: &NodeKind| matches!(kind, NodeKind::Joiner(_) | NodeKind::Operator(OperatorKind::Product));
    let end = (i + 1..nodes.len()).find(|&j| !matches!(nodes[j].kind, NodeKind::Script(..)) && !joins(&nodes[j].kind) && !joins(&nodes[j - 1].kind))
        .unwrap_or(nodes.len());
    if nodes[i + 1..end].iter().any(reads) { return Err(()); }
    match &mut nodes[i].kind {
        NodeKind::Name(_, last) => { *last = true; Ok(true) }
        NodeKind::Group(nodes) | NodeKind::Run(nodes) => mark_last(nodes, name),
        NodeKind::ArrayLiteral(literal) => {
            for cell in Arc::make_mut(literal).cells.iter_mut().rev() { if mark_last(cell, name)? { return Ok(true); } }
            Ok(false)
        }
        NodeKind::Scope(root, body) => { if reads(body) { Err(()) } else { mark_last(std::slice::from_mut(root.as_mut()), name) } }
        _ => Ok(false),
    }
}

/// Retarget existing final reads after a syntax rewrite changes evaluation order.
pub(crate) fn reorder_reads(nodes: &mut [Node]) {
    fn clear(nodes: &mut [Node], names: &mut Vec<Name>) {
        for node in nodes {
            if let NodeKind::Name(name, last) = &mut node.kind && *last {
                names.push(*name);
                *last = false;
            }
            child_nodes!(&mut node.kind, std::slice::from_mut, literal => &mut Arc::make_mut(literal).cells, |inner: &mut [Node], _| clear(inner, names));
        }
    }
    let mut names = Vec::new();
    clear(nodes, &mut names);
    for name in names { let _ = mark_last(nodes, name); }
}

#[derive(Clone, Debug)]
pub(crate) struct Node { pub kind: NodeKind, pub span: Span }

/// Structural syntax, not an arithmetic AST. Name roles will be resolved during binding.
#[derive(Clone, Debug)]
pub struct Parsed { pub(crate) statements: Vec<Statement> }

#[derive(Clone, Debug)]
pub(crate) struct Statement { pub nodes: Vec<Node>, pub kind: StatementKind }

#[derive(Clone, Copy, Debug)]
/// A predicate ends with `?`. When it fails, the dfn moves on to its next body.
pub(crate) enum StatementKind { Expression, DefaultArgument, Predicate, ErrorGuard { index: usize } }

fn statement(nodes: Vec<Node>) -> Result<Statement, ParseFailure> {
    let mut guard = None;
    for (i, node) in nodes.iter().enumerate() {
        if matches!(node.kind, NodeKind::ErrorGuard) {
            if i == 0 {
                return Err(invalid(&node.span, "an error guard needs error kinds before ::, as in \"DOMAIN\"::, or ∞:: to catch every kind"));
            }
            if guard.is_some() { return Err(invalid(&node.span, "a statement can contain only one error guard")); }
            guard = Some(i);
        }
    }
    let kind = if let Some(index) = guard {
        StatementKind::ErrorGuard { index }
    } else if matches!(nodes[0].kind, NodeKind::Name(Name::ALPHA, _)) && matches!(nodes.get(1).map(|n| &n.kind), Some(NodeKind::Assign)) {
        StatementKind::DefaultArgument
    } else { StatementKind::Expression };
    Ok(Statement { nodes, kind })
}

#[derive(Debug)]
pub enum ParseStatus { Complete(Parsed), Incomplete(Error), Invalid(Error) }

impl ParseStatus {
    /// The program, or the error for input that is incomplete or invalid.
    pub fn complete(self) -> Result<Parsed, Error> { match self { Self::Complete(parsed) => Ok(parsed), Self::Incomplete(e) | Self::Invalid(e) => Err(e) } }
}

#[derive(Debug)]
enum TokenKind {
    BraceOpen,
    BraceClose,
    Literal(Value),
    Embedded(Value),
    Function(Primitive),
    Operator(OperatorKind),
    /// One subscript or superscript integer; spaces strand integers of the same script.
    Script(ScriptKind, i64),
    /// `ⱼ`, `ₑ` or `ᵣ` after an item other than a literal number.
    Joiner(Joiner),
    Open,
    /// A closing parenthesis, and the number marker after it.
    Close(Option<Mark>),
    BracketOpen,
    /// A closing bracket, and the number marker after it.
    BracketClose(Option<Mark>),
    /// `◇`, or a line break between two items.
    Separator,
    Semicolon,
    Name(String),
    System(String),
    Assign,
    Output,
    ErrorGuard,
    Predicate,
}

struct Token { kind: TokenKind, span: Span }

#[derive(Clone, Copy)]
struct ParseContext { numeric: Numeric, float_set: bool, aliases: bool }
impl ParseContext {
    fn current(aliases: bool) -> Self { Self { numeric: Numeric::current(), float_set: crate::settings::float_set(), aliases } }
}

#[derive(Clone)]
struct Characters<'a> { chars: Peekable<CharIndices<'a>>, aliases: bool }
impl<'a> Characters<'a> {
    fn new(text: &'a str, aliases: bool) -> Self { Self { chars: text.char_indices().peekable(), aliases } }
    fn spelling(&self) -> fn(char) -> char { if self.aliases { canonical } else { std::convert::identity } }
}
impl<'a> std::ops::Deref for Characters<'a> {
    type Target = Peekable<CharIndices<'a>>;
    fn deref(&self) -> &Self::Target { &self.chars }
}
impl std::ops::DerefMut for Characters<'_> { fn deref_mut(&mut self) -> &mut Self::Target { &mut self.chars } }
impl Iterator for Characters<'_> {
    type Item = (usize, char);
    fn next(&mut self) -> Option<Self::Item> { self.chars.next() }
}

fn digits(chars: &mut Characters<'_>) -> usize {
    let mut count = 0;
    while chars.peek().is_some_and(|(_, c)| c.is_ascii_digit()) {
        chars.next();
        count += 1;
    }
    count
}

fn real_literal(chars: &mut Characters<'_>) -> Result<(), &'static str> {
    let canonical = chars.spelling();
    if chars.peek().is_some_and(|(_, c)| canonical(*c) == '¯') { chars.next(); }
    if chars.peek().is_some_and(|(_, c)| canonical(*c) == '∞') { chars.next(); return Ok(()); }
    let mut count = digits(chars);
    if chars.peek().is_some_and(|(_, c)| canonical(*c) == '.') && chars.clone().nth(1).is_some_and(|(_, c)| c.is_ascii_digit()) {
        chars.next();
        count += digits(chars);
    }
    if count == 0 { return Err("expected digits in numeric literal"); }
    if suffix(chars, EXPONENT) {
        chars.next_if(|&(_, c)| canonical(c) == '¯');
        if digits(chars) == 0 { return Err("expected exponent digits (use ¯ for a negative exponent)"); }
    }
    Ok(())
}

/// `ⱼ`, `ₑ` or `ᵣ` between two items, as in `xⱼy`. The binder joins the items into one term (`joined_term`).
#[derive(Clone, Copy, Debug)]
pub(crate) enum Joiner { Imaginary, Exponent, Denominator }

/// The group that `left`, `joiner` at `at` and `right` stand for: `xⱼy` is `x+y×0ⱼ1`, `xₑy` is `x×10*y` and `xᵣy` is `xₓ÷ᵣyₓ`, the exact quotient of the two integers, under either kinds.
pub(crate) fn joined_term(left: Node, joiner: Joiner, at: &Span, right: Node) -> Node {
    let span = Span { source: at.source.clone(), range: left.span.range.start..right.span.range.end };
    let node = |kind| Node { kind, span: at.clone() };
    let number = |text| node(NodeKind::Literal(Value::Number(literal_number(text, Numeric::current()).expect("a joiner's constant is a number"))));
    let function = |p| node(NodeKind::Function(Builtin::Primitive(p)));
    let mark = |m| node(NodeKind::Operator(OperatorKind::Super(Superscript::Mark(m))));
    let nodes = match joiner {
        Joiner::Imaginary => {
            vec![left, function(Primitive::Arithmetic(Arithmetic::Plus)), right, function(Primitive::Arithmetic(Arithmetic::Times)), number("0j1")]
        }
        Joiner::Exponent => vec![left, function(Primitive::Arithmetic(Arithmetic::Times)), number("10"), function(Primitive::Math(Math::Power)), right],
        Joiner::Denominator => {
            vec![left, mark(Mark::Exact), function(Primitive::Arithmetic(Arithmetic::Divide)), mark(Mark::Rational), right, mark(Mark::Exact)]
        }
    };
    Node { kind: NodeKind::Group(nodes), span }
}

/// The single-character mark at the next position.
fn mark_head(chars: &mut Characters<'_>) -> Option<Mark> { let &(_, c) = chars.peek()?; MARKS.iter().find_map(|&(s, m)| s.chars().eq([c]).then_some(m)) }

fn mark(chars: &mut Characters<'_>) -> Result<Option<Mark>, (ErrorKind, String)> {
    let Some(mark) = mark_head(chars) else { return Ok(None) };
    // `ᵣ` before something that starts a value joins the two (`xᵣy`, as the joiner token), and marks what it follows only otherwise.
    if mark == Mark::Rational {
        let mut next = chars.clone();
        next.next();
        if number_part(next.clone()) || next.peek().is_some_and(|&(_, c)| {
            let canonical = chars.spelling();
            name_char_in(c, chars.aliases) || is_implicit(canonical(c)) || matches!(canonical(c), '(' | '[' | '\'' | '"' | '$' | '•' | '⍬')
                || (chars.aliases && dollar(c).is_some())
        }) { return Ok(None); }
    }
    chars.next();
    if mark != Mark::Exact { return Ok(Some(mark)); }
    let Some(&(_, c)) = chars.peek().filter(|(_, c)| *c == '₋' || script_digit(SUBSCRIPT_DIGITS, *c).is_some()) else { return Ok(Some(mark)) };
    chars.next();
    let bytes = script_integer(c, chars, SUBSCRIPT_DIGITS, "integer width")?;
    MARKS.iter().find_map(|&(spelling, m)| match m {
        Mark::Fixed(w) if spelling.ends_with(c) && DType::Integer(w).bytes() as i64 == bytes => Some(Some(m)), _ => None
    }).ok_or_else(|| (ErrorKind::Syntax, "fixed integer width must be 1, 2, 4 or 8 bytes".into()))
}

/// Consumes a float width's marker when one comes next, and gives the width.
fn width_mark(chars: &mut Characters<'_>) -> Option<FloatWidth> {
    let Mark::Width(width) = mark_head(chars)? else { return None };
    chars.next();
    Some(width)
}

/// Whether `chars` starts a part of a number: a digit, `¯`, `∞`, or a point before a digit.
fn number_part(mut chars: Characters<'_>) -> bool {
    let canonical = chars.spelling();
    match chars.next().map(|(_, c)| canonical(c)) {
        Some(c) if c.is_ascii_digit() || matches!(c, '¯' | '∞') => true, Some('.') => chars.next().is_some_and(|(_, c)| c.is_ascii_digit()), _ => false
    }
}

/// Whether `suffix` comes next. A suffix with no plain letters, such as `ₓ`, ends a number and comes next wherever it appears. A suffix with plain letters joins two numbers, as in `1e5` or `1ⱼ2`, and comes next only before a number part: `2edges` is `2` beside `edges`, and `2ₑn` is `2` before `ₑ`, which joins `2` and `n`.
fn suffix_follows(chars: &Characters<'_>, (plain, sub): Suffix) -> bool {
    let mut ahead = chars.clone();
    match ahead.next() { Some((_, c)) if c == sub || plain.contains(&c) => plain.is_empty() || number_part(ahead), _ => false }
}

/// Consumes `suffix` when it comes next, and gives whether it did.
fn suffix(chars: &mut Characters<'_>, suffix: Suffix) -> bool {
    let follows = suffix_follows(chars, suffix);
    if follows { chars.next(); }
    follows
}

fn number_text(text: &str) -> String { text.chars().map(canonical).collect() }

/// The number that literal text writes, read by `Number::literal` once each character takes its canonical spelling.
fn literal_number(text: &str, numeric: Numeric) -> Result<Number, ErrorKind> { Number::literal(&number_text(text), numeric) }

/// A number written inside `[…]ₓ`: the literal with its own `ₓ` (`Number::parse`), so an integer's digits read exactly, a fraction floors and an infinity saturates.
fn exact_number(text: &str, numeric: Numeric) -> Result<Number, ErrorKind> {
    Number::parse(&format!("{}ₓ", number_text(text)), numeric.with_width(FloatWidth::F64))
}

/// The empty numeric vector whose prototype is `fill`.
pub(crate) fn zilde(fill: Number) -> Value { Value::empty([0], Value::Number(fill)).unwrap() }

/// Whether a token can be part of a marked literal: a literal, a parenthesis or bracket, `;`, `◇`, a key's colon, or a superscript that the parser folds into the number before it.
fn literal_token(kind: &TokenKind) -> bool {
    matches!(
        kind, TokenKind::Literal(_) | TokenKind::Open | TokenKind::Close(_) | TokenKind::BracketOpen | TokenKind::BracketClose(_) | TokenKind::Semicolon
            | TokenKind::Separator | TokenKind::Function(Primitive::Keys) | TokenKind::Script(ScriptKind::Super, _)
            | TokenKind::Operator(OperatorKind::Super(Superscript::Transpose))
    )
}

/// Reads the numbers and `⍬`s inside each `[…]` and `(…)` that has a number marker again, from their own source text, at any depth: as exact after `ₓ`, and as floats or complex numbers of the marked width after `ₕ`, `ₛ` or `ₚ`. Booleans stay as they are. The marker after a group that holds anything but literals (`literal_token`) applies to the group, as after a name. Gives the byte ranges of those markers, for highlighting.
fn mark_literals(tokens: &mut Vec<Token>) -> Result<Vec<std::ops::Range<usize>>, Error> {
    let numeric = Numeric::current();
    let (mut open, mut marked, mut markers) = (Vec::new(), Vec::new(), Vec::new());
    for i in 0..tokens.len() {
        match tokens[i].kind {
            TokenKind::Open | TokenKind::BracketOpen => open.push(i),
            TokenKind::Close(mark) | TokenKind::BracketClose(mark) => {
                let Some(start) = open.pop() else { continue };
                let Some(mark) = mark else { continue };
                if !tokens[start + 1..i].iter().all(|t| literal_token(&t.kind)) { marked.push((i, mark)); continue; }
                for token in &mut tokens[start + 1..i] {
                    let text = token.span.text();
                    let value = match (&token.kind, mark) {
                        (TokenKind::Literal(Value::Number(n)), _) if n.as_bool().is_some() && !matches!(mark, Mark::Fixed(_) | Mark::Real) => continue,
                        (TokenKind::Literal(Value::Number(_)), Mark::Exact) if text.starts_with('$') => continue,
                        (TokenKind::Literal(Value::Number(_)), Mark::Exact) => {
                            Value::Number(exact_number(text, numeric).described("ₓ marks whole numbers exact").at(&token.span)?)
                        }
                        (TokenKind::Literal(Value::Number(n)), Mark::Fixed(w)) => {
                            let n = match n.as_bool() { Some(b) => Ok(Number::fixed(i64::from(b), w)), None => Number::fixed_literal(&number_text(text), w) };
                            Value::Number(n.described("fixed markers need whole literals within their width").at(&token.span)?)
                        }
                        (TokenKind::Literal(Value::Number(n)), Mark::Width(w)) => {
                            let n = if text.starts_with('$') { Ok(n.clone()) } else { literal_number(text, numeric.with_width(w)) };
                            let n = n.and_then(|n| n.to_float_width(w).map_err(|_| Kind::Domain.into()));
                            Value::Number(n.described(&format!("{} marks numbers", mark.marker())).at(&token.span)?)
                        }
                        (TokenKind::Literal(Value::Number(n)), Mark::Real) => Value::Number(n.to_real(numeric).described("ₐ marks numbers").at(&token.span)?),
                        (TokenKind::Literal(Value::Number(n)), Mark::Rational) => {
                            let n = if text.starts_with('$') { n.to_rational() } else { literal_number(&format!("{text}ᵣ"), numeric) };
                            Value::Number(n.described("ᵣ marks real numbers").at(&token.span)?)
                        }
                        (TokenKind::Literal(_), _) if text.chars().map(canonical).eq(['⍬']) => zilde(mark.zero()),
                        _ => continue,
                    };
                    token.kind = TokenKind::Literal(value);
                }
            }
            _ => (),
        }
    }
    // Each such group loses its mark, which becomes a token of its own, as after a name.
    for (i, mark) in marked.into_iter().rev() {
        let close = &mut tokens[i];
        close.kind = match close.kind { TokenKind::Close(_) => TokenKind::Close(None), _ => TokenKind::BracketClose(None) };
        let end = close.span.range.end;
        close.span.range.end = end - mark.marker().len();
        let marker = Span { source: close.span.source.clone(), range: close.span.range.end..end };
        markers.push(marker.range.clone());
        tokens.insert(i + 1, Token { kind: TokenKind::Operator(OperatorKind::Super(Superscript::Mark(mark))), span: marker });
    }
    Ok(markers)
}

/// The offset of the next character, or the end of the text.
fn position(chars: &mut Characters<'_>, len: usize) -> usize { chars.peek().map_or(len, |&(i, _)| i) }

/// The end of a character that would run on from a numeric literal: a point, a numeric suffix, or a digit when `digit` is set.
fn run_on(chars: &mut Characters<'_>, digit: bool) -> Option<usize> {
    let canonical = chars.spelling();
    let &(i, c) = chars.peek()?;
    let suffix = mark_head(chars).is_some() || SUFFIXES.into_iter().any(|s| suffix_follows(chars, s));
    ((digit && c.is_ascii_digit()) || canonical(c) == '.' || suffix).then(|| i + c.len_utf8())
}

/// Whether `c` can start or continue a name. Syntax, glyphs and digits end a name.
pub(crate) fn name_char(c: char) -> bool {
    !c.is_whitespace() && !c.is_control() && !c.is_ascii_digit() && !subscript(c) && !matches!(
        c, '(' | ')' | '[' | ']' | '{' | '}' | '\'' | '"' | ';' | ':' | '?' | '$' | '•' | '←' | '⎕' | '⍝' | '◇' | '⁝' | '⍬' | '¯' | '∞' | '⍛'
            | 'ᵀ' | 'ˢ' | '⁻' | '₋'
    ) && !is_implicit(c) && script_digit(SUPERSCRIPT_DIGITS, c).is_none() && script_digit(SUBSCRIPT_DIGITS, c).is_none() && Primitive::from_glyph(c).is_none()
        && OperatorKind::from_glyph(c).is_none()
}

pub(crate) fn name_char_in(c: char, aliases: bool) -> bool { (!aliases || dollar(c).is_none()) && name_char(if aliases { canonical(c) } else { c }) }

const SUPERSCRIPT_DIGITS: &str = "⁰¹²³⁴⁵⁶⁷⁸⁹";
const SUBSCRIPT_DIGITS: &str = "₀₁₂₃₄₅₆₇₈₉";
/// The characters that write a superscript operator, `ₓ` among them, for the editors' glyph lists.
pub fn superscripts() -> String { [SUPERSCRIPT_DIGITS, "⁻ᵀˢₓ"].concat() }
/// The characters that write a subscript, for the editors' glyph lists.
pub fn subscripts() -> String { [SUBSCRIPT_DIGITS, "₋"].concat() }

/// A script token, or the subscript minus that starts a negative index.
pub(crate) fn is_script(text: &str) -> bool {
    if text == "₋" { return true; }
    if !text.starts_with(|c: char| !c.is_ascii()) || text.chars().any(char::is_whitespace) { return false; }
    let mut chars = Characters::new(text, false);
    matches!(
        token(&Source::new("<script>", text), &mut chars), Ok(Some(TokenKind::Script(..) | TokenKind::Joiner(_) | TokenKind::Operator(OperatorKind::Super(_))))
    ) && chars.peek().is_none()
}

/// Number markers and their word names, for Python properties and editor generation.
pub fn number_marks() -> Vec<(&'static str, &'static str)> {
    MARKS.iter().map(|&(text, mark)| {
        (text, match mark {
            Mark::Exact => "exact", Mark::Width(w) => DType::Float(w).name(), Mark::Fixed(w) => DType::Integer(w).name(), Mark::Real => "approximate",
            Mark::Rational => "rational"
        })
    }).collect()
}

/// The value of `c` among `digits`, such as `²` among the superscript digits.
fn script_digit(digits: &str, c: char) -> Option<i64> { digits.chars().position(|d| d == c).map(|i| i as i64) }

/// The integer that a superscript or subscript writes, from its first character `c`: a digit, or the minus (`⁻` or `₋`) of a negative integer. `what` names the kind in errors.
fn script_integer(c: char, chars: &mut Characters<'_>, digits: &str, what: &str) -> Result<i64, (ErrorKind, String)> {
    let (mut value, mut count) = script_digit(digits, c).map_or((0, 0), |d| (d, 1));
    while let Some(d) = chars.peek().and_then(|&(_, c)| script_digit(digits, c)) {
        chars.next();
        count += 1;
        value = value.checked_mul(10).and_then(|v| v.checked_add(d)).ok_or_else(|| (ErrorKind::from(Kind::Limit), format!("{what} is too large")))?;
    }
    if count == 0 { return Err((ErrorKind::Syntax, format!("{c} needs a {what} digit after it"))); }
    Ok(if script_digit(digits, c).is_some() { value } else { -value })
}

const UNQUOTED: &str = "_ quotes the next character into a name, and there is none";
const DOLLAR: &str = "$ and one letter is a constant ($t, $f, $n, $a, $d or $m) or a handler's error ($e)";

/// The token for `$` followed by `letter`, or its Hanzi alias. `$n` and `$m` take a float width mark.
fn dollar_token(letter: char, chars: &mut Characters<'_>, numeric: Numeric) -> Option<TokenKind> {
    Some(match letter {
        't' => TokenKind::Literal(Value::Number(Number::from_bool(true))),
        'f' => TokenKind::Literal(Value::Number(Number::from_bool(false))),
        'n' => TokenKind::Literal(Value::Number(Number::float(f64::NAN, width_mark(chars).unwrap_or(numeric.width)))),
        'a' => TokenKind::Literal(crate::keyed::text("ABCDEFGHIJKLMNOPQRSTUVWXYZ")),
        'd' => TokenKind::Literal(crate::keyed::text("0123456789")),
        'm' => {
            let width = width_mark(chars).unwrap_or(numeric.width);
            TokenKind::Literal(Value::Number(Number::float(width.epsilon(), width)))
        }
        'e' => TokenKind::Name("$e".into()),
        _ => return None,
    })
}

/// Reads the rest of a name. Unreserved characters continue it, and a digit ends it. `_` quotes the next character into the name, and a quoted digit takes the digits after it, so `x_12` is one name. After a dot, digits continue a key, so `T.q1` names the key `q1`. A lone `_`, before a space, `]`, `)`, `←`, `;`, `◇` or the end, is the name `_`. Any other `_` with nothing to quote gives the position after it.
fn name(chars: &mut Characters<'_>, key: bool) -> Result<(), (usize, &'static str)> {
    let canonical = chars.spelling();
    let aliases = chars.aliases;
    let lone = |c: Option<&(usize, char)>| c.is_none_or(|&(_, c)| c.is_whitespace() || matches!(canonical(c), ']' | ')' | '←' | ';' | '◇'));
    let mut first = true;
    loop {
        match chars.peek() {
            Some(&(_, '_')) => {
                let (i, _) = chars.next().unwrap();
                if first && lone(chars.peek()) { return Ok(()); }
                match chars.next() { Some((_, q)) if !q.is_whitespace() => { if q.is_ascii_digit() { digits(chars); } } _ => return Err((i + 1, UNQUOTED)) }
            }
            Some(&(_, c)) if name_char_in(c, aliases) || (key && c.is_ascii_digit()) => { chars.next(); }
            _ => return Ok(()),
        }
        first = false;
    }
}

/// Whether a line break beside a token of `kind` separates nothing. `before` says the token comes before the line break. Every other line break reads as `◇`.
fn absorbs_line_break(kind: &TokenKind, before: bool) -> bool {
    use TokenKind::*;
    match kind {
        Separator | Semicolon | Predicate => true, Open | BracketOpen | BraceOpen => before, Close(_) | BracketClose(_) | BraceClose => !before, _ => false
    }
}

/// The literal record of a leading `•prefs` statement.
pub(crate) fn prefs_record(nodes: &[Node]) -> Option<&Node> {
    let nodes = match nodes { [Node { kind: NodeKind::Run(inner), .. }] => inner.as_slice(), _ => nodes };
    match nodes {
        [Node { kind: NodeKind::Function(Builtin::System(crate::system::Entry::PREFS)), .. }, record @ Node { kind: NodeKind::ArrayLiteral(literal), .. }]
            if literal.record && non_literal(std::slice::from_ref(record), &|_| false).is_none() => { Some(record) } _ => None
    }
}

/// Applies a leading literal `•prefs` header only to this parse. Evaluation executes the statement normally. Invalid settings are left for evaluation to report.
fn header(tokens: &[Token], context: &mut ParseContext) -> bool {
    let Some(start) = tokens.iter().position(|t| !matches!(t.kind, TokenKind::Separator)) else { return false };
    let tokens = &tokens[start..];
    if !matches!(tokens.first().map(|t| &t.kind), Some(TokenKind::System(name)) if crate::system::Entry::find(name) == Some(crate::system::Entry::PREFS)) {
        return false;
    }
    let parsed = crate::settings::under(context.numeric, || (Parser { tokens, pos: 0, embedded: false }).pieces(None).and_then(statements));
    let Ok(statements) = parsed else { return false };
    let [nodes] = statements.as_slice() else { return false };
    let Some(record) = prefs_record(nodes) else { return false };
    let NodeKind::ArrayLiteral(literal) = &record.kind else { unreachable!() };
    let cells = &literal.cells;
    crate::settings::under(context.numeric, || {
        for nodes in cells {
            let [
                Node { kind: NodeKind::Literal(key), .. },
                Node { kind: NodeKind::Function(Builtin::Primitive(Primitive::Keys)), .. },
                Node { kind: NodeKind::Literal(value), .. },
            ] = nodes.as_slice()
            else { continue; };
            let Some(key) = crate::keyed::name(key) else { continue };
            if &*key == "hanzi_aliases" {
                if let Ok(on) = value.boolean() { context.aliases = on; }
            } else { let _ = context.numeric.set(&key, value, &mut context.float_set); }
        }
    });
    true
}

type Highlights = Vec<(std::ops::Range<usize>, &'static str)>;

/// Header preferences live in `context`; numeric construction uses its thread-local scope, never the process's settings store.
fn lexed(source: &Arc<Source>, context: &mut ParseContext, mut highlights: Option<&mut Highlights>) -> Result<Vec<Token>, ParseFailure> {
    let len = source.text.len();
    let mut chars = Characters::new(&source.text, context.aliases);
    // A script's first line can name its interpreter.
    if source.text.starts_with("#!") { while chars.next_if(|&(_, c)| c != '\n').is_some() {} }
    let (mut tokens, mut line_break) = (Vec::new(), None);
    let (mut leading, mut prefix_start, mut depth) = (true, 0, 0usize);
    while let Some(&(start, c)) = chars.peek() {
        let span = |end| Span { source: source.clone(), range: start..end };
        if c == '\n' {
            if leading && depth == 0 && tokens.len() > prefix_start {
                leading = header(&tokens[prefix_start..], context);
                chars.aliases = context.aliases;
                prefix_start = tokens.len();
            }
            chars.next();
            if tokens.last().is_some_and(|t: &Token| !absorbs_line_break(&t.kind, true)) { line_break = Some(span(start + 1)); }
            continue;
        }
        let canonical = chars.spelling();
        let kind = match crate::settings::under(context.numeric, || token(source, &mut chars)) {
            Ok(kind) => kind,
            Err(failure) => {
                let Some(classes) = highlights.as_deref_mut() else { return Err(failure); };
                let (ParseFailure::Incomplete(e) | ParseFailure::Invalid(e)) = failure;
                let end = e.span.as_ref().map_or(start, |s| s.range.end).max(start + c.len_utf8());
                while chars.next_if(|&(i, _)| i < end).is_some() {}
                if matches!(c, '"' | '\'') { classes.push((start..position(&mut chars, len), "string")); }
                continue;
            }
        };
        if let Some(classes) = highlights.as_deref_mut() {
            let class = match &kind {
                Some(kind) => class(kind, &source.text[start..position(&mut chars, len)], canonical),
                None => match canonical(c) { '⍝' => Some("comment"), '⁝' => Some("syntax"), _ => None },
            };
            if let Some(class) = class { classes.push((start..position(&mut chars, len), class)); }
            // A group's mark is part of its literal, unless `mark_literals` finds that the group holds anything else.
            if let Some(TokenKind::Close(Some(_)) | TokenKind::BracketClose(Some(_))) = &kind {
                classes.push((start + c.len_utf8()..position(&mut chars, len), "literal"));
            }
        }
        let Some(kind) = kind else { continue };
        if let Some(at) = line_break.take().filter(|_| !absorbs_line_break(&kind, false)) { tokens.push(Token { kind: TokenKind::Separator, span: at }); }
        match kind {
            TokenKind::Open | TokenKind::BracketOpen | TokenKind::BraceOpen => depth += 1,
            TokenKind::Close(_) | TokenKind::BracketClose(_) | TokenKind::BraceClose => depth = depth.saturating_sub(1), _ => ()
        }
        if leading && depth == 0 && matches!(kind, TokenKind::Separator) {
            leading = header(&tokens[prefix_start..], context);
            chars.aliases = context.aliases;
            prefix_start = tokens.len() + 1;
        }
        tokens.push(Token { kind, span: span(position(&mut chars, len)) });
    }
    let floored = crate::settings::under(context.numeric, || mark_literals(&mut tokens))?;
    if let Some(classes) = highlights { for (range, class) in classes.iter_mut() { if floored.contains(range) { *class = "monadic-operator"; } } }
    Ok(tokens)
}

/// Reads the token that starts `chars`, or `None` after white space or a comment.
fn token(source: &Arc<Source>, chars: &mut Characters<'_>) -> Result<Option<TokenKind>, ParseFailure> {
    let canonical = chars.spelling();
    let numeric = Numeric::current();
    let len = source.text.len();
    let Some(&(start, raw)) = chars.peek() else { return Ok(None) };
    let c = canonical(raw);
    let span = |end| Span { source: source.clone(), range: start..end };
    let marked =
        |chars: &mut Characters<'_>| mark(chars).map_err(|(kind, message)| ParseFailure::Invalid(Error::new(kind, message).at(&span(position(chars, len)))));
    Ok(Some(if c.is_ascii_digit() || matches!(c, '¯' | '∞') || (c == '.' && chars.clone().nth(1).is_some_and(|(_, c)| c.is_ascii_digit())) {
        real_literal(chars).map_err(|message| Error::new(ErrorKind::Syntax, message).at(&span(position(chars, len))))?;
        if suffix(chars, IMAGINARY) {
            real_literal(chars).map_err(|message| Error::new(ErrorKind::Syntax, message).at(&span(position(chars, len))))?;
            if !matches!(marked(chars)?, None | Some(Mark::Width(_) | Mark::Real)) {
                return Err(Error::new(ErrorKind::Syntax, "invalid complex numeric literal").at(&span(position(chars, len))).into());
            }
            if let Some(end) = run_on(chars, false) { return Err(Error::new(ErrorKind::Syntax, "invalid complex numeric literal").at(&span(end)).into()); }
        } else {
            let rational = suffix(chars, DENOMINATOR);
            if rational {
                chars.next_if(|&(_, c)| canonical(c) == '¯');
                if digits(chars) == 0 { return Err(Error::new(ErrorKind::Syntax, "expected integer denominator").at(&span(position(chars, len))).into()); }
            }
            if marked(chars)?.is_some() || rational {
                if let Some(end) = run_on(chars, true) { return Err(Error::new(ErrorKind::Syntax, "invalid exact numeric literal").at(&span(end)).into()); }
            }
        }
        let end = position(chars, len);
        let n = literal_number(&source.text[start..end], numeric)
            .described("invalid numeric literal (real values, finite complex components or integer components with ₓ and r required)").at(&span(end))?;
        TokenKind::Literal(Value::number(n).unwrap())
    } else if name_char_in(raw, chars.aliases) {
        let key = source.text[..start].chars().next_back().is_some_and(|c| canonical(c) == '.');
        name(chars, key).map_err(|(end, message)| Error::new(ErrorKind::Syntax, message).at(&span(end)))?;
        TokenKind::Name(source.text[start..position(chars, len)].to_owned())
    } else if let Some(mark) = marked(chars)? { TokenKind::Operator(OperatorKind::Super(Superscript::Mark(mark))) } else {
        chars.next();
        match c {
            '\'' => {
                let unclosed = |at| Err(Error::new(ErrorKind::Syntax, "unclosed character literal").at(&span(at)).into());
                let c = match chars.next() { Some((_, c)) if c != '\n' => c, next => return unclosed(next.map_or(len, |(i, _)| i)) };
                if c == '\'' && chars.peek().is_none_or(|&(_, c)| c != '\'') { TokenKind::Literal(crate::keyed::text("")) } else {
                    match chars.peek() {
                        Some((_, '\'')) => { chars.next(); }
                        None | Some((_, '\n')) => return unclosed(position(chars, len)),
                        Some(&(i, c)) => {
                            return Err(Error::new(ErrorKind::Syntax, "a character literal holds one character (strings use double quotes)")
                                .at(&span(i + c.len_utf8())).into());
                        }
                    }
                    TokenKind::Literal(Value::Character(c))
                }
            }
            '"' => {
                let mut text = String::new();
                loop {
                    match chars.next() {
                        Some((_, '"')) if chars.next_if(|&(_, c)| c == '"').is_some() => text.push('"'),
                        Some((_, '"')) => break,
                        // Each line ending, whatever its form, reads as one newline. Indentation stays as written.
                        Some((_, '\r')) => {
                            chars.next_if(|&(_, c)| c == '\n');
                            text.push('\n');
                        }
                        Some((_, c)) => text.push(c),
                        None => return Err(ParseFailure::Incomplete(Error::new(ErrorKind::Syntax, "unclosed string").at(&span(len)))),
                    }
                }
                TokenKind::Literal(crate::keyed::text(&text))
            }
            '⍬' => TokenKind::Literal(zilde(marked(chars)?.map_or(numeric.float(0.0), Mark::zero))),
            // `$` and one letter: a literal constant, or `$e`, the error a handler caught. `$n` and `$m` take a width mark.
            '$' => {
                let Some(token) = chars.next().and_then(|(_, letter)| dollar_token(letter, chars, numeric)) else {
                    return Err(Error::new(ErrorKind::Syntax, DOLLAR).at(&span(position(chars, len))).into());
                };
                let aliases = chars.aliases;
                if chars.peek().is_some_and(|&(_, c)| name_char_in(c, aliases) || c.is_ascii_digit()) {
                    return Err(Error::new(ErrorKind::Syntax, DOLLAR).at(&span(position(chars, len))).into());
                }
                token
            }
            '⍛' => {
                return Err(Error::new(ErrorKind::Syntax, "⍛ is retired: use ↣ or ↢ to bind or preprocess, and ∘ for Atop")
                    .at(&span(start + c.len_utf8())).into());
            }
            '(' => TokenKind::Open,
            ')' => TokenKind::Close(marked(chars)?),
            '[' => TokenKind::BracketOpen,
            ']' => TokenKind::BracketClose(marked(chars)?),
            ';' => TokenKind::Semicolon,
            '◇' => TokenKind::Separator,
            '←' => TokenKind::Assign,
            '•' if chars.peek().is_some_and(|&(_, c)| name_char(c)) => {
                name(chars, false).map_err(|(end, message)| Error::new(ErrorKind::Syntax, message).at(&span(end)))?;
                TokenKind::System(format!("•{}", &source.text[start + raw.len_utf8()..position(chars, len)]))
            }
            '⎕' => TokenKind::Output,
            ':' if chars.peek().is_some_and(|(_, c)| canonical(*c) == ':') => { chars.next(); TokenKind::ErrorGuard }
            ':' => TokenKind::Function(Primitive::Keys),
            '?' => TokenKind::Predicate,
            '{' => TokenKind::BraceOpen,
            '}' => TokenKind::BraceClose,
            c if is_implicit(c) => TokenKind::Name(c.to_string()),
            '⍝' => { while chars.peek().is_some_and(|(_, c)| *c != '\n') { chars.next(); } return Ok(None); }
            'ᵀ' => TokenKind::Operator(OperatorKind::Super(Superscript::Transpose)),
            'ˢ' => TokenKind::Operator(OperatorKind::Super(Superscript::Unit)),
            // A literal number takes `ⱼ`, `ₑ` or `ᵣ` only before a number part (`suffix_follows`). One that reaches here joins two items, as in `xⱼy`.
            'ⱼ' => TokenKind::Joiner(Joiner::Imaginary),
            'ₑ' => TokenKind::Joiner(Joiner::Exponent),
            'ᵣ' => TokenKind::Joiner(Joiner::Denominator),
            '⁻' if chars.peek().is_none_or(|&(_, c)| script_digit(SUPERSCRIPT_DIGITS, c).is_none()) => {
                TokenKind::Operator(OperatorKind::Super(Superscript::Inverse))
            }
            c if c == '⁻' || script_digit(SUPERSCRIPT_DIGITS, c).is_some() => TokenKind::Script(
                ScriptKind::Super,
                script_integer(c, chars, SUPERSCRIPT_DIGITS, "superscript").map_err(|(k, m)| Error::new(k, m).at(&span(position(chars, len))))?),
            c if c == '₋' || script_digit(SUBSCRIPT_DIGITS, c).is_some() => TokenKind::Script(
                ScriptKind::Sub, script_integer(c, chars, SUBSCRIPT_DIGITS, "subscript").map_err(|(k, m)| Error::new(k, m).at(&span(position(chars, len))))?),
            c if c.is_whitespace() || c == '⁝' => return Ok(None),
            _ if chars.aliases
                && let Some(name) = dollar(raw) =>
            { dollar_token(name.as_bytes()[1] as char, chars, numeric).unwrap() }
            c => match (OperatorKind::from_glyph(c), Primitive::from_glyph(c)) {
                (Some(op), _) => TokenKind::Operator(op), (_, Some(f)) => TokenKind::Function(f),
                _ => return Err(Error::new(ErrorKind::Unsupported, format!("{raw:?} is not supported yet")).at(&span(start + raw.len_utf8())).into())
            },
        }
    }))
}

/// Each token and comment of `text` with its highlight class, as byte ranges in order. The class is the kind that `symbols` gives a glyph, or `"literal"` for a number or a joiner, `"string"` for a character or string literal, `"name"` for a name, `"function"` for a system name, as for a glyph function, `"monadic-operator"` for a superscript operator, `"syntax"` for a subscript or an error guard, and `"comment"` for a comment. Brackets have no class. Text that fails to lex has none either, except an unclosed literal, which is a `"string"` up to where lexing stopped.
pub fn highlight(text: &str, aliases: bool) -> Vec<(std::ops::Range<usize>, &'static str)> {
    let mut classes = Vec::new();
    let _ = lexed(&Source::new("<highlight>", text), &mut ParseContext::current(aliases), Some(&mut classes));
    classes
}

/// A token's highlight class: its glyph's kind in `symbols`, or the class its kind of token implies.
fn class(kind: &TokenKind, text: &str, canonical: fn(char) -> char) -> Option<&'static str> {
    if let Some(symbol) = text.parse::<char>().ok().and_then(|c| crate::symbols::symbols().iter().find(|s| s.glyph.chars().eq([canonical(c)]))) {
        return Some(symbol.kind);
    }
    match kind {
        TokenKind::Literal(_) => Some(if text.starts_with(['"', '\'']) { "string" } else { "literal" }),
        TokenKind::Operator(OperatorKind::Super(_)) | TokenKind::Script(ScriptKind::Super, _) => Some("monadic-operator"),
        TokenKind::Script(ScriptKind::Sub, _) | TokenKind::ErrorGuard => Some("syntax"), TokenKind::Joiner(_) => Some("literal"),
        TokenKind::Name(_) => Some("name"), TokenKind::System(_) => Some("function"), _ => None
    }
}

/// Whether the end of `text` is in code, not inside a comment or an unclosed string or character literal.
pub fn in_code(text: &str, aliases: bool) -> bool {
    match highlight(text, aliases).pop() {
        Some((range, "comment")) => range.end < text.len(),
        Some((range, "string")) if range.end == text.len() => lexed(&Source::new("<literal>", &text[range]), &mut ParseContext::current(aliases), None).is_ok(),
        _ => true,
    }
}

enum ParseFailure { Incomplete(Error), Invalid(Error) }

fn invalid(span: &Span, message: &str) -> ParseFailure { ParseFailure::Invalid(Error::new(ErrorKind::Syntax, message).at(span)) }
impl From<Error> for ParseFailure { fn from(e: Error) -> Self { Self::Invalid(e) } }
impl From<ParseFailure> for ParseStatus {
    fn from(failure: ParseFailure) -> Self {
        match failure { ParseFailure::Incomplete(e) => Self::Incomplete(e), ParseFailure::Invalid(e) => Self::Invalid(e) }
    }
}

/// The span from the earliest node's start to the latest node's end, whatever order the nodes are in. The binder's rewrites can put a later node first, as `.[I]` puts its brackets before the array.
pub(crate) fn cover(nodes: &[Node]) -> Span {
    let start = nodes.iter().map(|n| n.span.range.start).min().expect("at least one node");
    let end = nodes.iter().map(|n| n.span.range.end).max().expect("at least one node");
    Span { source: nodes[0].span.source.clone(), range: start..end }
}

/// Nodes and separators, before the enclosing delimiters give the separators their meaning.
enum Piece { Node(Node), Diamond, Semicolon(Span), Predicate(Span) }

struct Parser<'a> { tokens: &'a [Token], pos: usize, embedded: bool }
impl Parser<'_> {
    fn pieces(&mut self, open: Option<&Token>) -> Result<Vec<Piece>, ParseFailure> {
        let mut pieces: Vec<Piece> = Vec::new();
        while let Some(token) = self.tokens.get(self.pos) {
            self.pos += 1;
            let mut span = token.span.clone();
            // Fold the attached power before script strands: `2 3² ³` is `[2 9]³`, not `[2 729]`.
            if let Some(Piece::Node(last)) = pieces.last_mut() && last.span.source.text[last.span.range.end..span.range.start].chars().all(|c| c == '⁝')
                && let NodeKind::Literal(Value::Number(n)) = &last.kind {
                    let raised = match token.kind {
                        TokenKind::Script(ScriptKind::Super, k) => {
                            Some(Primitive::Math(Math::Power).number(Some(n), &Number::from_integer(k).marked(true), Numeric::current()))
                        }
                        TokenKind::Operator(OperatorKind::Super(Superscript::Transpose)) => Some(Ok(n.clone())),
                        _ => None,
                    };
                    if let Some(raised) = raised {
                        last.span.range.end = span.range.end;
                        last.kind = NodeKind::Literal(Value::Number(raised.at(&last.span)?));
                        continue;
                    }
                }
            let kind = match &token.kind {
                TokenKind::Separator => { pieces.push(Piece::Diamond); continue; }
                TokenKind::Semicolon => { pieces.push(Piece::Semicolon(span)); continue; }
                TokenKind::Predicate => { pieces.push(Piece::Predicate(span)); continue; }
                TokenKind::Close(_) | TokenKind::BracketClose(_) | TokenKind::BraceClose => {
                    let matched = open.is_some_and(|o| {
                        matches!(
                            (&o.kind, &token.kind), (TokenKind::Open, TokenKind::Close(_)) | (TokenKind::BracketOpen, TokenKind::BracketClose(_))
                                | (TokenKind::BraceOpen, TokenKind::BraceClose)
                        )
                    });
                    if !matched { return Err(invalid(&token.span, "mismatched closing delimiter")); }
                    return Ok(pieces);
                }
                TokenKind::Open | TokenKind::BracketOpen | TokenKind::BraceOpen => {
                    let inner = self.pieces(Some(token))?;
                    span.range.end = self.tokens[self.pos - 1].span.range.end;
                    let mark = match self.tokens[self.pos - 1].kind { TokenKind::Close(mark) | TokenKind::BracketClose(mark) => mark, _ => None };
                    match token.kind {
                        TokenKind::BraceOpen => {
                            let mut bodies = bodies(inner, &span)?;
                            let kind = definition_kind(&bodies);
                            let locals = locals(&bodies);
                            let admitted = admitted(&bodies);
                            release(&mut bodies, locals);
                            let display = self.embedded.then(|| Definition::embedded_text(&bodies, &span)).flatten();
                            NodeKind::Dfn(Arc::new(Definition { locals, bodies, span: span.clone(), kind, remembered: AtomicU64::new(0),
                                programs: Default::default(), admitted, display }))
                        }
                        TokenKind::Open if let Some(mark) = mark => marked_literal(parenthesised(inner, &span)?, &span, mark)?,
                        TokenKind::Open => parenthesised(inner, &span)?,
                        _ if let Some(mark) = mark => marked_literal(brackets(inner, &span)?, &span, mark)?,
                        _ => brackets(inner, &span)?,
                    }
                }
                TokenKind::Literal(a) => NodeKind::Literal(a.clone()),
                TokenKind::Embedded(a) => NodeKind::Embedded(a.clone()),
                TokenKind::Function(f) => NodeKind::Function(Builtin::Primitive(*f)),
                TokenKind::Operator(op) => NodeKind::Operator(*op),
                TokenKind::Script(script, index) => {
                    let first = Value::Number(Number::from_integer(*index));
                    let mut indices = Vec::new();
                    while let Some(Token { kind: TokenKind::Script(next_script, index), span: next }) = self.tokens.get(self.pos) {
                        let gap = &span.source.text[span.range.end..next.range.start];
                        if next_script != script || gap.is_empty() || !gap.chars().all(char::is_whitespace) { break; }
                        if indices.is_empty() { indices.push(first.clone()); }
                        indices.push(Value::Number(Number::from_integer(*index)));
                        span.range.end = next.range.end;
                        self.pos += 1;
                    }
                    NodeKind::Script(
                        *script, if indices.is_empty() { first } else { Value::new([indices.len()], indices).described("invalid script list").at(&span)? })
                }
                TokenKind::Joiner(joiner) => NodeKind::Joiner(*joiner),
                TokenKind::Name(name) => NodeKind::Name(Name::new(name), false),
                TokenKind::System(name) => Builtin::find(name).map_or_else(|| NodeKind::System(name.clone()), NodeKind::Function),
                TokenKind::Assign => NodeKind::Assign,
                TokenKind::Output => NodeKind::Output,
                TokenKind::ErrorGuard => {
                    if !open.is_some_and(|o| matches!(o.kind, TokenKind::BraceOpen)) { return Err(invalid(&token.span, "error guards belong to dfns")); }
                    NodeKind::ErrorGuard
                }
            };
            pieces.push(Piece::Node(Node { kind, span }));
        }
        if let Some(open) = open { return Err(ParseFailure::Incomplete(Error::new(ErrorKind::Syntax, "unclosed delimiter").at(&open.span))); }
        Ok(pieces)
    }
}

/// The nodes between separators. `◇` always separates, and `;` only when `semicolons` is set. Elsewhere `;` is an error. `?` belongs only in dfns.
fn split(pieces: Vec<Piece>, semicolons: bool) -> Result<Vec<Vec<Node>>, ParseFailure> {
    let mut parts = vec![Vec::new()];
    for piece in pieces {
        match piece {
            Piece::Node(n) => parts.last_mut().unwrap().push(n),
            Piece::Semicolon(s) if !semicolons => return Err(invalid(&s, "; separates items in brackets and bodies in braces, and nowhere else")),
            Piece::Predicate(s) => return Err(invalid(&s, "? ends a predicate, which belongs in a dfn")), _ => parts.push(Vec::new())
        }
    }
    Ok(parts)
}

/// Statements at the top level: a line break or `◇` ends one.
fn statements(pieces: Vec<Piece>) -> Result<Vec<Vec<Node>>, ParseFailure> {
    split(pieces, false)?.into_iter().filter(|nodes| !nodes.is_empty()).map(expression).collect()
}

/// A dfn's bodies, separated by `;`. A line break or `◇` ends a statement, and `?` ends a predicate. Every body but the last needs a predicate: a body without one always returns, so the bodies after it could never run. A body that ends after its predicate returns no result.
fn bodies(pieces: Vec<Piece>, span: &Span) -> Result<Vec<Vec<Statement>>, ParseFailure> {
    let (mut bodies, mut ends, mut body, mut nodes) = (Vec::new(), Vec::new(), Vec::new(), Vec::new());
    for piece in pieces {
        match piece {
            Piece::Node(n) => nodes.push(n),
            Piece::Diamond => end_statement(&mut body, &mut nodes, None)?,
            Piece::Predicate(s) => end_statement(&mut body, &mut nodes, Some(s))?,
            Piece::Semicolon(s) => {
                end_statement(&mut body, &mut nodes, None)?;
                bodies.push(std::mem::take(&mut body));
                ends.push(s);
            }
        }
    }
    end_statement(&mut body, &mut nodes, None)?;
    bodies.push(body);
    ends.push(span.clone());
    let predicate = |s: &Statement| matches!(s.kind, StatementKind::Predicate);
    for (i, (body, end)) in bodies.iter().zip(&ends).enumerate() {
        match body.last() {
            None if bodies.len() > 1 => return Err(invalid(end, "empty dfn body")),
            _ if i + 1 < bodies.len() && !body.iter().any(predicate) => {
                return Err(invalid(end, "a body without a predicate always returns, so the bodies after it never run"));
            }
            _ => (),
        }
    }
    Ok(bodies)
}

/// End the statement in `nodes`, which `predicate` marks as a condition.
fn end_statement(body: &mut Vec<Statement>, nodes: &mut Vec<Node>, predicate: Option<Span>) -> Result<(), ParseFailure> {
    if nodes.is_empty() { return predicate.map_or(Ok(()), |s| Err(invalid(&s, "a predicate needs a condition before ?"))); }
    let mut statement = statement(expression(std::mem::take(nodes))?)?;
    if let Some(s) = predicate {
        if !matches!(statement.kind, StatementKind::Expression) { return Err(invalid(&s, "a predicate must be an expression")); }
        statement.kind = StatementKind::Predicate;
    }
    body.push(statement);
    Ok(())
}

/// Parentheses group. With `◇` or a line break between items, they write rows instead.
fn parenthesised(pieces: Vec<Piece>, span: &Span) -> Result<NodeKind, ParseFailure> {
    if pieces.iter().any(|p| matches!(p, Piece::Diamond)) { return rows(pieces, span); }
    let nodes = split(pieces, false)?.pop().unwrap();
    if nodes.is_empty() { return Err(invalid(span, "empty grouping is not a value")); }
    Ok(NodeKind::Group(expression(nodes)?))
}

/// Parts separated by `◇`, where a trailing `◇` ends the last row: `(1 2◇)` is `[[1 2]]`, and `[1 2◇]` is a 1×2 matrix.
fn diamond_rows(mut parts: Vec<Vec<Node>>, span: &Span) -> Result<Vec<Vec<Node>>, ParseFailure> {
    if parts.len() > 1 && parts.last().is_some_and(Vec::is_empty) { parts.pop(); }
    if parts.iter().any(Vec::is_empty) { return Err(invalid(span, "empty row between diamonds")); }
    Ok(parts)
}

fn array_literal(cells: Vec<Vec<Node>>, form: ListForm) -> NodeKind {
    let constant = cells.iter().all(|nodes| non_literal(nodes, &|_| false).is_none()).then(OnceLock::new);
    NodeKind::ArrayLiteral(Arc::new(ArrayLiteral { record: form == ListForm::Items && cells.iter().any(|c| key_colon(c).is_some()), cells, form, constant }))
}

/// One row read as a bracketed list of its items.
fn row(nodes: Vec<Node>) -> Result<Node, ParseFailure> {
    let span = cover(&nodes);
    let cells = items(nodes)?;
    Ok(Node { kind: array_literal(cells, ListForm::Items), span })
}

/// `(4◇4 5)` is `[[4] [4 5]]`. Its items are the rows, each read as a bracketed list.
fn rows(pieces: Vec<Piece>, span: &Span) -> Result<NodeKind, ParseFailure> {
    let cells = diamond_rows(split(pieces, false)?, span)?.into_iter().map(|nodes| Ok(vec![row(nodes)?])).collect::<Result<_, ParseFailure>>()?;
    Ok(array_literal(cells, ListForm::Rows))
}

/// Whether only token separators, if anything, come between two nodes in the source.
pub(crate) fn touching(a: &Node, b: &Node) -> bool {
    a.span.source.text.get(a.span.range.end..b.span.range.start).is_some_and(|gap| gap.chars().all(|c| canonical(c) == '⁝'))
}

/// Brackets build arrays. A space separates items, `;` separates items that contain spaces, and `◇` or a line break separates major cells. Brackets round one item make a one-item vector.
fn brackets(pieces: Vec<Piece>, span: &Span) -> Result<NodeKind, ParseFailure> {
    let semicolon = pieces.iter().any(|p| matches!(p, Piece::Semicolon(_)));
    let diamond = pieces.iter().any(|p| matches!(p, Piece::Diamond));
    if semicolon && diamond { return Err(invalid(span, "; and ◇ cannot both separate items in one pair of brackets")); }
    let mut parts = split(pieces, true)?;
    if diamond {
        // A row that is a single item is that item's major cell.
        let cells = diamond_rows(parts, span)?.into_iter().map(|nodes| {
            let row = row(nodes)?;
            Ok(match row.kind {
                NodeKind::ArrayLiteral(mut literal) if literal.cells.len() == 1 => Arc::make_mut(&mut literal).cells.pop().unwrap(), _ => vec![row]
            })
        }).collect::<Result<_, ParseFailure>>()?;
        return Ok(array_literal(cells, ListForm::Cells));
    }
    let cells = if semicolon {
        if parts.last().is_some_and(Vec::is_empty) { return Err(invalid(span, "a trailing ; leaves an empty item: [x] is already a one-item vector")); }
        if parts.iter().any(Vec::is_empty) { return Err(invalid(span, "empty item between semicolons")); }
        parts.into_iter().map(expression).collect::<Result<Vec<_>, _>>()?
    } else { items(parts.pop().unwrap())? };
    Ok(array_literal(cells, ListForm::Items))
}

/// `[…]` or `(…)` with a number marker, whose numbers the lexer has already read as the marker says. Every item must be a literal, and an empty `[]` is the empty vector of the marked numbers.
fn marked_literal(kind: NodeKind, span: &Span, mark: Mark) -> Result<NodeKind, ParseFailure> {
    if matches!(&kind, NodeKind::ArrayLiteral(literal) if literal.cells.is_empty()) { return Ok(NodeKind::Literal(zilde(mark.zero()))); }
    let node = Node { kind, span: span.clone() };
    if let Some(item) = non_literal(std::slice::from_ref(&node), &|_| false) {
        return Err(invalid(&item.span, &format!("{} needs every item to be a literal", mark.marker())));
    }
    Ok(node.kind)
}

/// The first item, at any depth, that isn't a literal, a key's colon or a node that `allowed` accepts. Lists, parentheses and runs are searched through.
pub(crate) fn non_literal<'a>(nodes: &'a [Node], allowed: &impl Fn(&NodeKind) -> bool) -> Option<&'a Node> {
    nodes.iter().find_map(|node| match &node.kind {
        NodeKind::Literal(_) | NodeKind::Function(Builtin::Primitive(Primitive::Keys)) => None,
        NodeKind::ArrayLiteral(literal) => literal.cells.iter().find_map(|cell| non_literal(cell, allowed)),
        NodeKind::Group(nodes) | NodeKind::Run(nodes) => non_literal(nodes, allowed), kind if allowed(kind) => None, _ => Some(node)
    })
}

/// Items separated by spaces: each run of nodes with no space between them is one item.
fn items(nodes: Vec<Node>) -> Result<Vec<Vec<Node>>, ParseFailure> {
    let mut runs: Vec<Vec<Node>> = Vec::new();
    for node in nodes {
        match runs.last_mut() { Some(run) if touching(run.last().unwrap(), &node) => run.push(node), _ => runs.push(vec![node]) }
    }
    runs.into_iter().map(expression).collect()
}

/// An expression outside brackets, or one item between semicolons: strands, then runs.
fn expression(nodes: Vec<Node>) -> Result<Vec<Node>, ParseFailure> {
    let nodes = runs(strands(nodes)?);
    subscripts_follow_items(&nodes)?;
    Ok(nodes)
}

/// Fails unless each subscript follows a node in its list. That node is the item the subscript touches, or after a space the run before it.
fn subscripts_follow_items(nodes: &[Node]) -> Result<(), ParseFailure> {
    if let Some(n @ Node { kind: NodeKind::Script(ScriptKind::Sub, _), .. }) = nodes.first() {
        return Err(invalid(&n.span, "a subscript selects from the item just before it, or after a space from the run before it"));
    }
    for n in nodes { if let NodeKind::Run(inner) = &n.kind { subscripts_follow_items(inner)? } }
    Ok(())
}

/// Literals separated by spaces form a strand, which becomes one vector literal. A literal that touches the one before it starts a new strand: in `⍣3'b'`, `3` is the operand and `'b'` the argument.
fn strands(nodes: Vec<Node>) -> Result<Vec<Node>, ParseFailure> {
    let (mut out, mut strand) = (Vec::with_capacity(nodes.len()), Vec::new());
    for node in nodes {
        if matches!(node.kind, NodeKind::Literal(_)) {
            if strand.last().is_some_and(|last| touching(last, &node)) { close_strand(&mut strand, &mut out)?; }
            strand.push(node);
            continue;
        }
        close_strand(&mut strand, &mut out)?;
        out.push(node);
    }
    close_strand(&mut strand, &mut out)?;
    Ok(out)
}

fn close_strand(strand: &mut Vec<Node>, out: &mut Vec<Node>) -> Result<(), ParseFailure> {
    if strand.len() < 2 { out.append(strand); return Ok(()); }
    let span = cover(strand);
    let items: Vec<_> = strand.drain(..).map(|n| if let NodeKind::Literal(v) = n.kind { v } else { unreachable!() }).collect();
    let value = Value::new([items.len()], items).described("invalid literal list").at(&span)?;
    out.push(Node { kind: NodeKind::Literal(value), span });
    Ok(())
}

/// Spaces separate runs, and so do error guards. The run holding an assignment's target takes in the `←` and its value, which runs to the next error guard. A target that touches its `←` stays flat within that run, because assignment chooses its own target there.
pub(crate) fn runs(nodes: Vec<Node>) -> Vec<Node> {
    let (mut result, mut part) = (Vec::with_capacity(nodes.len()), Vec::new());
    for node in nodes {
        if matches!(node.kind, NodeKind::ErrorGuard) {
            result.extend(assignments(std::mem::take(&mut part)));
            result.push(node);
        } else { part.push(node) }
    }
    result.extend(assignments(part));
    result
}

/// Whether `node` is written as a function: a primitive, an operator, a dfn, or parentheses round such nodes.
fn written_function(node: &Node) -> bool {
    match &node.kind {
        NodeKind::Function(_) | NodeKind::Operator(_) | NodeKind::Script(ScriptKind::Super, _) | NodeKind::Dfn(_) => true,
        NodeKind::Embedded(Value::Function(_) | Value::Operator(_)) => true, NodeKind::Group(inner) => inner.iter().all(written_function), _ => false
    }
}

/// Assignments bind from the right, so this works back from the last `←`. A chain such as `a←b←0` stays flat. A target that touches its `←` stays flat, because assignment chooses its own target there. A space before `←`, or before a modifier written as functions, as in `x +←1`, makes the whole run before it the target, as if parenthesised.
fn assignments(nodes: Vec<Node>) -> Vec<Node> {
    let mut segments = vec![Vec::new()];
    for node in nodes {
        let assign = matches!(node.kind, NodeKind::Assign);
        segments.last_mut().unwrap().push(node);
        if assign { segments.push(Vec::new()); }
    }
    let mut value: std::collections::VecDeque<Node> = finish(spaced(segments.pop().unwrap())).into();
    while let Some(mut segment) = segments.pop() {
        let assign = segment.pop().unwrap();
        let (mut out, mut target) = spaced(segment);
        let touches = target.last().is_some_and(|n| touching(n, &assign));
        let mut modifier = Vec::new();
        if touches && !out.is_empty() && target.iter().all(written_function) {
            let run = out.pop().unwrap();
            let run = match run.kind { NodeKind::Run(nodes) => Node { kind: NodeKind::Group(nodes), span: run.span }, _ => run };
            modifier = std::mem::replace(&mut target, vec![run]);
        } else if !touches && target.len() > 1 {
            let span = cover(&target);
            target = vec![Node { kind: NodeKind::Group(target), span }];
        }
        value.push_front(assign);
        for node in modifier.into_iter().rev().chain(target.into_iter().rev()) { value.push_front(node); }
        if out.is_empty() { continue; }
        // Runs before the target stay separate from it.
        let nodes = Vec::from(value);
        let span = cover(&nodes);
        out.push(Node { kind: NodeKind::Run(nodes), span });
        value = out.into();
    }
    value.into()
}

/// Nodes with no space between them form runs. Returns the finished runs and the last run, which is still open.
fn spaced(nodes: Vec<Node>) -> (Vec<Node>, Vec<Node>) {
    let (mut out, mut run): (Vec<Node>, Vec<Node>) = (Vec::with_capacity(nodes.len()), Vec::new());
    for node in nodes {
        if run.last().is_some_and(|last| !touching(last, &node)) { flush(&mut run, &mut out); }
        run.push(node);
    }
    (out, run)
}

fn flush(run: &mut Vec<Node>, out: &mut Vec<Node>) {
    if run.len() < 2 { out.append(run) } else {
        let span = cover(run);
        out.push(Node { kind: NodeKind::Run(std::mem::take(run)), span });
    }
}

/// Close the last run. A run that is the whole expression needs no wrapper.
fn finish((mut out, mut run): (Vec<Node>, Vec<Node>)) -> Vec<Node> {
    flush(&mut run, &mut out);
    if let [Node { kind: NodeKind::Run(inner), .. }] = out.as_mut_slice() { return std::mem::take(inner); }
    out
}

/// The position of the `:` in a bracketed `key:value` item: its first `:`, which follows keys, with no function before them.
pub(crate) fn key_colon(nodes: &[Node]) -> Option<usize> {
    let i = nodes.iter().position(|n| n.kind.primitive() == Some(Primitive::Keys))?;
    (i > 0 && nodes[..i].iter().all(key_node)).then_some(i)
}

/// Whether a node can stand before `:` as a key: a literal, a name, a group or brackets.
pub(crate) fn key_node(n: &Node) -> bool {
    matches!(n.kind, NodeKind::Literal(_) | NodeKind::Embedded(_) | NodeKind::Name(..) | NodeKind::Group(_) | NodeKind::ArrayLiteral(_))
}

/// The program in `source`, using a snapshot of the current numeric settings. Leading preference headers affect later literals in this parse without changing the session. A complete input can still have a binding or domain error.
pub fn parse(source: Arc<Source>) -> ParseStatus { parse_with_aliases(source, false) }

pub(crate) fn parse_with_aliases(source: Arc<Source>, aliases: bool) -> ParseStatus {
    match parse_in(source, &mut ParseContext::current(aliases)) { Ok(parsed) => ParseStatus::Complete(parsed), Err(failure) => failure.into() }
}

fn parse_in(source: Arc<Source>, context: &mut ParseContext) -> Result<Parsed, ParseFailure> {
    let tokens = lexed(&source, context, None)?;
    crate::settings::under(context.numeric, || parsed_tokens(&tokens, false))
}

/// Replace complete placeholder ranges before structural parsing. The final flag makes imported literal data participate in literal stranding, preserving weak kinds without serialization.
pub(crate) fn parse_embedded(source: Arc<Source>, parts: Vec<(std::ops::Range<usize>, Value, bool)>, aliases: bool) -> ParseStatus {
    let mut context = ParseContext::current(aliases);
    let tokens = match lexed(&source, &mut context, None) { Ok(tokens) => tokens, Err(failure) => return failure.into() };
    let mut tokens = tokens.into_iter().peekable();
    let mut replaced = Vec::new();
    let invalid = || {
        ParseStatus::Invalid(Error::new(ErrorKind::Syntax, "an embedded item must replace complete tokens in source order").at(&Span::whole(source.clone())))
    };
    for (range, value, literal) in parts {
        while tokens.peek().is_some_and(|t| t.span.range.start < range.start) { replaced.push(tokens.next().unwrap()); }
        if range.is_empty() || tokens.peek().is_none_or(|t| t.span.range.start != range.start) { return invalid(); }
        let mut end = range.start;
        while tokens.peek().is_some_and(|t| t.span.range.start < range.end) {
            end = tokens.next().unwrap().span.range.end;
            if end > range.end { return invalid(); }
        }
        if end != range.end { return invalid(); }
        replaced
            .push(Token { kind: if literal { TokenKind::Literal(value) } else { TokenKind::Embedded(value) }, span: Span { source: source.clone(), range } });
    }
    replaced.extend(tokens);
    match crate::settings::under(context.numeric, || parsed_tokens(&replaced, true)) {
        Ok(parsed) => ParseStatus::Complete(parsed), Err(failure) => failure.into()
    }
}

fn parsed_tokens(tokens: &[Token], embedded: bool) -> Result<Parsed, ParseFailure> {
    let statements = (Parser { tokens, pos: 0, embedded }).pieces(None).and_then(statements)?;
    Ok(Parsed { statements: statements.into_iter().map(|nodes| Statement { nodes, kind: StatementKind::Expression }).collect() })
}

/// A parse tree node for source tools: its kind, byte range, children and, for an `Error` node, its diagnostic.
pub struct SyntaxNode { pub kind: &'static str, pub range: std::ops::Range<usize>, pub children: Vec<SyntaxNode>, pub error: Option<Error> }

impl SyntaxNode {
    fn new(kind: &'static str, range: std::ops::Range<usize>, children: Vec<SyntaxNode>) -> Self { Self { kind, range, children, error: None } }

    fn shifted(mut self, by: usize) -> Self {
        self.range = self.range.start + by..self.range.end + by;
        self.children = self.children.into_iter().map(|c| c.shifted(by)).collect();
        self
    }

    /// Insert `node` under the deepest node whose range holds it, in source order.
    fn insert(&mut self, node: SyntaxNode) {
        if let Some(child) = self.children.iter_mut().find(|c| c.range.start <= node.range.start && node.range.end <= c.range.end) {
            return child.insert(node);
        }
        let i = self.children.partition_point(|c| c.range.start < node.range.start);
        self.children.insert(i, node);
    }
}

/// The parse tree of `text`. Kinds are `NodeKind` variant names, plus `Program`, `Statement`, `Body` for each dfn body, `Cell` for each array-literal cell, `Strand` for each strand of literals, `Comment`, and `Error` for lines that don't parse. A `Strand` has a `Literal` child for each item. Separators have no nodes.
pub fn syntax_tree(text: &str) -> SyntaxNode {
    let source = Source::new("<syntax>", text);
    let initial = ParseContext::current(false);
    let mut context = initial;
    let children = match parse_in(source.clone(), &mut context) {
        Ok(parsed) => context.statement_nodes(&parsed.statements), Err(_) => recovered(&source, initial)
    };
    let mut tree = SyntaxNode::new("Program", 0..text.len(), children);
    for (range, class) in highlight(text, false) { if class == "comment" { tree.insert(SyntaxNode::new("Comment", range, Vec::new())) } }
    tree
}

/// The statements of `source`, parsed in chunks of whole lines. A chunk grows a line at a time while it's incomplete. A chunk that is invalid, or incomplete at the end of the text, becomes an `Error` node, whose error span is a range of the whole text.
fn recovered(source: &Arc<Source>, mut context: ParseContext) -> Vec<SyntaxNode> {
    let text = source.text.as_str();
    let mut ends: Vec<usize> = text.match_indices('\n').map(|(i, _)| i + 1).chain([text.len()]).collect();
    ends.dedup();
    let (mut nodes, mut start) = (Vec::new(), 0);
    while start < text.len() {
        let mut lines = ends.iter().copied().filter(|&end| end > start).peekable();
        let (end, status) = loop {
            let end = lines.next().expect("a line ends after `start`");
            let mut next = context;
            match parse_in(Source::new("<syntax>", &text[start..end]), &mut next) {
                Err(ParseFailure::Incomplete(_)) if lines.peek().is_some() => continue,
                status => {
                    context = next;
                    break (end, status);
                }
            }
        };
        match status {
            Ok(parsed) => nodes.extend(context.statement_nodes(&parsed.statements).into_iter().map(|node| node.shifted(start))),
            Err(ParseFailure::Incomplete(mut error) | ParseFailure::Invalid(mut error)) => {
                if let Some(span) = &mut error.span { *span = Span { source: source.clone(), range: span.range.start + start..span.range.end + start }; }
                let stop = if text[..end].ends_with('\n') { end - 1 } else { end };
                nodes.push(SyntaxNode { error: Some(error), ..SyntaxNode::new("Error", start..stop, Vec::new()) });
            }
        }
        start = end;
    }
    nodes
}

impl ParseContext {
    fn statement_nodes(self, statements: &[Statement]) -> Vec<SyntaxNode> { statements.iter().map(|s| self.list_node("Statement", &s.nodes)).collect() }

    fn list_node(self, kind: &'static str, nodes: &[Node]) -> SyntaxNode {
        SyntaxNode::new(kind, cover(nodes).range, nodes.iter().map(|n| self.syntax_node(n)).collect())
    }

    fn syntax_node(self, node: &Node) -> SyntaxNode {
        if let Some(strand) = self.strand_node(node) { return strand; }
        let children = match &node.kind {
            NodeKind::Group(nodes) | NodeKind::Run(nodes) => nodes.iter().map(|n| self.syntax_node(n)).collect(),
            NodeKind::Scope(target, body) => vec![self.syntax_node(target), self.syntax_node(body)],
            NodeKind::ArrayLiteral(literal) => literal.cells.iter().map(|c| self.list_node("Cell", c)).collect(),
            NodeKind::Dfn(definition) => definition.bodies.iter().map(|body| self.body_node(body, &definition.span)).collect(), _ => Vec::new()
        };
        SyntaxNode::new(node.kind.name(), node.span.range.clone(), children)
    }

    /// Re-lexes a strand because its combined value no longer holds each item's source range.
    fn strand_node(mut self, node: &Node) -> Option<SyntaxNode> {
        let (NodeKind::Literal(_), Span { source, range }) = (&node.kind, &node.span) else { return None };
        let mut items: Vec<SyntaxNode> = Vec::new();
        let tokens = lexed(&Source::new("<syntax>", &source.text[range.clone()]), &mut self, None).ok()?;
        for token in tokens {
            let item = range.start + token.span.range.start..range.start + token.span.range.end;
            match token.kind {
                TokenKind::Literal(_) => items.push(SyntaxNode::new("Literal", item, Vec::new())),
                TokenKind::Script(ScriptKind::Super, _) | TokenKind::Operator(OperatorKind::Super(_)) => items.last_mut()?.range.end = item.end,
                _ => return None,
            }
        }
        (items.len() > 1).then(|| SyntaxNode::new("Strand", range.clone(), items))
    }

    fn body_node(self, body: &[Statement], dfn: &Span) -> SyntaxNode {
        let range = match (body.first(), body.last()) {
            (Some(first), Some(last)) => cover(&first.nodes).range.start..cover(&last.nodes).range.end, _ => dfn.range.start + 1..dfn.range.end - 1
        };
        SyntaxNode::new("Body", range, self.statement_nodes(body))
    }
}

impl NodeKind {
    fn name(&self) -> &'static str {
        match self {
            Self::Literal(_) => "Literal", Self::Embedded(_) => "Embedded", Self::Function(_) => "Function", Self::Operator(_) => "Operator",
            Self::Name(..) => "Name", Self::System(_) => "System", Self::Assign => "Assign", Self::Output => "Output", Self::ErrorGuard => "ErrorGuard",
            Self::Group(_) => "Group", Self::Run(_) => "Run", Self::Script(..) => "Script", Self::Scope(..) => "Scope", Self::ArrayLiteral(_) => "ArrayLiteral",
            Self::Dfn(_) => "Dfn", Self::Joiner(_) => "Joiner"
        }
    }
    /// The primitive that a glyph's node holds, or `None` for any other node.
    pub(crate) fn primitive(&self) -> Option<Primitive> {
        match self { Self::Function(Builtin::Primitive(p)) => Some(*p), Self::Embedded(Value::Function(f)) => f.as_primitive(), _ => None }
    }
}

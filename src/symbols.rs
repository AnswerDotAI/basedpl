//! Every glyph's kind, names and ranks, shared by completion, help and Python.
use crate::primitive::{OperatorKind, Primitive, Rank, WHOLE};
use rustymath::hashing::HashMap;
use std::sync::OnceLock;

// Glyph, simplified aliases, traditional aliases; an empty third field keeps the simplified spellings.
const HANZI: &[(&str, &str, &str)] = &[
    ("+", "加", ""), ("-", "减", "減"), ("×", "乘号", "乘號"), ("÷", "除", ""), ("⌊", "下", ""), ("⌈", "上", ""), ("|", "绝余", "絕餘"),
    ("*", "幂", "冪"), ("⊛", "对", "對"), ("○", "圆", "圓"), ("π", "周", ""), ("√", "根", ""), ("!", "阶拣", "階揀"), ("⍭", "素", ""),
    ("⨸", "因", ""), ("⌻", "零值", ""), ("¿", "掷抽", "擲抽"), ("∨", "析或", ""), ("∧", "极且", "極且"), ("⊼", "方否", ""),
    ("⊽", "双莫", "雙莫"), ("~", "非无", "非無"), ("=", "等", ""), ("≠", "别初", "別初"), ("<", "小", ""), ("≤", "限退", ""),
    (">", "大", ""), ("≥", "达进", "達進"), ("≡", "同深", ""), ("≢", "数异", "數異"), ("ρ", "形", ""), (",", "连", "連"),
    ("⍪", "接矩", ""), ("⌽", "转", "轉"), ("⍉", "翻", ""), ("↑", "取", ""), ("↓", "去拆", ""), ("↕", "窗", ""), ("⊂", "包", ""),
    ("⊆", "巢段", ""), ("⊃", "选合", "選合"), ("⌷", "索", ""), ("ι", "位", ""), ("↦", "至", ""), (":", "键卸", "鍵卸"),
    ("⍸", "处间", "處間"), ("∊", "属展", "屬展"), ("∪", "并独", "併獨"), ("∩", "交重", ""), ("⍷", "寻群", "尋群"),
    ("⍋", "升", ""), ("⍒", "降", ""), ("#", "复", "複"), ("⊤", "编", "編"), ("⊥", "译", "譯"), ("⌹", "解逆", ""), ("⊣", "左", ""),
    ("⊢", "右", ""), ("⍎", "行", ""), ("⍕", "文", ""), ("/", "总", "總"), ("⌿", "汇", "匯"), ("\\", "累", ""), ("⍀", "续", "續"),
    ("¨", "遍", ""), ("ᵇ", "按", ""), ("ᵘ", "单", "單"), ("⍨", "己换", "己換"), ("↣", "先", ""), ("↢", "后", "後"), ("⍤", "秩", ""),
    ("∘", "承", ""), ("⍠", "轴", "軸"), ("⍥", "经", "經"), (".", "内", "內"), ("⊗", "表", ""), ("⌸", "组", "組"), ("⁻", "反", ""),
    ("⍣", "次止", ""), ("⇄", "优", "優"), ("⊘", "兼", ""), ("∂", "导梯", "導梯"), ("⍚", "择", "擇"), ("@", "于", "於"),
    ("⌺", "邻", "鄰"), ("←", "是", ""), ("⎕", "出入", ""), ("•", "系", ""), ("α", "甲", ""), ("ω", "乙", ""), ("⍶", "丙", ""),
    ("⍹", "丁", ""), ("∇", "递", "遞"), ("⍢", "循", ""), ("⍝", "注", ""), ("◇", "句", ""), ("⁝", "隔", ""), ("?", "若", ""),
    ("¯", "负", "負"), ("∞", "永", ""), ("⍬", "空", ""), ("$t", "真", ""), ("$f", "假", ""), ("$n", "缺", ""), ("$a", "英", ""),
    ("$d", "码", "碼"), ("$m", "微", ""), ("$e", "错", "錯"),
];

fn hanzi(glyph: &str) -> [&'static str; 2] {
    HANZI.iter().find(|row| row.0 == glyph).map_or(["", ""], |&(_, simple, traditional)| [simple, if traditional.is_empty() { simple } else { traditional }])
}

/// The APL glyph that a Hanzi spelling names. Other characters stay unchanged.
pub fn canonical(c: char) -> char {
    if c < '\u{3400}' { return c; }
    static ALIASES: OnceLock<HashMap<char, char>> = OnceLock::new();
    *ALIASES.get_or_init(|| {
        HANZI.iter().filter(|&&(glyph, _, _)| !glyph.starts_with('$'))
            .flat_map(|&(glyph, simple, traditional)| simple.chars().chain(traditional.chars()).map(move |c| (c, glyph.chars().next().unwrap()))).collect()
    }).get(&c).unwrap_or(&c)
}

/// The `$` name (`$t`, `$f`, `$n`, `$a`, `$d`, `$m` or `$e`) that a Hanzi spelling names.
pub fn dollar(c: char) -> Option<&'static str> {
    if c < '\u{3400}' { return None; }
    static DOLLARS: OnceLock<HashMap<char, &'static str>> = OnceLock::new();
    DOLLARS.get_or_init(|| {
        HANZI.iter().filter(|&&(glyph, _, _)| glyph.starts_with('$'))
            .flat_map(|&(glyph, simple, traditional)| simple.chars().chain(traditional.chars()).map(move |c| (c, glyph))).collect()
    }).get(&c).copied()
}

/// Every `$` name and its simplified and traditional Hanzi spellings, for editors and tests.
pub fn dollars() -> Vec<(&'static str, [&'static str; 2])> {
    HANZI.iter().filter(|&&(glyph, _, _)| glyph.starts_with('$'))
        .map(|&(glyph, simple, traditional)| (glyph, [simple, if traditional.is_empty() { simple } else { traditional }])).collect()
}

/// The spelling of generated function and operator notation, independent of input preferences.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Notation { #[default] Apl, Simplified, Traditional }
impl Notation {
    pub fn glyph(self, glyph: &str) -> &str {
        let aliases = match self { Self::Apl => return glyph, Self::Simplified => hanzi(glyph)[0], Self::Traditional => hanzi(glyph)[1] };
        aliases.chars().next().map_or(glyph, |c| &aliases[..c.len_utf8()])
    }
}

/// A glyph's kind and names. `name` names the character, and its page in `ship/glyphs`. `monad` and `dyad` name what the glyph does: a function's monadic and dyadic forms, or an operator's derived function with one argument and with two. An operator's `monad` covers both valences when its `dyad` is empty. A syntax glyph's one name for what it does is its `monad`. An empty name means the glyph has no such name.
pub struct Symbol {
    pub glyph: &'static str, pub name: &'static str,
    /// `"function"`, `"monadic-operator"`, `"dyadic-operator"`, or a syntax kind: `"argument"`, `"literal"`, `"comment"`, `"system"` or `"syntax"`.
    pub kind: &'static str, pub monad: &'static str, pub dyad: &'static str,
    /// The monadic form's natural rank, and the dyadic form's left and right ranks, as BPL text such as `1` or `1 ∞`. `∞` is the whole argument. Each is empty when the glyph has no such form.
    pub monad_rank: String, pub dyad_ranks: String,
    /// Alternative single-character Hanzi spellings: simplified, then traditional. The first in each is the preferred output.
    pub hanzi: [&'static str; 2],
}

// Glyphs that are syntax, not functions or operators: glyph, name, kind, and the name for what it does.
const SYNTAX: &[(&str, &str, &str, &str)] = &[
    ("←", "left-arrow", "syntax", "assign"), ("⎕", "quad", "syntax", "io"), ("•", "bullet", "system", "system"),
    ("α", "alpha", "argument", "left-argument"), ("ω", "omega", "argument", "right-argument"), ("⍶", "alpha-underbar", "argument", "left-operand"),
    ("⍹", "omega-underbar", "argument", "right-operand"), ("∇", "del", "argument", "recursion"), ("⍢", "del-diaeresis", "argument", "operator-recursion"),
    ("⍝", "lamp", "comment", "comment"), ("◇", "diamond", "syntax", "separator"), ("⁝", "tricolon", "syntax", "token-separator"),
    ("?", "question", "syntax", "predicate"), ("¯", "overbar", "literal", "negative"), ("∞", "infinity", "literal", ""),
    ("⍬", "zilde", "literal", "empty"),
];

/// Every glyph: syntax, then primitives from their rows in `primitive/facts.rs` and operators from theirs in `primitive.rs`.
pub fn symbols() -> &'static [Symbol] {
    static SYMBOLS: OnceLock<Vec<Symbol>> = OnceLock::new();
    SYMBOLS.get_or_init(|| {
        let syntax = SYNTAX.iter().map(|&(glyph, name, kind, monad)| Symbol { glyph, name, kind, monad, dyad: "", monad_rank: String::new(),
            dyad_ranks: String::new(), hanzi: hanzi(glyph) });
        let primitives = Primitive::all().map(|p| {
            let info = p.info();
            let (monad, dyad) = (info.monad.facts.name, info.dyad.facts.name);
            let rank = |r: Rank| if r == WHOLE { "∞".to_string() } else { r.to_string() };
            let (monad_rank, dyad_ranks) = (rank(info.monad.rank), info.dyad.ranks.map(rank).join(" "));
            Symbol { glyph: info.glyph, name: info.name, kind: "function", monad, dyad, monad_rank, dyad_ranks, hanzi: hanzi(info.glyph) }
        });
        let operators = OperatorKind::all().map(|op| {
            let info = op.info();
            let [name, monad, dyad] = info.names;
            let kind = if info.dyadic() { "dyadic-operator" } else { "monadic-operator" };
            Symbol { glyph: info.glyph, name, kind, monad, dyad, monad_rank: String::new(), dyad_ranks: String::new(), hanzi: hanzi(info.glyph) }
        });
        syntax.chain(primitives).chain(operators).collect()
    })
}

/// What a key does: type text, or move to a dead-key state, which types nothing until the next key.
#[derive(PartialEq)]
pub enum Action { Text(String), State(String) }

/// Listed follow-ups come first; the remaining entries handle repeat, space and cancellation.
pub struct DeadState { pub terminator: String, keys: Vec<(char, Action)>, listed: usize }

impl DeadState {
    pub fn choices(&self) -> &[(char, Action)] { &self.keys[..self.listed] }
    pub fn action(&self, key: char) -> Option<&Action> { find(&self.keys, key) }
}

/// The shared key mapping in `python/basedpl/browser/layout.json`, which the macOS layout and the browser also read. Keys are US characters after Shift. `option` holds unshifted keys typed with Option.
pub struct KeyLayout {
    pub option: Vec<(char, Action)>, pub alt_aliases: Vec<(char, Action)>, pub states: HashMap<String, DeadState>, pub unshifted: HashMap<char, char>
}

impl KeyLayout {
    pub fn state(&self, name: &str) -> &DeadState { &self.states[name] }
    pub fn alt(&self, c: char) -> Option<&Action> { find(&self.alt_aliases, c).or_else(|| find(&self.option, c)) }
    pub fn display_keys<'a>(&'a self, keys: &'a [(char, Action)]) -> impl Iterator<Item = &'a (char, Action)> {
        keys.iter().filter(move |(key, action)| self.unshifted.get(key).and_then(|key| find(keys, *key)).is_none_or(|a| a != action))
    }
}

fn find(keys: &[(char, Action)], key: char) -> Option<&Action> { keys.iter().find(|(k, _)| *k == key).map(|(_, a)| a) }

pub fn layout() -> &'static KeyLayout {
    static LAYOUT: OnceLock<KeyLayout> = OnceLock::new();
    LAYOUT.get_or_init(|| {
        let json: serde_json::Value = serde_json::from_str(include_str!("../python/basedpl/browser/layout.json")).expect("valid key layout");
        let action = |a: &serde_json::Value| match a.as_str() {
            Some(text) => Action::Text(text.into()), None => Action::State(a["state"].as_str().expect("a state name").into())
        };
        let keys =
            |m: &serde_json::Value| m.as_object().expect("a key map").iter().map(|(k, a)| (k.chars().next().expect("a key"), action(a))).collect::<Vec<_>>();
        let option = keys(&json["option"]);
        let states = json["states"].as_object().expect("states").iter().map(|(name, s)| {
            let terminator = s["terminator"].as_str().expect("a terminator");
            let mut actions = keys(&s["keys"]);
            let listed = actions.len();
            let repeat = option.iter().filter_map(|(key, action)| matches!(action, Action::State(next) if next == name).then_some(*key));
            for key in repeat.chain([' ', '\x08', '\x1b']) {
                if find(&actions, key).is_none() { actions.push((key, Action::Text(if key.is_control() { "" } else { terminator }.into()))); }
            }
            (name.clone(), DeadState { terminator: terminator.into(), keys: actions, listed })
        }).collect();
        let unshifted = json["unshifted"].as_object().expect("unshifted keys").iter()
            .map(|(shifted, plain)| (shifted.chars().next().unwrap(), plain.as_str().unwrap().chars().next().unwrap())).collect();
        KeyLayout { option, alt_aliases: keys(&json["alt_aliases"]), states, unshifted }
    })
}

/// The keys that type `glyph`, shown beside each listed name: ` a` for Option-A, or ` c t` for Option-C then T. The shortest sequence wins. A dead key's terminator, such as `○` for Option-O, shows the key alone. An ASCII glyph, such as `+` or `|`, gives nothing, because it has a key of its own.
pub fn chord(glyph: &str) -> String {
    if glyph.is_ascii() { return String::new(); }
    let layout = layout();
    let mut queue: std::collections::VecDeque<(String, &[(char, Action)])> = [(String::new(), layout.option.as_slice())].into();
    while let Some((typed, keys)) = queue.pop_front() {
        for (key, action) in layout.display_keys(keys) {
            let sequence = format!("{typed} {key}");
            match action {
                Action::Text(text) if text == glyph => return sequence, Action::State(name) if layout.state(name).terminator == glyph => return sequence,
                Action::State(name) => queue.push_back((sequence, layout.state(name).choices())), Action::Text(_) => {}
            }
        }
    }
    String::new()
}

/// Every builtin function's spelling, its glyph's name or its system name without the `•`, and the names of its monadic and dyadic forms, as Python's `basedpl.functions` names them. System functions come first, so that a name that a glyph and a system function share, such as `hash`, names the glyph.
pub fn builtins() -> Vec<[&'static str; 4]> {
    let systems = crate::system::Entry::all().map(|entry| [entry.name(), entry.name().trim_start_matches('•'), "", ""]);
    systems.chain(symbols().iter().filter(|s| s.kind == "function").map(|s| [s.glyph, s.name, s.monad, s.dyad])).collect()
}

/// Every glyph's row, as `basedpl.symbols` and the browser's language bar read it: the fields of `Symbol`, and `shortcut`, the glyph's `chord`.
pub fn rows() -> serde_json::Value {
    let row = |s: &Symbol| {
        serde_json::json!({"glyph": s.glyph, "name": s.name, "kind": s.kind, "monad": s.monad, "dyad": s.dyad, "monad_rank": s.monad_rank,
            "dyad_ranks": s.dyad_ranks, "hanzi": s.hanzi, "shortcut": chord(s.glyph)})
    };
    symbols().iter().map(row).collect()
}

/// Language-bar buttons in display order. One insertion is a direct key; several form a menu whose label is the first insertion.
pub fn language_bar() -> serde_json::Value {
    const ORDER: &str = "¯¨○⎕⍭₅⁶⇄≡∨∧αω∆∇◇∊ι⊂⊃∩∪⊥⊤⊣⊢×÷⌊⌈≤≥≠√π";
    fn choices(state: &'static DeadState, out: &mut Vec<&'static str>) {
        fn push(out: &mut Vec<&'static str>, s: &'static str) { if !out.contains(&s) { out.push(s); } }
        push(out, &state.terminator);
        let mut keys: Vec<_> = state.choices().iter().collect();
        keys.sort_by_key(|(key, _)| key.to_digit(10).unwrap_or(10));
        for (_, action) in keys { match action { Action::Text(text) => push(out, text), Action::State(name) => choices(layout().state(name), out) } }
    }
    let mut buttons = vec![("⇄", vec!["←", "↑", "↓", "↕", "↦", "↢", "↣", "⇄"])];
    for (_, action) in &layout().option {
        if let Action::State(name) = action {
            let mut group = Vec::new();
            choices(layout().state(name), &mut group);
            buttons.push((group[0], group));
        }
    }
    let mut used: std::collections::HashSet<_> = buttons.iter().flat_map(|(_, group)| group.iter().copied()).collect();
    let preferred = ORDER.char_indices().map(|(i, c)| &ORDER[i..i + c.len_utf8()]);
    for glyph in preferred.chain(symbols().iter().map(|s| s.glyph)) { if !glyph.is_ascii() && used.insert(glyph) { buttons.push((glyph, Vec::new())); } }
    buttons.sort_by_key(|(glyph, group)| (group.is_empty(), ORDER.find(*glyph).unwrap_or(usize::MAX)));
    buttons.into_iter().map(|(glyph, choices)| serde_json::json!({"glyph": glyph, "choices": choices})).collect()
}

pub(crate) fn catalogue(_: Option<&crate::Value>, right: &crate::Value, _: &crate::Span) -> Result<crate::Value, crate::Error> {
    if !right.is_empty() { return Err(crate::Error::domain("•glyphs expects an empty argument")); }
    crate::json::from_value(serde_json::json!({"symbols": rows(), "bar": language_bar()}))
}

type NameMatch = (&'static str, &'static str);

// Exact names precede prefixes, then abbreviations of successive hyphen-separated parts. Keep every viable symbol for a longer query, even when it lost at this prefix.
fn ranked(query: &str, candidates: impl IntoIterator<Item = &'static Symbol>, mut viable: impl FnMut(&'static Symbol)) -> Vec<NameMatch> {
    let (mut found, mut best) = (Vec::new(), usize::MAX);
    for s in candidates {
        let ranked = [s.name, s.monad, s.dyad].into_iter().filter(|word| !word.is_empty()).filter_map(|word| {
            let letters = word.replace('-', "");
            let rank = if letters == query { 0 }
            else if letters.starts_with(query) { 1 } else {
                let mut rest = query;
                for part in word.split('-') {
                    let n = part.bytes().zip(rest.bytes()).take_while(|(a, b)| a == b).count();
                    if n == 0 { break; }
                    rest = &rest[n..];
                    if rest.is_empty() { break; }
                }
                if !rest.is_empty() { return None; }
                2
            };
            Some((rank, word))
        }).min_by_key(|&(rank, _)| rank);
        if let Some((rank, word)) = ranked {
            viable(s);
            if rank < best {
                found.clear();
                best = rank;
            }
            if rank == best { found.push((s.glyph, word)); }
        }
    }
    // A name that is a prefix of every other match wins: `om gives omega, `omu gives omega-underbar.
    if found.len() > 1 {
        let letters = |name: &str| name.replace('-', "");
        if let Some(&shortest) = found.iter().find(|a| found.iter().all(|b| letters(b.1).starts_with(&letters(a.1)))) { found = vec![shortest]; }
    }
    found
}

pub fn matches(query: &str) -> Vec<NameMatch> { ranked(&query.to_ascii_lowercase(), symbols(), |_| {}) }

/// Sorted spellings for browser input. The first spelling starting with the query has the same matches as the REPL.
fn spellings() -> Vec<(String, Vec<NameMatch>)> {
    fn visit(query: &mut String, candidates: &[&'static Symbol], rows: &mut Vec<(String, Vec<NameMatch>)>) {
        let mut viable = Vec::new();
        let found = ranked(query, candidates.iter().copied(), |s| viable.push(s));
        if viable.is_empty() { return; }
        for c in (b'a'..=b'z').rev() {
            query.push(c as char);
            visit(query, &viable, rows);
            query.pop();
        }
        if !rows.last().is_some_and(|(longer, answers)| longer.starts_with(query.as_str()) && answers == &found) { rows.push((query.clone(), found)); }
    }
    let mut rows = Vec::new();
    visit(&mut String::new(), &symbols().iter().collect::<Vec<_>>(), &mut rows);
    rows.reverse();
    rows
}

/// Precomputed input for browser editors, generated alongside the syntax grammar.
pub fn editor_input() -> serde_json::Value {
    fn keys(actions: &[(char, Action)]) -> serde_json::Value {
        serde_json::Value::Object(actions.iter().map(|(c, action)| {
            (c.to_string(), match action { Action::Text(text) => text.clone().into(), Action::State(next) => serde_json::json!({"state": next}) })
        }).collect())
    }
    let kb = layout();
    let states: std::collections::BTreeMap<_, _> =
        kb.states.iter().map(|(name, s)| (name, serde_json::json!({"terminator": s.terminator, "keys": keys(&s.keys)}))).collect();
    serde_json::json!({"bar": language_bar(), "spellings": spellings(),
        "keyboard": {"option": keys(&kb.option), "alt_aliases": keys(&kb.alt_aliases), "states": states}})
}

pub fn entry(line: &str, pos: usize, aliases: bool) -> Option<(usize, &str)> {
    let start = line[..pos].rfind('`')?;
    let prefix = &line[start + 1..pos];
    (prefix.bytes().all(|c| c.is_ascii_alphabetic()) && crate::syntax::in_code(&line[..start], aliases)).then_some((start, prefix))
}

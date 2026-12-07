//! Offline documentation shared by the command line and graphical frontends.
use crate::{Error, ErrorKind, Session, host::Regex};
use std::{collections::HashMap, sync::OnceLock};

struct Page { name: &'static str, title: &'static str, aliases: &'static [&'static str], text: &'static str }
struct HelpNav { title: &'static str, name: Option<&'static str>, children: &'static [HelpNav] }
include!("catalogue.inc");

const LLMS_PAGE: Page = Page { name: "llms", title: "Concise language reference", aliases: &[], text: super::LLMS };

#[derive(Clone, Copy)]
enum Target { Page(&'static Page), Section(&'static HelpNav) }

impl Target {
    fn name(self) -> &'static str { match self { Self::Page(p) => public_name(p.name), Self::Section(n) => n.title } }
    fn title(self) -> &'static str { match self { Self::Page(p) => p.title, Self::Section(n) => n.title } }
    fn path(self) -> Option<&'static str> { match self { Self::Page(p) => Some(p.name), Self::Section(_) => None } }
    fn text(self) -> Option<&'static str> { match self { Self::Page(p) => Some(p.text), Self::Section(_) => None } }
}

fn public_name(path: &'static str) -> &'static str { match path { "keyed" => "keyedarrays", "index" => "basedpl", _ => path } }

struct Entry { target: Target, glyph: Option<&'static str>, names: Vec<&'static str> }
impl Entry {
    fn open(&self, glyphs: Option<&mut Vec<&'static str>>) -> HelpReply {
        if let Some(out) = glyphs { out.extend(self.glyph); }
        let md = match self.target { Target::Page(p) => p.text.to_owned(), Target::Section(n) => browse(n.children) };
        HelpReply::manual(md)
    }
}

struct Catalogue { entries: Vec<Entry>, by_name: HashMap<String, usize> }

fn characters(s: &'static str) -> impl Iterator<Item = &'static str> {
    s.char_indices().map(move |(i, c)| &s[i..i+c.len_utf8()])
}

fn catalogue() -> &'static Catalogue {
    static CATALOGUE: OnceLock<Catalogue> = OnceLock::new();
    CATALOGUE.get_or_init(|| {
        let mut entries = Vec::new();
        for page in HELP.iter().chain([&LLMS_PAGE]) {
            let target = Target::Page(page);
            let mut names = vec![target.name(), target.title()];
            names.extend_from_slice(page.aliases);
            let stem = page.name.strip_prefix("glyphs/");
            names.extend(stem);
            let symbol = stem.and_then(|stem| crate::symbols::symbols().iter().find(|s| s.name == stem));
            if let Some(s) = symbol {
                names.extend([s.glyph, s.monad, s.dyad]);
                names.extend(s.hanzi.into_iter().flat_map(characters));
            }
            let punctuation: &[&str] = match stem {
                Some("error-guard") => &["::"], Some("braces") => &["{","}"], Some("brackets") => &["[","]"],
                Some("parentheses") => &["(",")"], Some("quote") => &["'", "\""], _ => &[],
            };
            names.extend(punctuation);
            entries.push(Entry { target, names, glyph: symbol.map(|s| s.glyph) });
        }
        fn sidebar(nodes: &'static [HelpNav], entries: &mut Vec<Entry>) {
            for node in nodes {
                if let Some(path) = node.name {
                    let entry = entries.iter_mut().find(|e| e.target.path() == Some(path)).expect("sidebar path must be a help page");
                    entry.names.push(node.title);
                } else { entries.push(Entry { target: Target::Section(node), glyph: None, names: vec![node.title] }); }
                sidebar(node.children, entries);
            }
        }
        sidebar(HELP_NAV, &mut entries);
        let mut by_name = HashMap::new();
        for (i, e) in entries.iter().enumerate() {
            for name in e.names.iter().filter(|s| !s.is_empty()) {
                if let Some(prev) = by_name.insert(name.to_lowercase(), i) {
                    assert!(prev == i, "help name {name:?} identifies both {:?} and {:?}", entries[prev].target.name(), e.target.name());
                }
            }
        }
        Catalogue { entries, by_name }
    })
}

fn entry_at_path(path: &str) -> Option<&'static Entry> {
    let path = path.strip_suffix(".md").unwrap_or(path);
    catalogue().entries.iter().find(|e| e.target.path() == Some(path))
}

fn exact(name: &str, source_token: bool) -> Option<&'static Entry> {
    let cat = catalogue();
    let name = if let Some(dollar) = name.parse::<char>().ok().and_then(crate::symbols::dollar) { dollar }
        else if let Some(crate::primitive::Builtin::System(entry)) = crate::primitive::Builtin::find(name) { entry.name() }
        else { name };
    if (!source_token || name.starts_with(['•', '$']) || name == "::" || name.parse::<char>().is_ok())
        && let Some(&i) = cat.by_name.get(&name.to_lowercase()) { return Some(&cat.entries[i]); }
    crate::syntax::is_script(name).then(|| &cat.entries[cat.by_name["scripts"]])
}

/// Help for a source token, without treating an unbound identifier as a documentation topic.
pub(crate) fn documentation(symbol: &str) -> Option<&'static str> { exact(symbol, true)?.target.text() }

fn excerpt(text: &str, at: usize) -> String {
    let start = text[..at].char_indices().rev().nth(40).map_or(0, |(i, _)| i);
    text[start..].chars().take(180).collect::<String>().replace('\n', " ")
}

fn match_page(e: &Entry, re: &Regex, bodies: bool) -> Result<Option<(u8, Option<String>)>, Error> {
    for &name in &e.names {
        if !name.is_empty() && re.find(name)?.is_some() { return Ok(Some((0, None))); }
    }
    if bodies && let Some(text) = e.target.text() {
        let mut fenced = false;
        for line in text.lines() {
            fenced ^= line.starts_with("```");
            if !fenced && line.starts_with('#') && re.find(line)?.is_some() { return Ok(Some((1, Some(excerpt(line, 0))))); }
        }
        if let Some(at) = re.find(text)? { return Ok(Some((2, Some(excerpt(text, at))))); }
    }
    Ok(None)
}

fn browse(nodes: &[HelpNav]) -> String {
    fn rows(nodes: &[HelpNav], level: usize, out: &mut Vec<String>) {
        for n in nodes {
            if let Some(path) = n.name { out.push(topic_link(public_name(path), Some(path), n.title)); }
            else { out.push(format!("\n{} {}\n", "#".repeat(level), n.title)); }
            rows(n.children, level + 1, out);
        }
    }
    let mut out = Vec::new();
    rows(nodes, 2, &mut out);
    out.join("\n")
}

fn topic_link(name: &str, path: Option<&str>, title: &str) -> String {
    let dest = path.map_or_else(|| format!("?topic={name}"), |p| format!("/{p}"));
    format!("- [`]help {name}`](<{dest}>): {title}")
}

pub(crate) struct HelpReply { pub text: String, pub markdown: String }
impl HelpReply {
    fn manual(markdown: String) -> Self { Self { text: markdown.clone(), markdown } }
}

fn help_topics(query: &str, bodies: bool, glyphs: Option<&mut Vec<&'static str>>) -> Result<HelpReply, Error> {
    if !bodies && query.is_empty() { return Ok(HelpReply::manual(browse(HELP_NAV))); }
    if !bodies && let Some(e) = exact(query, false) { return Ok(e.open(glyphs)); }
    let re = Regex::new(query, true)?;
    let mut hits = Vec::new();
    for e in &catalogue().entries {
        if let Some((rank, snippet)) = match_page(e, &re, bodies)? { hits.push((rank, e, snippet)); }
    }
    hits.sort_by_key(|(rank, e, _)| (*rank, e.target.name()));
    if hits.is_empty() { return Ok(HelpReply::manual(format!("No matching topics for {query:?}"))); }
    if !bodies && let Some(out) = glyphs { out.extend(hits.iter().filter_map(|(_, e, _)| e.glyph)); }
    let md = hits.into_iter().map(|(_, e, snippet)| {
        let title = topic_link(e.target.name(), e.target.path(), e.target.title());
        match snippet { None => title, Some(s) => format!("{title}\n  {s}") }
    }).collect::<Vec<_>>().join("\n");
    Ok(HelpReply::manual(md))
}

pub(crate) fn help_command(session: &Session, code: &str, glyphs: Option<&mut Vec<&'static str>>) -> Option<Result<HelpReply, Error>> {
    let code = code.trim();
    let (command, args) = code.split_once(char::is_whitespace).unwrap_or((code, ""));
    let args = args.trim();
    if command.eq_ignore_ascii_case("]help?") {
        return Some(if args.is_empty() { Err(Error::new(ErrorKind::Syntax, "usage: ]help? regex")) } else { help_topics(args, true, glyphs) });
    }
    if !command.eq_ignore_ascii_case("]help") { return None; }
    if args.eq_ignore_ascii_case("llms") { return Some(Ok(HelpReply::manual(super::LLMS.into()))); }
    if let Some(page) = args.strip_prefix('/').and_then(entry_at_path) { return Some(Ok(page.open(glyphs))); }
    let source = args.strip_suffix("-source").filter(|s| s.ends_with(char::is_whitespace));
    let name = source.unwrap_or(args).trim_end();
    if !name.is_empty() && let Some(info) = session.inspect(name) {
        if let Some(out) = glyphs { out.extend(exact(&info.source, true).and_then(|e| e.glyph)); }
        return Some(Ok(HelpReply { text: info.text(source.is_some()), markdown: info.markdown(source.is_some()) }));
    }
    Some(if source.is_some() { Err(Error::new(ErrorKind::Value, format!("name not found: {name}"))) } else { help_topics(name, false, glyphs) })
}

//! What the native build takes from its operating system and crates: the clock, files, the environment, Unicode normalization, `•fetch`'s transport and `•r`'s regular expressions. `host_web.rs` gives the browser's versions of the same functions. Each passes straight through to its host, and keeps the host's own behaviour and syntax.
use crate::cancel::check;
use crate::{Error, array::generated_len, data::{Request, Response}, regex::Match};
use std::{collections::HashMap, io, path::{Path, PathBuf}, sync::{OnceLock, RwLock}};

pub(crate) fn read(path: &Path) -> io::Result<Vec<u8>> { std::fs::read(path) }
/// The name that identifies the file at `path`, for `•load`'s cycle check.
pub(crate) fn canonical(path: &Path) -> PathBuf { std::fs::canonicalize(path).unwrap_or_else(|_| path.to_owned()) }
fn env_overrides() -> &'static RwLock<HashMap<String, Option<String>>> {
    static OVERRIDES: OnceLock<RwLock<HashMap<String, Option<String>>>> = OnceLock::new();
    OVERRIDES.get_or_init(Default::default)
}
/// Updates the environment variables `•host "env"` reports without mutating the process environment. `None` hides a variable.
pub fn set_env(updates: impl IntoIterator<Item = (String, Option<String>)>) {
    env_overrides().write().unwrap_or_else(std::sync::PoisonError::into_inner).extend(updates);
}
/// The environment variables, as names and values.
pub(crate) fn environment() -> Vec<(String, String)> {
    let overrides = env_overrides().read().unwrap_or_else(std::sync::PoisonError::into_inner);
    if overrides.is_empty() {
        return std::env::vars_os().map(|(k, v)| (k.to_string_lossy().into_owned(), v.to_string_lossy().into_owned())).collect();
    }
    let mut pending: HashMap<&str, Option<&str>> = overrides.iter().map(|(k, v)| (k.as_str(), v.as_deref())).collect();
    let mut vars: Vec<(String, String)> = std::env::vars_os().filter_map(|(k, v)| {
        let k = k.to_string_lossy().into_owned();
        match pending.remove(k.as_str()) {
            Some(Some(val)) => Some((k, val.to_owned())), Some(None) => None, None => Some((k, v.to_string_lossy().into_owned()))
        }
    }).collect();
    for (k, v) in pending { if let Some(val) = v { vars.push((k.to_owned(), val.to_owned())); } }
    vars
}
/// `text` in the Unicode normalization form `form`: `"NFC"`, `"NFD"`, `"NFKC"` or `"NFKD"`.
pub(crate) fn normalize(form: &str, text: &str) -> String {
    use icu_normalizer::{ComposingNormalizerBorrowed as Composing, DecomposingNormalizerBorrowed as Decomposing};
    match form {
        "NFC" => Composing::new_nfc().normalize(text).into_owned(), "NFD" => Decomposing::new_nfd().normalize(text).into_owned(),
        "NFKC" => Composing::new_nfkc().normalize(text).into_owned(), _ => Decomposing::new_nfkd().normalize(text).into_owned()
    }
}
/// The response to `request`, from the system's `curl`, run with an argument list. An interrupt stops it.
pub(crate) fn fetch(request: Request) -> Result<Response, Error> {
    let url = &request.url;
    let mut args: Vec<String> = ["--silent", "--show-error", "--location", "--include", "--write-out", "\\n%{size_header}"].map(String::from).into();
    if let Some(method) = &request.method { args.extend(["--request".into(), method.clone()]); }
    for (name, value) in &request.headers { args.extend(["--header".into(), format!("{name}: {value}")]); }
    if request.body.is_some() { args.extend(["--data-binary".into(), "@-".into()]); }
    args.extend(["--url".into(), url.clone()]);
    let out = curl(&args, request.body, url)?;
    // The headers of every response come first, then the body, then the headers' total size.
    let unreadable = || Error::io(url, "curl gave a response BPL can't read");
    let end = out.iter().rposition(|&b| b == b'\n').ok_or_else(unreadable)?;
    let size = std::str::from_utf8(&out[end + 1..]).ok().and_then(|s| s.parse::<usize>().ok()).filter(|&n| n <= end).ok_or_else(unreadable)?;
    let head = String::from_utf8_lossy(&out[..size]);
    let mut lines = head.split("\r\n\r\n").filter(|block| !block.is_empty()).last().unwrap_or("").lines();
    let status = lines.next().and_then(|line| line.split_whitespace().nth(1)?.parse::<i64>().ok()).ok_or_else(unreadable)?;
    let mut headers: Vec<(String, String)> = Vec::new();
    for (name, value) in lines.filter_map(|line| line.split_once(':')) {
        let (name, value) = (name.trim().to_ascii_lowercase(), value.trim());
        match headers.iter_mut().find(|(n, _)| *n == name) {
            Some((_, values)) => *values = format!("{values}, {value}"), None => headers.push((name, value.into()))
        }
    }
    Ok(Response { status, headers, body: out[size..end].to_vec() })
}

/// What the system's `curl` writes when run with `args`, given `body` as its input. An interrupt stops it.
#[cfg(not(target_os = "ios"))]
fn curl(args: &[String], body: Option<Vec<u8>>, url: &str) -> Result<Vec<u8>, Error> {
    use std::{io::{Read, Write}, process::{Command, Stdio}, time::Duration};
    let mut child = Command::new("curl").args(args).stdin(if body.is_some() { Stdio::piped() } else { Stdio::null() }).stdout(Stdio::piped())
        .stderr(Stdio::piped()).spawn().map_err(|e| Error::io("•fetch needs curl", e))?;
    if let (Some(body), Some(mut input)) = (body, child.stdin.take()) { std::thread::spawn(move || input.write_all(&body)); }
    let mut output = child.stdout.take().expect("stdout is piped");
    let reader = std::thread::spawn(move || { let mut out = Vec::new(); output.read_to_end(&mut out).map(|_| out) });
    while !reader.is_finished() { if let Err(e) = crate::cancel::pause(Duration::MAX) { let _ = child.kill(); return Err(e); } }
    let out = reader.join().expect("the reader doesn't panic").map_err(|e| Error::io(url, e))?;
    let status = child.wait().map_err(|e| Error::io(url, e))?;
    if status.success() { return Ok(out); }
    let mut message = String::new();
    child.stderr.take().expect("stderr is piped").read_to_string(&mut message).map_err(|e| Error::io(url, e))?;
    Err(Error::io(url, message.trim().trim_start_matches("curl: ")))
}

#[cfg(target_os = "ios")]
fn curl(_: &[String], _: Option<Vec<u8>>, url: &str) -> Result<Vec<u8>, Error> {
    Err(Error::io(url, "•fetch requires a native HTTP transport on iOS; the external curl transport is unavailable"))
}

/// A compiled pattern for `•r` and help search, in fancy-regex's syntax.
#[derive(Debug)]
pub(crate) struct Regex(fancy_regex::Regex);
fn regex_error(error: fancy_regex::Error) -> Error { Error::domain(error.to_string()) }
impl Regex {
    pub(crate) fn new(pattern: &str, insensitive: bool) -> Result<Self, Error> {
        fancy_regex::RegexBuilder::new(pattern).case_insensitive(insensitive).build().map(Self).map_err(regex_error)
    }
    pub(crate) fn find(&self, text: &str) -> Result<Option<usize>, Error> { self.0.find(text).map(|m| m.map(|m| m.start())).map_err(regex_error) }
    /// The number of groups, not counting the whole match.
    pub(crate) fn groups(&self) -> usize { self.0.captures_len() - 1 }
    /// Calls `f` with each match in `text`, and stops at its first error.
    pub(crate) fn each(&self, text: &str, mut f: impl FnMut(Match) -> Result<(), Error>) -> Result<(), Error> {
        let (mut previous, mut position) = (0, 0);
        for found in self.0.captures_iter(text) {
            let found = found.map_err(regex_error)?;
            let whole = found.get(0).expect("a match includes its whole match");
            position += text[previous..whole.start()].chars().count();
            previous = whole.start();
            let groups = found.iter().skip(1).map(|g| g.map_or("", |g| g.as_str()).to_owned()).collect();
            f(Match { text: whole.as_str().to_owned(), position, groups })?;
        }
        Ok(())
    }
    /// `text` with each match replaced by `template`: `$1`, `${name}` and `$$`.
    pub(crate) fn replace(&self, template: &str, text: &str) -> Result<String, Error> {
        let (mut result, mut end) = (String::new(), 0);
        for found in self.0.captures_iter(text) {
            let found = found.map_err(regex_error)?;
            check()?;
            let whole = found.get(0).expect("a match includes its whole match");
            result.push_str(&text[end..whole.start()]);
            found.expand(template, &mut result);
            generated_len(&[result.len() / 4])?;
            end = whole.end();
        }
        result.push_str(&text[end..]);
        Ok(result)
    }
}

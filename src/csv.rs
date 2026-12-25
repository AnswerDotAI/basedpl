use crate::cancel::check;
use crate::{Described, Error, Number, Span, Value, array::generated_len, data::{Columns, text as string}, keyed, number::Numeric};
use rustymath::{buffer::DType, error::Kind};
use std::{borrow::Cow, sync::Arc};

enum Fill { Number(Number), Text(String) }

struct Options {
    common: crate::data::Options, fill: Option<Number>, ifill: Option<Number>, separator: u8, quote: Option<u8>, escape: Option<u8>, double_quote: bool,
    trim: bool, decimal: char, thousands: Option<char>,
    /// The width of the floats that fields read as, the session's default width.
    width: rustymath::buffer::FloatWidth,
}

impl Options {
    fn new(left: Option<&Value>, import: bool) -> Result<Self, Error> {
        let mut allowed = vec!["separator", "quote", "escapechar", "doublequote", "decimal", "thousands", "trim", "header", "fill", "ifill", "fills"];
        allowed.extend(if import { &["missing", "types"][..] } else { &["forcequotes", "eol"][..] });
        let common = crate::data::Options::new(if import { "•csv" } else { "•csv⁻" }, left, None, &allowed)?;
        let fill = common.values.contains_key("fill").then(|| common.fill()).transpose()?;
        let ifill = common.values.get("ifill")
            .map(|v| v.as_number().filter(|n| n.integer().is_ok()).ok_or_else(|| Error::domain("CSV ifill must be a whole real number"))).transpose()?;
        let width = crate::number::Numeric::current().width;
        let mut opts = Self { common, fill, ifill, separator: b',', quote: Some(b'"'), escape: None, double_quote: true, trim: false, decimal: '.',
            thousands: None, width };
        let byte = |c: Option<char>| -> Result<Option<u8>, Error> {
            c.map(|c| {
                if c.is_ascii() && !matches!(c, '\r' | '\n' | '\0') { Ok(c as u8) }
                else { Err(Error::domain("CSV separator, quote and escape must be non-newline ASCII characters")) }
            }).transpose()
        };
        opts.separator = byte(opts.character("separator", Some(','))?)?.ok_or_else(|| Error::domain("CSV needs a separator"))?;
        opts.quote = byte(opts.character("quote", Some('"'))?)?;
        opts.escape = byte(opts.character("escapechar", None)?)?;
        opts.double_quote = opts.common.boolean("doublequote", true)?;
        opts.trim = opts.common.boolean("trim", false)?;
        opts.decimal = opts.character("decimal", Some('.'))?.filter(|c| matches!(c, '.' | ',')).ok_or_else(|| Error::domain("CSV decimal must be '.' or ','"))?;
        opts.thousands = opts.character("thousands", None)?;
        let special: Vec<_> = [Some(opts.separator), opts.quote, opts.escape].into_iter().flatten().collect();
        if special.iter().enumerate().any(|(i, c)| special[..i].contains(c)) { return Err(Error::domain("CSV separator, quote and escape must differ")); }
        if opts.thousands.is_some_and(|c| c == opts.decimal || c.is_ascii_digit() || matches!(c, '+' | '-' | 'e' | 'E' | '\r' | '\n')) {
            return Err(Error::domain("invalid CSV thousands separator"));
        }
        Ok(opts)
    }

    fn columns(&self, key: &str, names: &[Option<&str>]) -> Result<Vec<Option<Value>>, Error> {
        match self.common.columns(key)? {
            Columns::Named(named) => {
                if let Some(k) = named.keys().find(|k| !names.contains(&Some(k.as_str()))) {
                    return Err(Error::domain(format!("CSV {key} names no column {k:?}")));
                }
                Ok(names.iter().map(|n| n.and_then(|n| named.get(n).cloned())).collect())
            }
            Columns::Ordered(values) if values.len() == names.len() => Ok(values.into_iter().map(Some).collect()),
            Columns::Ordered(values) => Err(Error::new(Kind::Length, format!("CSV {key} gives {} values for {} columns", values.len(), names.len()))),
        }
    }

    fn fill(&self, specified: Option<Value>, integer: bool, numeric: bool) -> Result<Option<Fill>, Error> {
        let fill = specified.or_else(|| self.ifill.as_ref().filter(|_| integer).or_else(|| self.fill.as_ref().filter(|_| numeric)).cloned().map(Value::Number));
        fill.map(|v| match v {
            Value::Number(n) if n.as_complex().is_none() => Ok(Fill::Number(n)),
            _ => string(&v).map(Fill::Text).map_err(|_| Error::domain("CSV fills must be real numbers or text")),
        }).transpose()
    }

    fn character(&self, key: &str, default: Option<char>) -> Result<Option<char>, Error> {
        let Some(v) = self.common.values.get(key) else { return Ok(default); };
        let s = string(v)?;
        let mut chars = s.chars();
        let c = chars.next();
        if chars.next().is_some() { return Err(Error::new(Kind::Length, format!("CSV {key} needs one character or ''"))); }
        Ok(c)
    }

    fn number(&self, field: &str) -> Option<Number> {
        let mut field = Cow::Borrowed(field);
        if let Some(sep) = self.thousands {
            if field.contains(sep) {
                let integer_end = field.find([self.decimal, 'e', 'E']).unwrap_or(field.len());
                let integer = field[..integer_end].trim_start_matches(['+', '-']);
                let groups: Vec<_> = integer.split(sep).collect();
                if groups[0].is_empty() || groups[0].len() > 3 || groups.iter().any(|s| !s.bytes().all(|b| b.is_ascii_digit()))
                    || groups[1..].iter().any(|s| s.len() != 3) || field[integer_end..].contains(sep) { return None; }
                field = Cow::Owned(field.replace(sep, ""));
            }
        }
        if self.decimal != '.' {
            if field.contains('.') { return None; }
            field = Cow::Owned(field.replace(self.decimal, "."));
        }
        let digits = field.trim_start_matches(['+', '-']);
        if !digits.is_empty() && digits.bytes().all(|b| b.is_ascii_digit()) { return Number::decimal(&field).map(|n| Number::data_integer(n, self.width)); }
        let n = Number::float(field.parse::<f64>().ok()?, self.width);
        if n.is_infinite() && !matches!(digits.to_ascii_lowercase().as_str(), "inf" | "infinity") { return None; }
        Some(n)
    }
}

/// `•csv`: parse CSV text into a keyed vector of columns.
pub(crate) fn parse(left: Option<&Value>, right: &Value, _: &Span) -> Result<Value, Error> { import(&string(right)?, &Options::new(left, true)?) }

/// `•csv⁻`: CSV text for a vector of columns.
pub(crate) fn serialize(left: Option<&Value>, right: &Value, _: &Span) -> Result<Value, Error> { export(right, &Options::new(left, false)?) }

fn import(source: &str, opts: &Options) -> Result<Value, Error> {
    let header = opts.common.boolean("header", true)?;
    let missing = match opts.common.values.get("missing") {
        Some(v) => keyed::text_items(v).ok_or_else(|| Error::domain("expected text"))?.1, None => Vec::new()
    };
    let mut builder = csv::ReaderBuilder::new();
    builder.has_headers(false).delimiter(opts.separator).quoting(opts.quote.is_some()).quote(opts.quote.unwrap_or(b'"')).escape(opts.escape)
        .double_quote(opts.double_quote).trim(if opts.trim { csv::Trim::All } else { csv::Trim::None });
    let mut reader = builder.from_reader(source.as_bytes());
    // Each record's fields one after another, and where each field starts. Every record has as many fields as the first.
    let (mut fields, mut starts, mut count, mut record) = (String::with_capacity(source.len()), vec![0], 0, csv::StringRecord::new());
    while reader.read_record(&mut record).map_err(|e| Error::new(Kind::Length, format!("CSV {e}")))? {
        check()?;
        count = record.len();
        for field in &record {
            fields.push_str(field);
            starts.push(fields.len());
        }
    }
    let rows = generated_len(&[starts.len() - 1])?.checked_div(count).unwrap_or(0);
    let field = |row: usize, j: usize| &fields[starts[row * count + j]..starts[row * count + j + 1]];
    let names: Vec<_> = (0..count).map(|j| header.then(|| field(0, j))).collect();
    let types = opts.columns("types", &names)?;
    let fills = opts.columns("fills", &names)?;
    let mut result = Vec::with_capacity(count);
    for (j, (typed, specified)) in types.into_iter().zip(fills).enumerate() {
        check()?;
        // Each row's text, or `None` where it's empty or one of `missing`.
        let cells: Vec<_> = (usize::from(header)..rows).map(|i| Some(field(i, j)).filter(|s| !s.is_empty() && !missing.iter().any(|m| **m == **s))).collect();
        let name = names[j].map_or_else(|| (j + 1).to_string(), str::to_string);
        let text = typed.as_ref().is_some_and(|t| keyed::name(t).is_some());
        let integer = |dtype| matches!(dtype, Some(DType::Integer(_)));
        let mut parsed = Vec::new();
        let (numeric, integers) = if let Some(t) = &typed { (!text, integer(t.dtype())) } else {
            let mut int = true;
            for (i, s) in cells.iter().enumerate().filter_map(|(i, s)| s.map(|s| (i, s))) {
                let Some(n) = opts.number(s) else { parsed.clear(); break; };
                if parsed.is_empty() { parsed.reserve(cells.len() - i); }
                int &= integer(n.dtype());
                parsed.push(n);
            }
            (!parsed.is_empty(), !parsed.is_empty() && int)
        };
        let fill = opts.fill(specified, integers, numeric)?;
        let column = if numeric {
            let fill = match fill {
                Some(Fill::Number(n)) => n, None => Numeric::current().float(f64::NAN),
                _ => return Err(Error::domain(format!("CSV column {name:?} needs a numeric fill")))
            };
            let mut nums = parsed.into_iter();
            let numbers = cells.iter().enumerate().map(|(i, s)| match s {
                None => Ok(Value::Number(fill.clone())), Some(_) if typed.is_none() => Ok(Value::Number(nums.next().unwrap())), Some(s) => opts.number(s)
                    .map(Value::Number).ok_or_else(|| Error::domain(format!("CSV row {}, column {}: invalid number {s:?}", i + 1 + usize::from(header), j + 1)))
            }).collect::<Result<Vec<_>, _>>()?;
            let column = crate::data::imported(vec![cells.len()], numbers, |i| cells[i].is_none(), Value::integer(0)).described("invalid CSV column")?;
            crate::data::typed_column("•csv", &name, column, typed.as_ref(), cells.contains(&None))?
        } else {
            let fill = match fill {
                Some(Fill::Text(s)) => s, None => String::new(), _ => return Err(Error::domain(format!("CSV column {name:?} needs a text fill")))
            };
            let mut texts = keyed::Texts::default();
            keyed::texts(&[cells.len()], cells.iter().map(|s| texts.text(s.unwrap_or(&fill))).collect()).described("invalid CSV column")?
        };
        result.push(column);
    }
    if !header || count == 0 { return Value::from_parts(vec![count], result, keyed::text("")).described("invalid CSV table"); }
    keyed::vector(names.into_iter().flatten().map(Arc::from).collect(), result).described("CSV headers must be unique")
}

fn export(table: &Value, opts: &Options) -> Result<Value, Error> {
    if table.shape().len() != 1 { return Err(Error::new(Kind::Rank, "CSV export expects a vector of column vectors")); }
    let columns: Vec<_> = table.elements().collect();
    if columns.iter().any(|c| c.shape().len() != 1) { return Err(Error::new(Kind::Rank, "CSV columns must be vectors")); }
    let rows = columns.first().map_or(0, Value::len);
    if columns.iter().any(|c| c.len() != rows) { return Err(Error::new(Kind::Length, "CSV columns must have equal lengths")); }
    let keys = table.keys(0);
    let header = opts.common.boolean("header", keys.is_some())?;
    let names: Vec<_> = (0..columns.len()).map(|j| keys.and_then(|k| k.names()[j].as_deref())).collect();
    let fills = opts.columns("fills", &names)?.into_iter().zip(&columns).map(|(given, c)| opts.fill(given, matches!(c.dtype(), Some(DType::Integer(_))), true))
        .collect::<Result<Vec<_>, _>>()?;
    let force = match opts.common.values.get("forcequotes") {
        None => false,
        Some(v) => match v.as_number().and_then(|n| n.integer().ok()) {
            Some(0) => false, Some(2) => true, _ => return Err(Error::domain("CSV forcequotes is 0 (as needed) or 2 (all fields)"))
        },
    };
    if force && opts.quote.is_none() { return Err(Error::domain("CSV forcequotes needs quote")); }
    let ending = opts.common.text("eol", Some("\n"))?;
    let terminator = match ending.as_str() {
        "\n" => csv::Terminator::Any(b'\n'), "\r\n" => csv::Terminator::CRLF, _ => return Err(Error::domain("CSV eol must be LF or CRLF"))
    };
    let mut writer = csv::WriterBuilder::new().delimiter(opts.separator).quote(opts.quote.unwrap_or(b'"')).quote_style(if opts.quote.is_none() {
        csv::QuoteStyle::Never
    } else if force || opts.escape.is_some() { csv::QuoteStyle::Always }
    else { csv::QuoteStyle::Necessary }).double_quote(opts.double_quote).escape(opts.escape.unwrap_or(b'\\')).terminator(terminator).from_writer(Vec::new());
    let escaped = opts.quote.and(opts.escape).map(|e| (e as char, (e as char).to_string().repeat(2)));
    let write = |writer: &mut csv::Writer<Vec<u8>>, fields: &[String]| -> Result<(), Error> {
        for field in fields {
            if opts.quote.is_none() && (field.contains([opts.separator as char, '\r', '\n']) || fields.len() == 1 && field.is_empty()) {
                return Err(Error::domain("CSV field requires quoting"));
            }
            if !opts.double_quote && opts.escape.is_none() && opts.quote.is_some_and(|q| field.contains(q as char)) {
                return Err(Error::domain("CSV quote requires doublequote or escapechar"));
            }
        }
        let fields = fields.iter().map(|s| match &escaped {
            Some((e, doubled)) if s.contains(*e) => Cow::Owned(s.replace(*e, doubled).into_bytes()), _ => Cow::Borrowed(s.as_bytes())
        });
        writer.write_record(fields).map_err(|e| Error::domain(format!("CSV {e}")))
    };
    let mut fields = Vec::with_capacity(columns.len());
    if header {
        let keys = keys.filter(|k| k.complete()).ok_or_else(|| Error::domain("CSV headers require a key for every column"))?;
        fields.extend(keys.names().iter().flatten().map(|s| s.to_string()));
        write(&mut writer, &fields)?;
    }
    for i in 0..rows {
        check()?;
        fields.clear();
        for (j, c) in columns.iter().enumerate() {
            fields.push(field(&c.at(i), opts, fills[j].as_ref()).map_err(|mut e| {
                e.message = format!("CSV row {}, column {}: {}", i + 1, j + 1, e.message);
                e
            })?);
        }
        write(&mut writer, &fields)?;
    }
    let bytes = writer.into_inner().map_err(|e| Error::domain(format!("CSV {e}")))?;
    Ok(keyed::text(&String::from_utf8(bytes).unwrap()))
}

fn field(v: &Value, opts: &Options, fill: Option<&Fill>) -> Result<String, Error> {
    let invalid = || Error::domain("CSV cells must be real floats, integers or strings");
    if let Some(s) = keyed::name(v) {
        if matches!(fill, Some(Fill::Text(f)) if &*s == f) { return Ok(String::new()); }
        return Ok(if opts.trim { s.trim().to_owned() } else { s.to_string() });
    }
    let Value::Number(n) = v else { return Err(invalid()) };
    if n.is_nan() || matches!(fill, Some(Fill::Number(f)) if n.grade_order(f).is_eq()) { return Ok(String::new()); }
    let mut s = if let Some(t) = n.integer_text() { t } else {
        let x = n.as_float().ok_or_else(invalid)?;
        let s = x.to_string();
        if x.is_finite() && !s.contains(['.', 'e', 'E']) { format!("{s}.0") } else { s }
    };
    if opts.decimal != '.' { s = s.replace('.', &opts.decimal.to_string()); }
    if let Some(sep) = opts.thousands {
        let end = s.find([opts.decimal, 'e', 'E']).unwrap_or(s.len());
        let start = usize::from(s.starts_with('-'));
        if s[start..end].bytes().all(|b| b.is_ascii_digit()) { for pos in (start + 1..end).rev().filter(|&p| (end - p) % 3 == 0) { s.insert(pos, sep); } }
    }
    Ok(s)
}

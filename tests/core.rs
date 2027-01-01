use basedpl::{ErrorKind::*, EvalOptions, ParseStatus, Session, Source, Value as AplValue, Value::Character, parse};
use std::sync::Arc;
#[macro_use] mod common;
use common::*;

#[track_caller]
fn check(code: &str, expected: AplValue) { check_in(&Session::new(), code, expected); }

#[test]
fn explicit_output_without_echo() {
    let s = Session::new();
    let quiet = || basedpl::EvalOptions { echo: false, ..basedpl::EvalOptions::default() };
    let code = r#"1 ◇ ⎕←2 ◇ ⍎"3 ◇ ⎕←4 ◇ 5" ◇ 6"#;
    let r = s.eval_with(code, quiet());
    assert!(r.error.is_none());
    assert_eq!(r.output_text(), ["2", "4"]);
    assert_same(r.value, &float(6.0));
    assert_eq!(s.eval(code).output_text(), ["1", "2", "3", "4", "5", "6"]);
    for code in ["x←7", "+", "f←{⎕←ω ◇ ω+1} ◇ f 8"] {
        let r = s.eval_with(code, quiet());
        assert!(r.error.is_none(), "{code}: {:?}", r.error);
        assert_eq!(r.output_text(), if code.starts_with("f←") { vec!["8"] } else { vec![] });
    }
    let r = s.eval_with("⎕←9 ◇ 1÷'a'", quiet());
    assert_eq!(r.error.as_ref().unwrap().kind.name(), "DOMAIN");
    assert_eq!(r.output_text(), ["9"]);
    for code in ["]Display 1 2", "]help +", "]help f -source"] { assert!(!s.eval_with(code, quiet()).output_text().is_empty()); }
    let streamed = Arc::new(std::sync::Mutex::new(Vec::new()));
    let events = streamed.clone();
    let output =
        Arc::new(move |output: &basedpl::Output| events.lock().unwrap().push((matches!(output.kind, basedpl::OutputKind::Explicit), output.text().to_owned())));
    let r = s.eval_with("1 ◇ ⎕←2 ◇ 1÷'a'", basedpl::EvalOptions { output: Some(output), ..basedpl::EvalOptions::default() });
    assert_eq!(r.error.as_ref().unwrap().kind.name(), "DOMAIN");
    assert!(r.output_text().is_empty());
    assert_eq!(*streamed.lock().unwrap(), [(false, "1".into()), (true, "2".into())]);
    assert_eq!(s.eval("3").output_text(), ["3"]);
    equiv_in(&s, "x", "7");
}

/// A panic inside nested calls gives an INTERNAL error that no guard catches, and leaves the session's names, frames and settings as an error would.
#[test]
fn panics_become_errors() {
    let s = Session::new();
    s.eval("x←1 ◇ y←2 ◇ f←{y←3 ◇ {∞::0 ◇ ⎕←ω}ω}");
    let output = Arc::new(|_: &basedpl::Output| panic!("broken sink"));
    for code in ["f 5", "f¨5 6", "{f ω}⍤0 0#5", "f¨0#5"] {
        let r = s.eval_with(code, EvalOptions { output: Some(output.clone()), ..EvalOptions::default() });
        let error = r.error.expect("the sink panics");
        assert!(error.kind.name() == "INTERNAL" && error.message.starts_with("broken sink"), "{code}: {error}");
        equiv_in(&s, "z←7 ◇ x y z", "1 2 7");
        assert!(s.eval("ω").error.is_some_and(|e| e.kind.name() == "VALUE"), "{code}: the call's frame is still current");
    }
}

#[test]
fn calls_with_array_arguments() {
    let s = Session::new();
    s.eval("x←42 ◇ mean←+/÷≢ ◇ bad←{⎕←ω ◇ 1÷ω}");
    for (function, codes, expected) in [
        ("mean", vec!["1 2 3"], "2"), ("-", vec!["10ₓ", "[1 2]ₓ"], "[9 8]ₓ"), ("#₀", vec!["1 0", "2 2ρι4"], "[0 1◇]"),
        ("⊢", vec![r#"[1r3 2ₓ;"ab";0 3ρ0ₓ]"#], r#"[1r3 2ₓ;"ab";0 3ρ0ₓ]"#), ("{k←ω ◇ {k+ω}ω}", vec!["3ₓ"], "6ₓ"),
        ("{x←ω}", vec!["7"], "7"),
    ] {
        let args: Vec<_> = codes.iter().map(|c| run(c).unwrap().unwrap()).collect();
        let r = s.call_with(function, &args, basedpl::EvalOptions { echo: false, ..basedpl::EvalOptions::default() });
        assert!(r.error.is_none(), "{function}: {:?}", r.error);
        assert!(r.output_text().is_empty());
        assert_same(r.value, &run(expected).unwrap().unwrap());
    }
    assert_eq!(s.call("+", &[float(3.0)]).output_text(), ["3"]);
    let r = s.call("{}", &[float(3.0)]);
    assert!(r.value.is_none() && r.error.is_none() && r.output_text().is_empty());
    for (function, args, kind) in [
        ("+", vec![], "LENGTH"), ("+", vec![float(1.0); 3], "LENGTH"), ("", vec![float(1.0)], "SYNTAX"), ("1", vec![float(1.0)], "SYNTAX"),
        ("¨", vec![float(1.0)], "SYNTAX"), ("+ ◇ -", vec![float(1.0)], "SYNTAX"),
    ] { assert_eq!(s.call(function, &args).error.unwrap().kind.name(), kind); }
    let r = s.call("bad", &[AplValue::Character('a')]);
    assert_eq!(r.output_text(), ["'a'"]);
    let e = r.error.as_ref().unwrap();
    assert_eq!(e.kind.name(), "DOMAIN");
    assert_eq!(e.calls.last().unwrap().source.text, "bad");
    assert!(e.span.as_ref().unwrap().source.text.contains("bad←"));
    let r = s.call_with("{∇ω}", &[float(0.0)], basedpl::EvalOptions { timeout: Some(std::time::Duration::ZERO), ..basedpl::EvalOptions::default() });
    assert!(matches!(r.error.as_ref().unwrap().kind, Timeout));
    equiv_in(&s, "x", "42");
}

#[test]
fn cancellation_preserves_session_and_unwinds_calls() {
    use std::time::Duration;
    let s = Session::new();
    let r = s.eval_timeout("keep←42 ◇ ⎕←7 ◇ {∞::99 ◇ (+⍣({0}ˢ))ω}0", Duration::from_millis(10));
    assert!(matches!(r.error.as_ref().unwrap().kind, Timeout));
    assert_eq!(r.output_text(), ["7"]);
    equiv_in(&s, "keep+1", "43");
    s.set("u", AplValue::floats(vec![1_000_000], basedpl::buffer::FloatWidth::F64, (0..1_000_000).map(|i| f64::from(i) + 0.5)).unwrap()).unwrap();
    assert!(matches!(s.eval_timeout("∪u", Duration::from_millis(2)).error.unwrap().kind, Timeout));
    assert!(matches!(s.eval_timeout("⍭1000000000000ₓ", Duration::from_millis(2)).error.unwrap().kind, Timeout));
    let interrupt = basedpl::InterruptHandle::default();
    let handle = interrupt.clone();
    let cancel = std::thread::spawn(move || {
        std::thread::sleep(Duration::from_millis(10));
        handle.interrupt();
    });
    let r = s.eval_with("{∇ω}0", basedpl::EvalOptions { interrupt, timeout: Some(Duration::from_secs(2)), ..basedpl::EvalOptions::default() });
    cancel.join().unwrap();
    assert!(matches!(r.error.as_ref().unwrap().kind, Interrupt));
    equiv_in(&s, "keep", "42");
}

#[test]
fn execute_source_and_session() {
    let s = Session::new();
    let r = s.eval(r#"a←⍎"1+1 ◇ 2+2""#);
    assert_eq!(r.output_text(), ["2"]);
    assert_same(r.value, &float(4.));
    equiv_in(&s, "a", "4");
    let failed = s.eval(r#"⍎"⎕←7 ◇ 1÷'a'""#);
    assert!(failed.value.is_none());
    assert_eq!(failed.output_text(), ["7"]);
    assert_eq!(failed.error.unwrap().span.as_ref().unwrap().source.text, "⎕←7 ◇ 1÷'a'");
}

#[test]
fn numeric_constructors() {
    assert_eq!(AplValue::floats(vec![2], basedpl::buffer::FloatWidth::F64, vec![1.]).unwrap_err().name(), "LENGTH");
    assert_eq!(AplValue::floats(vec![1], basedpl::buffer::FloatWidth::F64, vec![-0.]).unwrap().as_floats().unwrap()[0].to_bits(), (-0f64).to_bits());
    assert_eq!(AplValue::number(num_rational::BigRational::new_raw(1.into(), 0.into())).unwrap_err().name(), "DOMAIN");
    assert_same(number(num_rational::BigRational::new_raw(2.into(), (-4).into())), &exact(-1, 2));
    assert_eq!(run("+/[1 2 3◇4 5 6]ₓ").unwrap().unwrap().view().unwrap().dtype(), basedpl::buffer::DType::Integer(basedpl::buffer::Width::U8));
}

#[test]
fn exact_results_and_readback() {
    for code in ["0.1|0.3", "3|6.000000000000001"] { assert!(run(code).unwrap().unwrap().same(&float(0.0)), "{code}"); }
    for code in [
        "1j2÷3j4", "×3j4", "÷1j2", "¯.5j2E¯1", "1E2j¯4E¯1", "1.7E308÷0.5j0.5", "5E¯324 ¯1.2345678901234567E200 1E¯100j2E100", "(⊽∘≥)ˢ",
        "((⊽∘≥)⁻)ˢ", "((⊽∘≥)ₓ)ˢ", "((~∘⊢)ᵇ)ˢ",
    ] {
        let a = run(code).unwrap().unwrap();
        assert!(run(&a.literal()).unwrap().unwrap().same(&a), "{code}");
    }
    let huge = format!("1{}", "0".repeat(400));
    assert_same(run(&format!("{huge}ᵣ÷{huge}ᵣ")).unwrap().unwrap(), &exact(1, 1));
    assert_same(run(&format!("{huge}1r{huge}0+0.5")).unwrap().unwrap(), &float(1.5));
    assert_same(run(&format!("{huge}ᵣ+0")).unwrap().unwrap(), &float(f64::INFINITY));
    assert_same(run(&format!("{huge}ᵣ+0j1")).unwrap().unwrap(), &number(num_complex::Complex64::new(f64::INFINITY, 1.0)));
}
#[test]
fn array_literal_completeness() {
    for code in ["[1 2 ◇", "(1 +", "[[{ω}1;2] ◇"] { assert!(matches!(parse(Source::new("partial", code)), ParseStatus::Incomplete(_))); }
    for code in ["[1 ◇ 2)", "(1 ◇ 2]", "[◇]", "(1 ◇ ◇ 2)", "[1;2 ◇ 3]"] {
        assert!(matches!(parse(Source::new("invalid", code)), ParseStatus::Invalid(_)));
    }
}

#[test]
fn retained_literals_keep_values_and_preferences() {
    let s = Session::new();
    equiv_in(&s, "f←{[1ₓ;2ₓ]} ◇ a←f 0 ◇ a.[0]←9ₓ ◇ f 0", "[1 2]ₓ");
    equiv_in(&s, r#"v←7 ◇ live←{["a":v]} ◇ live 0 ◇ v←8 ◇ (live 0).a"#, "8");
    equiv_in(&s, r#"•prefs ["float":64] ◇ empty←{[]} ◇ (•storage empty 0).kind"#, r#""float64""#);
    equiv_in(&s, r#"•prefs ["float":32] ◇ (•storage empty 0).kind"#, r#""float32""#);
}

#[test]
fn shy_results_and_signal_messages() {
    let s = Session::new();
    for (code, output) in [
        ("f←{a←1} ◇ f 0", vec![]), ("(f 0)", vec!["1"]), ("{2 ◇ f ω}0", vec![]), ("{\"DOMAIN\"::a←7 ◇ 1÷ω}'a'", vec![]),
        ("{f←{a←1} ◇ (+f+)3}0", vec![]), ("{⎕←7}0", vec!["7"]),
    ] {
        let r = s.eval(code);
        assert!(r.error.is_none(), "{code}: {:?}", r.error);
        assert_eq!(r.output_text(), output, "{code}");
    }
    for name in ["SYNTAX", "INDEX", "RANK", "LENGTH", "VALUE", "LIMIT", "DOMAIN"] {
        let error = run(&format!(r#"•signal "{name}""#)).unwrap_err();
        assert_eq!((error.kind.name(), error.message.as_str()), (name, "explicitly signalled"));
    }
}

fn exact(n: i64, d: i64) -> AplValue { AplValue::number(num_rational::BigRational::new(n.into(), d.into())).unwrap() }

#[test]
fn huge_shapes_saturate() {
    let session = Session::new();
    session.set("a", AplValue::empty(vec![usize::MAX, 0], float(0.)).unwrap()).unwrap();
    equiv_in(&session, "≢a", &format!("{}ₓ", i64::MAX));
    equiv_in(&session, "ρa", &format!("[{} 0]ₓ", i64::MAX));
}

#[test]
fn errors_and_evaluation_order() {
    // The right argument fails before the parenthesized left argument is evaluated.
    let e = run("(÷'a')+(×'b')").unwrap_err();
    assert_eq!(&e.span.as_ref().unwrap().source.text[e.span.as_ref().unwrap().range.clone()], "×");
    let e = run("¯2+1÷'a'").unwrap_err();
    assert_eq!(e.span.as_ref().unwrap().range, 5..7); // UTF-8 bytes, not glyph indices.
    assert_eq!(e.to_string(), "DOMAIN ERROR: expected numeric elements\n --> <input>:1:5\n¯2+1÷'a'\n    ^");
    let e = run("(2\n 1÷'a')").unwrap_err();
    assert!(e.to_string().contains("<input>:2:3\n 1÷'a')\n  ^"));
    let e = run("¯2+1r0").unwrap_err();
    assert_eq!(&e.span.as_ref().unwrap().source.text[e.span.as_ref().unwrap().range.clone()], "1r0");
}

#[test]
fn structural_completeness_and_source_lifetime() {
    assert!(matches!(parse(Source::new("test", "(2+⍝ )\n")), ParseStatus::Incomplete(_)));
    assert!(matches!(parse(Source::new("test", "(2+))")), ParseStatus::Invalid(_)));
    assert!(matches!(parse(Source::new("test", "('")), ParseStatus::Invalid(_)));
    let source = Source::new("old input", "(1÷'a')");
    let weak = Arc::downgrade(&source);
    // Parsing a domain error is non-executing; the same retained syntax can be evaluated later.
    let ParseStatus::Complete(parsed) = parse(source.clone()) else { panic!("expected complete input") };
    drop(source);
    let e = Session::new().eval_parsed(&parsed, EvalOptions::default()).error.unwrap();
    drop(parsed);
    assert!(e.to_string().contains("old input:1:3"));
    assert!(weak.upgrade().is_some());
    drop(e);
    assert!(weak.upgrade().is_none());
    // Flat evaluation is iterative, not one Rust stack frame per function application.
    equiv(&format!("{}1", "1+".repeat(10_000)), "10001");
}

#[test]
fn unicode_names() {
    equiv("😎←2 ◇ 中文←3 ◇ 한글←4 ◇ 😎+中文+한글", "9");
    equiv("加←7 ◇ _語←8 ◇ 加+_語", "15");
    equiv("x_1←7 ◇ x_12←8 ◇ x_1+x_12", "15");
    equiv("f←- ◇ f2", "¯2");
}

#[test]
fn greek_arguments_and_primitives() {
    equiv("2{α+ω}3", "5");
    equiv("op←{⍶ω} ◇ +op 3", "3");
    equiv("ρ[ι3◇3 4 5]", "2ₓ 3ₓ");
    equiv("⊛1", "0");
    let s = Session::new();
    for code in ["{⍺+ω}3", "{⍵}3", "⍳3", "⍴1 2", "⍟2", "1⋄2"] { assert!(s.eval(code).error.is_some(), "{code}"); }
}

#[test]
fn token_separator() {
    equiv("mean←(+/÷≢)⊢ ◇ w←1 1 2 ◇ temps←10 20 30 ◇ w⁝mean⌸temps", "15 30");
    equiv("(2×)⍣3⁝5", "40");
    equiv("(+/÷≢)⍤1⁝2 3ρι6", "1 4");
    equiv("m←[2 3]ρι6 ◇ i←1 ◇ 10÷√1++/⍠i⁝m", "10÷√1+3 12");
    equiv("m←2 3 4 5ρι120 ◇ +/⍠2 3⁝3 3↕m", "(+/⍠2 3)3 3↕2 3 4 5ρι120");
}

#[test]
fn highlight_classes_and_code_context() {
    let classes = |text: &'static str| basedpl::highlight(text, false).into_iter().map(|(range, class)| (&text[range], class)).collect::<Vec<_>>();
    let expected = [("ω", "argument"), ("∘", "dyadic-operator"), ("+", "function"), ("¨", "monadic-operator"), ("\"a+b\"", "string"), ("⍝ c+d", "comment")];
    assert_eq!(classes("ω∘+¨\"a+b\" ⍝ c+d"), expected);
    assert_eq!(classes("中文←2"), [("中文", "name"), ("←", "syntax"), ("2", "literal")]);
    // An unclosed string, as while typing, runs to the end of the text.
    assert_eq!(classes("x←1+\"a+"), [("x", "name"), ("←", "syntax"), ("1", "literal"), ("+", "function"), ("\"a+", "string")]);
    // A group's `ₓ` is part of its literal, or `⌊` after a group that holds anything else. `ⱼ` between two items joins them into a number.
    let expected = [
        ("1", "literal"), ("2", "literal"), ("ₓ", "literal"), ("+", "function"), ("x", "name"), ("+", "function"), ("1", "literal"),
        ("ₓ", "monadic-operator"), ("+", "function"), ("x", "name"), ("ⱼ", "literal"), ("y", "name"),
    ];
    assert_eq!(classes("[1 2]ₓ+(x+1)ₓ+xⱼy"), expected);
    // The end of the text is in code unless it is inside a comment or an unclosed literal.
    assert!(basedpl::in_code("\"a\"+", false) && basedpl::in_code("1 ⍝ c\n", false));
    assert!(!basedpl::in_code("1+\"a", false) && !basedpl::in_code("1 ⍝ c", false) && !basedpl::in_code("'", false));
    assert!(basedpl::in_code("1 注 中文", false) && !basedpl::in_code("1 注 中文", true));
}

#[test]
fn based_values() {
    let n = float(3.0);
    let unit = n.enclose().unwrap();
    check("3", n.clone());
    check("⊂3", unit.clone());
    check("⊂⊂3", unit.enclose().unwrap());
    check(",3", vector(&[3.]));
    assert!(!n.same(&unit));
    assert!(!unit.same(&vector(&[3.])));
}

#[test]
fn array_invariants() {
    let seven = float(7.0);
    let singleton = vector(&[7.0]);
    assert!(!seven.same(&singleton));
    assert!(seven.shape().is_empty());
    assert_eq!(singleton.shape(), &[1]);
    assert_eq!(AplValue::new(vec![2, 2], vec![float(1.0); 3]).unwrap_err().name(), "LENGTH");
    assert_eq!(AplValue::new(vec![], vec![]).unwrap_err().name(), "LENGTH");
    assert_eq!(AplValue::new(vec![usize::MAX, 2], vec![float(1.0)]).unwrap_err().name(), "LIMIT");
    let rows = AplValue::empty(vec![0, 3], float(0.0)).unwrap();
    let cols = AplValue::empty(vec![3, 0], float(0.0)).unwrap();
    assert!(!rows.same(&cols));
    assert!(rows.is_empty());
    assert_eq!(rows.shape(), &[0, 3]);
    assert!(AplValue::empty(vec![usize::MAX, 2, 0], float(0.0)).is_ok());
    assert_eq!(AplValue::empty(vec![], float(0.0)).unwrap_err().name(), "LENGTH");
    let text = AplValue::empty(vec![0, 3], Character('x')).unwrap();
    assert!(!rows.same(&text));
    assert_same(text.prototype(), &Character(' '));
    let normalized = AplValue::new(vec![1], vec![seven]).unwrap();
    assert_same(normalized, &singleton);
}

#[test]
fn axis_extension_shares_views_and_keeps_controls() {
    for (code, expected) in [
        ("10 20 ,₁ 30 40", "[10 30◇20 40]"), ("2#₁10 20", "[10 10◇20 20]"), ("2↑₁10 20", "[10 0◇20 0]"), ("+/₁10 20", "10 20"),
        ("+/₁ ₂10 20", "10 20"), ("{ω+1}₁10 20", "2 1ρ11 21"), ("{ω}⍠[¯1 2] 10 20", "2 1 1ρ10 20"),
        ("(2↑₁)⍠[\"fill\":¯1] 10 20", "[10 ¯1◇20 ¯1]"), (",₁/[10 20;30 40;50 60]", "[10 30 50◇20 40 60]"),
        ("10 20+₀[1 2 3◇4 5 6]", "[11 12 13◇24 25 26]"), ("⌽₀[1 2 3◇4 5 6]", "[4 5 6◇1 2 3]"), ("⌽₋₁[1 2 3◇4 5 6]", "[3 2 1◇6 5 4]"),
        ("⌽₀⁻[1 2◇3 4]", "[3 4◇1 2]"), ("(⊂₁)⁻ ⊂₁10 20", "2 1ρ10 20"), ("⊃₁⁻10 20", "⊃⁻₁10 20"),
        ("{+/,2#₁ω}∂10 20", "2 2"), ("{2#₁ω}¨[10 20;30 40]", "[[10 10◇20 20];[30 30◇40 40]]"),
    ] { equiv(code, expected); }
    for code in ["⌽₋₂10 20", "{ω}⍠[¯2 2] 10 20", "{ω}₁ ₁10 20"] { assert!(run(code).is_err(), "{code}"); }
}

#[test]
fn declared_ranks_match_rank() {
    // Wherever a primitive form succeeds, it gives what Rank gives at the form's declared ranks. A form may also reject arguments that Rank would extend over. No argument is empty, because Rank calls a function on a prototype cell when the frame is empty. `¿` is left out, because it's random. The dfn stops Rank calling the primitive on the whole argument.
    use basedpl::symbols::symbols;
    let s = Session::new();
    s.eval(r#"n←2 ◇ v←1 2 3 ◇ w←3 1 2 ◇ u←1 0 1 ◇ m←2 3ρι6 ◇ q←3 3ρ2 7 6 9 5 1 4 3 8 ◇ t←2 2 3ρι12 ◇ c←"abc" ◇ k←2 3ρ"abcdef" ◇ e←[1 2;3 4 5]"#);
    fails_in(&s, "LENGTH", &["1 2⌽2", "1 2⌽₀2"]);
    equiv_in(&s, "[⌽2;1⌽2;[1]⌽2;⌽⊂2]", "[2;2;2;⊂2]");
    let args = ["n", "v", "w", "u", "m", "q", "t", "c", "k", "e"];
    let mut differ = Vec::new();
    let mut compare = |direct: String, ranked: String| {
        if s.eval(&direct).error.is_some() { return; }
        let same = s.eval(&format!("({direct})≡({ranked})")).value.and_then(|v| v.as_number()).and_then(|n| n.as_bool());
        if same != Some(true) { differ.push(direct); }
    };
    for symbol in symbols().iter().filter(|s| s.kind == "function" && s.glyph != "¿") {
        let f = symbol.glyph;
        if !["", "∞"].contains(&symbol.monad_rank.as_str()) {
            for y in args { compare(format!("{f} {y}"), format!("{{{f} ω}}⍤({}) {y}", symbol.monad_rank)); }
        }
        if !["", "∞ ∞"].contains(&symbol.dyad_ranks.as_str()) {
            for x in args { for y in args { compare(format!("{x} {f} {y}"), format!("{x} {{α {f} ω}}⍤({}) {y}", symbol.dyad_ranks)); } }
        }
    }
    assert!(differ.is_empty(), "these differ from Rank at their declared ranks: {differ:?}");
    for body in ["{2×⍠⍬ω}", "{ω×⍠⍬2}"] { equiv(&format!("({body}⍤0)1 2 3"), "2 4 6"); }
    equiv("2({α×⍠⍬ω}⍤[0 0])1 2 3", "2 4 6");
}

#[test]
fn nested_prototypes_and_value_semantics() {
    // Dyalog 20 prototype examples, documentation-derived: https://docs.dyalog.com/20.0/programming-reference-guide/introduction/arrays/prototypes-and-fill-items/
    let nested = AplValue::new(vec![2], vec![vector(&[1.0, 2.0]), vector(&[3.0, 4.0, 5.0])]).unwrap();
    assert_same(nested.prototype(), &vector(&[0.0, 0.0]));
    let empty = AplValue::empty(vec![0], nested.prototype().clone()).unwrap();
    assert_same(empty.prototype(), &nested.prototype());
    let mixed = AplValue::new(vec![2], vec![float(88.0), Character('X')]).unwrap();
    let a = AplValue::new(vec![], vec![mixed]).unwrap();
    let expected = AplValue::new(vec![2], vec![float(0.0), Character(' ')]).unwrap();
    assert_same(a.prototype(), &expected);
    let saved = nested.clone();
    let mut detached: Vec<AplValue> = nested.elements().collect();
    detached[0] = float(9.0);
    let changed = AplValue::new(vec![2], detached).unwrap();
    assert!(!changed.same(&saved));
    drop(nested);
    assert_same(saved.prototype(), &vector(&[0.0, 0.0]));
}

#[test]
fn persistent_arrays_and_functions() {
    let s = Session::new();
    let r = s.eval("v←ι10");
    assert!(r.error.is_none());
    assert!(r.output_text().is_empty());
    assert_eq!(r.value.unwrap().shape(), &[10]);
    equiv_in! { &s;
        "+/v" => "45",
        "f←+ ◇ 2 f 3" => "5",
        "sum←+/ ◇ sum 1 2 3" => "6",
        "f/1 2 3" => "6",
        "ρv" => ",10ₓ",
        "a←v ◇ v←0 ◇ +/a" => "45",
    }
}

#[test]
fn stored_inputs_and_live_proofs() {
    let s = Session::new();
    equiv_in(&s, "x←2ₓ×ι3ₓ ◇ ⎕←x ◇ (x+240ₓ)≡[240 242 244]ₓ", "$t");
    equiv_in(&s, "x←10ₓ×ι3ₓ ◇ ⎕←x ◇ (x+240ₓ)≡[240 250 260]ₓ", "$t");
    equiv_in(&s, "v←¯3 4 ◇ x←⊼v ◇ y←√x ◇ ⎕←x ◇ y≡3 4", "$t");
}
#[test]
fn observed_counts_refill_shapes() {
    let s = Session::new();
    equiv_in(&s, "n←3 4 ◇ f←{nρω} ◇ ∧/(ρf 1)=[3 4]", "$t");
    equiv_in(&s, "n←5 6 ◇ ∧/(ρf 1)=[5 6]", "$t");
}

#[test]
fn derivative_replay_tracks_input_layouts() {
    let s = Session::new();
    assert!(s.eval("f←{+/(w×w)×ω} ◇ g←{(+/w×w)×+/ω}").error.is_none());
    for (n, sum) in [(5, 30), (7, 91), (3, 5), (5, 30)] {
        equiv_in(&s, &format!("w←ι{n} ◇ f∂2"), &sum.to_string());
        equiv_in(&s, "g∂1 2", &format!("{sum} {sum}"));
        equiv_in(&s, &format!("g∂ι{n}"), &format!("{n}ρ{sum}"));
    }
    equiv_in(&s, "rows←2 ◇ h←{+/, [rows 2]ρω} ◇ h∂1 2 3 4", "1 1 1 1");
    equiv_in(&s, r#"(•explain "h∂1 2 3 4").programs.event"#, r#"["replayed"]"#);
    equiv_in(&s, "rows←3 ◇ h∂1 2 3 4", "2 2 1 1");
    equiv_in(&s, r#"0<≢(•explain "{+/, [ω₀ 2]ρω}∂2 3 4 5").stopped"#, "$t");
}

#[test]
fn native_selection_functions_share_array_routes() {
    use rustymath::structure::{IndexPart, SliceBound, SliceSpec};
    let s = Session::new();
    let slice = SliceSpec { start: Some(SliceBound::Position(1)), stop: None, step: 2 };
    let selected = basedpl::Function::builtin("⊢").unwrap().selected(vec![IndexPart::Slice(Arc::new(slice))]).unwrap();
    s.set_function("selected", selected).unwrap();
    equiv_in(&s, "selected 10 20 30 40", "20 40");
    equiv_in(&s, "selected ι7", "1 3 5");
    equiv_in(&s, "(10×)@selected 1 2 3 4", "1 20 3 40");
    equiv_in(&s, "selected¨[1 2 3 4;5 6 7 8]", "[2 4;6 8]");
    equiv_in(&s, "loss←{+/selected ω} ◇ loss∂1 2 3 4", "0 1 0 1");
    equiv_in(&s, "loss∂ι6", "0 1 0 1 0 1");
    equiv_in(&s, "h←{+/⊢.[α] ω} ◇ [2 0]h∂10 20 30", "1 0 1");
    equiv_in(&s, "[1 1]h∂10 20 30", "0 2 0");
    equiv_in(&s, "g←+/∘(⊢.[[2 0]]) ◇ g∂10 20 30", "1 0 1");
    equiv_in(&s, r#"(•explain "g∂10 20 30").programs.event"#, r#"["replayed"]"#);
    equiv_in(&s, "g←+/∘(⊢.[[1 1]]) ◇ g∂10 20 30", "0 2 0");
    equiv_in(&s, r#"(•explain "g∂10 20 30").programs.event"#, r#"["replayed"]"#);
}

#[test]
fn primitive_bodies_share_fold_facts() {
    for (body, monad) in [("{α+ω}", Some("+3")), ("{x←α ◇ x+ω}", None)] {
        let s = Session::new();
        s.eval(&format!("f←{body}"));
        for argument in ["ι3", "ι5"] { equiv_in(&s, &format!("f/{argument}"), &format!("+/{argument}")); }
        equiv_in(&s, "f\\ι5", "+\\ι5");
        equiv_in(&s, "f/₁2 3ρι6", "+/₁2 3ρι6");
        if let Some(expected) = monad {
            equiv_in(&s, "f/⍬", "+/⍬");
            equiv_in(&s, "f 3", expected);
        } else {
            fails_in(&s, "DOMAIN", &["f/⍬"]);
            fails_in(&s, "VALUE", &["f 3"]);
        }
    }
    let s = Session::new();
    equiv_in(&s, "g←+ ◇ f←{α g ω} ◇ f/ι3", "+/ι3");
    equiv_in(&s, "g←× ◇ f/1+ι5", "×/1+ι5");
    equiv_in(&s, "calls←0 ◇ f←{calls+←1 ◇ α+ω} ◇ r←f/1 2 3 ◇ (r=6)∧calls=2", "$t");
    equiv_in(&s, "h←{ω} ◇ h∂←{7×α} ◇ f←{α+h ω} ◇ {f/ω}∂1 2 3", "1 7 49");
    equiv_in(&s, "f←{1+ω} ◇ f/1 2 3", "5");
    fails_in(&s, "DOMAIN", &["f/⍬"]);
}

#[test]
fn result_output_and_nonexecuting_parse() {
    let s = Session::new();
    equiv_in(&s, "x←2", "2");
    let r = s.eval("3 ◇ f←+");
    assert!(r.error.is_none());
    assert!(r.value.is_none());
    assert_eq!(r.output_text(), ["3"]);
    for _ in 0..2 { assert!(matches!(parse(Source::new("check", "x←99 ◇ ⎕←8")), ParseStatus::Complete(_))); }
    equiv_in(&s, "x", "2");
    assert!(s.eval("").value.is_none());
    assert!(s.eval("2+2").error.is_none());
    let r = s.eval("x←5 ◇ 1÷'a'");
    assert!(r.error.is_some());
    equiv_in(&s, "x", "5");
    // No whole-input transaction.
}

#[test]
fn binding_error_recovery() {
    let s = Session::new();
    s.eval("x←10");
    let r = s.eval("bad←{local←99 ◇ 1÷'a'} ◇ bad 0");
    assert_eq!(r.error.as_ref().unwrap().kind.name(), "DOMAIN");
    fails_in(&s, "VALUE", &["local"]);
    equiv_in(&s, "x", "10");
    fails_in(&s, "LIMIT", &["loop←{1+∇ω} ◇ loop 0"]);
    equiv_in(&s, "2+2", "4");
    fails_in(&s, "SYNTAX", &["ω←1"]);
}

#[test]
fn selective_error_preserves_binding() {
    let s = Session::new();
    equiv_in(&s, "x←1 2 3", "1 2 3");
    fails_in(&s, "LENGTH", &["x.[[0 1]]←9 8 7"]);
    equiv_in(&s, "x", "1 2 3");
    assert!(s.eval("{\"LENGTH\"::x ◇ x.[[0 1]]←9 8 7}0").error.is_none());
    equiv_in(&s, "x", "1 2 3");
}

#[test]
fn definitions_retain_only_needed_sources() {
    let source = Source::new("definition.bpl", "bad←{1÷ω}");
    let weak = Arc::downgrade(&source);
    let s = Session::new();
    assert!(s.eval_source(source, EvalOptions::default()).error.is_none());
    assert!(weak.upgrade().is_some());
    let error = s.eval("bad 'a'").error.unwrap();
    assert_eq!(error.span.as_ref().unwrap().source.name, "definition.bpl");
    assert_eq!(&error.span.as_ref().unwrap().source.text[error.span.as_ref().unwrap().range.clone()], "÷");
    assert!(s.eval("bad←+").error.is_none());
    assert!(weak.upgrade().is_some());
    drop(error);
    assert!(weak.upgrade().is_none());
    for _ in 0..2 { assert!(matches!(parse(Source::new("check", "f←{⎕←1\nω}")), ParseStatus::Complete(_))); }
    assert!(s.eval("f").error.is_some());
    assert!(matches!(parse(Source::new("check", "f←{⍝ }\n")), ParseStatus::Incomplete(_)));
}

#[test]
fn operator_categories_and_singleton_replicate() {
    // Dyalog 20: operators acquire their function operand before binding the next operator.

    // Dyalog 20 binding-strength and replicate documentation; not reference executions.
    let s = Session::new();
    for _ in 0..2 { equiv_in(&s, "op←{⍶ω} ◇ +op 3", "3"); }
    for code in ["r←/ ◇ +r 1 2 3", "r←/ ◇ sum←+r ◇ sum 1 2 3", "r←/ ◇ alias←r ◇ +(alias)1 2 3"] {
        let r = s.eval(code);
        assert!(r.error.is_none(), "{code}: {:?}", r.error);
        assert_same(r.value, &float(6.0));
    }
    for (code, expected) in [("(,2)#3 4", vec![3.0, 3.0, 4.0, 4.0]), ("1 0 1#,3", vec![3.0, 3.0])] {
        let r = s.eval(code);
        assert!(r.error.is_none(), "{code}: {:?}", r.error);
        assert_same(r.value, &vector(&expected));
    }
}

#[test]
fn spaced_operator_operands() {
    let s = Session::new();
    s.eval("w←1 2 3 ◇ m←2 3ρι6");
    for (spaced, grouped) in [
        ("0 1 0 ⊂⊢ ⌸ \"abc\"", "0 1 0(⊂⊢)⌸\"abc\""), ("+/÷≢ ⍤1m", "(+/÷≢)⍤1m"), ("+↢3 ⁻ 10", "(+↢3)⁻10"),
        ("+/w× ∂ 4 5 6", "(+/w×)∂ 4 5 6"), ("T←[1 2;3 4] ◇ i←[0] ◇ ≢ -÷ ¨T.¨[i]", "2ₓ"),
    ] {
        let expected = evaluated(&s, grouped).unwrap();
        assert_same(evaluated(&s, spaced), &expected);
    }
    equiv_in(&s, "√∘+/1 3 5", "(√+)/1 3 5");
    assert!(s.eval("⊂⊢∘⌸").error.is_some());
}

#[test]
fn long_assignment_chains() { assert_same(Session::new().eval(&format!("{}7", "a←".repeat(10_000))).value, &float(7.0)); }

#[test]
fn tolerant_equality_agrees_between_array_and_item_paths() {
    // `xs=c` works out once the range of floats tolerantly equal to `c`. A dfn under `¨` compares one pair at a time. The range's ends lie within a few floats of `c×(1-1e-14)` and `c÷(1-1e-14)`. The two must agree within 64 floats of those ends and of `c`.
    let mut state = 0x9e37_79b9_7f4a_7c15_u64;
    let mut next = move || {
        state ^= state << 13;
        state ^= state >> 7;
        state ^= state << 17;
        state
    };
    let mut numbers = vec![1.0, -1.0, 3.0, 0.1, 1e14, 1e300, -2.5e-300, f64::MIN_POSITIVE, 5e-324, f64::MAX];
    numbers.extend((0..2000).map(|_| f64::from_bits(next())).filter(|c| c.is_finite()));
    let steps = |mut x: f64, step: fn(f64) -> f64| { std::iter::from_fn(move || { x = step(x); Some(x) }).take(64) };
    let s = Session::new();
    for c in numbers {
        let ends = [c * (1.0 - 1e-14), c / (1.0 - 1e-14), c];
        let xs: Vec<f64> = ends.into_iter().flat_map(|end| steps(end, f64::next_up).chain(steps(end, f64::next_down)).chain([end])).collect();
        s.set("xs", AplValue::floats(vec![xs.len()], basedpl::buffer::FloatWidth::F64, xs).unwrap()).unwrap();
        s.set("c", float(c)).unwrap();
        let (array, items) = (s.eval("xs=c").value.unwrap(), s.eval("xs{α=ω}¨c").value.unwrap());
        assert!(array.same(&items), "c = {c:e}");
    }
}

#[test]
fn lexical_frames_are_reclaimed() {
    // At most 20,000 lexical frames can be alive at once. Each result below depends on frames being freed: 25,000 calls in one input, 25,000 tail calls, a recursion 15,000 deep in two inputs, and recursion after a LIMIT error. The tail calls in `keep` and `pass` still read `x` from the frame that defined their function.
    let s = Session::new();
    let cases = [
        ("outer←{x←2 ◇ add←{x+ω} ◇ +/add¨ωρ1} ◇ outer 25000", 75000.), ("+/outer¨25000ρ1", 75000.),
        ("deep←{ω=0?0;1+∇ω-1} ◇ deep 15000", 15000.), ("deep 15000", 15000.), ("count←{α←0 ◇ ω=0?α;(α+1)∇ω-1} ◇ count 25000", 25000.),
        ("even←{ω=0?1;odd ω-1} ◇ odd←{ω=0?0;even ω-1} ◇ even 25000", 1.),
        ("keep←{x←42 ◇ loop←{ω=0?x;∇ω-1} ◇ loop ω} ◇ keep 25000", 42.),
        ("pass←{x←42 ◇ op←{ω=0?⍶ ω;∇ω-1} ◇ ({x}op)ω} ◇ pass 25000", 42.), ("loop←{ω=0?a←7;(∇ω-1)} ◇ loop 25000", 7.),
        ("f←{\"DOMAIN\"::7 ◇ ω=0?1÷'a';∇ω-1} ◇ f 2000", 7.),
    ];
    let skipped = basedpl_testkit::reference::skipped("lexical_frames_are_reclaimed", cases.iter().map(|(code, _)| ("", *code))).unwrap();
    for (_, (code, expected)) in cases.into_iter().enumerate().filter(|(index, _)| !skipped.iter().any(|(i, _)| i == index)) {
        check_in(&s, code, float(expected));
    }
    assert_eq!(s.eval("f 20000").error.unwrap().kind.name(), "LIMIT");
    check_in(&s, "deep 15000", float(15000.));
    let source = Source::new("calls", "outer 25000");
    let weak = Arc::downgrade(&source);
    assert!(s.eval_source(source, EvalOptions::default()).error.is_none());
    assert!(weak.upgrade().is_none());
}

#[test]
fn diagnostic_width_and_call_context() {
    let s = Session::new();
    let error = s.eval("한←1 ◇\t한÷'a'").error.unwrap();
    assert_eq!(error.to_string(), "DOMAIN ERROR: expected numeric elements\n --> <input>:1:11\n한←1 ◇  한÷'a'\n          ^");
    assert!(s.eval_source(Source::new("old.bpl", "bad←{1÷ω} ◇ outer←{bad ω}"), EvalOptions::default()).error.is_none());
    let e = s.eval("outer 'a'").error.unwrap();
    assert_eq!(&e.span.as_ref().unwrap().source.text[e.span.as_ref().unwrap().range.clone()], "÷");
    assert_eq!(e.calls.iter().map(|s| &s.source.text[s.range.clone()]).collect::<Vec<_>>(), ["bad", "outer"]);
    assert!(e.to_string().contains("called from old.bpl:"));
    let deep = s.eval("down←{ω=0?1÷'a';1+down ω-1} ◇ down 100").error.unwrap();
    assert_eq!(deep.calls.len(), 101);
    assert_eq!(deep.to_string().matches("called from").count(), 6);
    assert!(deep.to_string().contains("95 more calls"));
    let empty = Source::new("empty.bpl", "f←{}");
    let weak = Arc::downgrade(&empty);
    s.eval_source(empty, EvalOptions::default());
    assert!(weak.upgrade().is_some());
    let result = s.eval("f 0");
    assert!(result.error.is_none() && result.value.is_none());
    s.eval("f←+");
    assert!(weak.upgrade().is_none());
}

#[test]
fn numeric_scripts_share_rank_index_and_power() {
    let s = Session::new();
    assert!(s.eval("a←2 3ρι6").error.is_none());
    for (code, explicit) in [
        ("+/¹a", "+/⍤1 a"), ("10 20+⁰ ¹a", "10 20(+⍤[0 1])a"), ("↑¹ ⁰ ¹a", "↑⍤[1 0 1]a"), ("⌽⁻¹a", "⌽⍤¯1 a"),
        ("ρ¹²a", "ρ⍤12 a"), ("⌽⁻ ¹a", "(⌽⁻)⍤1 a"), ("f←+/ ◇ f¹a", "+/⍤1 a"), ("a₀ ₁", "a.[0 1]"), ("+/₀a", "+/⍠0 a"),
        ("2 3² ³", "8 729"), ("v←2 3 ◇ v² ³", "64 729"), ("v←2 4 ◇ v⁻¹", "0.5 0.25"), ("s←² ◇ 2 s 99", "4 99"),
    ] {
        let actual = evaluated(&s, code).unwrap();
        let wanted = run(&format!("a←2 3ρι6 ◇ {explicit}")).unwrap_or_else(|e| panic!("{explicit}: {e}")).unwrap();
        assert!(actual.same(&wanted), "{code}: {actual:?} != {wanted:?}");
    }
    fails_in(&s, "LENGTH", &["+⁰ ¹ ² ³a"]);
    // The displayed inverse reparses; its minus cannot attach to the bound number.
    let output = s.eval("(+↢3)⁻");
    assert!(output.error.is_none());
    assert_eq!(output.output_text(), ["(+↢3)⁻"]);
    equiv_in(&s, "((+↢3)⁻)8", "5");
    equiv_in(&s, "f←{ω+3} ◇ f⁻←{ω-3} ◇ f⁻8", "5");
    for (script, input, expected) in [("²", "2", "4 99"), ("⁻¹", "2", "0.5 99"), ("₁", "10 20", "20 99")] {
        assert!(s.eval(&format!("op←{script}")).error.is_none());
        let shown = s.name_source("op").unwrap();
        equiv_in(&s, &format!("op←{shown} ◇ {input} op 99"), expected);
    }
    let tree = basedpl::syntax_tree("2 3²");
    let strand = &tree.children[0].children[0];
    assert_eq!(strand.kind, "Strand");
    assert_eq!(strand.children.iter().map(|n| &"2 3²"[n.range.clone()]).collect::<Vec<_>>(), ["2", "3²"]);
}

#[test]
fn inverse_batch_and_blocks_regressions() {
    let s = Session::new();
    for (expr, want) in [
        (r#"a←["row":"a" "b" ; "col":"x" "y"] : [1 2 ◇ 3 4] ◇ a ≡ ⊃(⊃⍠"col"⁻) a"#, "$t"),
        ("2↕⁻ (2↕[1 2 ◇ 3 4 ◇ 5 6])", "[1 2 ◇ 3 4 ◇ 5 6]"), ("2↣⊥⁻ 0.5", "[0.5]"), ("*⁻ₐ 2", "⊛2"), ("2π⁻ (2π 0.5)", "0.5"),
        ("⌽⁻⍤1 [1 2 ◇ 3 4]", "[2 1 ◇ 4 3]"), ("{+/0 1=⁻ω}∂ 0 1", "0 0"),
        (r#"r←•explain "{x←ω ◇ +/(,({x{α+2×ω}⁰ 1 2}⁰ 3 4))}∂ 1 2" ◇ [r.value; +/r.routes.calls×("batching"≡)¨r.routes.route]"#, "[2 2; 2ₓ]"),
        ("f←{a←⌽ω ◇ b←ω+1 ◇ c←2×b ◇ 4↑c,a} ◇ _←f⍣3 (1 2 3 4) ◇ f∂ 1 2 3 4", "[2 0 0 0 ◇ 0 2 0 0 ◇ 0 0 2 0 ◇ 0 0 0 2]"),
        ("f←{a←1⌽ω ◇ w←2↕a ◇ b←a+1 ◇ c←2×b ◇ (+/w),c} ◇ _←f¨10ρ⊂0.5+ι4 ◇ f∂ 1 2 3 4", "[0 1 1 0 ◇ 0 0 1 1 ◇ 1 0 0 1 ◇ 0 2 0 0 ◇ 0 0 2 0 ◇ 0 0 0 2 ◇ 2 0 0 0]"),
    ] { equiv_in(&s, expr, want); }
    fails_in(&s, "DOMAIN", &["([1; 0]↣×)⁻ [2; 0]", "0π⁻ 5", "(π↢0)⁻ 5", "2↣⊥⁻ ∞", "((100000000000000001ᵣ÷100000000000000000ᵣ)↣⊥)⁻ 1.0"]);
    assert!(s.eval(r#"" " ×⁻ 5"#).error.unwrap().message.contains("numeric"));
    fails_in(&s, "LIMIT", &["⍸⁻ [18446744073709551615ᵣ]"]);
}

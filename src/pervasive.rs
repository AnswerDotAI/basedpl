//! The pervasive functions on stored values, through rustymath's formulas.
//!
//! `formula` is the one map from a primitive to its rustymath formula object. `resolve` resolves that object into a `Kernel` for a call's argument kinds, and the facts that planning reads without kinds, such as `folds` and `truth_fold`, come from the same object. `map` applies a kernel to whole arrays, `number` to single numbers, and `scatter` to writes at positions through rustymath's `operation::at`. All three share one kind search, `searched`. Under dynamic kinds, a kernel that overflows runs again at the next integer kind. At 64 bits a kernel wraps (`Numeric::wraps`). A float kernel that fails an item outside its real domain runs again on complex numbers. Under static kinds, a failure ends the call, and `number` then gives the result item by item or the error. Folds, scans and inner products are in the submodules `fold`, `scan` and `product`.
//!
//! `copied_halves` runs a call with 16-bit floats on 32-bit copies of them, because the CPU runs 16-bit floats only for testing. Such a call rounds a function of several steps, such as `|`, once, where a 16-bit computation would round each step.
use crate::{
    Error, Number, Span, Value, agreement::{Agree, Agreement}, array::{Lanes, Promotion, Widening}, number::{Arithmetic, Halving, Math, Numeric},
    plan::{self, Kind, Pervasive}, primitive::{Comparison, Exact, FoldKind, Primitive, Real, Special}
};
use rustymath::{
    agreement::{Mapping, Missing, Read}, buffer::{Buffer, DType, FloatWidth, Floats, View, Width}, facts::{Op, Visit}, gather::Writes, operation::Kernel,
    reduce, search::Numbered, with_floats
};
use std::borrow::Cow;

/// The formula that `p` computes with `arity` arguments, or `None` where `p` has none. This is the one map from a primitive to its rustymath formula. `mathish` picks the Mathish forms, `integral` the floor quotient for `÷` on integers, and approximate forms compare within `t`. `○` and `○⁻¹` pick their formula by their code, which only `resolve` reads.
pub(crate) fn formula(p: Primitive, arity: usize, mathish: bool, integral: bool, t: rustymath::tolerant::Tolerance) -> Option<Op> {
    use crate::number::{Arithmetic::*, Math::*};
    use Comparison::*;
    Some(match (p, arity == 2) {
        (Primitive::Arithmetic(Plus), false) => Op::Conj,
        (Primitive::Arithmetic(Plus), true) => Op::Add,
        (Primitive::Arithmetic(Minus), false) => Op::Negate,
        (Primitive::Arithmetic(Minus), true) => Op::Subtract,
        (Primitive::Arithmetic(Times), false) => Op::Sign,
        (Primitive::Arithmetic(Times), true) => Op::Multiply,
        (Primitive::Arithmetic(Divide), false) => Op::Reciprocal,
        (Primitive::Arithmetic(Divide) | Primitive::Exact(Exact::Quotient), true) if integral || p == Primitive::Exact(Exact::Quotient) => {
            if mathish { Op::MathishFloorDivide(t) } else { Op::FloorDivide(t) }
        }
        (Primitive::Arithmetic(Divide), true) => { if mathish { Op::MathishDivide } else { Op::Divide } }
        (Primitive::Math(Magnitude), false) => Op::Abs,
        (Primitive::Math(Magnitude), true) => Op::Residue(t),
        (Primitive::Math(Floor) | Primitive::Exact(Exact::Floor), false) => Op::Floor(t),
        (Primitive::Math(Floor), true) => Op::Minimum,
        (Primitive::Math(Ceiling) | Primitive::Exact(Exact::Ceiling), false) => Op::Ceil(t),
        (Primitive::Math(Ceiling), true) => Op::Maximum,
        (Primitive::Math(Power), false) => Op::Exp,
        (Primitive::Math(Power), true) => Op::Pow,
        (Primitive::Math(Log), false) => Op::Ln,
        (Primitive::Math(Log), true) => { if mathish { Op::MathishLogb } else { Op::Logb } }
        (Primitive::Math(Circle), false) => Op::Cis,
        (Primitive::Math(Pi), _) => Op::PiTimes,
        (Primitive::Math(Root), false) => Op::Sqrt,
        (Primitive::Math(Root), true) => Op::Root,
        (Primitive::Real(Real::Sqrt), false) => Op::RealSqrt,
        (Primitive::Real(Real::Ln), false) => Op::RealLn,
        (Primitive::Real(Real::Pow), true) => Op::RealPow,
        (Primitive::Math(Factorial), false) => Op::Factorial,
        (Primitive::Math(Factorial), true) => Op::FlippedBinom,
        (Primitive::Math(Gcd), true) => Op::Gcd(t),
        (Primitive::Math(Lcm), true) => Op::Lcm(t),
        (Primitive::Math(Nand), true) => Op::Nand,
        (Primitive::Math(Nor), true) => Op::Nor,
        (Primitive::Math(Not), false) => Op::Not,
        (Primitive::Compare(Equal), true) => Op::Equal(t),
        (Primitive::Compare(NotEqual), true) => Op::NotEqual(t),
        (Primitive::Compare(Less), true) => Op::Less(t),
        (Primitive::Compare(LessEqual), true) => Op::LessEqual(t),
        (Primitive::Compare(Greater), true) => Op::Greater(t),
        (Primitive::Compare(GreaterEqual), true) => Op::GreaterEqual(t),
        (Primitive::Bitwise(table), _) => Op::Bitwise(table),
        (Primitive::Special(special), _) => match special {
            Special::Log1p => Op::Log1p, Special::Expm1 => Op::Expm1, Special::LambertW => Op::LambertW, Special::Gammaln => Op::Lgamma,
            Special::Digamma => Op::Digamma, Special::Erf => Op::Erf, Special::Erfc => Op::Erfc, Special::Erfinv => Op::Erfinv,
            Special::Polygamma => Op::Polygamma, Special::Beta => Op::Beta, Special::Gammainc => Op::Gammainc, Special::Betainc => Op::Betainc,
            Special::Sign => Op::Sign, Special::BetaincAt([a, b]) => Op::BetaincAt(f64::from_bits(a), f64::from_bits(b)), Special::BinomDn => Op::BinomDn,
            Special::BinomDk => Op::BinomDk, _ => return None
        },
        _ => return None,
    })
}

/// The identity of a fold by dyadic `p`, from its formula: the identity on the right, else on the left (`Formula::identity`), since an empty fold gives the identity whichever side it holds on. `None` where the formula declares no identity.
pub(crate) fn fold_identity(p: Primitive) -> Option<f64> {
    struct Of;
    impl Visit for Of {
        type Out = Option<f64>;
        fn visit<K: rustymath::facts::Formula<N>, const N: usize>(self, object: K) -> Self::Out {
            let id = object.identity();
            id.last().copied().flatten().or(id.first().copied().flatten())
        }
    }
    formula(p, 2, false, false, rustymath::tolerant::Tolerance::DEFAULT)?.visit(2, Of)
}

/// Whether `p` with two arguments, or with one where not `dyadic`, gives Booleans, from its formula (`Formula::BOOLEAN`).
pub(crate) fn booleans(p: Primitive, dyadic: bool) -> bool {
    struct Of;
    impl Visit for Of {
        type Out = bool;
        fn visit<K: rustymath::facts::Formula<N>, const N: usize>(self, _: K) -> bool { K::BOOLEAN }
    }
    let arity = 1 + usize::from(dyadic);
    formula(p, arity, false, false, rustymath::tolerant::Tolerance::DEFAULT).is_some_and(|op| op.visit(arity, Of))
}

/// `p`'s table on Booleans, from its formula: bit `2*x+y` for two arguments (`dyadic`), or bit `y` for one. A call, fold or scan of `gᵇ` with such a `g` runs as `Primitive::Bitwise` of the table (`Function::primitive_for`).
pub(crate) fn truth_table(p: Primitive, dyadic: bool) -> Option<u8> {
    struct Of;
    impl Visit for Of {
        type Out = Option<u8>;
        fn visit<K: rustymath::facts::Formula<N>, const N: usize>(self, object: K) -> Self::Out { object.truth_table() }
    }
    let arity = 1 + usize::from(dyadic);
    let table = formula(p, arity, false, false, rustymath::tolerant::Tolerance::DEFAULT)?.visit(arity, Of)?;
    Some(if dyadic { table } else { table & 3 })
}

/// The formula that `p` computes, resolved for arguments of types `types` in `variant` and compared within the tolerance of `variant`'s kind (`Numeric::tolerance_of`): the one rule that turns a call into a kernel. `code` is a constant left argument that picks the formula, as `○`'s does. A resolution depends on nothing else, so each one is kept and reused, and a call doesn't resolve its kernel again. `None` where `p` has no formula for them.
fn resolved(p: Primitive, code: Option<i64>, variant: rustymath::domain::Variant, types: &[DType], numeric: Numeric) -> Option<Kernel> {
    use crate::number::Math;
    type Key = (Primitive, Option<i64>, rustymath::domain::Variant, bool, [Option<DType>; 3], u64);
    thread_local! { static KERNELS: std::cell::RefCell<rustymath::hashing::HashMap<Key, Option<Kernel>>> = Default::default(); }
    thread_local! { static LAST: std::cell::RefCell<Option<(Key, Option<Kernel>)>> = const { std::cell::RefCell::new(None) }; }
    let tolerance = numeric.tolerance_of(variant.dtype);
    let mathish = numeric.mathish_at(variant.dtype);
    let key = (p, code, variant, mathish, std::array::from_fn(|i| types.get(i).copied()), tolerance.value().to_bits());
    // The last resolution is checked before the hash: one call's resolutions repeat their key back to back.
    if let Some(kernel) = LAST.with_borrow(|last| last.as_ref().filter(|(k, _)| *k == key).map(|(_, kernel)| kernel.clone())) { return kernel; }
    if let Some(kernel) = KERNELS.with_borrow(|kernels| kernels.get(&key).cloned()) { LAST.set(Some((key, kernel.clone()))); return kernel; }
    let circle = match p {
        Primitive::Math(Math::Circle) => Some((false, false)), Primitive::Math(Math::Arc) => Some((true, false)),
        Primitive::Real(Real::Circle) => Some((false, true)), Primitive::Real(Real::Arc) => Some((true, true)), _ => None
    };
    let kernel = match (circle, code) {
        (Some((inverse, real_part)), Some(code)) => types.last().and_then(|&kind| Kernel::circle(code, inverse, real_part, variant, [kind]).ok().flatten()),
        _ => formula(p, types.len(), mathish, types.iter().all(|kind| kind.is_integral()), tolerance)
            .and_then(|op| Kernel::of(op, variant, types).ok().flatten()),
    };
    KERNELS.with_borrow_mut(|kernels| kernels.insert(key, kernel.clone()));
    kernel
}

pub(crate) use rustymath::reduce::Reduce;

/// Whether `kernel` gives every result its result kind for any values of its argument types (`Kernel::may_raise`). That decides the integer kind a call computes at (`total`) and the functions a select can run on floats. A call's own operands can narrow it further, as a constant's value does (`Pervasive::never_fails`).
pub(crate) fn settles(kernel: &Kernel) -> bool { !kernel.may_raise() }

/// The variant that a call computes in at `dtype` under `numeric`: checked under dynamic kinds and wrapping where `dtype`'s integers wrap (`Numeric::wraps`). Mathish is the formula's own fact: `resolved` picks the Mathish formula.
pub(crate) fn variant(dtype: DType, numeric: Numeric) -> rustymath::domain::Variant {
    let wrapping = dtype.is_integral() && numeric.wraps(Some(dtype), numeric.fixed);
    rustymath::domain::Variant { dtype, checked: !numeric.is_static(), wrapping }
}

/// Whether `p` gives whole-number results from floats of `kind` under `numeric`, which `whole` makes integers: `⌊`, `⌈` and monadic `×` under dynamic kinds, and the `ₓ` forms of `⌊`, `⌈` and dyadic `÷` under either. Static kinds keep `⌊`, `⌈` and `×` in floats.
pub(crate) fn integral(p: Primitive, dyadic: bool, kind: DType, numeric: Numeric) -> bool {
    use crate::number::{Arithmetic::Times, Math::{Ceiling, Floor}};
    let exact = matches!(p, Primitive::Exact(Exact::Floor | Exact::Ceiling | Exact::Quotient));
    let whole = exact || !numeric.is_static() && !dyadic && matches!(p, Primitive::Math(Floor | Ceiling) | Primitive::Arithmetic(Times));
    whole && matches!(kind, DType::Float(_))
}

/// The whole floats `floats` as integers, saturating as Rust's `as` does (`Buffer::cast_results`): NaN gives 0, and an infinity or a value past the width gives the width's nearest limit, as `⌊2*70` gives the largest i64. Where integers wrap, the width is the `int` width. Otherwise it's the width that stores the floats' range (`ordinary_width`), from their least and greatest, so storage keeps the buffer as it is; i64 where those come out NaN.
fn whole(floats: View<'_>, numeric: Numeric) -> Buffer {
    use rustymath::reduce::{max, min};
    let range = match floats {
        View::Floats(f) if !numeric.wrapping() => with_floats!(f, |xs| {
            let (lo, hi) = (min(xs), max(xs));
            (!lo.is_nan() && !hi.is_nan()).then(|| rustymath::domain::Range { lo: lo.into(), hi: hi.into() })
        }),
        _ => None,
    };
    let width = if numeric.wrapping() { numeric.integer_width() } else { crate::array::ordinary_width_for(range) };
    Buffer::cast_results(floats, DType::Integer(width), false).expect("floats convert to integers")
}

/// `out`, `p`'s results computed at `kind`, with its whole results as integers where `integral` says `p` gives them.
fn whole_results(p: Primitive, dyadic: bool, kind: DType, out: Buffer, numeric: Numeric) -> Buffer {
    if integral(p, dyadic, kind, numeric) && matches!(out.view(), View::Floats(_)) { whole(out.view(), numeric) } else { out }
}

/// `n`, `p`'s result computed at `kind`, as an integer where `integral` says `p` gives one (`whole_results`).
fn whole_number(p: Primitive, dyadic: bool, kind: DType, n: Number, numeric: Numeric) -> Number {
    let (true, Ok(x)) = (integral(p, dyadic, kind, numeric), n.to_float()) else { return n };
    match Value::from_buffer_at(Vec::<usize>::new(), whole(View::Floats(Floats::F64(&[x])), numeric), numeric.fixed).map(|v| v.at(0)) {
        Ok(Value::Number(m)) => m, _ => n
    }
}

/// The circle code that the constant `c` is, for the kernels of `○`, when it stands for a whole number (`real::integer`).
pub(crate) fn circle_code(c: f64) -> Option<i64> { crate::number::real::integer(c).ok() }
/// The code that `left`, the left argument of a function whose left argument picks its formula, as `○`'s does, gives: a real whole number, as `circle_code` reads it. The one reader of such a code, for eager calls and `∂` alike. `None` for anything else.
pub(crate) fn code_of(left: &Value) -> Option<i64> { left.as_real().and_then(circle_code) }

/// `run` on `values` with their 16-bit floats copied as 32-bit floats (`Halving::operand`), and its result rounded as `halving` rounds it (`rounded`). A call that runs at its own width (`Halving::Off`) runs on `values` themselves. Scatters and grouped folds run this way, because basedpl has no 16-bit instances of them. rustymath's function objects have 16-bit forms, which compute each item in 32 bits, and Python's functions use those. `Number::halves` applies the same rules to numbers.
fn copied_halves(values: &[Option<&Value>], halving: Halving, run: impl FnOnce(&[Option<&Value>]) -> Option<Value>) -> Option<Value> {
    if halving == Halving::Off { return run(values); }
    let copies: Vec<_> = values.iter().map(|v| v.map(|v| at_kind(v, |d| halving.operand(d)).map_or(Cow::Borrowed(v), Cow::Owned))).collect();
    run(&copies.iter().map(|v| v.as_deref()).collect::<Vec<_>>()).map(|value| rounded(value, halving))
}

/// `value` with its floats at the width of the kind that `rule` gives its kind: 16-bit floats as a call that `Numeric::halving` widens reads them (`Halving::operand`), or 32-bit float results as the call rounds them (`Halving::result`). A pending copy converts its source (`fusion::at_width`). `None` where the kind stays.
fn at_kind(value: &Value, rule: impl Fn(DType) -> DType) -> Option<Value> {
    let dtype = value.dtype()?;
    let DType::Float(width) = rule(dtype) else { return None };
    (DType::Float(width) != dtype)
        .then(|| crate::fusion::at_width(value, width).unwrap_or_else(|| value.to_float_width(width).expect("reals convert to another float width")))
}

/// `value` with its 32-bit float results rounded to 16 bits where `halving` rounds them (`Halving::result`).
fn rounded(value: Value, halving: Halving) -> Value { at_kind(&value, |d| halving.result(d)).unwrap_or(value) }

/// The kind search that `map`, `number` and `scatter` share. From `dtype`, it gets a kernel from `kernel` for each kind's variant and runs `attempt` through it. A Boolean kind with no kernel tries the next kind. Under dynamic kinds, an `Overflow` reruns at the next integer kind (`next_kind`). At 64 bits the variant wraps (`variant`) and reports no overflow. A `Domain` failure at a float kind reruns complex. A failure at an integer kind never reruns as floats. Gives `attempt`'s result and the kind it ran at, `None` where no kind has a kernel, or the failure that ended the search, which under static kinds is any failure.
fn searched<R>(
    mut dtype: DType, numeric: Numeric, kernel: impl Fn(rustymath::domain::Variant) -> Option<Kernel>,
    mut attempt: impl FnMut(&Kernel) -> Result<R, rustymath::error::Error>) -> Result<Option<(R, DType)>, rustymath::error::Error> {
    use rustymath::error::Kind;
    loop {
        let variant = variant(dtype, numeric);
        let Some(kernel) = kernel(variant) else {
            match next_kind(dtype, numeric).filter(|_| dtype == DType::Boolean) { Some(next) => { dtype = next; continue; } None => return Ok(None) }
        };
        match attempt(&kernel) {
            Ok(result) => return Ok(Some((result, dtype))),
            Err(e) if numeric.is_static() => return Err(e),
            Err(e) => match (e.kind, dtype, next_kind(dtype, numeric)) {
                (Kind::Overflow, DType::Boolean | DType::Integer(_), Some(next)) => dtype = next, (Kind::Domain, DType::Float(_), _) => dtype = dtype.complex(),
                _ => return Err(e)
            },
        }
    }
}

/// `searched` through `p`'s formula (`resolve`) on arguments of kinds `types`, from `dtype`, which `first_kind` refines for integers. `code` is a constant left argument that picks the formula, as `○`'s does.
fn computed<R>(
    p: Primitive, code: Option<i64>, types: &[DType], mut dtype: DType, numeric: Numeric, attempt: impl FnMut(&Kernel) -> Result<R, rustymath::error::Error>
) -> Result<Option<(R, DType)>, rustymath::error::Error> {
    if dtype.is_integral() {
        dtype = first_kind(p, types.len() == 2, types.first().copied().filter(|_| types.len() == 2), types.last().copied(), dtype, numeric);
    }
    searched(dtype, numeric, |variant| resolved(p, code, variant, types, numeric), attempt)
}

/// Reads of `args` as rustymath kernels take them, with each value's kind: each value through its mapping onto `len` items, with `missing` for the positions a mapping reaches no item at. `None` where a value isn't compact.
pub(crate) fn with_reads<R, const N: usize>(args: [(&Value, &Mapping, usize); N], missing: Missing, f: impl FnOnce(&[Read<'_>], &[DType]) -> R) -> Option<R> {
    use rustymath::agreement::{Binding, ReadPlan};
    let mut bindings = args.iter().map_while(|(value, ..)| value.view().map(Binding::full)).fuse();
    let sources: [_; N] = std::array::from_fn(|_| bindings.next());
    if sources.iter().any(Option::is_none) { return None; }
    let sources = sources.map(Option::unwrap);
    let types = sources.map(|binding| binding.view.dtype());
    let plans: [_; N] = std::array::from_fn(|source| {
        let (_, mapping, len) = args[source];
        ReadPlan::copy(source, sources[source].items, mapping.clone(), len, missing.clone())
    });
    let reads = plans.each_ref().map(|plan| Read { sources: &sources, plan });
    Some(f(&reads, &types))
}

/// `kernel` on `reads`, for `len` items.
fn applied(kernel: &Kernel, reads: &[Read<'_>], len: usize, settings: rustymath::operation::Settings) -> Result<Buffer, rustymath::error::Error> {
    let mut out = Buffer::with_capacity(kernel.result_dtype(), len);
    kernel.map(reads, 0..len, settings, &mut out).map(|()| out)
}

/// Floor a logical float input directly to its narrowest integer width, chosen before writing from the floors of its two extrema.
fn floored(read: &Read<'_>, len: usize, at: DType, numeric: Numeric) -> Result<Buffer, rustymath::error::Error> {
    use rustymath::tolerant::Tolerant;
    let mut scratch = Buffer::with_capacity(at, 0);
    let view = read.part_view(0..len, at, !numeric.is_static(), &mut scratch)?;
    let View::Floats(floats) = view else { unreachable!("floor input has its float computing dtype") };
    rustymath::with_tolerance!(numeric.tolerance_of(at), |t| {
        let range = with_floats!(floats, |xs| {
            let (lo, hi) = (reduce::min(xs), reduce::max(xs));
            (!lo.is_nan() && !hi.is_nan() && !xs.is_empty()).then(|| rustymath::domain::Range { lo: t.floor(lo).into(), hi: t.floor(hi).into() })
        });
        let width = crate::array::ordinary_width_for(range);
        crate::events::taken(crate::events::Route::VectorKernel, len);
        rustymath::operation::report_maps([read.plan], 0..len);
        Buffer::floored(view, DType::Integer(width), t)
    })
}

/// A pervasive function applied to stored arguments on `agreement`'s frame, as `plan` plans it, through `p`'s formula (`resolve`) at the kind the plan computes in, with `computed`'s reruns. Each argument reads through its agreement mapping and converts to that kind as it reads. `None` where the arguments have no compact reads or no kind has a kernel. A selected kernel's failure returns its error after the wider-kind retries.
pub(crate) fn map(plan: &Pervasive, left: Option<&Value>, right: &Value, agreement: &Agreement) -> Option<Result<Value, crate::Error>> {
    let (p, numeric, len) = (plan.p, plan.numeric, agreement.len);
    let code = match left { Some(_) if p.info().dyad.code => Some(plan.constants[0].and_then(circle_code)?), _ => None };
    // A comparison's whole-number constant reads at its ordinary integer storage width (`Pervasive::narrowed`).
    let narrow = plan.narrowed().map(|(side, n)| (side, Value::Number(Number::fixed(n, crate::array::ordinary_width(Width::narrowest(n, n))))));
    let (left, right) = match &narrow { Some((0, n)) => (Some(n), right), Some((_, n)) => (left, n), None => (left, right) };
    let at = plan.computes()?;
    let settings = numeric.settings_for(at);
    let run = |reads: &[Read<'_>], types: &[DType]| {
        let flooring = !numeric.wrapping() && integral(p, plan.dyadic, at, numeric)
            && matches!(formula(p, types.len(), numeric.mathish_at(at), false, numeric.tolerance_of(at)), Some(Op::Floor(_)));
        if flooring { floored(&reads[0], len, at, numeric).map(|out| Some((out, at))) }
        else { computed(p, code, types, at, numeric, |kernel| applied(kernel, reads, len, settings)) }
    };
    let result = match left.filter(|_| code.is_none()) {
        Some(left) => with_reads([(left, &agreement.left, len), (right, &agreement.right, len)], Missing::Default, run),
        None => with_reads([(right, &agreement.right, len)], Missing::Default, run),
    }?;
    let (out, dtype) = match result { Ok(Some(result)) => result, Ok(None) => return None, Err(error) => return Some(Err(error.into())) };
    let out = whole_results(p, plan.dyadic, dtype, out, numeric);
    let known = [left, Some(right)].into_iter().flatten().all(|v| v.is_atom() || v.range() != rustymath::domain::Range::ANY);
    Some(
        Value::from_bounded(agreement.layout.clone(), out, numeric.fixed, if known { plan.result_range() } else { rustymath::domain::Range::ANY })
            .map(|value| rounded(wrapped(value, || Some(dtype), numeric), plan.halve)).map_err(|kind| Error::new(kind, "invalid pervasive result")))
}

/// `p` on two items, one or both characters, as a one-item call through `computed`: the character policy of `p`'s formula decides the result. An `ᵣ` number reads as the machine number it stands for, a whole one as an ordinary integer and a fraction as a float, and where the policy picks one argument, as `⌊` does between a number and a character, the result is that argument itself. `None` where `p` takes no characters, or none of these items.
pub(crate) fn character_item(p: Primitive, x: &Value, y: &Value) -> Option<Result<Value, crate::Error>> {
    if !matches!(x, Value::Character(_)) && !matches!(y, Value::Character(_)) { return None; }
    let numeric = Numeric::current();
    let settings = numeric.settings_for(DType::Character);
    let read = |v: &Value| match v {
        Value::Number(n) if n.is_unbounded() => {
            Some(Value::Number(if n.is_integral() { Number::from_integer(n.integer().ok()?) } else { numeric.float(n.to_float().ok()?) }))
        }
        v => Some(v.clone()),
    };
    let (a, b) = (read(x)?, read(y)?);
    let mut picked = None;
    let result = with_reads([(&a, &Mapping::Single, 1), (&b, &Mapping::Single, 1)], Missing::Default, |reads, types| {
        computed(p, None, types, DType::Character, numeric, |kernel| {
            picked = kernel.selected_input();
            applied(kernel, reads, 1, settings)
        })
    })?;
    match result {
        Ok(Some(_)) if let Some(i) = picked => Some(Ok([x, y][i].clone())),
        Ok(Some((out, _))) => Some(Ok(Value::from_buffer(Vec::<usize>::new(), out).expect("one item fills a rank-0 array").at(0))), Ok(None) => None,
        Err(e) => Some(Err(e.into()))
    }
}

/// The common kind of compact arguments of kinds `left` and `right`, as `Numeric::kind` gives them, which a dyadic call on them computes in, except as `computes_in` says. Atoms promote as arrays do. An integer beside a float takes the float's width, and two widths of one kind take the wider.
fn joined(left: Option<DType>, right: Option<DType>, numeric: Numeric) -> Option<DType> { numeric.kind(left?).join(numeric.kind(right?), Widening::Arrays) }
/// The kind that a dyadic call of `p` on compact arguments of kinds `left` and `right` computes in. Where `p`'s left argument is a code that picks a function, as for `○`, that's the right argument's kind, as `Numeric::kind` gives it, and the code reads at it. Otherwise it's the kind that `joined` gives both.
pub(crate) fn computes_in(p: Primitive, left: Option<DType>, right: Option<DType>, numeric: Numeric) -> Option<DType> {
    if p.info().dyad.code { Some(numeric.kind(right?)) } else { joined(left, right, numeric) }
}

/// `p` applied to the items of `z` at `writes`, in turn and in place: `z[o]` becomes `z[o] p y`, where `y` is the write's item of `values`, or its only item. A repeated place applies `p` to the result of the one before. Items compute at the kind that `map` computes `z p values` in, and `z` converts to that kind first. `meets` is the rule that joins `z`'s kind with that kind. An assignment passes `Widening::Items`, so a call whose results would leave `z` mixed gives `None` and takes the assignment's general path. A sum passes `Widening::Arrays`. 16-bit floats accumulate in 32 bits and round once. Only `+ - × ÷ ⌈ ⌊` on compact numbers take this path. It gives the route it took, and `None`, with `z` unchanged, for any other call, and where an item needs the `Number` path, such as an integer result that doesn't fit 64 bits.
pub(crate) fn scatter(p: Primitive, z: &mut Value, writes: Writes<'_>, values: &Value, meets: Widening) -> Option<Route> {
    use {Arithmetic::*, Math::*};
    if !matches!(p, Primitive::Arithmetic(Plus | Minus | Times | Divide) | Primitive::Math(Ceiling | Floor)) || !matches!(z, Value::Array(_)) { return None; }
    if z.carries_here() || values.carries_here() { return None; }
    let weak = crate::primitive::weakened_beside(values, plan::Kind::value(z));
    let values = weak.as_ref().unwrap_or(values);
    let numeric = Numeric::current();
    // A repeated place applies `p` to the result of the one before, as a scan of the values onto `z` does, so `z`'s items range over that scan's bound, which the result keeps.
    let constant = constants(Some(&*z), values)[1];
    let items = constant.map_or_else(|| values.range(), |c| rustymath::domain::Range::of(Some(c)));
    let held = scan::scan_plan(p, values, Some(&*z)).range(items, Some(z.range()), writes.len());
    let plan = plan::pervasive(p, Some(plan::Kind::value(z)), plan::Kind::value(values), [None, constant], [held, values.range()], numeric);
    if plan.halve == Halving::Off { return scatter_under(&plan, held, z, writes, values, meets); }
    let wide = copied_halves(&[Some(&*z), Some(values)], plan.halve, |v| {
        let mut wide = v[0]?.clone();
        scatter_under(&plan, held, &mut wide, writes, v[1]?, meets).map(|_| wide)
    });
    wide.map(|wide| { *z = wide; Route::Copied })
}

/// How `scatter` added its values: in place in `z`'s own items, or on a copy of `z`, converted for 16-bit floats, that then replaces it.
#[derive(Clone, Copy)]
pub(crate) enum Route { InPlace, Copied }

impl Route {
    /// The route's name, as `•explain` reports it.
    pub(crate) fn name(self) -> &'static str { match self { Route::InPlace => "in place", Route::Copied => "on a copy" } }
}

/// The own code of `p` paired by `Pairing::At`: `values` combined into `base` at `writes`, in place. A singleton goes to every write, as a unit. `scatter` combines compact numbers where it can, as `Widening::Items` joins items. Otherwise one call of `p` covers writes at distinct positions. Repeated positions take rounds. Each round is one call on distinct positions, reading what earlier rounds wrote. A write at a fill is dropped. `•explain` records the path as an accumulation. It records none for offsets in one ascending run, a block. An error leaves `base` unchanged.
pub(crate) fn combine_at(p: Primitive, base: &mut Value, writes: Writes<'_>, values: &Value, span: &crate::Span) -> Result<(), crate::Error> {
    use crate::{error::Described, primitive::{Selection, Targets}};
    let (count, size) = (writes.len(), base.len());
    let report = |path: &'static str| {
        let block = || matches!(writes, Writes::Offsets(o) if o.windows(2).all(|w| w[1] == w[0] + 1));
        if rustymath::events::running() && !block() { crate::explain::accumulated(count, size, path) }
    };
    let unit = if values.is_singleton() {
        let item = values.at(0);
        Some(if item.is_atom() { item } else { item.enclose().described("invalid modified selection")? })
    } else { None };
    // The fallbacks pair a flat list of writes with flat values.
    let flat;
    let values = match &unit {
        Some(unit) => unit,
        None if values.shape().len() != 1 => { flat = values.clone().with_shape(vec![values.len()]).described("invalid modified selection")?; &flat }
        None => values,
    };
    if let Some(route) = scatter(p, base, writes, values, Widening::Items) { report(route.name()); return Ok(()); }
    let listed = writes.listed().into_owned();
    let all = Selection::offsets(listed);
    let kept = all.without_fills(values)?;
    let (selection, values) = match &kept { Some((kept, values)) => (kept, values), None => (&all, values) };
    let Targets::Offsets(offsets) = &selection.targets else { unreachable!("listed targets are offsets") };
    let Some((counts, rounds)) = rustymath::search::occurrences(offsets, size) else {
        report("one call");
        let items = selection.read(base, None)?;
        let results = p.call(Some(&items), values, span)?;
        return selection.write_into(base, &results, span);
    };
    report("rounds");
    // Round r holds the r-th write at each position. Its positions are distinct. One call computes the round from the items that earlier rounds wrote into a copy of `base`, which then replaces it.
    let order = crate::search::grouped_by(&counts, rounds, |c| c as usize)?;
    let mut current = base.clone();
    for targets in order.each() {
        let round = Selection::offsets(targets.iter().map(|&t| offsets[t as usize]).collect());
        let items = round.read(&current, None)?;
        let values = if unit.is_some() { values.clone() } else { Selection::offsets(targets.iter().map(|&t| t as usize).collect()).read(values, None)? };
        let results = p.call(Some(&items), &values, span)?;
        round.write_into(&mut current, &results, span)?;
    }
    *base = current;
    Ok(())
}

/// `scatter` as `plan` plans it, where no argument holds 16-bit floats: one call of rustymath's `operation::at` on `z`'s items, at the kind the plan computes in, with `computed`'s reruns. Converting `z` to that kind gives what writing each result into it gives only where `meets` joins the two kinds to that one. A call that picks an argument by its order class (`Pervasive::picking`), as `z.[p]⌊←∞` does, takes the general path, which keeps the picked items' kind.
fn scatter_under(plan: &Pervasive, held: rustymath::domain::Range, z: &mut Value, writes: Writes<'_>, values: &Value, meets: Widening) -> Option<Route> {
    use rustymath::operation::WriteRoot;
    let (p, numeric, computes) = (plan.p, plan.numeric, plan.computes()?);
    if z.dtype()?.join(computes, meets) != Some(computes) { return None; }
    if plan.picking().is_some() { return None; }
    let (len, n) = (z.len(), writes.len());
    // A single value spreads over every write: the read of `values` has an item for each write.
    let map = if values.len() == 1 { Mapping::Single } else { Mapping::Linear(1) };
    let settings = numeric.settings_for(computes);
    // A kernel that can't fail an item runs once, so it writes into `z`'s own items where `z` holds them alone (`Value::take_buffer`). An accumulation that no finite bound holds can overflow a checked integer kind, which only the copy below reruns wider.
    let unbounded = computes.is_integral() && variant(computes, numeric).fails_on_overflow() && !(held.lo.is_finite() && held.hi.is_finite());
    if z.dtype() == Some(computes) && plan.never_fails() && !unbounded {
        let written = with_reads([(values, &map, n)], Missing::Default, |reads, types| {
            let mut root = Some(z.take_buffer()?);
            Some(computed(p, None, &[computes, types[0]], computes, numeric, |kernel| {
                let mut out = Buffer::with_capacity(kernel.result_dtype(), 0);
                let root = WriteRoot::Owned(root.take().expect("a kernel that can't fail an item runs once"));
                rustymath::operation::at(Some(kernel), root, z.shape(), reads[0], writes, kernel.variant().checked, settings, &mut out).map(|()| out)
            }).ok().flatten().expect("a write by a kernel that can't fail an item succeeds"))
        }).flatten();
        if let Some((out, dtype)) = written {
            let written = Value::from_bounded(z.layout().clone(), out, numeric.fixed, held).ok().expect("an in-place write keeps its layout");
            *z = wrapped(written, || Some(dtype), numeric);
            return Some(Route::InPlace);
        }
    }
    let (out, dtype) = with_reads([(&*z, &Mapping::Linear(1), len), (values, &map, n)], Missing::Default, |reads, types| {
        computed(p, None, &types[..2], computes, numeric, |kernel| {
            let mut out = Buffer::with_capacity(kernel.result_dtype(), len);
            rustymath::operation::at(Some(kernel), WriteRoot::Read(reads[0]), z.shape(), reads[1], writes, kernel.variant().checked, settings, &mut out)
                .map(|()| out)
        }).ok().flatten()
    })??;
    *z = wrapped(Value::from_bounded(z.layout().clone(), out, numeric.fixed, held).ok()?, || Some(dtype), numeric);
    Some(Route::Copied)
}

/// The kind that `p` computes in on arguments stored as `kind` under `numeric`, where `constants` gives the arguments that are one real number: the first kind on rustymath's ladder (`DType::computes_in`) whose kernel table has `p`. Exact numbers compute exactly, through the integer table or the `Number` path, where `p`'s formula computes integers: its kernel at an integer kind stays at an integer kind, where `Kernel::try_resolve` would otherwise promote to a float (`Formula::computing_dtype`). Otherwise they compute as floats at `Numeric::exact_width`, as for `⊛`, `√`, monadic `*`, `π` and dyadic `○` at every code. Integer `÷` floors, at every kind. An integer kind is the narrowest from `kind` upward at which no result can fail on arguments within `ranges` (`total`). Booleans compute as Booleans only where `p` is `logical`, and otherwise as exact numbers do, at the narrowest integer kind that holds every result, from the one that `next_kind` gives, as `-` on Booleans computes at 16 bits. It also gives the kernel that `total` settled on at that kind, for the plan to keep (`plan::Pervasive::kernel`). `None` where no kind on the way has `p`, as for `○` with no constant code.
pub(crate) fn computes(
    p: Primitive, dyadic: bool, constants: [Option<f64>; 2], kind: DType, ranges: &[rustymath::domain::Range], numeric: Numeric
) -> Option<(DType, Option<Kernel>)> {
    let Some(DType::Integer(int)) = next_kind(DType::Boolean, numeric) else { unreachable!("a Boolean's next kind is an integer") };
    let stored = kind;
    let exact = || table_kernel(p, dyadic, DType::Integer(int), stored, constants, numeric).is_some_and(|k| k.variant().dtype.is_integral());
    let kind = numeric.kind(kind);
    if matches!(kind, DType::Integer(_)) && exact() { return Some(total(p, dyadic, stored, kind, ranges, numeric)); }
    let mut found = None;
    let at = kind.computes_in(int, numeric.exact_width(kind), |d| match d {
        DType::Integer(_) => exact(), DType::Boolean if !logical(p, dyadic) => false,
        d => { found = table_kernel(p, dyadic, d, stored, constants, numeric); found.is_some() }
    })?;
    Some(if matches!(at, DType::Integer(_)) { total(p, dyadic, stored, at, ranges, numeric) } else { (at, found) })
}

/// Whether `p` computes on Booleans as Booleans: comparisons, `~`, `⊼`, `⊽`, bitwise functions, and dyadic `∧`, `∨`, `⌊` and `⌈`. Other functions read Booleans as the integers 0 and 1.
fn logical(p: Primitive, dyadic: bool) -> bool {
    booleans(p, dyadic) || matches!(p, Primitive::Bitwise(_)) || dyadic && (p.info().dyad.picks || matches!(p, Primitive::Math(Math::Lcm | Math::Gcd)))
}
/// A no-call lane's items with the kind that `Fold::lone_kind` gives: preserve their kind except for Boolean arithmetic and the current static integer-to-float policy. Conversion uses the ordinary primitive and carrier-aware conversion paths.
pub(crate) fn lone(p: Primitive, items: Value, span: &Span) -> Result<Value, Error> {
    let input = Kind::value(&items.template());
    let plan = plan::fold(p, FoldKind::REDUCE, None, input, Numeric::current());
    match (plan.lone_kind(input).dtype, input.dtype) {
        (Some(to @ DType::Float(_)), from) if Some(to) != from => crate::derivative::converted(&items, to, span),
        (Some(DType::Integer(_)), Some(DType::Boolean)) => Primitive::Exact(Exact::Floor).call(None, &items, span), _ => Ok(items)
    }
}

/// Whether `p` is a `ᵇ` table that maps two 0 bits to 1. Its results from nonnegative integers are negative, with every bit above the items' own set. On Booleans it computes the logical function instead. That gives other results than the integers 0 and 1 give.
pub(crate) fn sets_high_bits(p: Primitive) -> bool { matches!(p, Primitive::Bitwise(table) if table & 1 != 0) }
pub(crate) fn seed_last(p: Primitive, right: &Value) -> bool {
    let folds = right.dtype().and_then(|kind| kernel_at(p, None, kind, 2, Numeric::current())).is_some_and(|k| k.fold().is_some());
    folds && !(sets_high_bits(p) && right.dtype() == Some(DType::Boolean))
}

/// The kind that an exact call tries after `kind`, where it has no kernel at `kind` or a result doesn't fit: the `int` width after Booleans under static kinds, and the next wider integer width under dynamic kinds.
fn next_kind(kind: DType, numeric: Numeric) -> Option<DType> {
    match (numeric.wrapping(), kind) { (true, DType::Boolean) => Some(DType::Integer(numeric.integer_width())), (false, kind) => kind.wider(), _ => None }
}
/// The narrowest integer kind, from `from` upward (`next_kind`), at which `p`'s formula on arguments stored as `stored`, within `ranges`, can't fail, as rustymath's validity facts say (`Kernel::may_raise_on`): `-` on Booleans or bytes computes at 16 bits, and `+` on bytes too, unless their ranges keep the results narrower. `from` where integers wrap, and where no width settles. Gives the kernel at the kind it picks, where one settles there.
fn total(p: Primitive, dyadic: bool, stored: DType, from: DType, ranges: &[rustymath::domain::Range], numeric: Numeric) -> (DType, Option<Kernel>) {
    if numeric.wrapping() { return (from, None); }
    std::iter::successors(Some(from), |&k| next_kind(k, numeric))
        .find_map(|k| Some((k, Some(table_kernel(p, dyadic, k, stored, [None; 2], numeric).filter(|kernel| !kernel.may_raise_on(ranges))?))))
        .unwrap_or((from, None))
}

/// The kind that an exact call of `p` on operands of storage kinds `left` and `right` tries first, where their kinds join to `dtype`: the kind that `Numeric::kind` computes `dtype` in, which static kinds widen to the `int` width. A comparison computes at `dtype` itself, which its plan gives (`Pervasive::computes`). Other functions whose integer results are the same at every width that holds their arguments compute at their storage width instead, and read the storage as it is: a function that gives Booleans (`booleans`), `⌈` and `⌊`, which give one of their arguments (`picks`), and a bitwise function, whose high bits copy its arguments' sign bits. This refines the plan's kind (`computes`), which sets the results' kind and what a deferred call reads: these functions give the same integers at every width that holds their arguments, and `wrapped` wraps the results back to the plan's width, so an eager call and its deferred form give the same results. The two kinds agree under dynamic kinds, and under a fixed width, where the operands' storage widths join to the fixed width.
fn first_kind(p: Primitive, dyadic: bool, left: Option<DType>, right: Option<DType>, dtype: DType, numeric: Numeric) -> DType {
    if matches!(p, Primitive::Compare(_)) { return dtype; }
    let free = booleans(p, dyadic) || dyadic && p.info().dyad.picks || matches!(p, Primitive::Bitwise(_));
    let stored = || if dyadic { left?.join(right?, Widening::Arrays) } else { right };
    match free.then(stored).flatten() {
        Some(kind @ DType::Integer(_)) => total(p, dyadic, kind, kind, &[rustymath::domain::Range::ANY; 2], numeric).0, _ => numeric.kind(dtype)
    }
}

/// `result` as a call under `numeric` gives it, where `kind` gives its arguments' kind, which only static kinds read. Under static kinds, folds, scans and inner products total integers at 64 bits. Where integers wrap, an integer result wraps to the call's width through `Value::wrapped_at`, as `whole` wraps an elementwise result: the fixed width, or under static kinds the width of the arguments' kind, where Booleans count as integers of the `int` width. Wrapping once at the end gives the same low bits as wrapping at each step of `+`, `-` and `×`. Under dynamic kinds, `result` is unchanged.
fn wrapped(result: Value, kind: impl FnOnce() -> Option<DType>, numeric: Numeric) -> Value {
    if !numeric.wrapping() { return result; }
    let width = numeric.fixed.unwrap_or_else(|| match kind().map(|k| numeric.kind(k)) { Some(DType::Integer(width)) => width, _ => numeric.int });
    result.wrapped_at(width, numeric).expect("an integer result wraps to its width")
}

/// The formula of `p` at kind `kind` under `numeric`, on `arity` arguments of that kind, with `code` for a function whose left argument is a code (`resolved`). `None` where `p` has no formula there.
pub(crate) fn kernel_at(p: Primitive, code: Option<i64>, kind: DType, arity: usize, numeric: Numeric) -> Option<Kernel> {
    resolved(p, code, variant(kind, numeric), &[kind; 2][..arity], numeric)
}
/// The formula of `p` at kind `table` under `numeric`, on arguments stored as `stored`, whose types' ranges bound the failures that it can raise (`settles`), where `constants` are the arguments that are one real number. A function whose left argument is a code reads the code from `constants` and takes one argument. `None` where `p` has no formula there.
pub(crate) fn table_kernel(p: Primitive, dyadic: bool, table: DType, stored: DType, constants: [Option<f64>; 2], numeric: Numeric) -> Option<Kernel> {
    let coded = dyadic && p.info().dyad.code;
    let code = if coded { Some(constants[0].and_then(circle_code)?) } else { None };
    resolved(p, code, variant(table, numeric), &[stored; 2][..if dyadic && !coded { 2 } else { 1 }], numeric)
}

/// Arguments whose real values are exactly representable as f64, for kernel planning.
pub(crate) fn constants(left: Option<&Value>, right: &Value) -> [Option<f64>; 2] { [left, Some(right)].map(|v| v?.as_number()?.lossless_float()) }

/// The argument that `plan`'s call on `left` and `right` gives unchanged (`Pervasive::kept`), where the result has its shape: the other argument is an atom, or the kept one isn't. A weak number beside a strong one isn't kept: the call's result is strong, as `∞⌈1ₓ₁` gives a strong `∞`, an ordinary float.
pub(crate) fn unchanged<'a>(plan: &crate::plan::Pervasive, left: Option<&'a Value>, right: &'a Value, agreement: &Agreement) -> Option<&'a Value> {
    let (kept, other, map) = if plan.kept()? == 0 { (left?, Some(right), &agreement.left) } else { (right, left, &agreement.right) };
    // Returning the source also returns its layout and item order, not the call's broadcast or permutation.
    if kept.layout() != &agreement.layout || !map.in_order(kept.len(), agreement.layout.shape()) { return None; }
    let strengthens = Kind::value(kept).weak && other.is_some_and(|o| !Kind::value(o).weak);
    (!strengthens && other.is_none_or(|o| o.is_atom() || !kept.is_atom())).then_some(kept)
}

/// The kind of every item of `p`'s result on compact `left` and `right` under the current settings, where one route decides it for all items at once. That route is the kernel that the call's plan picks (`Pervasive::kernel`). Where the route can't take some item, another route computes the whole call. That route's kind then holds for every item, including items that the first route could take. `None` under static kinds, where the arguments' kinds decide every result's kind. Also `None` where no route takes those kinds, because the `Number` path then computes each item alone.
pub(crate) fn expected(p: Primitive, left: Option<&Value>, right: &Value) -> Option<DType> {
    let numeric = Numeric::current();
    if numeric.is_static() { return None; }
    plan::pervasive_on(p, left, right, numeric, None).kernel().map(|k| k.result_dtype())
}

/// `p` on the number `y`, and on `x` where it's dyadic: the one path for functions on numbers, through `p`'s formula as `map` computes arrays. Machine numbers compute at the kind `map` chooses, with its reruns (`computed`). Exact numbers, rationals and unbounded integers, compute through the formula's exact form. Where the formula has no exact form or gives no exact result, as for an irrational root, they compute at the widest float argument's width, as a machine integer beside it does, or at `numeric`'s float width beside no float.
pub(crate) fn number(p: Primitive, x: Option<&Number>, y: &Number, numeric: Numeric) -> Result<Number, crate::number::Failure> {
    use crate::number::Failure;
    let code = match x {
        Some(x) if p.info().dyad.code => Some(code_of(&Value::Number(x.clone())).ok_or(Failure::Domain("circle code must be a whole number"))?), _ => None
    };
    let pair;
    let args: &[&Number] = match x.filter(|_| code.is_none()) { Some(x) => { pair = [x, y]; &pair } None => std::slice::from_ref(&y) };
    let exact = args.iter().any(|n| n.is_unbounded());
    // An unbounded (`ᵣ`) argument, beside other `ᵣ` numbers or machine integers, computes through the formula's exact form and keeps the result unbounded, at denominator 1 too. Machine integers alone never reach it. An `ᵣ` number isn't a machine integer, so the formula is the one for floats, which divides exactly where machine integers floor. Whole numbers take the integer formula only where the function has none for floats, as bitwise functions don't.
    if exact && args.iter().all(|n| n.is_exact()) {
        let kinds = [DType::Float(FloatWidth::F64), DType::Integer(Width::I64)];
        let whole = args.iter().all(|n| n.is_integral());
        if let Some(kernel) = kinds[..1 + usize::from(whole)].iter().find_map(|&kind| kernel_at(p, code, kind, args.len(), numeric).filter(Kernel::has_exact)) {
            let rationals: Vec<_> = args.iter().map(|n| n.exact_ref().expect("an exact number").into_owned()).collect();
            if let Some(n) = kernel.exact(&rationals).map_err(failure)? {
                return Ok(if kernel.result_dtype() == DType::Boolean { Number::from_bool(!num_traits::Zero::is_zero(&n)) } else { Number::rational(n) });
            }
        }
    }
    let width = args.iter().filter_map(|n| match n.dtype() { Some(DType::Float(w)) => Some(w), _ => None }).max().unwrap_or(numeric.width);
    let mut types = [DType::Boolean; 2];
    for (t, n) in types.iter_mut().zip(args) { *t = n.dtype().unwrap_or(DType::Float(width)); }
    let none = || Failure::Domain("this function has no formula for these numbers");
    let constants = [x.and_then(Number::lossless_float), y.lossless_float()];
    let plan = (!exact).then(|| {
        crate::plan::pervasive(p, x.map(crate::plan::Kind::number), crate::plan::Kind::number(y), constants, [rustymath::domain::Range::ANY; 2], numeric)
    });
    let dtype = match &plan { Some(plan) => plan.computes().ok_or_else(none)?, None => DType::Float(width) };
    let attempt = |kernel: &Kernel| one(kernel, args, numeric.settings_for(dtype), numeric);
    // The plan's kernel runs first; `computed`'s search reruns where it fails.
    if let Some(Ok(n)) = plan.as_ref().and_then(crate::plan::Pervasive::kernel).map(&attempt) {
        return Ok(whole_number(p, args.len() == 2, dtype, n, numeric));
    }
    match computed(p, code, &types[..args.len()], dtype, numeric, attempt) {
        Ok(result) => result.map(|(n, kind)| whole_number(p, args.len() == 2, kind, n, numeric)).ok_or_else(none), Err(e) => Err(failure(e))
    }
}

/// `kernel` on one item of each of `args`, read at its computing kind, as the number that compact storage of its result kind holds (`Items::item`). Where the two items' order classes differ (`Number::order_class`) and the formula is order-only, it gives one of them, or a truth value, without promotion (`Kernel::ordered`): `3ₓ⌊∞` gives `3ₓ`, and `(10ᵣ*400ₓ)<∞` gives `$t`.
fn one(kernel: &Kernel, args: &[&Number], settings: rustymath::operation::Settings, numeric: Numeric) -> Result<Number, rustymath::error::Error> {
    use rustymath::error::{Error, Kind};
    let unread = || Error::new(Kind::Domain, "a number that the computing kind can't read");
    use rustymath::characters::{ByKinds, Policy};
    if let [x, y] = args && let classes @ [Some(a), Some(b)] = [x.order_class(), y.order_class()] && a != b
        && let Some(Policy::Kinds(side)) = kernel.clone().ordered(&classes, &[kernel.variant().dtype; 2]).input_policy() {
            return Ok(match side { ByKinds::Truth(t) => Number::from_bool(t), side => args[usize::from(side == ByKinds::Right)].clone() });
        }
    let integer = |n: i64, result| match result {
        DType::Boolean => Number::from_bool(n != 0), DType::Integer(w) if numeric.fixed.is_some() => Number::fixed(n, w), _ => Number::from_integer(n)
    };
    match (kernel.variant().dtype, kernel.result_dtype()) {
        (DType::Character, _) | (_, DType::Character) => Err(unread()),
        (DType::Boolean | DType::Integer(_), result) => {
            let read = |n: &&Number| -> Result<i64, Error> {
                match n.as_integer() {
                    Some(i) => Ok(i), None => Ok(rustymath::operation::whole_numbers(numeric.tolerance, &[n.to_float().map_err(|_| unread())?])?[0])
                }
            };
            let mut x = [0; 2];
            for (x, n) in x.iter_mut().zip(args) { *x = read(n)?; }
            Ok(integer(kernel.integers(&x[..args.len()])?, result))
        }
        (DType::Float(_), result) => {
            let mut x = [0.0; 2];
            for (x, n) in x.iter_mut().zip(args) { *x = n.to_float().map_err(|_| unread())?; }
            let v = kernel.real(&x[..args.len()], settings)?;
            Ok(match result {
                DType::Float(w) => Number::float(v, w), DType::Complex(w) => Number::complex(num_complex::Complex64::new(v, 0.0), w.into()),
                DType::Boolean => Number::from_bool(v != 0.0), _ => integer(v as i64, result)
            })
        }
        (DType::Complex(_), result) => {
            let x = args.iter().map(|n| n.to_complex().map_err(|_| unread())).collect::<Result<Vec<_>, _>>()?;
            let z = kernel.complex(&x, settings)?;
            Ok(match result {
                DType::Complex(w) => Number::complex(z, w.into()), DType::Float(w) => Number::float(z.re, w), DType::Boolean => Number::from_bool(z.re != 0.0),
                _ => integer(z.re as i64, result)
            })
        }
    }
}

/// A formula's failure as a function on numbers reports it: DOMAIN with the formula's message, or the limit, overflow or interrupt that it raised.
fn failure(e: rustymath::error::Error) -> crate::number::Failure {
    use {crate::number::Failure, std::borrow::Cow};
    match (e.kind, e.message) {
        (rustymath::error::Kind::Domain, Cow::Borrowed(message)) => Failure::Domain(message),
        (rustymath::error::Kind::Domain, Cow::Owned(_)) => Failure::Domain("numerical argument is outside the function's domain"),
        (kind, _) => Failure::Interrupt(kind),
    }
}

mod fold;
mod product;
mod scan;
pub(crate) use fold::{fold, fold_groups, picks, sliding_2d};
pub(crate) use product::{inner, reads_widened};
pub(crate) use scan::{inverse_scan, scan};

//! `⇄`, the operator that minimizes its operand, or solves for where its operand is zero, through `rustymath::optimize`.
use crate::{
    Described, Error, ErrorKind, Function, Number, Span, Value, array::Layout, data::Options, derivative::Linearized, element::Float, keyed, primitive::real,
};
use rustymath::{Native, buffer::FloatWidth, error::Kind, linalg::Factor, optimize::{self, Bounds, Mapping, Method, Objective, Task}};
use std::borrow::Cow;

/// The options that `options f⇄ start` takes.
const OPTIONS: &[&str] =
    &["method", "lower", "upper", "bracket", "tolerance", "evaluations", "population", "seed", "batch", "report", "solve", "linear", "precondition"];

/// `f⇄ start` or `options f⇄ start`: the point where `f` is least, searching from `start`. With the `solve` option, `f` gives residuals. The point is then where they're zero, or where the sum of their squares is least when there are more residuals than variables. With `linear` as well, `f` is affine. The point has `start`'s shape and keys. With the `report` option, the result is a record of the point, its value, the number of evaluations and whether the search converged.
pub(crate) fn optimize(f: &Function, left: Option<&Value>, right: &Value, span: &Span) -> Result<Value, Error> {
    let options = Options::new("⇄", left, None, OPTIONS)?;
    let width = right.float_width().unwrap_or(crate::number::Numeric::current().width);
    match width { FloatWidth::F64 => run::<f64>(f, &options, right, width, span), _ => run::<f32>(f, &options, right, width, span) }
}

/// The search, in working floats `F`, with points and results as floats of `width`.
fn run<F: Native + Float + Factor>(f: &Function, options: &Options, start: &Value, width: FloatWidth, span: &Span) -> Result<Value, Error> {
    let (solve, linear) = (options.boolean("solve", false)?, options.boolean("linear", false)?);
    let refuse = |keys: &[&str], when: &str| {
        keys.iter().find(|&&k| options.values.contains_key(k)).map_or(Ok(()), |k| Err(Error::domain(format!("⇄ option {k} applies only {when}"))))
    };
    if solve { refuse(&["lower", "upper", "population", "seed", "batch"], "to minimizing")? }
    else { refuse(&["bracket", "linear"], "with \"solve\":$t")? }
    if linear { refuse(&["bracket"], "to a nonlinear solve")? }
    else { refuse(&["precondition"], "with \"linear\":$t")? }
    let x = reals::<F>(start)?;
    let n = x.len();
    let point = Point::of(start, width);
    let side = |key| options.values.get(key).map(|v| limits::<F>(v, start)).transpose();
    let bounds = match options.values.get("bracket") {
        Some(ends) => Some(bracket::<F>(ends)?),
        None => match (side("lower")?, side("upper")?) {
            (None, None) => None, (lower, upper) => Some((lower.unwrap_or_else(|| vec![F::neg_infinity(); n]), upper.unwrap_or_else(|| vec![F::infinity(); n])))
        },
    };
    let method = options.values.contains_key("method").then(|| options.text("method", None)?.parse::<Method>().map_err(Error::from)).transpose()?;
    let tolerance = options.number("tolerance")?;
    let settings = optimize::Options { method, bounds: bounds.as_ref().map(|(lower, upper)| Bounds { lower, upper }), tolerance: tolerance.map(F::narrow),
        evaluations: count(options, "evaluations", 1)?, population: count(options, "population", 1)?, seed: count(options, "seed", 0)?.unwrap_or(0) as u64 };
    let precondition = options.values.get("precondition").map(|g| match g {
        Value::Function(g) => Ok(g.clone()), _ => Err(Error::domain("⇄ precondition must be a function"))
    }).transpose()?;
    let report = options.boolean("report", false)?;
    let batch = options.boolean("batch", false)?;
    let check = |task| settings.check(task, n).map_err(Error::from);
    let mut operand = Operand { f, point, last: None, affine: linear, span };
    let try_linearize = |operand: &mut Operand<'_>| match operand.linearized(&x) {
        Ok(_) => Ok(true), Err(e) if matches!(e.kind, ErrorKind::Unsupported) => Ok(false), Err(e) => Err(e)
    };
    let found = if !solve {
        let task = Task::Minimize { gradient: true };
        check(task)?;
        if settings.method_for(task, n).uses_derivatives() && !try_linearize(&mut operand)? { check(Task::Minimize { gradient: false })?; }
        optimize::minimize(&mut Goal { operand, batch }, &x, &settings)?
    } else {
        check(if linear { Task::Linear { equations: n, adjoint: true } } else { Task::Solve { residuals: 1 } })?;
        let eager = !linear && settings.method_for(Task::Solve { residuals: n }, n).uses_derivatives();
        let differentiable = eager && try_linearize(&mut operand)?;
        let r0 = operand.value(&x)?;
        let first = reals::<F>(&r0)?;
        let m = first.len();
        let products = if linear {
            // A square linear system takes no products with the transpose, so it's solved directly, not through normal equations that would square A's condition number.
            let adjoint = m != n && try_linearize(&mut operand)?;
            check(Task::Linear { equations: m, adjoint })?;
            adjoint
        } else {
            let task = Task::Solve { residuals: m };
            check(task)?;
            if !eager && settings.method_for(task, n).uses_derivatives() { try_linearize(&mut operand)? } else { differentiable }
        };
        let mut residual = Residual { operand, precondition, values: Point::of(&r0, width), products };
        if linear { optimize::solve_affine(&mut residual, &x, &first, &settings)? } else { optimize::solve(&mut residual, &x, &first, &settings)? }
    };
    point.result(&found, report)
}

/// How numbers become an argument or a cotangent for the operand: an array of a value's layout, or a number when the value is one.
#[derive(Clone, Copy)]
struct Point<'a> { layout: &'a Layout, atom: bool, width: FloatWidth }

impl<'a> Point<'a> {
    fn of(value: &'a Value, width: FloatWidth) -> Self { Point { layout: value.layout(), atom: value.is_atom(), width } }

    fn value<F: Native>(&self, x: &[F]) -> Result<Value, Error> {
        if self.atom { return Ok(Value::Number(Number::float(x[0].wide(), self.width))); }
        Value::floats(self.layout.clone(), self.width, x.iter().map(|v| v.wide())).described("invalid point")
    }

    /// The candidates in `xs`, one point after another, along a new last axis of `start`'s layout.
    fn candidates<F: Native>(&self, xs: &[F], k: usize) -> Result<Value, Error> {
        let n = xs.len() / k;
        let data = (0..n * k).map(|i| xs[i % k * n + i / k].wide());
        Value::floats(self.layout.concat(&Layout::from([k])), self.width, data).described("invalid candidates")
    }

    /// The point found, or with `report`, a record of the point, its value, the number of evaluations and whether the search converged.
    fn result<F: Native>(&self, found: &optimize::Found<Vec<F>, F>, report: bool) -> Result<Value, Error> {
        let x = self.value(&found.x)?;
        if !report { return Ok(x); }
        let names = ["x", "value", "evaluations", "converged"].map(Into::into).to_vec();
        let value = Value::Number(Number::float(found.value.wide(), self.width));
        let fields = vec![x, value, Value::integer(found.evaluations as i64), Value::Number(Number::from_bool(found.converged))];
        keyed::vector(names, fields).described("invalid report")
    }
}

/// The operand `f` on points that `point` lays out, with its last linearisation and the point where that was made. A value, a gradient and products at one point then run `f` once.
struct Operand<'a> {
    f: &'a Function, point: Point<'a>, last: Option<(Vec<f64>, Linearized)>,
    /// Whether `f` is affine, so that its derivative is the same everywhere and one linearisation serves every point.
    affine: bool, span: &'a Span,
}

impl Operand<'_> {
    fn call<F: Native>(&self, x: &[F]) -> Result<Value, Error> { self.f.call_array(None, &self.point.value(x)?, self.span) }

    /// The linearisation of `f` at `x`: the last one, where that serves `x`, or a new one.
    fn linearized<F: Native>(&mut self, x: &[F]) -> Result<&Linearized, Error> {
        let key: Vec<f64> = x.iter().map(|v| v.wide()).collect();
        if !matches!(&self.last, Some((k, _)) if self.affine || *k == key) {
            self.last = Some((key, crate::derivative::linearized(self.f, None, &self.point.value(x)?, self.span)?));
        }
        Ok(&self.last.as_ref().expect("a linearisation was just made").1)
    }

    /// `f`'s value at `x`, from its linearisation there once `∂` has differentiated it.
    fn value<F: Native>(&mut self, x: &[F]) -> Result<Value, Error> { if self.last.is_some() { Ok(self.linearized(x)?.value.clone()) } else { self.call(x) } }
}

/// The operand as `rustymath::optimize` minimizes it. Where `∂` differentiates it and the search runs L-BFGS, each value comes from a linearisation that also gives the gradient there.
struct Goal<'a> { operand: Operand<'a>, batch: bool }

impl<F: Native + Float> Objective<F> for Goal<'_> {
    type Error = Error;

    fn value(&mut self, x: &[F]) -> Result<F, Error> {
        real(&self.operand.value(x)?).map(F::narrow).map_err(|_| Error::domain("⇄ needs its function to give one real number"))
    }

    fn batch(&self) -> bool { self.batch }

    /// One call of the operand on every candidate, which gives one value for each.
    fn values(&mut self, xs: &[F], out: &mut [F]) -> Result<(), Error> {
        let Operand { f, point, span, .. } = &self.operand;
        let ys = f.call_array(None, &point.candidates(xs, out.len())?, span)?;
        fill(out, &ys, "⇄ needs its function to give one value for each candidate")
    }

    fn has_gradient(&self) -> bool { self.operand.last.is_some() }

    fn gradient(&mut self, x: &[F], g: &mut [F]) -> Result<(), Error> {
        let span = self.operand.span;
        let gradient = self.operand.linearized(x)?.gradient(span)?;
        fill(g, &gradient, "⇄ needs its function to give one real number")
    }
}

/// The operand as a mapping from a point to its residuals, with the products that `∂` gives where it differentiates `f`, from one tape at each point, and the preconditioner of option `precondition` for a linear solve. `values` lays out a cotangent as the residuals are laid out.
struct Residual<'a> {
    operand: Operand<'a>,
    /// Option `precondition`, whose function takes and gives arrays of the start's layout.
    precondition: Option<Function>, values: Point<'a>,
    /// Whether `∂` gives products with the operand's Jacobian and its transpose, as the linearisation at the start found.
    products: bool,
}

/// The message for an operand whose residuals change in number.
const RESIDUALS: &str = "⇄ needs its function to give the same number of residuals at every point";

impl<F: Native + Float> Mapping<F> for Residual<'_> {
    type Error = Error;

    fn value(&mut self, x: &[F], out: &mut [F]) -> Result<(), Error> { fill(out, &self.operand.call(x)?, RESIDUALS) }

    fn has_vjp(&self) -> bool { self.products }

    fn vjp(&mut self, u: &[F], x: &[F], out: &mut [F]) -> Result<(), Error> {
        let u = self.values.value(u)?;
        let span = self.operand.span;
        fill(out, &self.operand.linearized(x)?.vjp(u, span)?, RESIDUALS)
    }

    fn has_jvp(&self) -> bool { self.products }

    /// The derivative along `v` that `∂` gives. Where a later point reaches code that `∂` can't differentiate, it declines, and rustymath takes differences for that Jacobian and later ones.
    fn jvp(&mut self, v: &[F], x: &[F], out: &mut [F]) -> Result<bool, Error> {
        let (direction, span) = (self.operand.point.value(v)?, self.operand.span);
        match self.operand.linearized(x) {
            Ok(lin) => fill(out, &lin.jvp(&direction, span)?, RESIDUALS).map(|()| true),
            Err(e) if matches!(e.kind, ErrorKind::Unsupported) => { self.products = false; Ok(false) } Err(e) => Err(e)
        }
    }

    fn has_preconditioner(&self) -> bool { self.precondition.is_some() }

    fn precondition(&mut self, v: &[F], out: &mut [F]) -> Result<(), Error> {
        let m = self.precondition.as_ref().expect("`solve_linear` asks only for a preconditioner it has");
        let y = m.call_array(None, &self.operand.point.value(v)?, self.operand.span)?;
        fill(out, &y, "⇄ needs the preconditioner to give one number for each variable")
    }
}

/// `value`'s numbers in `out`, or LENGTH with `message` where `value` has another number of them.
fn fill<F: Float>(out: &mut [F], value: &Value, message: &str) -> Result<(), Error> {
    let numbers = reals::<F>(value)?;
    if numbers.len() != out.len() { return Err(Error::new(Kind::Length, message)); }
    out.copy_from_slice(&numbers);
    Ok(())
}

/// `value`'s numbers as working floats, in ravel order, borrowed where `value` holds them already. Exact numbers round once, to the working width. Complex numbers, characters and nested arrays give DOMAIN.
fn reals<'a, F: Float>(value: &'a Value) -> Result<Cow<'a, [F]>, Error> {
    let exact = || Some(Cow::Owned(F::compact(&value.to_float_width(F::WIDTH).ok()?)?.into_owned()));
    F::compact(value).or_else(exact).ok_or_else(|| Error::domain("⇄ needs real numbers"))
}

/// The bound in `value` for each of `start`'s variables: one number for every variable, or an array with `start`'s shape, and its keys wherever it has keys.
fn limits<F: Float>(value: &Value, start: &Value) -> Result<Vec<F>, Error> {
    let limits = reals::<F>(value)?;
    if value.is_unit() { return Ok(vec![limits[0]; start.len()]); }
    let keys = (0..start.shape().len()).all(|a| value.keys(a).is_none_or(|k| start.keys(a) == Some(k)));
    if value.shape() != start.shape() || !keys { return Err(Error::new(Kind::Length, "⇄ bounds need one number, or the start's shape and keys")); }
    Ok(limits.into_owned())
}

/// The ends of option `bracket`, two numbers in either order, as the lower and upper bounds of one variable.
fn bracket<F: Native + Float>(value: &Value) -> Result<(Vec<F>, Vec<F>), Error> {
    let ends = reals::<F>(value)?;
    let [a, b] = ends[..] else { return Err(Error::new(Kind::Length, "⇄ bracket needs two numbers")) };
    Ok((vec![a.min(b)], vec![a.max(b)]))
}

/// The whole number at least `least` in option `key`.
fn count(options: &Options, key: &str, least: usize) -> Result<Option<usize>, Error> {
    let whole = |v: f64| crate::number::real::nonnegative_integer::<usize>(v).ok().filter(|&n| n >= least);
    options.number(key)?.map(|v| whole(v).ok_or_else(|| Error::domain(format!("⇄ {key} must be a whole number of at least {least}")))).transpose()
}

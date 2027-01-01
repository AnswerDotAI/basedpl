//! Inverses of primitives (`⍣¯1`).

use super::*;
use rustymath::{buffer::{Buffer, DType}, structure::IndexPart};

/// The algebraic dyadic inverse `(q, swap)` of `p` with the left (`left_bound`) or right argument fixed: `q(a, right)` when `!swap`, `q(right, a)` when `swap`.
pub(crate) fn dyadic_inverse(p: Primitive, left_bound: bool) -> Option<(Primitive, bool)> {
    use crate::number::{Arithmetic::*, Math::*};
    use Primitive::*;
    Some(match (p, left_bound) {
        (Arithmetic(Plus), _) => (Arithmetic(Minus), true), (Arithmetic(Minus), true) => (Arithmetic(Minus), false),
        (Arithmetic(Minus), false) => (Arithmetic(Plus), true), (Arithmetic(Times), _) => (Arithmetic(Divide), true),
        (Arithmetic(Divide), true) => (Arithmetic(Divide), false), (Arithmetic(Divide), false) => (Arithmetic(Times), true),
        (Math(Power), true) => (Math(Log), false), (Math(Power), false) => (Math(Root), false), (Math(Log), true) => (Math(Power), false),
        (Math(Log), false) => (Math(Root), true), (Math(Root), true) => (Math(Power), true), (Math(Root), false) => (Math(Log), true),
        (Math(Circle), true) => (Math(Arc), false), (Math(Pi), true) => (Math(Pi), false), (Encode, true) => (Decode, false), _ => return None
    })
}

impl Primitive {
    /// The primitive that `x p⁻ y` calls on `x` and `y` in that order, where it is one: the arc functions for `○`, `⊛` and `*` for each other, `⊥` for `⊤`, and `-` for itself. `÷` and `π` aren't: `0÷⁻y` and `0π⁻y` have no inverse, where `0÷y` and `0πy` give a value.
    pub(crate) fn left_inverse(self) -> Option<Primitive> {
        (!matches!(self, Self::Arithmetic(Arithmetic::Divide) | Self::Math(Math::Pi)))
            .then(|| dyadic_inverse(self, true).filter(|&(_, swap)| !swap).map(|(q, _)| q)).flatten()
    }

    /// The primitive whose monad undoes this one's monad. The pairs in `PAIRS` undo each other, and the primitives in the first arm undo themselves.
    pub(crate) fn monadic_inverse(self) -> Option<Primitive> {
        use crate::number::{Arithmetic::*, Math::*};
        use Primitive::*;
        const PAIRS: [(Primitive, Primitive); 5] = [(Math(Power), Math(Log)), (Math(Root), Math(Nand)), (Encode, Decode), (Enclose, Take), (Mix, Drop)];
        match self {
            Arithmetic(Plus | Minus | Divide) | Reverse | Transpose | Identity(_) | Math(Not) | Index | MatrixDivide => Some(self),
            _ => PAIRS.iter().find_map(|&(p, q)| (p == self).then_some(q).or_else(|| (q == self).then_some(p))),
        }
    }
}

pub(crate) fn inverse(p: Primitive, bound: Option<(&Value, bool)>, right: &Value, axis: Option<&Value>, span: &Span) -> Result<Value, Error> {
    use crate::number::{Arithmetic::*, Math::{Circle, Gcd, Lcm, Log, Nor, Pi}};
    use Primitive::*;
    if let Some(axis) = axis {
        if bound.is_none() {
            return match p {
                Reverse => Reverse, Enclose | Drop => Mix, Mix => Enclose, _ => return Err(Error::domain("this axis-qualified primitive has no known inverse"))
            }.call_axes(None, right, axis, span);
        }
        if !matches!(p, Arithmetic(_) | Math(_) | Compare(_) | Reverse | Replicate | Ravel | CatenateFirst) {
            return Err(Error::domain("this axis-qualified primitive has no known inverse"));
        }
        if matches!(p, Replicate | Ravel | CatenateFirst) && let Some((axis, x, y)) = extended_axes(axis, bound.map(|(v, _)| v), right, p.paired_axes())? {
            return inverse(p, x.as_ref().zip(bound.map(|(_, first)| first)), &y, Some(&axis), span);
        }
        if axis.shape().len() > 1 { return Err(Error::new(Kind::Rank, "axes must be a unit or vector")); }
    }
    let call = |q: Primitive, x: Option<&Value>, y: &Value| match axis { Some(axis) => q.call_axes(x, y, axis, span), None => q.call(x, y, span) };
    let checked = |candidate| checked(p, bound.map(|(a, _)| a), candidate, right, span);
    if let Some((a, first)) = bound {
        let along = || axis.map(|axis| single_axis(&resolve_axes(axis, right)?, right.shape().len())).transpose();
        if matches!(p, Arithmetic(Times | Divide) | Math(Pi)) && has_zero(a)? { return Err(Error::domain("zero multiplier/divisor has no inverse")); }
        if let Some((q, swap)) = dyadic_inverse(p, first) { return if swap { call(q, Some(right), a) } else { call(q, Some(a), right) }; }
        return match p {
            Math(Pi) => inverse(p, None, &call(Arithmetic(Times), Some(right), a)?, None, span),
            Compare(Comparison::Equal | Comparison::NotEqual) if boolean_array(a)? && boolean_array(right)? => call(p, Some(a), right),
            Replicate if first => replicate(a, right, along()?, true, None),
            Reverse if first => call(p, Some(&Arithmetic(Minus).call(None, a, span)?), right),
            Transpose if first => inverse_transpose(a, right),
            Decode if first => inverse_decode(a, right),
            Identity(left) => {
                if left == first && !a.matches(right, span)? { return Err(Error::domain("the result must match the fixed argument")); }
                Ok(right.clone())
            }
            Ravel | CatenateFirst => inverse_catenate(a, first, right, along()?, matches!(p, CatenateFirst), span),
            Shape if first => checked(Ravel.call(None, right, span)),
            Iota if first => {
                let positions = Value::new(vec![1], vec![right.clone()]).described("invalid positions")?;
                checked(Index.call(Some(&positions), a, span))
            }
            Keys if first => checked(crate::keyed::deconstruct(a, right).described("invalid axis keys")),
            Windows if first => inverse_windows(a, right, span),
            Enclose | Nest if first => checked(joined(right, span)),
            _ => Err(Error::domain("this bound function has no known inverse")),
        };
    }
    match p {
        Prime => crate::number_theory::index(right),
        Factor => crate::number_theory::product(right),
        Polynomial => crate::polynomial::coefficients(right),
        p if let Some(q) = p.monadic_inverse() => q.call(None, right, span),
        Arithmetic(Times) => {
            if !p.call(None, right, span)?.matches(right, span)? { return Err(Error::domain("× gives only ¯1, 0, 1 and unit complex numbers")); }
            Ok(right.clone())
        }
        Math(Pi) => Arithmetic(Divide).call(Some(right), &float_like(std::f64::consts::PI, right), span),
        Math(Circle) => {
            let log = Math(Log).call(None, right, span)?;
            Arithmetic(Times).call(Some(&complex_like(num_complex::Complex64::new(0., -1.), &log)), &log, span)
        }
        Math(Nor) => Arithmetic(Divide).call(Some(right), &Value::weak_integer(2), span),
        Compare(Comparison::LessEqual) => Arithmetic(Plus).call(Some(right), &Value::weak_integer(1), span),
        Compare(Comparison::GreaterEqual) => Arithmetic(Minus).call(Some(right), &Value::weak_integer(1), span),
        Nest => Ok(if right.is_unit() { right.disclose().clone() } else { right.clone() }),
        Iota => {
            let counter = if right.shape().len() == 1 && matches!(right.prototype(), Value::Number(_)) { Tally } else { Shape };
            Ravel.call(None, &counter.call(None, right, span)?, span)
        }
        Where => inverse_where(right),
        Replicate => unruns(right, span),
        Math(Lcm | Gcd) => from_parts(right, matches!(p, Math(Lcm)), span),
        Grade(down) => {
            let ranks = Grade(false).call(None, right, span);
            let candidate = if down { ranks.and_then(|r| Arithmetic(Minus).call(Some(&Value::integer(right.len() as i64 - 1)), &r, span)) } else { ranks };
            checked(candidate)
        }
        Execute => crate::system::write_literal(None, right, span),
        Ravel => checked(Ok(right.clone())),
        CatenateFirst => checked(if matches!(right.shape(), [_, 1]) { Ravel.call(None, right, span) } else { Ok(right.clone()) }),
        Windows => inverse_windows(&Value::integer(2), right, span),
        _ => Err(Error::domain("this primitive has no known inverse")),
    }
}

fn has_zero(v: &Value) -> Result<bool, crate::error::Stop> {
    match v.observed()? {
        Plain::Number(n) => Ok(n.is_zero()), Plain::Array(a) if let Some(view) = a.view() => Ok(view.dtype() != DType::Character && Buffer::any_fill(view)),
        Plain::Array(a) => { for e in a.elements() { if has_zero(&e)? { return Ok(true); } } Ok(false) } _ => Ok(false)
    }
}

fn boolean_array(v: &Value) -> Result<bool, crate::error::Stop> {
    match v.observed()? {
        Plain::Number(n) => Ok(n.boolean().is_ok()), Plain::Array(a) if a.dtype() == Some(DType::Boolean) => Ok(true),
        Plain::Array(a) => { for e in a.elements() { if !boolean_array(&e)? { return Ok(false); } } Ok(true) } _ => Ok(false)
    }
}

/// `candidate` if it can be built and `p` maps it back to `right`, with the fixed left argument `a` if there is one. Otherwise no argument gives `right`. An interrupt, a timeout or a stop passes through (`ErrorKind::is_control`).
fn checked(p: Primitive, a: Option<&Value>, candidate: Result<Value, Error>, right: &Value, span: &Span) -> Result<Value, Error> {
    let back = |c: &Value| p.call(a, c, span).and_then(|back| back.matches(right, span));
    match candidate.and_then(|c| Ok((back(&c)?, c))) {
        Ok((true, c)) => Ok(c), Err(e) if e.kind.is_control() => Err(e), _ => Err(Error::domain("no argument gives this result"))
    }
}

/// The parts of a partition joined along their leading axis.
fn joined(parts: &Value, span: &Span) -> Result<Value, Error> {
    let mut items = parts.elements();
    let Some(first) = items.next() else { return Primitive::Take.call(Some(&Value::integer(0)), &parts.prototype(), span) };
    items.try_fold(first, |joined, part| Primitive::CatenateFirst.call(Some(&joined), &part, span))
}

/// The array whose windows of size `a`, moving one cell at a time, are `right`: each window's first cell, then the rest of the last window.
fn inverse_windows(a: &Value, right: &Value, span: &Span) -> Result<Value, Error> {
    use Primitive::*;
    let candidate = || {
        let firsts = select(right, &[IndexPart::All, IndexPart::Axis(Value::integer(0))], None, false, None, span)?;
        if right.shape().first() == Some(&0) { return Ok(firsts); }
        let rest = Drop.call(Some(&Value::integer(1)), &Index.call(Some(&Value::integer(-1)), right, span)?, span)?;
        CatenateFirst.call(Some(&firsts), &rest, span)
    };
    checked(Windows, Some(a), candidate(), right, span)
}

/// The argument that catenates with the fixed `a` to give `right`, checked by catenating again: `right` without the cells that joining `a` to it adds.
fn inverse_catenate(a: &Value, first: bool, right: &Value, axis: Option<usize>, leading: bool, span: &Span) -> Result<Value, Error> {
    let bad = || Error::domain("no argument catenates with the fixed one to give this result");
    let (ar, rr) = (a.shape().len(), right.shape().len());
    let ax = axis.unwrap_or_else(|| if leading { 0 } else { rr.saturating_sub(1) });
    if rr == 0 { return Err(bad()); }
    if ax >= rr { return Err(Error::domain("catenate axis is outside result rank")); }
    let drop = if ar == rr { a.shape()[ax] } else if ar == 0 || ar + 1 == rr { 1 } else { return Err(bad()); };
    if drop > right.shape()[ax] { return Err(bad()); }
    let y = Primitive::Drop.call_axis(Some(&Value::integer(if first { drop as i64 } else { -(drop as i64) })), right, Some(ax), span)?;
    let back = if first { catenate(a, &y, axis, leading)? } else { catenate(&y, a, axis, leading)? };
    back.matches(right, span)?.then_some(y).ok_or_else(bad)
}

fn inverse_decode(base: &Value, right: &Value) -> Result<Value, Error> {
    if !base.is_unit() {
        if base.shape().len() != 1 { return Err(Error::new(Kind::Rank, "inverse decode needs a unit or vector base")); }
        return radix(base, right, true);
    }
    let b = numeric(&base.at(0))?.clone();
    if b.is_nonfinite() || b.order(&b.one())? != Ordering::Greater { return Err(Error::domain("inverse decode base must exceed one")); }
    let mut digits = 0;
    for e in right.elements() {
        let mut n = numeric(&e)?.clone();
        if n.is_nonfinite() || n.order(&n.zero())?.is_lt() { return Err(Error::domain("inverse decode requires nonnegative values")); }
        let mut count = 0;
        while !n.is_zero() {
            check()?;
            let next = crate::pervasive::number(Primitive::Exact(Exact::Quotient), Some(&n), &b, Numeric::current())?;
            if !next.order(&n)?.is_lt() { return Err(Error::domain("inverse decode cannot represent this value")); }
            n = next;
            count += 1;
            generated_len(&[count])?;
        }
        digits = digits.max(count);
    }
    let bases = Value::from_parts(vec![digits], vec![Value::Number(b); digits], base.prototype().clone()).described("invalid inverse decode base")?;
    radix(&bases, right, true)
}

fn inverse_where(right: &Value) -> Result<Value, Error> {
    if right.shape().len() > 1 { return Err(Error::new(Kind::Rank, "inverse where needs a vector")); }
    let mut coordinates = Vec::new();
    let mut shape = Vec::new();
    for a in right.elements() {
        check()?;
        if a.shape().len() > 1 { return Err(Error::new(Kind::Rank, "inverse where coordinates must be vectors")); }
        let coordinate = a.elements().map(|e| e.observed_number().and_then(|n| n.nonnegative_integer::<usize>()).described("invalid position"))
            .collect::<Result<Vec<_>, _>>()?;
        if coordinates.is_empty() { shape.resize(coordinate.len(), 0); }
        if coordinate.len() != shape.len() { return Err(Error::new(Kind::Length, "coordinate lengths differ")); }
        for (size, &c) in shape.iter_mut().zip(&coordinate) {
            *size = (*size).max(c.checked_add(1).ok_or_else(|| Error::new(Kind::Limit, "inverse where shape exceeds array limits"))?);
        }
        coordinates.push(coordinate);
    }
    if coordinates.is_empty() { shape = vec![0]; }
    let mut data = vec![0i64; generated_len(&shape)?];
    for coordinate in coordinates {
        check()?;
        let index = coordinate.iter().zip(&shape).fold(0, |i, (&c, &d)| i * d + c);
        data[index] += 1;
    }
    Value::integers(shape, data).described("invalid inverse where")
}

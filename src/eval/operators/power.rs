//! Power (`⍣`) and inverses.
use super::*;
use std::collections::BTreeMap;

pub(super) fn power(operands: &[Operand; 2], left: Option<&Value>, right: impl Argument, span: &Span) -> Result<Bound, Error> {
    let [Operand::Function(f), operand] = operands else { unreachable!() };
    let evaluated = match operand {
        Operand::Function(g) => Some(Operand::Value(g.call_array(left, right.value(), span)?)),
        Operand::Value(a) => a.callback().or_else(|| predicate(a)).map(Operand::Function),
    };
    let history = matches!(operand, Operand::Value(a) if a.shape() == [1]);
    let operand = evaluated.as_ref().unwrap_or(operand);
    // The first state that `done` accepts, given that state and the one before.
    let until = |step: &Function, mut value: Value, done: &mut dyn FnMut(&Value, &Value) -> Result<bool, Error>| -> Result<Value, Error> {
        loop {
            let next = step.call_array(left, &value, span)?;
            let last = done(&next, &value)?;
            value = next;
            if last { return Ok(value); }
        }
    };
    // `∞` runs until the state stops changing: until a state matches the one before within the convergence tolerance of each float width, whatever the pref. An iteration that settles into a cycle between adjacent floats then stops.
    let converged = |step: &Function, value| until(step, value, &mut |next, value| next.matches_within(value, Numeric::current().convergence(), span));
    match operand {
        Operand::Value(count) if count.is_atom() => {
            let (negative, n) = power_count(count.observed()?)?;
            let f = if negative { &f.inverse(span)? } else { f };
            let mut value = right.owned();
            if n == 0 { return Ok(Bound::from(value)); }
            if n == u64::MAX { return converged(f, value).map(Bound::from); }
            let mut body = BodyCaller::new(f);
            for _ in 1..n { value = body.call(left, value, span)?.into_value(span)?; }
            f.call_with(left, value, span)
        }
        // An array of counts gives one item for each count, holding the state after that many steps.
        Operand::Value(count) => {
            let right = right.value();
            let mut states = BTreeMap::new();
            power_counts(count, right, &mut states)?;
            let (mut value, mut steps, mut inverse) = (right.clone(), 0, None);
            for (&(negative, n), state) in &mut states {
                if negative && inverse.is_none() { (value, steps, inverse) = (right.clone(), 0, Some(f.inverse(span)?)); }
                let step = inverse.as_ref().unwrap_or(f);
                if n == u64::MAX { value = converged(step, value)?; }
                else { for _ in steps..n { value = step.call_with(left, value, span)?.array(span)?; } }
                steps = n;
                *state = value.clone();
            }
            Ok(Bound::from(power_states(count, &states, right)?))
        }
        Operand::Function(test) => {
            let mut states = vec![right.value().clone()];
            let value = until(f, right.owned(), &mut |next, value| {
                // The test only steers the loop, so it reads the states' primals: no tangent of its own is ever wanted.
                let done = test.call_array(Some(&crate::derivative::detach(next)), &crate::derivative::detach(value), span)?;
                if history {
                    generated_len(&[states.len() + 1])?;
                    states.push(next.clone());
                }
                done.boolean().described("power predicate must return a Boolean singleton")
            })?;
            if !history { return Ok(Bound::from(value)); }
            let items = states.iter().map(|s| s.enclose()).collect::<Result<Vec<_>, _>>().described("history result is too large")?;
            Ok(Bound::from(Value::assemble(&[items.len()], &items, &items[0]).described("history result is too large")?))
        }
    }
}

/// The count that the observed value `e` gives: its direction and its number of steps, with `u64::MAX` for `∞`. Any other value gives the message of its DOMAIN error.
pub(in crate::eval) fn power_count(e: Plain<'_>) -> Result<(bool, u64), &'static str> {
    if let Some(negative) = e.infinity() { return Ok((negative, u64::MAX)); }
    let Plain::Number(n) = e else { return Err("power counts must be numeric") };
    n.integer().map(|n| (n < 0, n.unsigned_abs())).map_err(|_| "power counts must be whole or infinite")
}

/// Adds an entry to `states`, holding `right`, for each count in a count array, through any nesting.
fn power_counts(count: &Value, right: &Value, states: &mut BTreeMap<(bool, u64), Value>) -> Result<(), Error> {
    for e in count.elements() {
        match &e { Value::Array(_) => power_counts(&e, right, states)?, _ => { states.insert(power_count(e.observed()?)?, right.clone()); } }
    }
    Ok(())
}

/// `count` with each count replaced by the state after that many steps, as one item. A nested count array gives a nested item.
fn power_states(count: &Value, states: &BTreeMap<(bool, u64), Value>, right: &Value) -> Result<Value, Error> {
    let items = count.elements().map(|e| {
        let state = match &e { Value::Array(_) => power_states(&e, states, right)?, _ => states[&power_count(e.observed()?)?].clone() };
        state.enclose().described("power result is too large")
    }).collect::<Result<Vec<_>, _>>()?;
    count.layout().assemble(&items, &right.enclose().described("power result is too large")?).described("power result is too large")
}

pub(in crate::eval) fn inverse(f: &Function, bound: Option<(&Value, bool)>, right: &Value, span: &Span) -> Result<Bound, Error> {
    use FunctionNode::*;
    use OperatorKind::*;
    let left = bound.map(|(a, _)| a);
    let first = bound.is_none_or(|(_, first)| first);
    let operand_inverse = |g: &Function| {
        let g = if first { g.clone() } else { Function::new(Modified(Commute, Operand::Function(g.clone())), span)? };
        g.inverse(span)
    };
    let array = match f.node() {
        Primitive(p) => crate::primitive::inverse(*p, bound, right, None, span),
        Ruled(_, Rules { inverse: Some(g), .. }) if first => return g.call(left, right, span),
        Ruled(g, Rules { inverse: None, .. }) => return inverse(g, bound, right, span),
        Composed(Under, [Operand::Function(g), h]) => {
            return composition(&Function::new(Composed(Under, [Operand::Function(operand_inverse(g)?), h.clone()]), span)?, left, right, span);
        }
        Inverse(g) if first => return g.call(left, right, span),
        Modified(Each, Operand::Function(g)) => return each(&operand_inverse(g)?, left, right, span),
        Modified(Outer, Operand::Function(g)) => {
            let bound = left.ok_or_else(|| Error::domain("outer-product inverse needs a bound argument"))?;
            inverse_outer(g, bound, first, right, span)
        }
        Modified(Commute, Operand::Value(k)) => {
            if !k.matches(right, span)? { return Err(Error::domain("a constant function gives only its own value")); }
            Ok(right.clone())
        }
        Modified(Commute, Operand::Function(g)) => {
            if let Some((a, first)) = bound { return inverse(g, Some((a, !first)), right, span); }
            use crate::{number::{Arithmetic, Math}, primitive::Primitive as P};
            // With one argument, `(g↢h)⍨` is the hook `g↢h`.
            if matches!(g.node(), Composed(After, [Operand::Function(_), Operand::Function(_)])) { return inverse(g, None, right, span); }
            let Primitive(p) = g.node() else { return Err(Error::domain("this commute has no known inverse")); };
            match p {
                // With one argument, `+⍨` is monadic `⊽`, which doubles, and `×⍨` is monadic `⊼`, which squares.
                P::Arithmetic(Arithmetic::Plus) => crate::primitive::inverse(P::Math(Math::Nor), None, right, None, span),
                P::Arithmetic(Arithmetic::Times) => crate::primitive::inverse(P::Math(Math::Nand), None, right, None, span),
                _ if p.info().dyad.picks => Ok(right.clone()),
                P::Math(Math::Lcm | Math::Gcd) => {
                    if !p.call(Some(right), right, span)?.matches(right, span)? { return Err(Error::domain("no argument gives this result")); }
                    Ok(right.clone())
                }
                _ => Err(Error::domain("this commute has no known inverse")),
            }
        }
        Composed(Before, [Operand::Value(a), Operand::Function(g)]) if bound.is_none() => { return inverse(g, Some((a, true)), right, span); }
        Composed(After, [Operand::Function(g), Operand::Value(a)]) if bound.is_none() => { return inverse(g, Some((a, false)), right, span); }
        Composed(After, [Operand::Function(g), Operand::Function(h)]) => {
            let Some((a, first)) = bound else {
                // One argument makes a hook, `ω g h ω`. Only `×↢*` has a known inverse.
                use crate::{number::{Arithmetic, Math}, primitive::Primitive as P};
                if matches!(g.node(), Primitive(P::Arithmetic(Arithmetic::Times))) && matches!(h.node(), Primitive(P::Math(Math::Power))) {
                    return P::Special(crate::primitive::Special::LambertW).call(None, right, span).map(Bound::from);
                }
                return Err(Error::domain("this hook has no known inverse"));
            };
            if !first { let fixed = h.call_array(None, a, span)?; return inverse(g, Some((&fixed, false)), right, span); }
            let y = inverse(g, bound, right, span)?.array(span)?;
            return h.inverse(span)?.call_with(None::<&Value>, y, span);
        }
        Composed(Atop, [Operand::Function(g), Operand::Function(h)]) => {
            let y = g.inverse(span)?.call_array(None, right, span)?;
            return inverse(h, bound, &y, span);
        }
        Composed(Over, [Operand::Function(g), Operand::Function(h)]) => {
            let fixed = left.map(|a| h.call_array(None, a, span)).transpose()?;
            let y = inverse(g, fixed.as_ref().map(|a| (a, first)), right, span)?.array(span)?;
            return h.inverse(span)?.call_with(None::<&Value>, y, span);
        }
        Composed(Before, [Operand::Function(g), Operand::Function(h)]) if bound.is_some() => {
            if first { let fixed = g.call_array(None, left.unwrap(), span)?; return inverse(h, Some((&fixed, true)), right, span); }
            let y = inverse(h, bound, right, span)?.array(span)?;
            return g.inverse(span)?.call_with(None::<&Value>, y, span);
        }
        Composed(Valences, [Operand::Function(g), Operand::Function(h)]) => {
            return if bound.is_some() { inverse(h, bound, right, span) } else { inverse(g, None, right, span) };
        }
        Composed(Power, [Operand::Function(g), Operand::Value(count)]) if first && count.is_atom() => {
            let count = crate::primitive::Primitive::Arithmetic(crate::number::Arithmetic::Minus).call(None, count, span)?;
            return power(&[Operand::Function(g.clone()), Operand::Value(count)], left, right, span);
        }
        Composed(Rank, [Operand::Function(g), Operand::Value(ranks)]) => {
            let mut ranks = ranks.clone();
            if !first && (2..=3).contains(&ranks.len()) {
                let mut items: Vec<_> = ranks.elements().collect();
                let n = items.len();
                items.swap(n - 2, n - 1);
                ranks = Value::new(ranks.shape().to_vec(), items).described("invalid inverse ranks")?;
            }
            return rank(&operand_inverse(g)?, &ranks, left, right, span);
        }
        FunctionNode::Fold(g, h) if h.scan && first => inverse_scan(g, *h, None, left, right, span),
        Composed(Axis, [Operand::Function(g), Operand::Value(axis)]) => {
            let mut g = g;
            while let Composed(Axis, [Operand::Function(inner), Operand::Value(_)]) = g.node() { g = inner; }
            match g.node() {
                Primitive(p) => crate::primitive::inverse(*p, bound, right, Some(axis), span),
                FunctionNode::Fold(g, h) if h.scan && first => inverse_scan(g, *h, Some(axis), left, right, span),
                _ => Err(Error::domain("this axis-qualified function has no known inverse")),
            }
        }
        System(f) if first => crate::system::inverse(f, left, right, span),
        _ => Err(Error::domain("this function has no known inverse")),
    }?;
    Ok(Bound::from(array))
}

fn inverse_outer(f: &Function, bound: &Value, first: bool, right: &Value, span: &Span) -> Result<Value, Error> {
    crate::program::trace::per_item(Some(bound), right)?;
    let (rank, all) = (bound.shape().len(), right.shape().len());
    if bound.is_empty() || all < rank { return Err(Error::domain("outer-product inverse needs a nonempty matching bound frame")); }
    // The bound argument's axes first, wherever `first` put them.
    let right = if first { right.clone() } else { crate::primitive::reorder(right, &(all - rank..all).chain(0..all - rank).collect::<Vec<_>>())? };
    let (frame, shape) = right.shape().split_at(rank);
    if frame != bound.shape() { return Err(Error::domain("outer-product inverse needs a matching bound frame")); }
    let count = crate::array::element_count(shape)?;
    let layout = right.layout().axes(rank..all);
    let keys: Vec<_> = (0..all).map(|axis| if axis < rank { bound.keys(axis).cloned() } else { None }).collect();
    let right = crate::keyed::reorder(&right, &keys, false).described("outer-product bound keys must agree")?;
    assembled(count, layout, None, |i, empty| {
        let candidate = |j: usize| {
            let value = if empty { right.prototype() } else { right.at(j * count + i) };
            inverse(f, Some((&bound.at(j), first)), &value, span)?.array(span)
        };
        let result = candidate(0)?;
        for j in 1..if empty { 1 } else { bound.len() } {
            if !result.matches(&candidate(j)?, span)? { return Err(Error::domain("outer-product cells do not have a consistent inverse")); }
        }
        Ok(result)
    })
}

fn inverse_scan(f: &Function, h: FoldKind, axis: Option<&Value>, seed: Option<&Value>, right: &Value, span: &Span) -> Result<Value, Error> {
    let axis = axis.map(|a| h.axis(Some(a), right)).transpose()?;
    let axis = match FoldPlan::new(h, axis, seed, right, || unreachable!("a scan fills no lane"))?.1 {
        FoldPlan::Lanes { lanes, .. } => lanes, FoldPlan::One(item) if seed.is_some() => return f.inverse(span)?.call_array(seed, &item, span),
        _ => return Ok(right.clone())
    };
    let inverse = f.inverse(span)?;
    if let Some(p) = f.dyadic_primitive() {
        let seed = seed.map(|s| crate::primitive::weakened_beside(s, crate::plan::Kind::value(right)).unwrap_or_else(|| s.clone()));
        if let Some(result) = crate::pervasive::inverse_scan(p, right, seed.as_ref(), &axis) { return Ok(result); }
    }
    crate::explain::itemwise(crate::events::routes::InverseScan, right.len());
    let mut data: Vec<_> = right.elements().collect();
    for i in 0..axis.outer {
        for j in usize::from(seed.is_none())..axis.len {
            for k in 0..axis.inner {
                let offset = axis.offset(i, j, k);
                let previous = if j == 0 { seed.unwrap().clone() } else { right.at(axis.offset(i, j - 1, k)) };
                data[offset] = inverse.call_array(Some(&previous), &right.at(offset), span)?;
            }
        }
    }
    right.layout().collect(data, || right.prototype()).described("invalid inverse scan")
}

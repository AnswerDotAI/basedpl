//! Replaying a program on a call's values, one step at a time on today's kernels. It is the reference that compiled code matches.

use super::{Node, Origin, Program, Read, Step, Writes};
use crate::plan::Desc;
use crate::{At, Described, Error, Span, Value, agreement::Agreement, primitive::{Operation, Primitive}, transform::Pairing};
use rustymath::{agreement::Mapping, structure::IndexPart};
use std::borrow::Cow;

/// How a replay runs a program: one node on its own, a conversion that it leaves pending for the products that read through it, or a block stage that computes several a block of items at a time, through compiled parts where it has them (`blocks`). `blocks::plan` chooses.
#[derive(Debug)]
pub(crate) enum Unit { Node(usize), Pending(usize), Blocks(super::blocks::Blocks) }

/// The units a replay runs, in order, each with the values that go after it: those that no later unit reads.
#[derive(Debug)]
pub(crate) struct Plan { pub(crate) units: Vec<(Unit, Vec<usize>)> }

/// The values a replay has so far, and the values of the program's inputs.
struct Replay<'a> { program: &'a Program, values: Vec<Option<Value>>, inputs: &'a [&'a Value] }

/// `value`, which the node that `read` names gives, as `read` reads it.
fn given(program: &Program, value: Value, read: &Read) -> Value {
    if read.view(&program.nodes) { through(&value, read, &program.nodes).into_owned() } else { value }
}

/// The value that `read` gives, taken from its node's value in `values`.
fn taken(program: &Program, values: &mut [Option<Value>], read: &Read) -> Value {
    given(program, values[read.of].take().expect("a read's node has its value"), read)
}

/// The values of `program`'s nodes after a replay on `inputs` from `plan`'s units in order, by node, which hold the result's and each output's value. A block stage whose inputs don't suit it runs its fallback nodes on their own instead.
fn values(program: &Program, plan: &Plan, inputs: &[&Value], span: &Span) -> Result<Vec<Option<Value>>, Error> {
    let mut r = Replay { program, values: vec![None; program.nodes.len()], inputs };
    for (unit, drops) in &plan.units {
        match unit {
            Unit::Node(j) => r.node(*j, drops, span)?,
            Unit::Pending(j) => r.pending(*j, span)?,
            Unit::Blocks(b) => match b.run(&mut r.values) {
                Some(result) => result?, None => { for &j in &b.nodes { if r.values[j].is_none() { r.node(j, &[], span)?; } } }
            },
        }
        for &i in drops { r.values[i] = None; }
    }
    Ok(r.values)
}

/// Runs `program` by `plan` on `inputs`, returning its result and each of its side outputs (moving on last use, cloning only shared nodes).
pub(crate) fn execute(program: &Program, plan: &Plan, inputs: &[&Value], span: &Span) -> Result<(Value, Vec<Value>), Error> {
    let mut values = values(program, plan, inputs, span)?;
    let outputs = program.outputs.iter().enumerate().map(|(k, &j)| {
        let shared = j == program.result.of || program.outputs[k + 1..].contains(&j);
        if shared { values[j].clone() } else { values[j].take() }.expect("an output's value")
    }).collect();
    let result = taken(program, &mut values, &program.result);
    Ok((result, outputs))
}

/// Runs `program` by `plan` on `inputs`, returning its result. A lone step runs directly on its bound operands without entering the plan loop.
pub(crate) fn replay(program: &Program, plan: &Plan, inputs: &[&Value], span: &Span) -> Result<Value, Error> {
    if let Some(value) = lone(program, inputs, false, span) { return value; }
    Ok(taken(program, &mut values(program, plan, inputs, span)?, &program.result))
}

/// Runs `program` on `inputs`, skipping `program::planned` for a lone step.
pub(crate) fn eval(program: &Program, inputs: &[&Value], span: &Span) -> Result<Value, Error> {
    if let Some(value) = lone(program, inputs, true, span) { return value; }
    Ok(taken(program, &mut values(program, &super::planned(program), inputs, span)?, &program.result))
}

/// The result of one step whose operands are held values or bound inputs, without making a block plan. No intermediate computation or side outputs enter this route.
pub(crate) fn lone(program: &Program, inputs: &[&Value], verify: bool, span: &Span) -> Option<Result<Value, Error>> {
    let j = program.result.of;
    let node = &program.nodes[j];
    let Origin::Step(step) = &node.origin else { return None };
    if !program.outputs.is_empty() { return None; }
    let leaf = |i: usize| match &program.nodes[i].origin { Origin::Input(k) => Some(inputs[*k]), Origin::Held(v) => Some(v), _ => None };
    if !program.nodes.iter().enumerate().all(|(i, _)| i == j || leaf(i).is_some()) { return None; }
    if verify && crate::settings::verifies() { super::verify::check(program); }
    let result = run(step, &program.nodes, &|i| leaf(i).expect("a lone step reads inputs or held values"), None, false, &node.desc, span);
    Some(result.and_then(|value| checked(node, j, value, span)).map(|value| given(program, value, &program.result)))
}

/// Stores a completed step at its declared kind and checks the value against its description.
fn checked(node: &Node, j: usize, value: Value, span: &Span) -> Result<Value, Error> {
    let value = value.stored_at(node.desc.dtype());
    if !node.desc.matches(&value) {
        let Origin::Step(step) = &node.origin else { unreachable!("only a step's result is checked"); };
        let (planned, gave) = (&node.desc.kind, crate::plan::Kind::value(&value));
        let atom = |a: bool| if a { " atom" } else { "" };
        return Err(Error::domain(format!(
            "a program's step gave a value its plan didn't describe: v{j} {} planned {:?} {:?}{}, gave {:?} {:?}{}", step.glyph(), planned.dtype, planned.fixed,
            atom(node.desc.atom), gave.dtype, gave.fixed, atom(value.is_atom())
        )).at(span));
    }
    Ok(value)
}

impl Replay<'_> {
    /// Computes node `j`, checking a step's value against its description. The program's key and `Recording::reread` have already checked the inputs. A held value is the value its description came from. An accumulation takes its base's value where no later unit reads it (`drops`).
    fn node(&mut self, j: usize, drops: &[usize], span: &Span) -> Result<(), Error> {
        let node = &self.program.nodes[j];
        let value = match &node.origin {
            Origin::Input(k) => self.inputs[*k].clone(),
            Origin::Held(value) => value.clone(),
            Origin::Step(step) => {
                let owned = match step {
                    Step::At { base, .. } if drops.contains(&base.of) && step.operands().filter(|r| r.of == base.of).count() == 1 => {
                        Some(taken(self.program, &mut self.values, base))
                    }
                    _ => None,
                };
                let value = |i: usize| self.values[i].as_ref().expect("a step's operands have their values");
                let result = run(step, &self.program.nodes, &value, owned, !self.program.takes(j), &node.desc, span);
                checked(node, j, result?, span)?
            }
        };
        self.values[j] = Some(value);
        Ok(())
    }
    /// Leaves conversion step `j` pending for the products that read through it (`fusion::widened`), or converts as `node` does where `fusion::convert` doesn't defer it, as for few items.
    fn pending(&mut self, j: usize, span: &Span) -> Result<(), Error> {
        let Origin::Step(Step::Convert { ref of, numeric }) = self.program.nodes[j].origin else {
            unreachable!("`blocks::plan` leaves only conversions pending")
        };
        let value = through(self.values[of.of].as_ref().expect("a step's operands have their values"), of, &self.program.nodes);
        match crate::fusion::convert(&value, self.program.nodes[j].desc.dtype(), numeric) {
            Some(converted) => { self.values[j] = Some(converted); Ok(()) } None => self.node(j, &[], span)
        }
    }
}
/// A Copy has an explicit result category; an atom copied to a rank-0 array is still an array.
fn copied_result(value: Value, desc: &Desc) -> Result<Value, crate::ErrorKind> {
    if desc.atom { return Ok(value.at(0)); }
    if !value.is_atom() { return Ok(value); }
    if value.carrier().is_none() && let Some(view) = value.view() {
        let buffer = rustymath::buffer::Buffer::cast(view, desc.dtype())?;
        return Value::from_storage(desc.layout.clone(), crate::array::Storage::Compact(buffer).fixed(desc.kind.fixed.is_some()));
    }
    value.relaid(desc.layout.clone())
}

/// Executes `step` on its operands. When `defer_copy` holds, `Step::Copy` keeps its logical read (`fusion::copied`); otherwise it produces stored items (`fusion::copied_now`). Carried operands go through their call boundary. `owned` gives an accumulation a base whose old value the replay no longer needs.
pub(crate) fn run<'a>(
    step: &Step, nodes: &[Node], node: &dyn Fn(usize) -> &'a Value, owned: Option<Value>, defer_copy: bool, desc: &Desc, span: &Span) -> Result<Value, Error> {
    let value = |r: &Read| through(node(r.of), r, nodes);
    match step {
        Step::Map { left, right, plan } => {
            let (x, y) = (left.as_ref().map(|r| node(r.of)), node(right.of));
            let carried = crate::transform::carried(x, y);
            if desc.atom || carried {
                let (left, right) = (left.as_ref().map(value), value(right));
                return if carried { plan.p.call(left.as_deref(), right.as_ref(), span) }
                else { plan.p.pervasive_apply(Some(plan), left.as_deref(), right.as_ref(), span, false).at(span) };
            }
            let agreement = Agreement { layout: desc.layout.clone(), len: desc.layout.count(),
                left: left.as_ref().map_or(Mapping::Single, |r| r.pointwise(nodes)), right: right.pointwise(nodes) };
            crate::primitive::weakened(x, y, |left, right| Primitive::planned(plan, left, right, span, false, agreement).at(span))
        }
        Step::Convert { of, numeric } => {
            let of = value(of);
            if crate::transform::carried(None, &of) { return crate::derivative::converted(&of, desc.dtype(), span); }
            of.converted(desc.dtype(), *numeric).described("a program's conversion").at(span)
        }
        Step::Copy { of, map } => {
            let copied = if defer_copy { crate::fusion::copied } else { crate::fusion::copied_now };
            copied(node(*of), desc.layout.clone(), map, None).and_then(|value| copied_result(value, desc)).described("a program's copy").at(span)
        }
        Step::Structural { inputs, form, params, fill, plan } => {
            let inputs: Vec<Cow<'_, Value>> = inputs.iter().map(value).collect();
            let params: Vec<Value> = params.iter().map(|r| value(r).into_owned()).collect();
            let fill = fill.as_ref().map(value);
            let refs: Vec<&Value> = inputs.iter().map(Cow::as_ref).collect();
            if let Some(carrier) = crate::transform::newest_carrier(params.iter().chain(refs.iter().copied())) {
                return carrier.structural(form, &params, &refs, fill.as_deref());
            }
            crate::fusion::structured(desc, plan, &refs, fill.as_deref())
        }
        Step::Gather { of, by } => {
            let (source, parts) = (value(of), by.parts(|r| value(r).into_owned()));
            let carried =
                crate::transform::carried(None, &source) || parts.iter().any(|p| matches!(p, IndexPart::Axis(v) if crate::transform::carried(None, v)));
            if carried { return crate::primitive::select(&source, &parts, None, by.paired, None, span); }
            let (plan, direct) = crate::primitive::parts_plan(source.layout(), &parts, by.paired, span)?;
            crate::primitive::planned_read(&source, plan, direct, None)
        }
        Step::Fold { p, kind, axis, seed, of, numeric } => crate::settings::under(*numeric, || {
            Operation::Fold(*p, *kind).call(Pairing::Axis(Some(*axis)), seed.as_ref().map(value).as_deref(), &value(of), span)
        }),
        Step::Product { f, g, left, right, stacked } => {
            Operation::Product(*f, *g).call(Pairing::stacked(*stacked), Some(&value(left)), &value(right), span).inspect(|_| {
                if crate::events::running() { crate::explain::fast(crate::events::Route::Contraction, step.glyph()); }
            })
        }
        Step::At { p, base, items, writes } => {
            let mut base = owned.unwrap_or_else(|| value(base).into_owned());
            match writes {
                Writes::By(by) => selected_at(*p, base, &value(items), &by.parts(|r| value(r).into_owned()), by.paired, span),
                Writes::Map(map) => { p.at(&mut base, map.as_writes().expect("a step's writes are a walk"), &value(items), span)?; Ok(base) }
            }
        }
        Step::Picks { p, axis, of } => crate::derivative::extreme_mask(*p, &value(of), *axis).at(span),
        Step::Shape { p, of } => p.call(None, &value(of), span),
        Step::Select { mask, yes, no } => crate::fusion::chosen(&value(mask), &value(yes), &value(no), span),
    }
}

/// Combines `items` at `parts`' selected positions. A recording keeps the selector; a batched run combines each cell's positions on its whole; stored indices plan one walk.
pub(crate) fn selected_at(p: Primitive, mut base: Value, items: &Value, parts: &[IndexPart<Value>], paired: bool, span: &Span) -> Result<Value, Error> {
    if crate::session().tracing().is_some() { return super::trace::added(p, &base, items, parts, paired); }
    if let Some((_, cells)) = crate::batch::cell_selection(parts, &base, paired, span) { return cells.combined(&base, items, p, span); }
    let (plan, _) = crate::primitive::parts_plan(base.layout(), parts, paired, span)?;
    p.at(&mut base, rustymath::gather::Writes::Walk { base: 0, steps: &plan.steps }, items, span)?;
    Ok(base)
}
/// The value that `read` gives of its node's value `value`: the value as it is, or, where the read is a view (`Read::view`), its items under the read's layout. A read that isn't a view takes the value whatever its layout, as a recording replayed at new lengths reads each value.
fn through<'a>(value: &'a Value, read: &Read, nodes: &[Node]) -> Cow<'a, Value> {
    if !read.view(nodes) { Cow::Borrowed(value) } else { Cow::Owned(value.relaid(read.layout.clone()).expect("a view has as many items as its node")) }
}

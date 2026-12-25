//! Batched maps. A batched run calls the operand of an Each, a Rank or an outer product once, on carriers that hold the map's whole arguments (`Batch`), instead of once for each cell. Each, Rank and an outer product lay their arguments over the map's frame through the agreement that pairs their cells (`Arguments::laid`). A map starts a run through `tried` while the `batch` pref is on. `tried` begins the run's level (`transform::Kind::Batched`) and ends it after the call. A map inside a run widens that run instead, so its operand runs once on the cells of both maps (`Entry::Widen`). Routing hands each call with a batch at that level to `call`, for a primitive or an operation that primitives name, such as a fold by a primitive, or to `route`, for an operation by a dfn. `call` runs the call on the whole arguments at the cells' ranks, by Rank's routes for whole arrays (`eval::whole_cells` and `eval::folded_cells`). A call with no such rule stops the run (`transform::Stop`). The map then calls the operand once for each cell, as it does without batching. A call that would repeat constants into too many items stops the run with a chunk size instead, and the operand runs once on each chunk of cells (`chunked`). Batches hold only compact items of one kind, whose cells of rank 0 are atoms.
use crate::array::{Footprint, Seen};
use crate::{
    Described, Error, ErrorKind, Function, Span, Value, agreement::{Agree, Agreement, laid_cells, spread},
    array::{Gather, Layout, Promotion, Storage, Widening, item_dtype}, error::{Cause, Kept, Stop}, primitive::{FoldKind, Form, Operation, Primitive}, session,
    transform::{Carrier, Ended, Op, Pairing}
};
use rustymath::{agreement::Mapping, buffer::DType, gather::{Steps, Writes}, structure::IndexPart};
use std::borrow::Cow;
use std::sync::{Arc, OnceLock};

/// The whole argument of a batched map at level `level`. Each cell of the whole along its first `frame` axes, the map's frame, is the argument that one call of the operand would take. A reader outside a batched call sees one cell. `first` caches the whole's first cell, for queries that read no items, and `items` caches the items as batches of atoms, for code with no rule for batches.
pub struct Batch { pub(crate) level: u64, pub(crate) frame: usize, whole: Value, first: OnceLock<Value>, items: OnceLock<Storage> }

impl Batch {
    /// The batch of `whole` at level `level`, with `frame` frame axes. The whole carries only older levels' data.
    fn new(level: u64, whole: Value, frame: usize) -> Self {
        assert!(whole.older_than(level), "a batch's whole carries only older levels' data");
        Self { level, frame, whole, first: OnceLock::new(), items: OnceLock::new() }
    }
    /// The rank of one cell.
    pub(crate) fn rank(&self) -> usize { self.whole.shape().len() - self.frame }
    /// The number of cells: the product of the frame's lengths.
    pub(crate) fn cells(&self) -> usize { crate::array::count(&self.whole.shape()[..self.frame]) }
    /// The array that holds every cell, with the frame's axes first.
    pub(crate) fn whole(&self) -> &Value { &self.whole }
    /// The frame's layout: the whole's first `frame` axes, with their keys and names.
    fn frame_layout(&self) -> Layout { self.whole.layout().axes(0..self.frame) }
    /// One `Steps` for each frame axis, reading item `start` of each cell of the whole, cell by cell.
    fn frame_steps(&self, start: usize) -> Vec<Steps> {
        let (frame, cell) = self.whole.shape().split_at(self.frame);
        Steps::row_major(frame, crate::array::count(cell), start).collect()
    }
    /// The value that cell `c` of the map holds.
    fn cell(&self, c: usize) -> Result<Value, ErrorKind> { self.whole.cells(self.rank()).and_then(|cells| cells.get(c)) }
    /// The first cell, which answers the queries that read no items (`Carrier::template`): layout, prototype, fill, dtype and exactness. A batched run never starts on an empty frame, so the cell exists.
    pub(crate) fn template(&self) -> &Value { self.first.get_or_init(|| self.cell(0).expect("a batched run's frame has a cell")) }
    /// Whether the cells hold a function as a direct item. The whole argument holds every cell's items, so asking it computes no cell, where `template` would.
    pub(crate) fn holds_functions(&self) -> bool { self.whole.holds_functions() }
    /// Item `i` of every cell, as a batch of atoms.
    pub(crate) fn at(&self, i: usize) -> Value {
        let items = crate::fusion::copied(&self.whole, self.frame_layout(), &Mapping::from(self.frame_steps(i)), None)
            .expect("a frame's positions lie inside the whole");
        batch(self.level, items, self.frame)
    }
    /// The items, for code with no rule for batches (`ArrayData::storage`). Item `i` is item `i` of every cell, as a batch of atoms. A kernel that reads a number from such an item gets an error (`Value::computed`). An observing read of it stops the run (`Value::observed`). Either way the map falls back to one call for each cell. Building the items records an `itemwise` row in `•explain`.
    #[cold]
    #[inline(never)]
    pub(crate) fn storage(&self) -> &Storage {
        crate::transform::Carrier::built(&self.items, crate::events::routes::BatchedItems, self.template().len(), |i| self.at(i))
    }
    /// This batch with each cell laid out by `layout`, as a view of the whole with no items copied. `layout` has as many items as a cell.
    pub(crate) fn view(&self, layout: Layout) -> Value {
        batch(self.level, self.whole.relaid(self.frame_layout().concat(&layout)).expect("a view has as many items as its base"), self.frame)
    }
    /// Each cell's items read through `map` and laid out by `layout`, as `fusion::copied` reads a value's items. The frame's axes are read in front of the map's tables.
    pub(crate) fn copied(&self, layout: Layout, map: &Mapping, fill: Option<&Value>) -> Result<Value, ErrorKind> {
        let steps: Vec<Steps> = self.frame_steps(0).into_iter().chain(map.tables(layout.shape())).collect();
        Ok(batch(self.level, crate::fusion::copied(&self.whole, self.frame_layout().concat(&layout), &Mapping::Steps { base: 0, steps }, fill)?, self.frame))
    }
    /// `form` with `params` on `inputs`, for each cell, as `fusion::copy` gives it: the cells under the plan's layout, or one copy of the whole through the map that `structural::plan` plans on a cell's layout, where the call reads only this batch's input. A parameter-free forward call on two inputs with no fill uses the original call's batch rule. Other multi-input calls, carried parameters or fills, and unsupported plans stop the run.
    pub(crate) fn structural(
        &self, form: &crate::primitive::structural::Form, params: &[Value], inputs: &[&Value], fill: Option<&Value>) -> Result<Value, Error> {
        let stop = || Error::from(Stop::new(self.level, Cause::Rule));
        if let (crate::primitive::structural::Form::Catenate { first, axis }, [x, y]) = (form, inputs) && fill.is_none() {
            // A recorded multi-source copy uses the original call's whole-cell batching, not the unary copy rule below.
            let p = if *first { Primitive::CatenateFirst } else { Primitive::Ravel };
            return p.call_axis(Some(*x), *y, *axis, &crate::fusion::FORCING);
        }
        if inputs.len() != 1 || params.iter().chain(fill).any(|v| v.carried()) { return Err(stop()); }
        let (layout, plan) = crate::primitive::structural::plan(form, params, &[self.template().layout()])?;
        // A reshape of atoms to no axes gives each cell a rank-0 array, which a batch of atoms can't hold, so the map runs cell by cell (`Form::keeps_atoms`).
        if !form.keeps_atoms() && layout.shape().is_empty() && self.template().is_atom() { return Err(stop()); }
        match plan.route() {
            rustymath::agreement::ReadRoute::Input(0) => Ok(self.view(layout)),
            _ => crate::fusion::copied_through(inputs[0], &plan, &layout, fill).ok_or_else(stop)?.described("a batch's structural copy"),
        }
    }
    /// Whether code with no rule for batches has read the items one at a time (`Batch::storage`).
    pub(crate) fn items_built(&self) -> bool { self.items.get().is_some() }
}

impl Footprint for Batch {
    /// The bytes of the whole, the first cell and the items built from them.
    fn footprint_in(&self, seen: &mut Seen) -> usize { self.whole.footprint_in(seen) + self.first.footprint_in(seen) + self.items.footprint_in(seen) }
}

impl std::fmt::Debug for Batch {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("Batch").field("level", &self.level).field("shape", &self.whole.shape()).field("frame", &self.frame).finish()
    }
}

/// The batch of `whole` at batched run `level`, whose first `frame` axes are the frame: a carried atom where its cells are atoms, and a carried array of one cell's layout otherwise. A batch's cells are views of its whole, and a program plans a held cell from its storage, so a whole of plain numbers in boxed storage, as assembling cells that carry another level can leave it, is stored compact here.
pub(crate) fn batch(level: u64, whole: Value, frame: usize) -> Value {
    let whole = if whole.holds_values() && whole.elements().all(|v| matches!(v, Value::Number(_))) {
        let layout = whole.layout().clone();
        Value::from_parts(layout, whole.elements().collect(), whole.prototype()).unwrap_or(whole)
    } else { whole };
    let cell = whole.layout().axes(frame..whole.shape().len());
    let carrier = Carrier::Batch(Arc::new(Batch::new(level, whole, frame)));
    if cell.shape().is_empty() { Value::Carried(carrier) } else { Value::from_carrier(cell, carrier) }
}

/// An argument of a call that batched run `level` handles: a batch at that level, or a constant, which applies to every cell. A value that an older level carries is a constant to this one.
#[derive(Clone, Copy)]
enum Arg<'a> { Batched(&'a Batch), Constant(&'a Value) }

fn arg(value: &Value, level: u64) -> Arg<'_> {
    match value.carrier_at(level).and_then(Carrier::batch) { Some(b) => Arg::Batched(b), None => Arg::Constant(value) }
}

/// Whether `value` carries a level newer than `level`. A batched run reads older levels' data as constants, but a call that reads a newer level's data is that level's (`transform::call`), and a batch's whole never holds it (`Batch::new`).
fn newer(value: &Value, level: u64) -> bool { value.carrier().is_some_and(|c| c.level() > level) }

impl<'a> Arg<'a> {
    /// The array that holds every cell's argument: a batch's whole argument, or a constant, which is every cell's.
    fn all(self) -> &'a Value { match self { Arg::Batched(b) => &b.whole, Arg::Constant(c) => c } }
    /// The rank of each cell's argument.
    fn rank(self) -> usize { match self { Arg::Batched(b) => b.rank(), Arg::Constant(c) => c.shape().len() } }
    /// The first cell's argument.
    fn first(self) -> &'a Value { match self { Arg::Batched(b) => b.template(), Arg::Constant(c) => c } }
}

/// Cell `c` of `value` in the running batched run. A batch at the run's level gives its cell `c`. Any other value is the same for every cell and gives itself, as it does outside a batched run.
pub(crate) fn cell(value: &Value, c: usize) -> Result<Value, Error> {
    match session().batch_level().map(|level| arg(value, level)) { Some(Arg::Batched(b)) => b.cell(c).described("invalid batch"), _ => Ok(value.clone()) }
}

/// The error that stops a batched map's run with `stop`, at `span`.
fn stop<T>(stop: Stop) -> Option<Result<T, Error>> { Some(Err(stop.into())) }

/// The stop of batched run `level` at a call of `operation` that no rule for batches covers. A primitive's stop keeps its glyph for `•explain` (`Stop::refusing`).
fn refusal(level: u64, operation: Operation) -> Stop {
    match operation { Operation::Primitive(p) => Stop::refusing(level, p), _ => Stop::new(level, Cause::Rule) }
}

/// What a dfn operand's `Definition` remembers of a stopped batched run (`transform::Cause::kept`): `NOTHING`, `ALWAYS`, or a `signature` of the arguments. `ALWAYS` and a signature also hold the stop's cause (`holding`).
const NOTHING: u64 = 0;
/// A dfn operand's `Definition` remembers a stop for every later call.
const ALWAYS: u64 = 1;
/// The bits of a memory that hold the cause of the stop it remembers.
const CAUSE: u64 = 7 << 2;
/// `memory`, `ALWAYS` or a signature, holding `cause` in the bits of `CAUSE`.
fn holding(memory: u64, cause: Cause) -> u64 { memory | (cause as u64) << 2 }

/// What `•explain` reports in `fallbacks` where a map skips its batched call, because its dfn operand remembers a stop: "an earlier stop" and the stop's cause.
struct Earlier(Cause);

impl Earlier {
    /// The reason for skipping because of the stop that `memory` remembers.
    fn of(memory: u64) -> Self { Earlier(Cause::from_bits((memory & CAUSE) >> 2)) }
}

impl std::fmt::Display for Earlier {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result { write!(f, "an earlier stop: {}", self.0.reason()) }
}

/// A signature of the arguments of a map's batched try: for each argument, whether it's a batch, the kind of its items and the shape of one of its cells, and with `with_frame`, the shape of the map's frame, `frame`. Unlike `NOTHING` and `ALWAYS`, a signature sets bit 1. Bit 0 says whether the frame's shape is in it. The bits of `CAUSE` stay clear for the cause that a memory holds (`holding`).
fn signature(sides: &Arguments<Side>, frame: &[usize], with_frame: bool) -> u64 {
    use std::hash::{Hash, Hasher};
    let mut hasher = std::hash::DefaultHasher::new();
    for side in sides.iter() {
        let (batched, value, cell) = match side { Side::Batched(v) => (true, v, &v.shape()[frame.len()..]), Side::Constant(c) => (false, c, c.shape()) };
        (batched, value.template_dtype().map(DType::index), cell).hash(&mut hasher);
    }
    with_frame.then_some(frame).hash(&mut hasher);
    hasher.finish() & !31 | 2 | u64::from(with_frame)
}

/// `whole` as a result batch of level `level`, with `frame` frame axes, or the run's stop, `refused`, where a batch can't hold it. Batches hold only compact items of one kind, whose cells of rank 0 are atoms. Where `whole` has no axes after the frame, `atoms` says whether each cell's own result is an atom.
pub(crate) fn result(level: u64, whole: Value, frame: usize, atoms: impl FnOnce() -> bool, refused: Stop) -> Result<Value, Error> {
    if whole.template_dtype().is_none() || (whole.shape().len() == frame && !atoms()) { return Err(refused.into()); }
    Ok(batch(level, whole, frame))
}

/// Each cell's own value, in the order of the batched map's frame `frame`, as one batch at level `level`, or `None` where the values don't stack into one compact array, as values of different shapes or kinds don't.
pub(crate) fn from_cells(level: u64, frame: &Layout, cells: Vec<Value>) -> Option<Value> {
    let first = cells.first()?;
    let (cell, prototype) = (first.layout().clone(), first.prototype());
    if cells.iter().any(|c| *c.layout() != cell) { return None; }
    let collected = frame.collect(cells, prototype).ok()?;
    let whole = if cell.shape().is_empty() { collected } else { collected.mix(Widening::Items, None).ok()? };
    whole.template_dtype()?;
    Some(batch(level, whole, frame.shape().len()))
}

/// `f` for each cell of batched run `level`, whose frame is `frame`, in cell order, with the cells' values joined into one batch (`from_cells`). Where the values don't stack, as values of different shapes or kinds don't, the run stops for a call with no rule for these arguments (`Cause::Rule`). `•explain` counts the cells as the `itemwise` route `batch cells`.
pub(crate) fn each_cell(level: u64, frame: &Layout, f: impl FnMut(usize) -> Result<Value, Error>) -> Result<Value, Error> {
    if !session().batch_itemwise() { return Err(Stop::new(level, Cause::Rule).into()); }
    let count = frame.count();
    crate::explain::itemwise(crate::events::routes::BatchCells, count);
    let cells = (0..count).map(f).collect::<Result<Vec<_>, _>>()?;
    from_cells(level, frame, cells).ok_or_else(|| Stop::new(level, Cause::Rule).into())
}

/// `value`, a result of batched run `level` over the cells that `frame` lays out, as one array with the frame's axes first: a batch's whole, or a constant, which is every cell's result, repeated over the frame. A result that holds batches as items, as a strand of batches does, joins into one batch where it can. Primitives handle each batch in such a value on its own, so only a run's results need the join. `None` for any other result, such as a batch over other cells, or a scalar that isn't an atom, because a batch's cells of rank 0 are atoms.
pub(crate) fn whole_over(value: Value, level: u64, frame: &Layout) -> Option<Value> {
    let value = joined(&value).unwrap_or(value);
    if let Some(b) = value.carrier_at(level).and_then(Carrier::batch).filter(|b| b.whole.layout().shape()[..b.frame] == *frame.shape()) {
        return Some(b.whole.clone());
    }
    if constant(&value, level) { spread(&value, frame).ok() } else { None }
}

/// Whether `value`, a result of batched run `level`, is a constant: made before the run, of a dtype that a batch holds, and an atom or an array with axes. Every cell takes it as its result.
pub(crate) fn constant(value: &Value, level: u64) -> bool {
    value.older_than(level) && value.template_dtype().is_some() && (value.is_atom() || !value.shape().is_empty())
}

/// A binding's batches laid over the current run frame. Nested arrays widen each batch they hold.
pub(crate) fn widened(value: &Value, level: u64, frame: &Layout) -> Result<Value, Error> {
    if let Some(b) = value.carrier_at(level).and_then(Carrier::batch) {
        let axes = frame.shape().len();
        return if b.frame < axes { Ok(batch(level, laid_over(&b.whole, b.frame, frame).described("invalid batch")?, axes)) } else { Ok(value.clone()) };
    }
    if value.carrier().is_none() && value.holds_values() && value.carried() {
        let items = value.elements().map(|e| widened(&e, level, frame)).collect::<Result<Vec<_>, _>>()?;
        return value.layout().collect(items, value.prototype()).described("invalid array");
    }
    Ok(value.clone())
}

/// The call of `op` as batched run `level` handles it (`transform::call`).
/// - `⌽` and `⊖` with no left argument or a scalar one, and `#` with the same counts for every cell, run along a cell axis as one call along that axis of the batch's whole, past its frame (`along`). Any other primitive along an axis stops the run, because no rule moves the axis past the frame.
/// - `⊢` and `⊣` give the argument they choose, a batch or a constant.
/// - A form defined by other primitives runs its own code, whose calls route again.
/// - `⌷` and bracket indexing whose selector lists hold batches run their own code, which reads each cell's positions on the batch's whole (`bracketed`).
/// - `¿` runs its own code, which draws from the generator's one stream: a roll once on the batch's whole, and a deal for each cell in cell order (`primitive::drawn_value`).
/// - `⍕` runs its own code, whose effect check stops the run, as it does for a batch inside a nested argument (`transform::formats`).
/// - Monadic `ρ` and `≢` give one constant, every cell's result, because a batch's cells share one shape.
/// - `↕` with one window specification for every cell runs its own code, whose copy reads each cell's windows (`Batch::copied`). A specification that differs from cell to cell stops the run, because each cell's windows could have their own shape.
/// - A fold or scan of each cell by a primitive runs by Rank's rule for folds (`eval::folded_cells`). A seed that is the same number in every cell seeds each lane in that rule. Any other seed, and a seed of a fold of atoms, leave the fold to its own loop over the batch's items. A fold of an atom with no seed is the atom. A fold along an axis that isn't one of the cell's stops the run, so that each cell's call gives its own result or error. A fold by `+`, `×`, `⌈` or `⌊` along several cell axes takes the same rule, as one fold of the whole along all of them, where `eval::folded_along` asks for it (`folded`).
/// - A fold or scan by an operand that isn't a primitive runs its own loop, which calls the operand once for each stage, on item `j` of every cell as one batch of atoms (`Batch::at`). A fold of an atom is the atom, and a fold along several axes, or along an axis that isn't one of the cell's, stops the run.
/// - A system function runs once for each cell, as it runs once for each item of an argument that holds several, and code in it that acts stops the run (`system`). A random draw runs its own code, which draws for each cell as `¿` does.
/// - A function with an attached rule runs its own code on a batch. Where the batch's whole carries a dual, the rule applies at that dual's level, as it would to each cell.
/// - A dyadic `f.g` by functions that aren't primitives runs its own code, whose calls of `f` and `g` route again. Its monadic form stops the run.
/// - A primitive paired by `Pairing::At`, such as accumulation, combines on the wholes, as a write into a batch does (`scattered`).
/// - Any other call, such as a product of primitives, or `⌹`, `+.×` or `-.×` on each matrix of stacks, runs on the whole arguments by Rank's routes (`whole_call`). A call that no route covers stops the run.
pub(crate) fn call(op: Op<'_>, left: Option<&Value>, right: &Value, level: u64, span: &Span) -> Option<Result<Value, Error>> {
    let (op, pairing) = match op {
        Op::Operation(op, pairing) => (op, pairing),
        Op::System(function, f) => return system(function, f, left, right, level, span),
        Op::Ruled(f, rule) => {
            let tag = match arg(right, level) { Arg::Batched(b) => crate::derivative::tag(&b.whole), Arg::Constant(c) => crate::derivative::tag(c) };
            return tag.map(|tag| if left.is_none() { crate::derivative::attached(f, rule, right, tag, span) } else { Err(crate::derivative::two_arguments()) });
        }
        Op::Fold(kind, axis) => {
            let (None, Arg::Batched(b)) = (left, arg(right, level)) else { return stop(Stop::new(level, Cause::Rule)) };
            if b.rank() == 0 { return Some(Ok(right.clone())); }
            return match kind.axis(axis, b.template()) { Ok(_) => None, Err(_) => stop(Stop::new(level, Cause::Rule)) };
        }
        Op::Product => return if left.is_some() { None } else { stop(Stop::new(level, Cause::Rule)) },
    };
    let (x, y) = (left.map(|v| arg(v, level)), arg(right, level));
    match (op, pairing) {
        (Operation::Primitive(p), Pairing::Axis(axis)) => {
            if let Some(axis) = axis { return along(p, axis, x, y, level, span); }
            if matches!(p.facts(left.is_some()).form, Form::Defined) || matches!(p, Primitive::Random | Primitive::Format) { return None; }
            // `⌷` and bracket indexing with batches in their selector lists read them on the batch's whole, in their own code (`bracketed`).
            if matches!(p, Primitive::Index | Primitive::Bracket) && left.is_some_and(|l| l.carrier().is_none() && l.carried()) { return None; }
            if let Primitive::Identity(chooses_left) = p { return Some(Ok(if chooses_left { left.unwrap_or(right) } else { right }.clone())); }
            if matches!(p, Primitive::Windows) && !matches!(x, Some(Arg::Batched(_))) { return None; }
            if left.is_none() && let Arg::Batched(b) = y
                && let Some(cell) = crate::eval::cell_constant(p, &b.whole.layout().axes(b.frame..b.whole.shape().len())) { return Some(Ok(cell)); }
            whole_call(op, x, y, false, level, span)
        }
        (Operation::Fold(p, kind), Pairing::Axis(axis)) => {
            let seed = match x { None => None, Some(Arg::Constant(s @ Value::Number(_))) => Some(s), Some(_) => return None };
            let Arg::Batched(b) = y else { return stop(Stop::new(level, Cause::Rule)) };
            if b.rank() == 0 { return seed.is_none().then(|| Ok(right.clone())); }
            let along = axis.unwrap_or(kind.default_axis(b.rank()));
            fold_cells(level, b, p, kind, &[along], seed, span)
        }
        (Operation::Primitive(p), Pairing::At(writes)) => {
            let frame = frame_of(&[left?, right], level)?;
            Some(combined(left?, right, p, level, &frame, &writes.listed(), 0, span))
        }
        _ => whole_call(op, x, y, matches!(pairing, Pairing::Matrices), level, span).or_else(|| stop(refusal(level, op))),
    }
}

/// `p` along cell axis `axis` of batched run `level`, as one call along that axis of the batch's whole, past its frame. Only forms that act along one axis and treat every other axis alike take this route: `⌽` and `⊖` with no left argument or a scalar one, and `#` with the same counts for every cell. A larger left argument of `⌽` or `⊖` would pair with the frame's axes in the whole call. Any other call along an axis stops the run, because no rule moves the axis past the frame.
fn along(p: Primitive, axis: usize, x: Option<Arg<'_>>, y: Arg<'_>, level: u64, span: &Span) -> Option<Result<Value, Error>> {
    let routed = match (p, x) {
        (Primitive::Reverse, None) | (Primitive::Replicate, Some(Arg::Constant(_))) => true,
        (Primitive::Reverse, Some(Arg::Constant(c))) => c.shape().is_empty(), _ => false
    };
    let (true, Arg::Batched(b)) = (routed, y) else { return stop(Stop::refusing(level, p)) };
    Some(p.call_axis(x.map(Arg::all), &b.whole, Some(axis + b.frame), span).and_then(|whole| result(level, whole, b.frame, || true, Stop::refusing(level, p))))
}

/// The fold by `p` of each cell of batch `b` of run `level` along the cell axes `axes`, with `seed` as each lane's seed, as one fold of the batch's whole along them past its frame, by Rank's rule for folds (`eval::folded_cells`). `None` where that rule doesn't apply.
fn fold_cells(level: u64, b: &Batch, p: Primitive, kind: FoldKind, axes: &[usize], seed: Option<&Value>, span: &Span) -> Option<Result<Value, Error>> {
    Some(
        crate::eval::folded_cells(p, kind, axes, seed, &b.whole, b.rank(), span)?
            .and_then(|whole| result(level, whole, b.frame, || true, Stop::new(level, Cause::Rule))))
}

/// The fold by `p` of each cell along the cell axes `axes`, where `value` is a batch of the running batched level (`fold_cells`). A fold reaches `call` along one axis, so `eval::folded_along` asks here for a fold along several. `None` for any other value.
pub(crate) fn folded(value: &Value, p: Primitive, kind: FoldKind, axes: &[usize], span: &Span) -> Option<Result<Value, Error>> {
    let level = session().batch_level()?;
    let Arg::Batched(b) = arg(value, level) else { return None };
    fold_cells(level, b, p, kind, axes, None, span)
}

/// The call of system function `f`, or of its inverse, `function`, as batched run `level` handles it. A random draw runs its own code, which draws for each cell as `¿` does (`distribution::drawn_cells`). Any other system function runs once for each cell, on that cell's arguments, as it runs once for each item of an argument that holds several (`system::Item`), and the cells' results join into one batch (`each_cell`). Code in it that acts stops the run where it acts (`Context::acts`). So does an argument that holds the run's batches inside a nested array, because a cell's call would read them whole.
fn system(
    function: &Function, f: &crate::system::SystemFunction, left: Option<&Value>, right: &Value, level: u64, span: &Span) -> Option<Result<Value, Error>> {
    if f.call.draws() { return None; }
    let nested = |v: &Value| v.carrier_at(level).is_none() && v.newest().is_some_and(|m| m.id() == level);
    if left.is_some_and(nested) || nested(right) { return stop(Stop::new(level, Cause::Rule)); }
    let (_, frame) = session().batched()?;
    Some(each_cell(level, &frame, |c| {
        let x = left.map(|x| cell(x, c)).transpose()?;
        function.call_array(x.as_ref(), &cell(right, c)?, span)
    }))
}

/// `operation` on `x` and `y` by Rank's routes for whole arguments (`eval::whole_cells`), at the cells' ranks, or on each matrix of the cells where `matrices`, as a result batch at level `level`. `None` where neither argument is a batch at this level, as for `⌻` with a batch inside its point, whose own code then runs. The run stops where the call would hold too many items (`oversized`), where no route covers the call, where a pervasive call's result has a kind that one route wouldn't give every item (`pervasive::expected`), and where a batch can't hold the result (`result`), such as one that gives each cell a scalar.
fn whole_call(operation: Operation, x: Option<Arg<'_>>, y: Arg<'_>, matrices: bool, level: u64, span: &Span) -> Option<Result<Value, Error>> {
    let batch = [x, Some(y)].into_iter().flatten().find_map(|a| match a { Arg::Batched(b) => Some(b), Arg::Constant(_) => None })?;
    if let Some(chunk) = oversized(x, y, batch.cells()) { return stop(Stop::oversized(level, chunk)); }
    let pervasive = match operation { Operation::Primitive(p) if p.facts(x.is_some()).pervasive() => Some(p), _ => None };
    let kind = pervasive.and_then(|p| crate::pervasive::expected(p, x.map(Arg::all), y.all()));
    let rank = |a: Arg<'_>| if matrices { 2 } else { a.rank() };
    let whole = match crate::eval::whole_cells(operation, x.map(|a| (a.all(), rank(a))), (y.all(), rank(y)), span) {
        Some(Ok(whole)) => whole, Some(Err(e)) => return Some(Err(e)), None => return stop(refusal(level, operation))
    };
    // A result of another kind took a route that some cells alone wouldn't take.
    if kind.is_some_and(|k| whole.template_dtype().is_none_or(|d| d.kind() != k.kind())) { return stop(refusal(level, operation)); }
    // A pervasive call gives a cell an atom where every argument at the cell is one, and a constant scalar would make it a scalar. Another primitive's first cell shows it. Stacks of matrices give atoms only as determinants.
    let atoms = || match (operation, pervasive) {
        (_, Some(_)) => [x, Some(y)].into_iter().flatten().all(|a| match a { Arg::Constant(c) => c.is_atom(), Arg::Batched(_) => true }),
        (Operation::Primitive(p), None) => p.call(x.map(Arg::first), y.first(), span).is_ok_and(|v| v.is_atom()), _ => true
    };
    Some(result(level, whole, batch.frame, atoms, refusal(level, operation)))
}

/// The cells of each chunk that a call on `x` and `y` can run on, where on all the frame's `cells` cells it would hold too many items, or `None`. It holds too many where its constants with axes, taken once for each cell, would pass both 4 times the items that its arguments hold, and `Sizes::batch` items. Broadcasting and spreading repeat such constants (`eval::whole_cells`), and so does a result the size of a constant in each cell, where a run over cells holds one cell's share at a time. A batch counts the items it holds logically, so windows and an outer product's laid arguments count in full. A chunk is the most cells, a power of two, whose share of the constants is at most `Sizes::batch` items, and at least one cell.
fn oversized(x: Option<Arg<'_>>, y: Arg<'_>, cells: usize) -> Option<usize> {
    let (mut held, mut repeated) = (0usize, 0usize);
    for a in [x, Some(y)].into_iter().flatten() {
        held = held.saturating_add(a.all().len());
        if let Arg::Constant(c) = a { if !c.shape().is_empty() { repeated = repeated.saturating_add(c.len().saturating_mul(cells)); } }
    }
    let chunk = crate::settings::sizes().batch;
    too_many(repeated, held, chunk).then(|| 1 << (chunk / (repeated / cells)).max(1).ilog2())
}

/// Whether a batched call that repeats `repeated` items of constants holds too many against the `held` items of its arguments: more than both 4 times `held` and `floor` items.
pub(crate) fn too_many(repeated: usize, held: usize, floor: usize) -> bool { repeated > held.saturating_mul(4).max(floor) }

/// The batch that `value`'s items form where `value` has no carrier of its own and some item is a batch, as when a batched operand returns a strand of batches (`whole_over`, `truths`). Each cell of the batch holds the array of the items' values at that cell. Each item must be a batch of atoms at one level, or a plain atom. The items' kinds must join to one compact dtype by the rule that a cell-by-cell run uses for its items (`Widening::Items`). An empty layout can't form a batch, because its cells would be scalars, and a batch can't hold a scalar as a cell. `None` where any of these rules fails, and for a value that has a carrier or holds no values as items.
pub(crate) fn joined(value: &Value) -> Option<Value> {
    if value.carries_here() || !value.holds_values() { return None; }
    let (layout, items) = (value.layout(), value.elements().collect::<Vec<_>>());
    let first = items.iter().find_map(|v| v.carrier().and_then(Carrier::batch))?;
    let shape = layout.shape();
    if shape.is_empty() { return None; }
    let frame = &first.whole.layout().shape()[..first.frame];
    let mut joint: Option<DType> = None;
    for item in &items {
        let kind = match item.carrier() {
            Some(Carrier::Batch(b)) if b.level == first.level && b.rank() == 0 && b.whole.layout().shape()[..b.frame] == *frame => b.whole.template_dtype(),
            None if item.is_atom() => item_dtype(item), _ => None
        }?;
        joint = Some(match joint { Some(d) => d.join(kind, Widening::Items)?, None => kind });
    }
    // Each item's values at every cell, item after item, then read with the frame's axes first.
    let count = crate::array::count(frame);
    let mut data = Gather::with_widening(&[], items.len() * count, Widening::Items);
    for item in &items { match item.carrier().and_then(Carrier::batch) { Some(b) => data.append(&b.whole), None => data.fill(item, count) } }
    let stacked = data.finish(Layout::from([&[items.len()][..], frame].concat()), || first.template().clone()).ok()?;
    let tables: Vec<Steps> = Steps::row_major(frame, 1, 0).chain(Steps::row_major(shape, count, 0)).collect();
    let whole = crate::fusion::copied(&stacked, first.frame_layout().concat(layout), &Mapping::from(tables), None).ok()?;
    Some(batch(first.level, whole, first.frame))
}

/// `whole`, which holds the frame's axes, laid out as `frame`, before each cell's items, with `n` items in each cell: as it is, or with each cell's one item repeated `n` times.
fn repeated(whole: &Value, frame: &Layout, n: usize) -> Value {
    if n == 1 || crate::array::count(&whole.shape()[frame.shape().len()..]) != 1 { return whole.clone(); }
    let one = whole.relaid(frame.concat(&Layout::from([1]))).expect("a cell of one item lays out as one item");
    crate::agreement::expand(&one, &frame.concat(&Layout::from([n])))
}

/// Offsets into the whole of `cells` cells of `size` items each: each cell's `n` offsets moved to its place, with each `Steps::FILL` kept. Cell `c` uses `list[c * stride..][..n]`, so a stride of 0 gives every cell the same offsets. A size of 0 reads an array that every cell shares.
fn placed(list: &[usize], n: usize, stride: usize, cells: usize, size: usize) -> Vec<usize> {
    (0..cells).flat_map(|c| list[c * stride..][..n].iter().map(move |&o| if o == Steps::FILL { o } else { c * size + o })).collect()
}

/// `value`'s whole where it is a batch of run `level`, or `None` where every cell shares it. The run stops at a value that carries a newer level, such as an outer `∂`'s, which offsets in each cell don't serve.
fn level_whole(value: &Value, level: u64) -> Result<Option<&Value>, Stop> {
    match arg(value, level) {
        Arg::Batched(b) => Ok(Some(&b.whole)), Arg::Constant(c) if c.older_than(level) => Ok(None), Arg::Constant(_) => Err(Stop::new(level, Cause::Rule))
    }
}

/// `target` with `source` combined into it by `combine`, a write or a sum at offsets, where one of them is a batch of run `level`, whose frame `frame` lays out the cells, as one combination on the wholes. Cell `c` combines at the offsets from `list[c * stride..]`, which `placed` moves to its place, so a stride of 0 gives every cell the same offsets. A constant `target` is laid over the frame first. `source` gives each cell an item for each offset, or one item for them all. The run stops at any other source, and where the combined whole can't be a batch, as where a cell's items turn mixed.
fn scattered<E: From<Stop>>(
    target: &Value, source: &Value, level: u64, frame: &Layout, list: &[usize], stride: usize,
    combine: impl FnOnce(&mut Value, &[usize], &Value) -> Result<(), E>) -> Result<Value, E> {
    let stop = || Stop::new(level, Cause::Write);
    let n = if stride == 0 { list.len() } else { stride };
    let cells = frame.count().max(1);
    let mut whole = match level_whole(target, level)? { Some(whole) => whole.clone(), None => spread(target, frame).map_err(|_| stop())? };
    let items = match level_whole(source, level)? {
        Some(items) if [1, n].contains(&(items.len() / cells)) => repeated(items, frame, n), None if source.len() == 1 => source.clone(),
        None if source.len() == n => spread(source, frame).map_err(|_| stop())?, _ => return Err(stop().into())
    };
    let at = placed(list, n, stride, cells, whole.len() / cells);
    combine(&mut whole, &at, &items)?;
    if whole.template_dtype().is_none() { return Err(stop().into()); }
    Ok(batch(level, whole, frame.shape().len()))
}

/// `target` with `source` combined by `p` at offsets, as `Pairing::At` combines them (`Primitive::at`), on the wholes that `scattered` lays out.
fn combined(target: &Value, source: &Value, p: Primitive, level: u64, frame: &Layout, list: &[usize], stride: usize, span: &Span) -> Result<Value, Error> {
    scattered(target, source, level, frame, list, stride, |whole, at, items| p.at(whole, Writes::Offsets(at), items, span))
}

/// Writes `source` into `target` at `writes`, positions in a cell that every cell of batched run `level` shares, where one of them is a batch of the run (`transform::written`), as one scatter into the wholes (`scattered`).
pub(crate) fn written(target: &mut Value, source: &Value, level: u64, writes: Writes<'_>) -> Result<(), Stop> {
    let frame = frame_of(&[target, source], level).expect("a batch of the run takes part in the write");
    *target = scattered(target, source, level, &frame, &writes.listed(), 0, Value::scatter)?;
    Ok(())
}

/// The frame of the first of `values` that is a batch of run `level`.
fn frame_of(values: &[&Value], level: u64) -> Option<Layout> {
    values.iter().find_map(|v| match arg(v, level) { Arg::Batched(b) => Some(b.frame_layout()), Arg::Constant(_) => None })
}

/// Each cell's own offsets among a cell's items, where a tape value's gather reads, and where a selection by each cell's own positions reads and writes (`primitive::Targets`), in batched run `level`. Cell `c` of the cells that `frame` lays out uses `list[c * n..][..n]`.
pub(crate) struct Cells { level: u64, frame: Layout, list: Vec<usize> }

impl Cells {
    /// The number of offsets in each cell.
    pub(crate) fn len(&self) -> usize { self.counts().1 }

    /// The number of cells, and of offsets in each.
    fn counts(&self) -> (usize, usize) { let cells = self.frame.count().max(1); (cells, self.list.len() / cells) }

    /// The run's stop for a write that these offsets can't make, such as one into an item nested in a value that every cell shares.
    pub(crate) fn stop(&self) -> Stop { Stop::new(self.level, Cause::Write) }

    /// Each cell's items of `source` at its offsets, laid out as `layout`. A `Steps::FILL` offset reads 0. The run stops where the items can't make a batch.
    pub(crate) fn read(&self, source: &Value, layout: &Layout) -> Result<Value, Error> {
        let (cells, n) = self.counts();
        let (all, size) = match level_whole(source, self.level)? { Some(whole) => (whole, whole.len() / cells), None => (source, 0) };
        let read = crate::fusion::copied_at(all, placed(&self.list, n, n, cells, size), self.frame.concat(layout), None).described("invalid read")?;
        result(self.level, read, self.frame.shape().len(), || true, Stop::new(self.level, Cause::Rule))
    }

    /// `target` with each cell's items of `source` written at its own offsets (`scattered`).
    pub(crate) fn written(&self, target: &Value, source: &Value) -> Result<Value, Stop> {
        scattered(target, source, self.level, &self.frame, &self.list, self.counts().1, Value::scatter)
    }

    /// `target` with each cell's items of `source` combined by `p` at its own offsets, as `Pairing::At` combines them (`combined`).
    pub(crate) fn combined(&self, target: &Value, source: &Value, p: Primitive, span: &Span) -> Result<Value, Error> {
        combined(target, source, p, self.level, &self.frame, &self.list, self.counts().1, span)
    }
}

/// The selectors in `parts` as `primitive::framed_plan` takes them, where some part is a batch of the running batched run: a batch part's whole, which holds the frame's axes first, and any other part as it is. It gives the run's level and the first batch part too. `None` where no part is a batch of a running level, or where a part carries a newer level's data.
fn framed_parts(parts: &[IndexPart<Value>]) -> Option<(u64, Option<&Batch>, Vec<(Value, bool)>)> {
    if !parts.iter().any(|p| matches!(p, IndexPart::Axis(v) if v.carrier().is_some())) { return None; }
    let level = session().batch_level()?;
    let mut first = None;
    let laid = parts.iter().map(|part| {
        let IndexPart::Axis(v) = part else { return None };
        if newer(v, level) { return None; }
        Some(match arg(v, level) { Arg::Batched(b) => { first.get_or_insert(b); (b.whole.clone(), true) } Arg::Constant(c) => (c.clone(), false) })
    }).collect::<Option<Vec<_>>>()?;
    Some((level, first, laid))
}

/// `⌷`, or bracket indexing where `paired`, of each cell of the running batched run where some selector in `parts` is a batch of the run (`indexing::select`): one selection of the whole (`primitive::framed_plan`) by the selectors that `framed_parts` lays out. `right` can be a batch too. `None` where `framed_parts` or `framed_plan` gives none, or where `right` carries a newer level's data, so that the call reads each cell, which stops the run.
pub(crate) fn bracketed(parts: &[IndexPart<Value>], right: &Value, paired: bool, fill: Option<&Value>, span: &Span) -> Option<Result<Value, Error>> {
    let (level, first, laid) = framed_parts(parts)?;
    if newer(right, level) { return None; }
    let (right, framed, b) = match arg(right, level) { Arg::Batched(b) => (&b.whole, true, first.unwrap_or(b)), Arg::Constant(c) => (c, false, first?) };
    let plan = crate::primitive::framed_plan(&laid, right.layout(), framed, paired, &b.frame_layout(), span)?;
    let whole = crate::primitive::planned_read(right, plan, false, fill.cloned()).ok()?;
    Some(result(level, whole, b.frame, || true, Stop::new(level, Cause::Rule)))
}

/// Each cell's offsets and selection layout from the shared framed plan. Missing positions remain `Steps::FILL`, which reads fill and writes nothing (`Cells`, `placed`).
pub(crate) fn cell_selection(parts: &[IndexPart<Value>], right: &Value, paired: bool, span: &Span) -> Option<(Layout, Cells)> {
    let (level, Some(b), laid) = framed_parts(parts)? else { return None };
    let frame = b.frame_layout();
    let plan = crate::primitive::framed_plan(&laid, right.layout(), false, paired, &frame, span)?;
    let list = Steps::combined(0, &plan.steps);
    Some((plan.layout.axes(frame.shape().len()..plan.layout.shape().len()).into(), Cells { level, frame, list }))
}

/// A batch whose whole is a dual at level `tag`, split into the batch of the dual's primal and the batch of its tangent. An attached rule that applies at an older `∂` level meets such a batch (`route`). The tangent is the full one, in the primal's layout, because a batch's whole holds the frame's axes, which a pervasive rule's smaller tangent can lack. `None` for any other value.
pub(crate) fn split_whole(value: &Value, tag: u64) -> Option<(Value, Value)> {
    let b = value.carrier().and_then(Carrier::batch)?;
    let (primal, tangent) = crate::derivative::split(&b.whole, tag);
    Some((batch(b.level, primal, b.frame), batch(b.level, tangent?, b.frame)))
}

/// The dual at level `tag` of `primal` and `tangent`, where one of them is a batch newer than `tag`, as the batch of the dual of their wholes, so that the newest level stays outermost. A part that isn't that batch is the same in every cell, and `derivative::attached`, the only producer, has already laid it over the result's layout (`along`), so it lays over the frame. `None` where neither part is such a batch.
pub(crate) fn dual_of_wholes(tag: u64, primal: &Value, tangent: &Value) -> Option<Value> {
    let b = [primal, tangent].into_iter().find_map(|v| v.carrier().and_then(Carrier::batch).filter(|b| b.level > tag))?;
    let frame = b.frame_layout();
    let [p, t] = [primal, tangent].map(|v| whole_over(v.clone(), b.level, &frame).expect("a dual's part that every cell shares lays over the frame"));
    Some(batch(b.level, crate::derivative::dual(tag, p, t), b.frame))
}

/// A map's arguments as its batched try reads them, each with the rank of its cells, or each as a `Side` of its run. An argument with a frame is laid over the map's frame (`Arguments::laid`). An argument with no frame is the same in every cell.
pub(crate) struct Arguments<T = (Value, usize)> { pub(crate) left: Option<T>, pub(crate) right: T }

impl<T> Arguments<T> {
    fn iter(&self) -> impl Iterator<Item = &T> { self.left.iter().chain([&self.right]) }
    /// `f` of each argument, or `None` where it gives none for one of them.
    fn each<U>(self, mut f: impl FnMut(T) -> Option<U>) -> Option<Arguments<U>> {
        let left = match self.left { Some(x) => Some(f(x)?), None => None };
        Some(Arguments { left, right: f(self.right)? })
    }
}

impl Arguments {
    /// `left` and `right`, each with the rank of its cells, laid over the map's frame through `agreement`, the pairing of their frames that the map's calls on each cell read. An argument with no frame stays as it is. `None` where a laid argument would pass the size limit.
    pub(crate) fn laid(agreement: &Agreement, left: Option<(Value, usize)>, right: (Value, usize)) -> Option<Self> {
        let lay =
            |(v, k): (Value, usize), mapping: &Mapping| Some((if v.shape().len() == k { v } else { laid_cells(&v, k, mapping, &agreement.layout).ok()? }, k));
        let left = match left { Some(x) => Some(lay(x, &agreement.left)?), None => None };
        Some(Self { left, right: lay(right, &agreement.right)? })
    }
}

/// An argument of a batched try: a batch of its cells, or a constant that applies to every cell.
enum Side { Batched(Value), Constant(Value) }

/// How a batched try's run takes its level: it begins a batched run, or it widens batched run `level`, whose frame is `outer`, for a map inside that run (`transform::Levels::widen`). A widened run's frame is `outer` followed by the map's frame.
enum Entry { Begin, Widen { level: u64, outer: Layout } }

/// An argument whose cells have rank `rank`, as a side of a batched try that enters its run by `entry`, whose frame is `frame`, or `None` where the try can't batch it. An argument with no frame is a constant, which every cell reads whole. An argument with a frame, which its map laid over the map's frame, is a batch where it is compact. A batch has no names on its frame axes (`unnamed_frame`), as the run has none on its frame (`tried`). A widening lays each batch of the running run over `frame`, whether or not its cells have the map's frame (`laid_over`), and spreads a constant with a frame over the run's frame. It can't batch a value that carries another level's data.
fn side((value, rank): (Value, usize), entry: &Entry, frame: &Layout) -> Option<Side> {
    let value = match entry {
        Entry::Begin => value,
        Entry::Widen { level, outer } => {
            let value = joined(&value).unwrap_or(value);
            match value.carrier_at(*level).and_then(Carrier::batch) {
                Some(b) => laid_over(&b.whole, b.whole.shape().len().checked_sub(rank).filter(|&axes| axes >= b.frame)?, frame).ok()?,
                None if value.carried() => return None, None if value.shape().len() > rank => spread(&value, outer).ok()?, None => value
            }
        }
    };
    if value.shape().len() == rank { return Some(Side::Constant(value)); }
    value.template_dtype().is_some().then(|| Side::Batched(value.unnamed_frame(rank)))
}

/// `whole`, whose first `axes` axes are its frame, laid over `frame`, which starts with those axes, as leading-axis agreement lays it: repeated along `frame`'s further axes, or `whole` itself where its frame is `frame`.
pub(crate) fn laid_over(whole: &Value, axes: usize, frame: &Layout) -> Result<Value, ErrorKind> {
    laid_cells(whole, whole.shape().len() - axes, &Agreement::new(&whole.layout().axes(0..axes), frame)?.left, frame)
}

/// Avoid copying large cells just to save an already-cheap per-cell call.
pub(crate) fn worth_packing(items: usize) -> bool { items <= 4096 }

/// Packs compact cells of one layout and dtype over `frame`, with no padding or widening.
pub(crate) fn stacked<'a>(frame: &Layout, items: impl ExactSizeIterator<Item = &'a Value> + Clone) -> Option<(Value, usize)> {
    let first = items.clone().next()?;
    if !worth_packing(first.len()) && Value::joined_views(frame.concat(first.layout()), items.clone()).is_none() { return None; }
    Some((Value::stacked(frame, items)?.ok()?, first.shape().len()))
}

/// Run each repeated cell shape as a dense batch and return its cells in the original order. A reordered try with a draw restores the generators and leaves the caller to run in order.
pub(crate) fn cohorts<K: Ord>(
    operand: &Function, shapes: impl ExactSizeIterator<Item = K>, arguments: impl Fn(&[usize], &Layout) -> Option<Arguments>, span: &Span
) -> Option<Result<Vec<Value>, Error>> {
    // system() uses each_cell for every direct System operand; packing cannot remove any of that work.
    if operand.system_function().is_some() { return None; }
    let count = shapes.len();
    if count < 2 || session().transforming() || !crate::settings::batch() { return None; }
    let mut cohorts = std::collections::BTreeMap::<_, Vec<usize>>::new();
    for (i, shape) in shapes.enumerate() { cohorts.entry(shape).or_default().push(i); }
    if cohorts.len() > count / 2 { return None; }
    let attempt = (|| {
        let mut values = vec![Value::integer(0); count];
        for positions in cohorts.into_values() {
            let frame = Layout::from([positions.len()]);
            let sides = arguments(&positions, &frame).and_then(|a| a.each(|a| side(a, &Entry::Begin, &frame))).ok_or(Ended::Fell("a cohort's arguments"))?;
            let whole = run(operand, &sides, &frame, &Entry::Begin, false, span)?;
            let cells = whole.cells(whole.shape().len() - 1).map_err(|_| Ended::Fell("a cohort's result"))?;
            for (i, position) in positions.into_iter().enumerate() {
                values[position] = if cells.shape().is_empty() { whole.element(i) } else { cells.get(i).map_err(|_| Ended::Fell("a cohort's result"))? };
            }
        }
        Ok(values)
    })();
    crate::distribution::settle(&session().drawn, attempt.is_err());
    match attempt {
        Ok(values) => { crate::events::taken(crate::events::routes::Batching, count); Some(Ok(values)) } Err(Ended::Passed(error)) => Some(Err(error)),
        _ => None
    }
}

/// Batch nested map items by their paired cell shapes after ordinary argument agreement.
fn ragged(operand: &Function, arguments: Arguments, layout: &Layout, span: &Span) -> Option<Result<Value, Error>> {
    fn nested((value, rank): &(Value, usize)) -> Option<&[Value]> {
        if *rank != 0 || value.shape().is_empty() || !value.holds_values() { return None; }
        let crate::array::Items::Values(items) = value.as_items() else { return None };
        Some(items)
    }
    let (x, y) = (arguments.left.as_ref().and_then(nested), nested(&arguments.right));
    let varies = |cells: Option<&[Value]>| cells.is_some_and(|cells| cells.first().is_some_and(|first| cells.iter().any(|cell| cell.shape() != first.shape())));
    if !varies(x) && !varies(y) { return None; }
    if [x, y].into_iter().flatten().flatten().any(|item| item.shape().is_empty() || !item.layout().plain() || item.dtype().is_none()) { return None; }
    let packed = |(value, rank): &(Value, usize), cells: Option<&[Value]>, positions: &[usize], frame: &Layout| {
        if let Some(cells) = cells { return stacked(frame, positions.iter().map(|&i| &cells[i])); }
        if value.shape().len() == *rank { return Some((value.clone(), *rank)); }
        Some((crate::fusion::copied_cells(value, positions, *rank, frame).ok()?, *rank))
    };
    let pack = |positions: &[usize], frame: &Layout| {
        let left = match &arguments.left { Some(a) => Some(packed(a, x, positions, frame)?), None => None };
        Some(Arguments { left, right: packed(&arguments.right, y, positions, frame)? })
    };
    let shapes = (0..layout.count()).map(|i| (x.map_or(&[][..], |v| v[i].shape()), y.map_or(&[][..], |v| v[i].shape())));
    cohorts(operand, shapes, pack, span).map(|result| {
        result.and_then(|values| {
            let prototype = values[0].prototype();
            layout.collect(values, prototype).described("invalid result")
        })
    })
}
/// One batched run of `operand` on the cells that `frame` lays out, entered by `entry`, with a batch of the cells of each batched side, and each constant as it is. It gives the whole of the cells' results (`whole_over`).
fn run(operand: &Function, sides: &Arguments<Side>, frame: &Layout, entry: &Entry, itemwise: bool, span: &Span) -> Result<Value, Ended> {
    let call = |level: u64| -> Result<Value, Error> {
        let wrapped = |side: &Side| match side { Side::Batched(v) => batch(level, v.clone(), frame.shape().len()), Side::Constant(c) => c.clone() };
        let value = operand.call_array(sides.left.as_ref().map(&wrapped).as_ref(), &wrapped(&sides.right), span)?;
        // The run's cells share each name that `•index` draws, where calls on single cells would each draw their own (`transform::Levels::keep_fresh`).
        if session().holds_fresh(&value) { return Err(Stop::new(level, Cause::Effect).into()); }
        Ok(value)
    };
    let (level, called) = match entry {
        Entry::Begin => session().with_level(crate::transform::Kind::batched(frame.clone(), itemwise), |level| (level, call(level))),
        Entry::Widen { level, .. } => (*level, session().widened(frame, || call(*level))),
    };
    match called {
        Ok(value) => whole_over(value, level, frame).ok_or(Ended::Fell("the result")),
        Err(e) => Err(match e.kind {
            ErrorKind::Stop(stop) if stop.level() == level => Ended::Stopped(stop, None), _ if e.kind.is_control() => Ended::Passed(e), _ => Ended::Failed(e)
        }),
    }
}

/// The whole of the cells' results from batched runs of `operand` on successive chunks of `chunk` cells of the frame that `frame` lays out, each run on its chunk's cells of the batched sides. The chunks' results join as the run over cells assembles its cells' results (`Widening::Items`). Each generator first gets back its state from before the try, so the chunks draw what one run on all the cells would draw.
fn chunked(operand: &Function, sides: &Arguments<Side>, frame: &Layout, chunk: usize, span: &Span) -> Result<Value, Ended> {
    crate::distribution::settle(&session().drawn, true);
    let (axes, cells) = (frame.shape().len(), frame.count());
    let mut wholes = Vec::new();
    for start in (0..cells).step_by(chunk) {
        let len = chunk.min(cells - start);
        let slice = |side: &Side| match side {
            Side::Batched(v) => {
                let cell = v.layout().axes(axes..v.shape().len());
                let lens: Vec<usize> = [len].into_iter().chain(cell.shape().iter().copied()).collect();
                let steps: Vec<Steps> = Steps::row_major(&lens, 1, start * cell.count()).collect();
                Side::Batched(
                    crate::fusion::copied(v, Layout::from(vec![len]).concat(&cell), &Mapping::from(steps), None)
                        .expect("a chunk's positions lie inside its argument"))
            }
            Side::Constant(c) => Side::Constant(c.clone()),
        };
        let sides = Arguments { left: sides.left.as_ref().map(&slice), right: slice(&sides.right) };
        wholes.push(run(operand, &sides, &Layout::from(vec![len]), &Entry::Begin, true, span)?);
    }
    let cell = wholes[0].layout().axes(1..wholes[0].shape().len());
    if wholes.iter().any(|w| w.layout().axes(1..w.shape().len()) != cell) { return Err(Ended::Fell("the result")); }
    let mut gather = Gather::with_widening(&wholes.iter().collect::<Vec<_>>(), cells * cell.count(), Widening::Items);
    for whole in &wholes { gather.append(whole); }
    gather.finish(frame.concat(&cell), || wholes[0].zeroed()).map_err(|_| Ended::Fell("the result"))
}

/// Where the `batch` pref is on, the result of the map whose frame is `layout`, from one call of `operand` on batches of its cells. With `mixed`, the cells' results mix into one array, as Rank mixes them. Otherwise they are the result's items, as in Each. `None` means the map calls its operand once for each cell instead.
///
/// The try's conditions: `tried` gives `None` for an empty frame or a frame of rank 0, and where the running levels allow no try (`tries`). Otherwise it calls `arguments` for the map's whole arguments. Nested item maps first try layout cohorts (`ragged`); other arguments with a frame need compact items (`side`). It gives `None` where `arguments` does, or after a `fallbacks` event of `•explain` for a dfn operand whose earlier batched run stopped for a cause that it remembers for every call, without calling `arguments`, or for a cause that it remembers for these arguments (`signature`). Each refusal before the call, other than an empty frame, is a decline with its reason (`crate::events`).
///
/// The run: a map outside any batched run begins one (`Entry::Begin`). A map inside one widens it (`Entry::Widen`): the run's frame comes first in the widened frame, each of the run's batches lays over the widened frame, and each constant with a frame spreads over the run's frame (`side`).
///
/// The call: `operand` runs once, with a batch of the cells of each argument that has a frame, and with each other argument as it is (`run`). Where a run that began stops for too many items with chunks of cells that wouldn't (`Stop::chunk`), the operand runs once on each chunk instead (`chunked`). A chunk that stops for too many items again starts the chunks over with the smaller chunks that its stop gives. Where a call stops at its level for another cause, or a widened run stops for any cause, or a call fails, `tried` gives `None` after a `fallbacks` event that names the stop's cause (`transform::Stop`), or `"an error"`. A widened try that gives `None` leaves the running run going, and the map calls its operand once for each of its cells inside it. A dfn operand remembers the stop for as long as its cause says (`transform::Cause::kept`). An interrupt, a timeout and an older level's stop pass through. Unless a try that began its run gives a result, each generator that it drew from gets back its state from before the try (`distribution::settle`). A widened try puts back no generator, so the map's draws can then differ from a run with the `batch` pref off, as a cell's draws can in any batched map (`meta/random.md`).
///
/// The result's assembly: the cells' results come from the call's result where that is a batch of the cells, or holds batches as items that join into one batch, as a strand of batches does (`joined`). A result that is an atom or a compact array, with no carrier, is every cell's result. For any other result, such as a function, `tried` gives `None` after a `fallbacks` event. A widened run gives each cell of the running run its map's result, the mixed results or Each's atoms, as a batch of that run. Where Each's results are arrays, a widened try gives `None` after a `fallbacks` event.
pub(crate) fn tried(
    operand: &Function, arguments: impl FnOnce() -> Option<Arguments>, layout: &Layout, mixed: bool, span: &Span) -> Option<Result<Value, Error>> {
    let frame = layout.shape();
    if frame.is_empty() || frame.contains(&0) { return None; }
    let cells = layout.count();
    let declined = |reason: &'static str| -> Option<Result<Value, Error>> {
        crate::events::declined(crate::events::routes::Batching, reason, cells);
        None
    };
    if !tries(cells) { return None; }
    let memory = operand.remembers().map_or(NOTHING, |d| d.remembered());
    if memory & !CAUSE == ALWAYS { return fell_back(Earlier::of(memory), cells); }
    let Some(arguments) = arguments() else { return declined("an argument too large to lay over the frame") };
    if !mixed && !session().transforming() && arguments.iter().any(|(v, rank)| v.shape().len() > *rank && v.holds_values()) {
        return ragged(operand, arguments, layout, span).or_else(|| declined("an argument that isn't compact"));
    }
    let entry = session().batched().map_or(Entry::Begin, |(level, outer)| Entry::Widen { level, outer });
    // The run's frame has no axis names. Every argument is laid over the frame already, so names stay on cell axes, which pair by name as separate calls on cells pair them. The result gets the frame's names back.
    let unnamed = if layout.has_names() { Cow::Owned(layout.clone().inherit_names(Vec::new())) } else { Cow::Borrowed(layout) };
    let run_frame = match &entry { Entry::Begin => unnamed, Entry::Widen { outer, .. } => Cow::Owned(outer.concat(&unnamed)) };
    let Some(sides) = arguments.each(|a| side(a, &entry, &run_frame)) else { return declined("an argument that isn't compact") };
    let signature = |with_frame: bool| signature(&sides, run_frame.shape(), with_frame);
    if memory != NOTHING && memory & !CAUSE == signature(memory & 1 == 1) { return fell_back(Earlier::of(memory), cells); }
    let mut ran = run(operand, &sides, &run_frame, &entry, true, span);
    if let Entry::Begin = entry {
        while let Err(Ended::Stopped(stop, _)) = &ran && let Some(chunk) = stop.chunk() { ran = chunked(operand, &sides, layout, chunk, span); }
        crate::distribution::settle(&session().drawn, ran.is_err());
    }
    let whole = match ran {
        Ok(whole) => whole,
        Err(Ended::Stopped(stop, _)) => {
            if let Some(definition) = operand.remembers() {
                match stop.cause().kept() {
                    Kept::Always => definition.remember(holding(ALWAYS, stop.cause())),
                    Kept::Arguments { frame } => definition.remember(holding(signature(frame), stop.cause())), Kept::Never => {}
                }
            }
            return fell_back(stop, cells);
        }
        Err(Ended::Fell(reason)) => return fell_back(reason, cells),
        Err(Ended::Failed(error)) => return fell_back(error, cells),
        Err(Ended::Passed(e)) => return Some(Err(e)),
    };
    let cell = whole.layout().axes(run_frame.shape().len()..whole.shape().len());
    let one_array = mixed || cell.shape().is_empty();
    let assembled = match entry {
        Entry::Begin if one_array => whole.relaid(layout.concat(&cell)),
        Entry::Begin => whole.cells(cell.shape().len()).and_then(|cells| cells.framed()).and_then(|items| items.relaid(layout.clone())),
        Entry::Widen { .. } if !one_array => return fell_back("the result", cells),
        Entry::Widen { level, outer } => whole.relaid(outer.concat(layout).concat(&cell)).map(|whole| batch(level, whole, outer.shape().len())),
    };
    if assembled.is_ok() { crate::events::taken(crate::events::routes::Batching, cells); }
    Some(assembled.described("invalid result"))
}

/// Whether a map of `cells` cells may try a batched call: the `batch` pref is on, and the running levels admit a batched run (`transform::Levels::admits_batch`), or let the map widen the running one (`transform::Levels::widens`). Where it may not, the refusal is a decline (`crate::events`). `tried` checks it first. A caller checks it before building arguments that only a try reads.
pub(crate) fn tries(cells: usize) -> bool {
    let reason = if !crate::settings::batch() { "the batch pref is off" }
    else if !session().admits_batch() && !session().widens() { "a label level, or a ∂ call inside a batched run" }
    else { return true; };
    crate::events::declined(crate::events::routes::Batching, reason, cells);
    false
}

/// `None`, after a `fallbacks` event of `•explain` for a batched try of `cells` cells that falls back for `reason`.
fn fell_back<T>(reason: impl std::fmt::Display, cells: usize) -> Option<T> { crate::explain::fallback(reason, cells); None }

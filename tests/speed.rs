//! The speed cases in `speed/*.bpl`, checked against their budgets for this machine's platform, which `rustymath_timing::NATIVE_COLUMN` picks: macOS or Linux. Each file has a count test for instructions and allocated bytes per item. Files with wall-time budgets also have a timing test. `speed/README.md` describes the cases, their budgets and counts, and the data they use. `tests/wasm-speed.mjs` times the same cases in the browser build, against their wasm budgets.
//!
//! A timed test takes rustymath's shared timing hold on one thread and times each case in copies (`basedpl_testkit::timing::measured`), after warming its execution; annotated cases also check their required routes at full size. Costs over budget are timed again together after each pause in `rustymath_timing::RETRY_PAUSES`, under an exclusive hold taken for each retry, and fail if they're over every time. Where a build or test holds the lock at a retry, the cases left are printed as `unconfirmed` and don't fail. The test fails on budgets only on the CPU they were set for, as `rustymath_timing::checks_budgets` decides. On any other CPU, and with `BASEDPL_COSTS` set, as in `BASEDPL_COSTS=1 cargo nextest run --cargo-profile release --test speed --no-capture`, the test calibrates: it holds the lock exclusively throughout, retries included, and writes every case's cost to stderr in the form that `basedpl.bpltests.logged_costs` reads. Each line goes straight to stderr, so it appears even when the test passes. Counting copies corrects for a machine's overall speed but not for differences in caches and memory.
//!
//! A count test runs each case on one thread with compiling off (`basedpl_testkit::timing::counts`), so it checks the path that first runs and the browser build take, which timings of compiled stages hide. It confirms continued retention of large allocations only when a warmed measurement increases the guard's held count. Counts don't vary with load, so it takes no timing hold. It fails on a count only where `checks_budgets` holds, since another CPU of the same platform can dispatch to other kernels. With `BASEDPL_COSTS` set, it writes each case's counts to stderr for `basedpl.bpltests.set_counts`. On macOS the counter counts the whole process, so counts need nextest's process for each test.
//!
//! Like `bpl` and the Python extensions, this binary registers rustymath's memory guard as its global allocator, so each case allocates as a user's process does, including the guard's request for huge pages on large blocks on Linux. `rustymath_timing::Counting` wraps the guard to count allocated bytes. `BASEDPL_SPEED_BATCH` selects rows of one file, as `bpl-tests prerelease` does, and the tests of other files then check nothing. `tests/reference.rs` checks that every case has its macOS, Linux and wasm budgets.
use basedpl::InterruptHandle;
use basedpl_testkit::{reference::{self, File}, timing};
use serde_json::Value as JsonValue;
use std::{io::Write, path::Path};

#[global_allocator] static ALLOCATOR: rustymath_timing::Counting<rustymath::memory::Guard> = rustymath_timing::Counting(rustymath::memory::Guard::new());

/// The speed file `name` and the rows of it that `BASEDPL_SPEED_BATCH` selects, or `None` where the batch selects another file's rows.
fn load(name: &str) -> Option<(Vec<File>, Option<JsonValue>)> {
    let files = reference::load(&Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/speed").join(name)).unwrap();
    let batch: Option<JsonValue> = std::env::var("BASEDPL_SPEED_BATCH").ok().map(|batch| serde_json::from_str(&batch).unwrap());
    if let Some(batch) = &batch {
        if batch["file"] != name { return None; }
        let rows = timing::Selection::Rows(batch["rows"].as_array().unwrap());
        let file = &files[0];
        let named = file.cases.iter().filter(|c| timing::speed_case(c) && rows.matches(file, c))
            .map(|c| serde_json::json!([file.name, c["section"], c["code"]])).collect();
        assert_eq!(JsonValue::Array(named), batch["rows"], "speed batch fixture identities differ");
    }
    Some((files, batch))
}

fn timed(name: &str) {
    rustymath::memory::set_checks(true);
    let Some((files, batch)) = load(name) else { return };
    let calibrate = !timing::checks_budgets() || std::env::var_os("BASEDPL_COSTS").is_some();
    let only = batch.as_ref().map(|batch| timing::Selection::Rows(batch["rows"].as_array().unwrap()));
    let mut stderr = std::io::stderr();
    let over = timing::measured(&files, only, calibrate, |line| writeln!(stderr, "{line}").unwrap()).unwrap();
    if timing::checks_budgets() { assert!(over.is_empty(), "{over:#?}"); }
}

fn counts(name: &str) {
    let Some((files, batch)) = load(name) else { return };
    let only = batch.as_ref().map(|batch| timing::Selection::Rows(batch["rows"].as_array().unwrap()));
    let counted = timing::counts(&files, only, &InterruptHandle::default()).unwrap();
    let mut stderr = std::io::stderr();
    if std::env::var_os("BASEDPL_COSTS").is_some() { for c in &counted { writeln!(stderr, "{}", c.line()).unwrap(); } }
    let over: Vec<String> = counted.iter().flat_map(|c| c.over(rustymath_timing::NATIVE_COLUMN)).collect();
    for line in &over { writeln!(stderr, "{line}: over").unwrap(); }
    if timing::checks_budgets() { assert!(over.is_empty(), "{over:#?}"); }
}

macro_rules! speed_tests {
    ($($file:literal $counts:ident $($timed:ident)?),* $(,)?) => {
        /// The speed files that have tests.
        const FILES: &[&str] = &[$($file),*];
        $(
            #[test]
            #[cfg_attr(debug_assertions, ignore = "debug assertions change the counts")]
            fn $counts() { counts($file) }
            $(
                #[test]
                #[cfg_attr(debug_assertions, ignore = "debug assertions change the costs it times")]
                fn $timed() { timed($file) }
            )?
        )*
    };
}

speed_tests!(
    "arrays.bpl" counts_arrays timed_arrays, "bodies.bpl" counts_bodies timed_bodies, "calls.bpl" counts_calls timed_calls, "cells.bpl" counts_cells,
    "cohorts.bpl" counts_cohorts, "comparisons_mathish.bpl" counts_comparisons_mathish, "growth.bpl" counts_growth,
    "images.bpl" counts_images timed_images, "keyed.bpl" counts_keyed timed_keyed, "maps.bpl" counts_maps timed_maps, "models.bpl" counts_models timed_models,
    "large_cells.bpl" counts_large_cells timed_large_cells, "moving.bpl" counts_moving timed_moving, "steps.bpl" counts_steps, "packing.bpl" counts_packing,
    "structure.bpl" counts_structure timed_structure, "tables.bpl" counts_tables timed_tables,
);

#[test]
fn every_speed_file_has_tests() {
    let names: Vec<_> = reference::load(&Path::new(env!("CARGO_MANIFEST_DIR")).join("tests/speed")).unwrap().into_iter().map(|f| f.name).collect();
    let mut registered = FILES.to_vec();
    registered.sort_unstable();
    assert_eq!(names, registered);
}

#[cfg(all(target_os = "linux", target_arch = "x86_64"))]
mod units {
    use std::path::PathBuf;

    /// The bitcode, in MB, that optimization reads for this binary's build of a crate on x86-64 Linux: its largest codegen unit, and the whole crate where one edit regenerates many units. An edit that touches the largest unit optimizes all of it again, so its size sets how long most rebuilds take (DEV.md, "What limits a rebuild").
    const UNITS: [(&str, f64, Option<f64>); 3] = [("basedpl", 11.3, None), ("rustymath_core", 9.4, None), ("rustymath_kernels", 9.9, Some(78.2))];

    /// The incremental session of `krate` that this binary links, or `None` where no build kept one. Panics where builds did and none is this binary's. `target` caches a build of each crate for each set of features and flags, in a directory named by the crate's id in base 36. Symbols name the same id, less 2, in base 62.
    fn session(krate: &str, symbols: &str) -> Option<PathBuf> {
        let digits = ('0'..='9').chain('a'..='z').chain('A'..='Z').collect::<Vec<_>>();
        let entries = |dir: PathBuf| std::fs::read_dir(dir).into_iter().flatten().map(|e| e.unwrap().path()).collect::<Vec<_>>();
        let caches = std::env::current_exe().unwrap().ancestors().map(|dir| dir.join("incremental")).find(|dir| dir.is_dir())?;
        let named = |path: &PathBuf| Some(path.file_name()?.to_str()?.strip_prefix(krate)?.strip_prefix('-')?.to_string());
        let builds: Vec<_> = entries(caches).into_iter().filter_map(|path| Some((named(&path)?, path))).collect();
        if builds.is_empty() { return None; }
        let build = builds.into_iter().find(|(id, _)| {
            let id = std::iter::successors(Some(u64::from_str_radix(id, 36).unwrap() - 2), |id| (id / 62 > 0).then_some(id / 62));
            let id: String = id.map(|id| digits[(id % 62) as usize]).collect::<Vec<_>>().into_iter().rev().collect();
            symbols.contains(&format!("Cs{id}_{}{krate}", krate.len()))
        });
        let (_, build) = build.unwrap_or_else(|| panic!("no incremental build of {krate} matches this binary: it was built without incremental compilation, or rustc now names crates differently and `session` needs updating"));
        entries(build).into_iter().filter(|path| path.is_dir() && !path.to_str().unwrap().ends_with("-working"))
            .max_by_key(|path| path.metadata().unwrap().modified().unwrap())
    }

    /// The source function that `name`, a function's demangled symbol, compiles code for, without type arguments: the function that holds the last closure in it, or `name`'s own. A `collect` in a generic function compiles several `Vec` functions for each type that the function runs on, and their names share only its closure.
    fn source(name: &str) -> String {
        let path = name.rfind("::{closure").map_or(name, |end| &name[..end]);
        let mut depth = 0;
        let start = path.char_indices().rev().find(|&(_, c)| {
            match c { '>' => depth += 1, '<' => depth -= 1, _ => {} }
            depth < 0 || depth == 0 && " ,&(".contains(c)
        });
        depth = 0;
        let plain: String = path[start.map_or(0, |(i, _)| i + 1)..].trim_start_matches('<').chars().filter(|&c| {
            match c { '<' => depth += 1, '>' => depth = 0.max(depth - 1), _ => {} }
            depth == 0 && c != '>'
        }).collect();
        plain.trim_end_matches("::").to_string()
    }

    #[test]
    #[cfg_attr(debug_assertions, ignore = "debug assertions change the code")]
    fn codegen_units_keep_their_size() {
        let exe = std::fs::read(std::env::current_exe().unwrap()).unwrap();
        let symbols = String::from_utf8_lossy(&exe);
        let mut grown = Vec::new();
        for (krate, largest, total) in UNITS {
            let files = session(krate, &symbols).into_iter().flat_map(|dir| std::fs::read_dir(dir).unwrap()).map(|e| e.unwrap());
            let units: Vec<_> =
                files.filter(|f| f.path().to_str().unwrap().ends_with(".pre-lto.bc")).map(|f| (f.metadata().unwrap().len() as f64 / 1e6, f.path())).collect();
            let Some((size, unit)) = units.iter().max_by(|a, b| a.0.total_cmp(&b.0)) else {
                eprintln!("{krate}: this build kept no codegen units, so nothing was checked");
                continue;
            };
            let whole = units.iter().map(|u| u.0).sum::<f64>();
            let over = |what, size: f64, recorded: f64| {
                (size > 1.15 * recorded).then(|| format!("{krate}'s {what} is {size:.1} MB, over 1.15 times the {recorded} MB recorded in `UNITS`"))
            };
            let over: Vec<_> = over("largest codegen unit", *size, largest).into_iter().chain(total.and_then(|t| over("total", whole, t))).collect();
            if over.is_empty() { continue; }
            let names = std::process::Command::new("nm").args(["-CS"]).arg(unit.with_extension("").with_extension("o")).output().unwrap();
            let mut sources = std::collections::HashMap::<_, (u64, usize)>::new();
            for line in String::from_utf8_lossy(&names.stdout).lines() {
                let [_, size, "t" | "T", name] = line.splitn(4, ' ').collect::<Vec<_>>()[..] else { continue };
                let (bytes, copies) = sources.entry(source(name)).or_default();
                (*bytes, *copies) = (*bytes + u64::from_str_radix(size, 16).unwrap(), *copies + 1);
            }
            let mut sources: Vec<_> = sources.into_iter().collect();
            sources.sort_by_key(|&(_, (bytes, _))| std::cmp::Reverse(bytes));
            let lines: Vec<_> = sources.iter().take(20).map(|(name, (bytes, copies))| format!("{bytes:>8} bytes in {copies:>4} functions: {name}")).collect();
            grown.push(format!("{}. The source functions with the most code in that unit:\n{}", over.join("; "), lines.join("\n")));
        }
        assert!(grown.is_empty(), "rebuilds have grown slower: {}", grown.join("\n\n"));
    }
}

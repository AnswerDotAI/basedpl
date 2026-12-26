//! `cargo wasm` builds the interpreter and writes the npm package `basedpl` into `wasm/pkg/`. It includes the canonical `python/basedpl/browser/` modules and font under `browser/`, TextMate grammars and canvas support. It copies the same assets into `ship/playground/` for local docs. It builds with the incremental `release` profile by default; `--profile dist` uses the O3/ThinLTO distribution and x86-budget profile.
//!
//! `cargo wasm --strip` also drops the module's name section, which holds every function's name. CI publishes that module to npm.
//!
//! `cargo wasm --out DIR` writes the package into `DIR` instead and leaves `ship/playground/` alone. Builds that run at the same time then don't overwrite each other's modules. `BASEDPL_WASM=DIR` points the Node tests at that directory.
//!
//! The glue comes from `wasm-bindgen-cli-support`, wasm-bindgen's generator as a library. It and the `wasm-bindgen` crate each pin an exact version of `wasm-bindgen-shared`, and the workspace lock holds one version of that crate. The generator therefore always matches the crate.
//!
//! `package.json` takes its version from the workspace. Its name, description, licence and repository come from `pyproject.toml`'s `[project]` table, which PyPI also reads. The package's `README.md` is a copy of `wasm/README.md`.
use std::{env, fs, path::{Path, PathBuf}, process::Command};

const TARGET: &str = "wasm32-unknown-unknown";
/// The file stem that `basedpl-wasm` builds, which wasm-bindgen also gives the glue.
const MODULE: &str = "basedpl_wasm";

fn is_fresh(inputs: &[&Path], outputs: &[&Path]) -> bool {
    let mtime = |p: &&Path| fs::metadata(p).ok()?.modified().ok();
    let newest_in = inputs.iter().map(mtime).collect::<Option<Vec<_>>>().and_then(|v| v.into_iter().max());
    let oldest_out = outputs.iter().map(mtime).collect::<Option<Vec<_>>>().and_then(|v| v.into_iter().min());
    matches!((newest_in, oldest_out), (Some(i), Some(o)) if i <= o)
}

fn write_if_changed(path: &Path, data: &[u8]) -> anyhow::Result<()> { if fs::read(path).ok().as_deref() != Some(data) { fs::write(path, data)?; } Ok(()) }

fn copy_if_changed(src: &Path, dst: &Path) -> anyhow::Result<()> { write_if_changed(dst, &fs::read(src)?) }

fn main() -> anyhow::Result<()> {
    let usage = || anyhow::anyhow!("usage: cargo wasm [--strip] [--out DIR] [--profile NAME]");
    let (mut strip, mut out, mut profile) = (false, None, "release".to_owned());
    let mut args = env::args().skip(1);
    while let Some(flag) = args.next() {
        match flag.as_str() {
            "--strip" => strip = true, "--out" => out = Some(PathBuf::from(args.next().ok_or_else(usage)?)),
            "--profile" => profile = args.next().ok_or_else(usage)?, _ => return Err(usage())
        }
    }
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).parent().expect("xtask is a workspace member");
    let cargo = env::var_os("CARGO").unwrap_or_else(|| "cargo".into());
    // Bindgen reads target_features before the final module is stripped.
    let built = Command::new(cargo).current_dir(root).args(["build", "-p", "basedpl-wasm", "--target", TARGET, "--profile", &profile])
        .args(["--config", &format!("profile.{profile}.strip='debuginfo'")]).status()?;
    anyhow::ensure!(built.success(), "the wasm build failed");
    let targets = env::var_os("CARGO_TARGET_DIR").map_or_else(|| root.join("target"), Into::into);
    let module = targets.join(TARGET).join(match profile.as_str() {
        "dev" | "test" => "debug", "bench" => "release", name => name
    }).join(format!("{MODULE}.wasm"));
    let pkg = out.clone().unwrap_or_else(|| root.join("wasm/pkg"));
    let generated = [format!("{MODULE}.js"), format!("{MODULE}_bg.wasm")].map(|m| pkg.join(m));
    let exe = env::current_exe().ok();
    let inputs: Vec<&Path> = std::iter::once(module.as_path()).chain(exe.as_deref()).collect();
    let outputs: Vec<&Path> = generated.iter().map(PathBuf::as_path).collect();
    if strip || profile != "release" || !is_fresh(&inputs, &outputs) {
        wasm_bindgen_cli_support::Bindgen::new().input_path(&module).web(true)?.typescript(false).omit_default_module_path(false).remove_name_section(strip)
            .generate(&pkg)?;
    }
    let pyproject: toml::Table = fs::read_to_string(root.join("pyproject.toml"))?.parse()?;
    let project = &pyproject["project"];
    let repository = project["urls"]["Repository"].as_str().expect("pyproject.toml's Repository is a URL");
    let package = serde_json::json!({
        "name": project["name"],
        "version": env!("CARGO_PKG_VERSION"),
        "description": project["description"],
        "license": project["license"],
        "repository": { "type": "git", "url": format!("git+{repository}.git") },
        "type": "module",
        "main": format!("{MODULE}.js"),
        "exports": {
            ".": format!("./{MODULE}.js"),
            "./basedpl_wasm.js": "./basedpl_wasm.js",
            "./basedpl_wasm_bg.wasm": "./basedpl_wasm_bg.wasm",
            "./browser/*": "./browser/*",
            "./*.tmLanguage.json": "./*.tmLanguage.json",
            "./canvas.js": "./canvas.js",
        },
        "files": [format!("{MODULE}.js"), format!("{MODULE}_bg.wasm"), "*.d.ts", "browser", "*tmLanguage.json", "canvas.js"],
    });
    write_if_changed(&pkg.join("package.json"), serde_json::to_string_pretty(&package)?.as_bytes())?;
    copy_if_changed(&root.join("wasm/README.md"), &pkg.join("README.md"))?;
    let assets = ["python/basedpl/bpl.tmLanguage.json", "python/basedpl/hpl.tmLanguage.json", "src/canvas.js"].map(|a| root.join(a));
    for asset in &assets { copy_if_changed(asset, &pkg.join(asset.file_name().expect("an asset is a file")))?; }
    let mut browsers = vec![pkg.join("browser")];
    if out.is_none() { browsers.push(root.join("ship/playground/browser")); }
    for dest in browsers {
        fs::create_dir_all(&dest)?;
        for entry in fs::read_dir(root.join("python/basedpl/browser"))? {
            let file = entry?.path();
            copy_if_changed(&file, &dest.join(file.file_name().expect("a browser asset")))?;
        }
    }
    if out.is_none() {
        for file in generated.iter().chain(&assets) { copy_if_changed(file, &root.join("ship/playground").join(file.file_name().expect("a file")))?; }
    }
    Ok(())
}

use std::env;

fn main() {
    println!("cargo::rerun-if-changed=build.rs");
    println!("cargo::rustc-check-cfg=cfg(web, native_jit)");
    let os = env::var("CARGO_CFG_TARGET_OS").unwrap();
    let web = env::var("CARGO_CFG_TARGET_ARCH").is_ok_and(|a| a == "wasm32") && os == "unknown";
    if web { println!("cargo::rustc-cfg=web"); }
    if !web && os != "ios" { println!("cargo::rustc-cfg=native_jit"); }
}

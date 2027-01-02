use std::{env, fs, path::PathBuf};

fn main() {
    let out = PathBuf::from(env::var_os("OUT_DIR").expect("OUT_DIR"));
    fs::write(out.join("stamp.rs"), "pub const STAMP: u32 = 23;\n").expect("write stamp");
}

//! CLI for the book's public conformance inputs. The first file is the trusted key.
use std::{env, fs, process::ExitCode};
use verified_receipt::Verifier;

fn run() -> Result<(), Box<dyn std::error::Error>> {
    let files: Vec<_> = env::args_os().skip(1).collect();
    if files.len() != 3 {
        return Err("usage: verified-receipt TRUSTED-KEY MESSAGE SIGNATURE".into());
    }
    let key = Verifier::from_bytes(&fs::read(&files[0])?)?;
    let message = fs::read(&files[1])?;
    let signature = fs::read(&files[2])?;
    let accepted = key.verify(&message, &signature)?;
    println!("verified {} exact message byte(s)", accepted.bytes().len());
    Ok(())
}

fn main() -> ExitCode {
    match run() {
        Ok(()) => ExitCode::SUCCESS,
        Err(e) => {
            eprintln!("{e}");
            ExitCode::FAILURE
        }
    }
}

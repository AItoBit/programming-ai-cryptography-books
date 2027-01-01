use std::hint::black_box;
use std::time::Instant;

type Transform = fn(u64) -> u64;

fn transform(x: u64) -> u64 {
    3 * x + 1
}

#[inline(never)]
fn direct(xs: &[u64], threshold: u64) -> u64 {
    let mut total = 0;
    for &x in xs {
        if x < threshold {
            total += transform(x);
        }
    }
    total
}

#[inline(never)]
fn pipeline(xs: &[u64], threshold: u64) -> u64 {
    xs.iter().copied().filter(|&x| x < threshold).map(transform).sum()
}

#[inline(never)]
fn callback(xs: &[u64], threshold: u64, f: Transform) -> u64 {
    xs.iter().copied().filter(|&x| x < threshold).map(f).sum()
}

#[inline(never)]
fn sum_buffer(xs: &[u64]) -> u64 {
    xs.iter().sum()
}

#[inline(never)]
fn gather(xs: &[u64], threshold: u64, target: &mut Vec<u64>) -> u64 {
    target.clear();
    for &x in xs {
        if x < threshold {
            target.push(transform(x));
        }
    }
    sum_buffer(black_box(target.as_slice()))
}

fn run() -> Result<(), String> {
    let args: Vec<_> = std::env::args().collect();
    if args.len() != 6 {
        return Err("usage: query METHOD COUNT THRESHOLD SEED SAMPLES".into());
    }
    let parse = |index: usize| args[index].parse::<u64>().map_err(|_| "bad integer".to_owned());
    let n = parse(2)?;
    let threshold = parse(3)?;
    let mut state = parse(4)?;
    let samples = parse(5)?;
    let method = args[1].as_str();
    if !["direct", "pipeline", "callback", "fresh", "reuse"].contains(&method) ||
        n > 2_000_000 || threshold > 4096 || state > u32::MAX.into() ||
        samples == 0 || samples > 100 {
        return Err("argument outside supported bounds".into());
    }
    let input: Vec<_> = (0..n).map(|_| {
        state = (1_664_525 * state + 1_013_904_223) & 0xffff_ffff;
        (state >> 12) & 4095
    }).collect();
    let mut reuse = Vec::new();
    if method == "reuse" {
        reuse.resize(n as usize, 0);
        black_box(&mut reuse);
    }
    let f = black_box(transform as Transform);
    for i in 0..samples + 2 {
        let xs = black_box(input.as_slice());
        let start = Instant::now();
        let sum = match method {
            "direct" => direct(xs, threshold),
            "pipeline" => pipeline(xs, threshold),
            "callback" => callback(xs, threshold, f),
            "fresh" => gather(xs, threshold, &mut Vec::with_capacity(xs.len())),
            "reuse" => gather(xs, threshold, &mut reuse),
            _ => unreachable!(),
        };
        let elapsed = start.elapsed().as_nanos();
        if i >= 2 {
            println!("{},{},{}", i - 2, elapsed, black_box(sum));
        }
    }
    Ok(())
}

fn main() {
    if let Err(message) = run() {
        eprintln!("{message}");
        std::process::exit(2);
    }
}

use std::{env, fs, fs::File, io::{BufWriter, Write}, time::Instant};

fn work(mut x: i64) -> i64 {
    for _ in 0..96 {
        x = (17 * x + 23) % 1_000_003;
    }
    x
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let args: Vec<_> = env::args().collect();
    if args.len() != 6 {
        return Err("expected input warmup period spans latency".into());
    }
    let input = fs::read_to_string(&args[1])?;
    let values: Vec<i64> = input.split_whitespace().map(str::parse).collect::<Result<_, _>>()?;
    let warm: usize = args[2].parse()?;
    let period: usize = args[3].parse()?;
    if warm >= values.len() || values.iter().any(|x| !(0..1_000_003).contains(x)) {
        return Err("invalid input bounds or warm-up length".into());
    }
    let warm_sum: i64 = values[..warm].iter().copied().map(work).sum();
    let mut spans = BufWriter::new(File::create(&args[4])?);
    let mut lat = Vec::with_capacity(values.len() - warm);
    let mut sum = 0;
    let origin = Instant::now();
    for (i, x) in values[warm..].iter().enumerate() {
        let start = origin.elapsed().as_nanos();
        sum += work(*x);
        if period != 0 && i % period == 0 {
            let end = origin.elapsed().as_nanos();
            writeln!(spans, "{i},{start},{end}")?;
        }
        lat.push(origin.elapsed().as_nanos() - start);
    }
    spans.flush()?;
    let mut output = BufWriter::new(File::create(&args[5])?);
    for duration in lat {
        writeln!(output, "{duration}")?;
    }
    output.flush()?;
    println!("{warm_sum},{sum}");
    Ok(())
}

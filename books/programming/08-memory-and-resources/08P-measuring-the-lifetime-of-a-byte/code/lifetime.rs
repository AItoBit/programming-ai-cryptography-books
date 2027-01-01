use std::hint::black_box;
use std::io::{self, BufWriter, Read, Write};
use std::time::Instant;

fn bound(text: &str, low: usize, high: usize) -> usize {
    match text.parse::<usize>() {
        Ok(value) if (low..=high).contains(&value) => value,
        _ => panic!("dimension out of range"),
    }
}

fn put(ring: &mut [Vec<u8>], width: usize, step: usize) {
    let slot = step % ring.len();
    ring[slot] = vec![(step % 251) as u8; width];
}

fn main() -> io::Result<()> {
    let args: Vec<_> = std::env::args().skip(1).collect();
    let [slots, width, warmup, measured] = args.as_slice() else {
        panic!("slots width warmup measured");
    };
    let slots = bound(slots, 1, 1024);
    let width = bound(width, 1, 65536);
    let warmup = bound(warmup, 0, 100_000);
    let measured = bound(measured, 1, 100_000);
    let mut ring = vec![Vec::new(); slots];
    let mut samples = vec![0; measured];

    for step in 0..warmup {
        put(&mut ring, width, step);
    }
    for (k, sample) in samples.iter_mut().enumerate() {
        let start = Instant::now();
        put(&mut ring, width, warmup + k);
        *sample = start.elapsed().as_nanos();
    }
    let live: usize = ring.iter().map(Vec::len).sum();
    let checksum: u64 = ring.iter().flatten().map(|&value| u64::from(value)).sum();
    let mut out = BufWriter::new(io::stdout().lock());
    writeln!(out, "ready,{live},{checksum},0,0")?;
    out.flush()?;

    let mut gate = [0];
    io::stdin().lock().read_exact(&mut gate)?;
    assert_eq!(gate, [b'\n'], "gate closed without newline");
    black_box(&ring);
    for sample in samples {
        writeln!(out, "sample,{sample}")?;
    }
    out.flush()
}

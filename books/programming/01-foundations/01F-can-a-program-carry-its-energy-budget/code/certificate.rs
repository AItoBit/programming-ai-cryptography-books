//! A prefix language with locally checkable exact abstract step certificates.
use std::env;
use std::fs;
use std::hint::black_box;
use std::path::{Path, PathBuf};
use std::time::Instant;

const WORDS: usize = 1 << 20;
const BUDGET: u64 = 8_000_000;
const MAX_DEPTH: u32 = 48;

type Outcome<T> = Result<T, String>;

#[derive(Debug)]
struct Node {
    ticks: u64,
    op: Op,
}

#[derive(Debug)]
enum Op {
    Add(u64),
    Touch(usize),
    Seq(Box<Node>, Box<Node>),
    Repeat(u64, Box<Node>),
}

fn number(s: Option<&str>) -> Outcome<u64> {
    s.filter(|v| !v.is_empty() && v.bytes().all(|c| c.is_ascii_digit()))
        .and_then(|v| v.parse().ok())
        .ok_or_else(|| "expected an unsigned decimal word".into())
}

fn node<'a>(lines: &mut impl Iterator<Item = &'a str>, depth: u32) -> Outcome<Node> {
    if depth > MAX_DEPTH {
        return Err("certificate nesting limit exceeded".into());
    }
    let mut fields = lines.next().ok_or("incomplete certificate")?.split_whitespace();
    let kind = fields.next().ok_or("missing operation")?;
    let operand = if kind == "seq" { None } else { Some(number(fields.next())?) };
    let claimed = number(fields.next())?;
    if fields.next().is_some() {
        return Err("unexpected field".into());
    }
    let (op, actual) = match (kind, operand) {
        ("add", Some(n)) => (Op::Add(n), Some(1)),
        ("touch", Some(n)) if n < WORDS as u64 => (Op::Touch(n as usize), Some(1)),
        ("seq", None) => {
            let left = node(lines, depth + 1)?;
            let right = node(lines, depth + 1)?;
            let sum = left.ticks.checked_add(right.ticks);
            (Op::Seq(Box::new(left), Box::new(right)), sum)
        }
        ("repeat", Some(n)) => {
            let child = node(lines, depth + 1)?;
            let repeat_cost = child.ticks.checked_add(1).and_then(|cost| cost.checked_mul(n));
            (Op::Repeat(n, Box::new(child)), repeat_cost)
        }
        _ => return Err("unknown operation or invalid stride".into()),
    };
    if actual != Some(claimed) {
        return Err("invalid or overflowing tick certificate".into());
    }
    if claimed > BUDGET {
        return Err("subprogram exceeds tick budget".into());
    }
    Ok(Node { ticks: claimed, op })
}

fn certificate(source: &str) -> Outcome<Node> {
    if source.len() > 65536 {
        return Err("certificate file too large".into());
    }
    let mut lines = source.lines().map(str::trim).filter(|s| !s.is_empty() && !s.starts_with('#'));
    let root = node(&mut lines, 0)?;
    if lines.next().is_some() {
        return Err("trailing program".into());
    }
    Ok(root)
}

struct Machine {
    acc: u64,
    cursor: usize,
    ticks: u64,
    ram: Vec<u64>,
}

impl Machine {
    fn new() -> Self {
        Self { acc: 0, cursor: 0, ticks: 0, ram: vec![1; WORDS] }
    }
    fn run(&mut self, node: &Node) {
        match &node.op {
            Op::Add(n) => {
                self.acc = self.acc.wrapping_add(*n);
                self.ticks += 1;
            }
            Op::Touch(stride) => {
                self.cursor = (self.cursor + stride) & (WORDS - 1);
                let slot = &mut self.ram[black_box(self.cursor)];
                *slot = slot.wrapping_add(1);
                self.ticks += 1;
            }
            Op::Seq(left, right) => {
                self.run(left);
                self.run(right);
            }
            Op::Repeat(n, body) => {
                for _ in 0..*n {
                    self.ticks += 1;
                    self.run(body);
                }
            }
        }
    }
}

struct Meter {
    path: PathBuf,
    range: u64,
    upper_watts: u64,
}

fn sensor(path: &Path) -> Outcome<u64> {
    let contents = fs::read_to_string(path).map_err(|e| format!("{}: {e}", path.display()))?;
    number(Some(contents.trim()))
}

impl Meter {
    fn open(directory: &str, upper_watts: u64) -> Outcome<Self> {
        let dir = PathBuf::from(directory);
        let range = sensor(&dir.join("max_energy_range_uj"))?;
        if upper_watts == 0 || range == 0 {
            return Err("meter needs a nonzero range and a justified upper power bound".into());
        }
        Ok(Self { path: dir.join("energy_uj"), range, upper_watts })
    }
}

fn energy_delta(before: u64, after: u64, range: u64, upper_watts: u64, ns: u128) -> Outcome<u64> {
    let bound = ns.checked_mul(u128::from(upper_watts)).ok_or("meter interval too large")?.div_ceil(1000);
    if before >= range || after >= range || bound >= u128::from(range) {
        return Err("counter range cannot rule out repeated rollover".into());
    }
    let delta = if after >= before { after-before } else { (range-before)+after };
    if u128::from(delta) > bound {
        return Err("energy delta exceeds the declared envelope".into());
    }
    Ok(delta)
}

struct Sample {
    ns: u128,
    energy: Option<(u128,u64)>,
    ticks: u64,
    acc: u64,
    cursor: usize,
    checksum: u64,
}

fn sample(work: &Node, meter: Option<&Meter>) -> Outcome<Sample> {
    let mut m = Machine::new();
    let outer = Instant::now();
    let before = meter.map(|sensor_def| sensor(&sensor_def.path)).transpose()?;
    let start = Instant::now();
    m.run(black_box(work));
    let ns = start.elapsed().as_nanos();
    let energy = match (meter,before) {
        (Some(sensor_def), Some(value)) => {
            let after = sensor(&sensor_def.path)?;
            let window = outer.elapsed().as_nanos();
            Some((window,energy_delta(value,after,sensor_def.range,sensor_def.upper_watts,window)?))
        }
        _ => None,
    };
    let checksum = m.ram.iter().fold(0u64, |sum, n| sum.wrapping_add(*n));
    if m.ticks != work.ticks {
        return Err("interpreter count rejected the certificate".into());
    }
    Ok(Sample { ns, energy, ticks:m.ticks, acc:m.acc, cursor:m.cursor, checksum })
}

fn read_work(name: &str) -> Outcome<Node> {
    certificate(&fs::read_to_string(name).map_err(|e| format!("{name}: {e}"))?)
}

fn emit(out: &mut String, pair: u64, label: char, order: u8, s: Sample) {
    use std::fmt::Write;
    let (window, energy) = s.energy.map(|(t,e)| (t.to_string(),e.to_string())).unwrap_or(("".into(),"".into()));
    writeln!(out,"{pair},{label},{order},{},{},{},{},{},{window},{energy}",
             s.ticks,s.acc,s.cursor,s.checksum,s.ns).unwrap();
}

fn campaign(args: &[String]) -> Outcome<String> {
    let mut out = "pair,variant,position,ticks,acc,cursor,checksum,host_elapsed_ns,energy_window_ns,energy_uj\n".to_owned();
    match args {
        [cmd, f] if cmd == "run" => emit(&mut out,1,'A',1,sample(&read_work(f)?,None)?),
        [cmd,n,a,b,rest @ ..] if cmd == "pair" => {
            let pairs = number(Some(n))?;
            if !(1..=200).contains(&pairs) { return Err("pair count must be between 1 and 200".into()); }
            let left = read_work(a)?;
            let right = read_work(b)?;
            let optional = match rest {
                [] => None,
                [directory,watts] => Some(Meter::open(directory,number(Some(watts))?)?),
                _ => return Err("specify energy directory and justified maximum watts together".into()),
            };
            for k in 1..=pairs {
                let sequence = if k % 2 == 1 { [('A',&left),('B',&right)] } else { [('B',&right),('A',&left)] };
                for (i,(name,work)) in sequence.into_iter().enumerate() {
                    emit(&mut out,k,name,(i+1) as u8,sample(work,optional.as_ref())?);
                }
            }
        }
        _ => return Err("usage: certificate run FILE | pair N A B [ENERGY_DIR MAX_WATTS]".into()),
    }
    Ok(out)
}

fn main() -> std::process::ExitCode {
    match campaign(&env::args().skip(1).collect::<Vec<_>>()) {
        Ok(result) => { print!("{result}"); std::process::ExitCode::SUCCESS }
        Err(message) => { eprintln!("{message}"); std::process::ExitCode::FAILURE }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn exact_nested_claim() {
        let v = certificate("seq 9\nrepeat 4 8\nadd 3 1\ntouch 1 1").unwrap();
        let s = sample(&v,None).unwrap();
        assert_eq!((s.ticks,s.acc,s.cursor,s.checksum),(9,12,1,WORDS as u64+1));
    }

    #[test]
    fn rejects_wrong_local_claim_even_if_root_looks_right() {
        assert!(certificate("seq 2\nadd 7 0\ntouch 1 2").is_err());
        assert!(certificate("repeat 0 0\nadd 7 0").is_err());
    }

    #[test]
    fn rejects_invalid_structure_and_limits() {
        for bad in ["seq 1\nadd 1 1","add 1 1\nadd 1 1","touch 1048576 1",
                    "repeat 18446744073709551615 1\nadd 1 1",
                    "repeat 4000001 8000002\nadd 0 1"] {
            assert!(certificate(bad).is_err(),"{bad}");
        }
        let source = "repeat 0 0\n".repeat(50) + "add 1 1";
        assert!(certificate(&source).is_err());
    }

    #[test]
    fn wrap_and_zero_loop() {
        let s = sample(&certificate("seq 2\nadd 18446744073709551615 1\nadd 1 1").unwrap(),None).unwrap();
        assert_eq!((s.acc,s.ticks),(0,2));
        let z = sample(&certificate("repeat 0 0\nadd 7 1").unwrap(),None).unwrap();
        assert_eq!((z.acc,z.ticks),(0,0));
    }

    #[test]
    fn meters_use_bounded_counter_arithmetic() {
        assert_eq!(energy_delta(98,2,100,10,500).unwrap(),4);
        assert_eq!(energy_delta(3,7,100,10,500).unwrap(),4);
        assert!(energy_delta(98,2,100,10,10000).is_err());
        assert!(energy_delta(98,2,100,1,1000).is_err());
        assert!(energy_delta(100,2,100,1,1000).is_err());
    }
}

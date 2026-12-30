use std::{collections::{HashSet, VecDeque}, env, io::{self, Read}, time::Instant};
const D: usize = 4;
const V: usize = 8;
const PAGE: usize = 2;
const LIMIT: usize = 128;
type Vec4 = [f64; D];
type Logits = [f64; V];
#[derive(Clone, Copy)]
struct Kv { key: Vec4, value: Vec4 }

fn embed(token: usize, pos: usize) -> Vec4 {
    std::array::from_fn(|j| {
        (((token + 1) * (j + 1)) as f64).sin() * 0.25
            + (((pos + 1) * (j + 1)) as f64).cos() * 0.15
    })
}

fn project(x: Vec4, kind: usize) -> Vec4 {
    std::array::from_fn(|j| {
        (0..D).map(|i| x[i] * (((i * 7 + j * 3 + kind * 5) % 11) as f64 - 5.0) / 9.0).sum()
    })
}

fn logits(x: Vec4, query: Vec4, cache: impl Iterator<Item = Kv>) -> Logits {
    let rows: Vec<_> = cache.map(|kv| {
        let score = (0..D).map(|i| query[i] * kv.key[i]).sum::<f64>() / 2.0;
        (score, kv.value)
    }).collect();
    let max = rows.iter().map(|row| row.0).fold(f64::NEG_INFINITY, f64::max);
    let mut norm = 0.0;
    let mut context = [0.0; D];
    for (score, value) in rows {
        let w = (score - max).exp();
        norm += w;
        for i in 0..D { context[i] += w * value[i]; }
    }
    std::array::from_fn(|t| {
        (0..D).map(|i| {
            (x[i] + context[i] / norm) * (((t * 5 + i * 7) % 13) as f64 - 6.0) / 8.0
        }).sum()
    })
}

fn greedy(z: &Logits) -> usize {
    let mut winner = 0;
    for i in 1..V { if z[i] > z[winner] { winner = i; } }
    winner
}

#[derive(Default)]
struct Sequence { pages: Vec<usize>, len: usize }
type Page = [Option<Kv>; PAGE];

struct Pool { pages: Vec<Page>, free: Vec<usize>, high_water: usize }
impl Pool {
    fn new(capacity: usize) -> Self {
        Self { pages: vec![[None; PAGE]; capacity], free: (0..capacity).rev().collect(), high_water: 0 }
    }

    fn append(&mut self, seq: &mut Sequence, item: Kv) -> Result<(), &'static str> {
        let offset = seq.len % PAGE;
        if offset == 0 {
            let page = self.free.pop().ok_or("KV pool exhausted")?;
            seq.pages.push(page);
            self.high_water = self.high_water.max(self.pages.len() - self.free.len());
        }
        let page = seq.pages[seq.len / PAGE];
        self.pages[page][offset] = Some(item);
        seq.len += 1;
        Ok(())
    }

    fn iter<'a>(&'a self, seq: &'a Sequence) -> impl Iterator<Item = Kv> + 'a {
        (0..seq.len).map(|p| self.pages[seq.pages[p / PAGE]][p % PAGE].expect("live slot"))
    }

    fn release(&mut self, seq: Sequence) {
        for slot in seq.pages {
            self.pages[slot] = [None; PAGE];
            self.free.push(slot);
        }
    }

    fn forward(&mut self, seq: &mut Sequence, token: usize) -> Result<Logits, &'static str> {
        let x = embed(token, seq.len);
        self.append(seq, Kv { key: project(x, 2), value: project(x, 3) })?;
        Ok(logits(x, project(x, 1), self.iter(seq)))
    }
}

#[derive(Clone)]
struct Request { id: usize, budget: usize, prompt: Vec<usize> }
struct Active { id: usize, left: usize, seq: Sequence, next: Logits }
struct Step { id: usize, tick: usize, token: usize, scores: Logits }

fn run(requests: &[Request], slots: usize, capacity: usize) -> Result<(Vec<Step>, usize), &'static str> {
    if slots == 0 { return Err("active capacity must be positive"); }
    let mut pending: VecDeque<_> = requests.iter().collect();
    let mut active = Vec::<Active>::new();
    let mut steps = Vec::new();
    let mut pool = Pool::new(capacity);
    let mut tick = 0;
    while !pending.is_empty() || !active.is_empty() {
        while active.len() < slots {
            let Some(req) = pending.pop_front() else { break; };
            let mut seq = Sequence::default();
            // Only the final prompt token needs projected logits.
            let (&last, prefix) = req.prompt.split_last().ok_or("empty prompt")?;
            for &token in prefix {
                let x = embed(token, seq.len);
                pool.append(&mut seq, Kv { key: project(x, 2), value: project(x, 3) })?;
            }
            let next = pool.forward(&mut seq, last)?;
            active.push(Active { id: req.id, left: req.budget, seq, next });
        }
        let mut survivors = Vec::with_capacity(active.len());
        for mut state in active.drain(..) {
            let token = greedy(&state.next);
            steps.push(Step { id: state.id, tick, token, scores: state.next });
            state.left -= 1;
            if state.left > 0 {
                state.next = pool.forward(&mut state.seq, token)?;
                survivors.push(state);
            } else {
                pool.release(state.seq);
            }
        }
        active = survivors;
        tick += 1;
    }
    Ok((steps, pool.high_water))
}

fn parse(input: &str) -> Result<Vec<Request>, &'static str> {
    let mut seen = HashSet::new();
    input.lines().filter(|line| !line.trim().is_empty()).map(|line| {
        let mut n = line.split_whitespace().map(|word| word.parse::<usize>().map_err(|_| "invalid integer"));
        let id = n.next().ok_or("missing ID")??;
        let budget = n.next().ok_or("missing budget")??;
        let prompt: Vec<_> = n.collect::<Result<_, _>>()?;
        if !seen.insert(id) { return Err("duplicate request ID"); }
        if budget == 0 || prompt.is_empty() || prompt.len().saturating_add(budget) > LIMIT {
            return Err("require a nonempty prompt, positive budget and at most 128 combined tokens");
        }
        if prompt.iter().any(|&t| t >= V) { return Err("token outside vocabulary"); }
        Ok(Request { id, budget, prompt })
    }).collect()
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let mut input = String::new();
    io::stdin().read_to_string(&mut input)?;
    let reqs = parse(&input)?;
    let args: Vec<_> = env::args().skip(1).collect();
    let slots = args.first().map(|n| n.parse()).transpose()?.unwrap_or(2);
    let pages = args.get(1).map(|n| n.parse()).transpose()?.unwrap_or(128);
    if let Some(n) = args.get(2) {
        let reps = n.parse::<usize>()?;
        if reps == 0 { return Err("timing needs positive repetitions".into()); }
        std::hint::black_box(run(&reqs, slots, pages)?);
        for _ in 0..reps {
            let start = Instant::now();
            let result = std::hint::black_box(run(&reqs, slots, pages)?);
            let elapsed = start.elapsed().as_nanos();
            println!("{elapsed},{}", result.0.len());
        }
    } else {
        let (steps, peak) = run(&reqs, slots, pages)?;
        println!("peak,{peak}");
        for s in steps {
            print!("{},{},{}", s.id, s.tick, s.token);
            for value in s.scores { print!(",{value:.17e}"); }
            println!();
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    fn kv(x: f64) -> Kv { Kv { key: [x; D], value: [x; D] } }

    #[test]
    fn interleaved_pages_and_capacity_rollback() {
        let mut pool = Pool::new(3);
        let mut a = Sequence::default();
        let mut b = Sequence::default();
        pool.append(&mut a, kv(1.0)).unwrap();
        pool.append(&mut b, kv(9.0)).unwrap();
        pool.append(&mut a, kv(2.0)).unwrap();
        pool.append(&mut a, kv(3.0)).unwrap();
        assert_eq!(a.pages, [0, 2]);
        assert!(pool.append(&mut b, kv(10.0)).is_ok());
        assert!(pool.append(&mut b, kv(11.0)).is_err());
        assert_eq!(b.len, 2);
        assert_eq!(pool.iter(&a).map(|k| k.key[0]).collect::<Vec<_>>(), [1.0, 2.0, 3.0]);
        pool.release(b);
        let mut c = Sequence::default();
        pool.append(&mut c, kv(7.0)).unwrap();
        assert_eq!(c.pages, [1]);
        assert_eq!(pool.iter(&c).count(), 1);
        assert!(pool.pages[1][1].is_none());
    }

    #[test]
    fn vacant_slot_is_refilled_at_a_token_boundary() {
        let input = parse("10 3 1 2 3\n20 1 2\n30 2 3 4").unwrap();
        let (steps, peak) = run(&input, 2, 8).unwrap();
        assert_eq!(steps.iter().map(|s| (s.tick, s.id)).collect::<Vec<_>>(),
                   [(0,10),(0,20),(1,10),(1,30),(2,10),(2,30)]);
        assert!(peak <= 8);
    }

    #[test]
    fn input_errors_and_ties() {
        for bad in ["1 0 2", "1 2", "1 1 8", "1 1 2\n1 2 3", "1 128 1"] {
            assert!(parse(bad).is_err(), "{bad}");
        }
        assert_eq!(greedy(&[0.0; V]), 0);
        assert!(run(&parse("1 1 2").unwrap(), 0, 2).is_err());
        assert!(run(&parse("1 1 2").unwrap(), 1, 0).is_err());
    }
}

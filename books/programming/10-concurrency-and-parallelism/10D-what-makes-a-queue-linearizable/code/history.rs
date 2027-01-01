use std::collections::{HashSet, VecDeque};
use std::{env, fs};

#[derive(Clone, Copy, Debug)]
enum Action { Push(u32), Pop(Option<u32>) }

#[derive(Clone, Copy, Debug)]
struct Call { begin: u32, end: u32, action: Action }

fn parse(line: &str) -> Result<(&str, Vec<Call>), String> {
    let (name, encoded) = line.split_once('|').ok_or("missing case separator")?;
    if name.is_empty() || !name.bytes().all(|x| x.is_ascii_alphanumeric() || x == b'_') {
        return Err("invalid case name".into());
    }
    let mut calls = Vec::new();
    if encoded.is_empty() { return Ok((name,calls)); }
    for row in encoded.split(';') {
        let parts: Vec<_> = row.split(':').collect();
        let [start, finish, op, value] = parts.as_slice() else {
            return Err("expected begin:end:operation:value".into());
        };
        let begin = start.parse::<u32>().map_err(|_| "invalid begin")?;
        let end = finish.parse::<u32>().map_err(|_| "invalid end")?;
        if begin >= end { return Err("invalid interval".into()); }
        let action = match (*op,*value) {
            ("E", x) => Action::Push(x.parse().map_err(|_| "invalid enqueue value")?),
            ("D", "-") => Action::Pop(None),
            ("D", x) => Action::Pop(Some(x.parse().map_err(|_| "invalid dequeue value")?)),
            _ => return Err("unknown operation".into()),
        };
        calls.push(Call{begin,end,action});
        if calls.len()>8 { return Err("history exceeds eight operations".into()); }
    }
    Ok((name,calls))
}

fn enabled(calls: &[Call], pending: &[usize], id: usize) -> bool {
    pending.iter().all(|&other| calls[other].end >= calls[id].begin)
}

fn advance(queue: &mut VecDeque<u32>, action: Action) -> bool {
    match action {
        Action::Push(x) => { queue.push_back(x); true }
        Action::Pop(expected) if queue.front().copied() == expected =>
            { queue.pop_front(); true }
        Action::Pop(_) => false,
    }
}

fn search(calls: &[Call], pending: &[usize], queue: &VecDeque<u32>) -> Option<Vec<usize>> {
    if pending.is_empty() { return Some(Vec::new()); }
    for (pos,&id) in pending.iter().enumerate() {
        if !enabled(calls,pending,id) { continue; }
        let mut state = queue.clone();
        if !advance(&mut state,calls[id].action) { continue; }
        let mut rest = pending.to_vec();
        rest.remove(pos);
        if let Some(tail) = search(calls,&rest,&state) {
            let mut witness = vec![id];
            witness.extend(tail);
            return Some(witness);
        }
    }
    None
}

fn verify(calls: &[Call], order: &[usize]) -> bool {
    let mut pending: Vec<_> = (0..calls.len()).collect();
    let mut queue = VecDeque::new();
    for &id in order {
        let Some(pos) = pending.iter().position(|&x| x==id) else { return false; };
        if !enabled(calls,&pending,id) || !advance(&mut queue,calls[id].action) { return false; }
        pending.remove(pos);
    }
    pending.is_empty()
}

fn run(path: &str) -> Result<(),String> {
    let input=fs::read_to_string(path).map_err(|e| e.to_string())?;
    let mut cases=HashSet::new();
    let mut rows=Vec::new();
    for line in input.lines() {
        let (name,calls)=parse(line)?;
        if !cases.insert(name) { return Err("duplicate case".into()); }
        let ids: Vec<_>=(0..calls.len()).collect();
        let found=search(&calls,&ids,&VecDeque::new());
        if let Some(order)=found {
            assert!(verify(&calls,&order));
            let mut forged=order.clone();
            forged.push(0);
            assert!(!verify(&calls,&forged));
            rows.push(format!("{name},accept,{}",order.iter().map(usize::to_string).collect::<Vec<_>>().join("+")));
        } else {
            rows.push(format!("{name},reject,"));
        }
    }
    println!("case,decision,order");
    for row in rows { println!("{row}"); }
    Ok(())
}

fn main() {
    let args:Vec<_>=env::args().collect();
    if args.len()!=2 { eprintln!("usage: history INPUT"); std::process::exit(2); }
    if let Err(e)=run(&args[1]) { eprintln!("{e}"); std::process::exit(1); }
}

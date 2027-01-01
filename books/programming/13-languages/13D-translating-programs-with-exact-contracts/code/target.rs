use std::{env, process};

#[derive(Clone, Copy)]
enum Op { Add, Sub, Mul }
enum Instr { Push(i64), Input, Apply(Op) }

fn bound(x: i64) -> Option<i64> {
    (-1_000_000..=1_000_000).contains(&x).then_some(x)
}

fn decimal(s: &str) -> Option<i64> {
    let digits = s.strip_prefix('-').unwrap_or(s);
    if digits.is_empty() || !digits.bytes().all(|x| x.is_ascii_digit()) {
        return None;
    }
    bound(s.parse().ok()?)
}

fn compile(tokens: &mut impl Iterator<Item = String>, output: &mut Vec<Instr>) -> Option<()> {
    let word = tokens.next()?;
    let op = match word.as_str() {
        "add" => Op::Add,
        "sub" => Op::Sub,
        "mul" => Op::Mul,
        "x" => { output.push(Instr::Input); return Some(()); }
        _ => { output.push(Instr::Push(decimal(&word)?)); return Some(()); }
    };
    compile(tokens, output)?;
    compile(tokens, output)?;
    output.push(Instr::Apply(op));
    Some(())
}

fn evaluate(source: &str, x: i64) -> Option<i64> {
    let words: Vec<_> = source.split(' ').filter(|w| !w.is_empty()).map(str::to_owned).collect();
    if words.len() > 127 { return None; }
    let mut tokens = words.into_iter();
    let mut code = Vec::new();
    compile(&mut tokens, &mut code)?;
    if tokens.next().is_some() { return None; }

    let mut stack = Vec::new();
    for ins in code {
        match ins {
            Instr::Push(n) => stack.push(n),
            Instr::Input => stack.push(x),
            Instr::Apply(op) => {
                let rhs = stack.pop()?;
                let lhs = stack.pop()?;
                let result = match op {
                    Op::Add => lhs.checked_add(rhs)?,
                    Op::Sub => lhs.checked_sub(rhs)?,
                    Op::Mul => lhs.checked_mul(rhs)?,
                };
                stack.push(bound(result)?);
            }
        }
    }
    (stack.len() == 1).then(|| stack[0])
}

fn main() {
    let args: Vec<_> = env::args().collect();
    if let [_, expr, input] = args.as_slice() {
        if let Some(answer) = decimal(input).and_then(|x| evaluate(expr, x)) {
            println!("{answer}");
            return;
        }
    }
    eprintln!("contract error");
    process::exit(65);
}

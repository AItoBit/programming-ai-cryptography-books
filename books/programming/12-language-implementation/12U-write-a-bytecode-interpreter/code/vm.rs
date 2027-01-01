use std::{env, fs, process};

enum Instr { Const(u64), Load, Add, Sub, Jz(usize), Jmp(usize), Call(usize), Ret, Halt }

fn parse(line: &str) -> Result<Instr, &'static str> {
    let words: Vec<_> = line.split_ascii_whitespace().collect();
    match words.as_slice() {
        ["const", x] => Ok(Instr::Const(x.parse().map_err(|_| "bad literal")?)),
        ["load"] => Ok(Instr::Load),
        ["add"] => Ok(Instr::Add),
        ["sub"] => Ok(Instr::Sub),
        ["jz", pc] => Ok(Instr::Jz(pc.parse().map_err(|_| "bad jump")?)),
        ["jmp", pc] => Ok(Instr::Jmp(pc.parse().map_err(|_| "bad jump")?)),
        ["call", pc] => Ok(Instr::Call(pc.parse().map_err(|_| "bad call")?)),
        ["ret"] => Ok(Instr::Ret),
        ["halt"] => Ok(Instr::Halt),
        _ => Err("bad instruction"),
    }
}

fn pop(stack: &mut Vec<u64>, floor: usize) -> Result<u64, &'static str> {
    if stack.len() <= floor { return Err("stack underflow"); }
    stack.pop().ok_or("stack underflow")
}

fn execute(code: &[Instr], mut x: u64) -> Result<u64, &'static str> {
    let mut pc = 0;
    let mut stack = Vec::new();
    let mut frames: Vec<(usize, u64, usize)> = Vec::new();
    for _ in 0..1024 {
        let ins = code.get(pc).ok_or("bad pc")?;
        let values = stack.iter().map(u64::to_string).collect::<Vec<_>>();
        println!("{pc}:{x}:{}", values.join(","));
        pc += 1;
        let floor = frames.last().map_or(0, |frame| frame.2);
        match ins {
            Instr::Const(n) => stack.push(*n),
            Instr::Load => stack.push(x),
            Instr::Add | Instr::Sub => {
                let b = pop(&mut stack, floor)?;
                let a = pop(&mut stack, floor)?;
                stack.push(if matches!(ins, Instr::Add) { a.wrapping_add(b) } else { a.wrapping_sub(b) });
            }
            Instr::Jz(dst) => { if pop(&mut stack, floor)? == 0 { pc = *dst; } }
            Instr::Jmp(dst) => pc = *dst,
            Instr::Call(dst) => {
                let arg = pop(&mut stack, floor)?;
                frames.push((pc, x, stack.len()));
                x = arg;
                pc = *dst;
            }
            Instr::Ret => {
                let (next, previous, base) = frames.pop().ok_or("bad return")?;
                if stack.len() != base + 1 { return Err("bad return"); }
                pc = next;
                x = previous;
            }
            Instr::Halt => {
                if !frames.is_empty() || stack.len() != 1 { return Err("bad halt"); }
                return Ok(stack[0]);
            }
        }
    }
    Err("fuel exhausted")
}

fn run() -> Result<u64, &'static str> {
    let mut args = env::args().skip(1);
    let path = args.next().ok_or("expected bytecode file")?;
    let x = args.next().ok_or("expected input")?.parse().map_err(|_| "bad input")?;
    if args.next().is_some() { return Err("too many arguments"); }
    let file = fs::read_to_string(path).map_err(|_| "cannot read bytecode")?;
    let code = file.lines().map(parse).collect::<Result<Vec<_>, _>>()?;
    execute(&code, x)
}

fn main() {
    match run() {
        Ok(n) => println!("result:{n}"),
        Err(e) => { eprintln!("{e}"); process::exit(1); }
    }
}

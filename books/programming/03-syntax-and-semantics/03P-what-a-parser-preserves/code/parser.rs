use std::{env, fs, io, fmt::Write};

#[derive(Clone, Copy)]
struct Token { kind: u8, start: usize, end: usize }
enum Tree {
    Atom(Token),
    Group(Token, Box<Tree>, Token),
    Plus(Box<Tree>, Token, Box<Tree>),
}
impl Tree {
    fn start(&self) -> usize {
        match self { Self::Atom(t) | Self::Group(t, _, _) => t.start, Self::Plus(l, _, _) => l.start() }
    }
    fn end(&self) -> usize {
        match self { Self::Atom(t) | Self::Group(_, _, t) => t.end, Self::Plus(_, _, r) => r.end() }
    }
    fn emit(&self, out: &mut String) {
        match self {
            Self::Atom(t) => write!(out, "A:{}-{}", t.start, t.end).unwrap(),
            Self::Group(l, inner, r) => {
                write!(out, "G:{}-{}(", l.start, r.end).unwrap();
                inner.emit(out);
                out.push(')');
            }
            Self::Plus(left, op, right) => {
                write!(out, "P:{}-{}@{}(", left.start(), right.end(), op.start).unwrap();
                left.emit(out);
                out.push(',');
                right.emit(out);
                out.push(')');
            }
        }
    }
}
fn whitespace(b: u8) -> bool { matches!(b, b' ' | b'\r' | b'\n' | b'\t' | 12) }
fn lex(bytes: &[u8]) -> Vec<Token> {
    let mut tokens = Vec::new();
    let mut i = 0;
    while i < bytes.len() {
        let start = i;
        i += 1;
        let kind = match bytes[start] {
            b'#' => {
                while i < bytes.len() && !matches!(bytes[i], b'\r' | b'\n') { i += 1; }
                b'C'
            }
            c if whitespace(c) => {
                while i < bytes.len() && whitespace(bytes[i]) { i += 1; }
                b'W'
            }
            c if c.is_ascii_alphabetic() => {
                while i < bytes.len() && (bytes[i].is_ascii_alphanumeric() || bytes[i] == b'_') { i += 1; }
                b'A'
            }
            c @ (b'+' | b'(' | b')') => c,
            _ => b'X',
        };
        tokens.push(Token { kind, start, end: i });
    }
    tokens
}
#[derive(Default)]
struct Frame {
    opened: Option<Token>,
    value: Option<Tree>,
    pending: Option<Token>,
}
impl Frame {
    fn expects_factor(&self) -> bool { self.value.is_none() || self.pending.is_some() }
    fn reduce(&mut self, right: Tree) {
        self.value = Some(match (self.value.take(), self.pending.take()) {
            (None, None) => right,
            (Some(left), Some(op)) => Tree::Plus(Box::new(left), op, Box::new(right)),
            _ => unreachable!("frame must expect a factor"),
        });
    }
}
fn parse(tokens: &[Token], end: usize) -> Result<Tree, (&'static str, usize)> {
    if let Some(t) = tokens.get(64) { return Err(("limit", t.start)); }
    let mut frames = vec![Frame::default()];
    for &t in tokens {
        let frame = frames.last_mut().unwrap();
        match t.kind {
            b'A' if frame.expects_factor() => frame.reduce(Tree::Atom(t)),
            b'(' if frame.expects_factor() => frames.push(Frame { opened: Some(t), ..Frame::default() }),
            b'+' if !frame.expects_factor() => frame.pending = Some(t),
            b')' if !frame.expects_factor() && frames.len() > 1 => {
                let child = frames.pop().unwrap();
                let group = Tree::Group(child.opened.unwrap(), Box::new(child.value.unwrap()), t);
                frames.last_mut().unwrap().reduce(group);
            }
            _ => return Err(("unexpected", t.start)),
        }
    }
    if frames.len() != 1 || frames[0].expects_factor() { return Err(("incomplete", end)); }
    Ok(frames.pop().unwrap().value.unwrap())
}
fn inspect(bytes: &[u8]) -> String {
    let all = lex(bytes);
    let significant = all.iter().copied().filter(|t| !matches!(t.kind, b'W' | b'C')).collect::<Vec<_>>();
    let mut out = String::new();
    match parse(&significant, bytes.len()) {
        Ok(tree) => { out.push_str("ok:"); tree.emit(&mut out); }
        Err((kind, offset)) => write!(&mut out, "{kind}:{offset}").unwrap(),
    }
    out.push('|');
    for (i,t) in all.iter().enumerate() {
        if i > 0 { out.push(','); }
        write!(&mut out, "{}:{}-{}", t.kind as char, t.start, t.end).unwrap();
    }
    out
}
fn main() -> io::Result<()> {
    for path in env::args_os().skip(1) { println!("{}", inspect(&fs::read(path)?)); }
    Ok(())
}


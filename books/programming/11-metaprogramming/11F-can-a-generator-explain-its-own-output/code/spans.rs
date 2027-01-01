use std::{env, fs};

#[derive(Clone,Copy)]
struct Wrap { tag: u8, at: usize }

struct Source<'a> {
    body: &'a str,
    wraps: Vec<Wrap>,
    start: usize,
    end: usize,
    boundary: usize,
}

fn parse(s: &str) -> Result<Source<'_>, &'static str> {
    let b=s.as_bytes();
    let mut i=if b.first()==Some(&b'#') {b.iter().position(|&x|x==b'\n').ok_or("comment without newline")?+1} else {0};
    let mut wraps=Vec::new();
    let mut repeats=0;
    while b.get(i+1)==Some(&b'[') && (b.get(i)==Some(&b'W') || b.get(i)==Some(&b'D')) {
        wraps.push(Wrap{tag:b[i],at:i});
        if b[i]==b'D' {repeats+=1;}
        if wraps.len()>16 || repeats>2 {return Err("expansion bound");}
        i+=2;
    }
    let start=i;
    while b.get(i).is_some_and(|c| c.is_ascii_alphanumeric() || *c==b'_') {i+=1;}
    let end=i;
    if end==start || end-start>32 || b.len()-end!=wraps.len() || !b[end..].iter().all(|&x|x==b']') {
        return Err("invalid macro syntax");
    }
    Ok(Source{body:&s[start..end],wraps,start,end,boundary:b.len()})
}

struct Map {
    kind: &'static str,
    from: usize,
    to: usize,
    source_from: usize,
    source_to: usize,
    depth: usize,
}

#[derive(Default)]
struct Output { code: String, maps: Vec<Map> }
impl Output {
    fn push(&mut self, fragment:&str, kind:&'static str, input:(usize,usize), depth:usize) {
        let from=self.code.len();
        self.code.push_str(fragment);
        self.maps.push(Map{kind,from,to:self.code.len(),source_from:input.0,source_to:input.1,depth});
    }
}

fn expand(source:&Source<'_>, level:usize, out:&mut Output) {
    if let Some(wrapper)=source.wraps.get(level) {
        let origin=(wrapper.at,source.boundary-level);
        out.push(if wrapper.tag==b'W'{"wrap("}else{"dup("},"prefix",origin,level);
        expand(source,level+1,out);
        if wrapper.tag==b'D' {
            out.push(",","separator",origin,level);
            expand(source,level+1,out);
        }
        out.push(")","suffix",origin,level);
    } else {
        out.push(source.body,"copy",(source.start,source.end),level);
    }
}

fn main() -> Result<(),Box<dyn std::error::Error>> {
    let path=env::args().nth(1).ok_or("usage: spans FILE")?;
    let input=fs::read_to_string(path)?;
    let source=parse(&input)?;
    let mut out=Output::default();
    expand(&source,0,&mut out);
    println!("text\t{}",out.code);
    let chain=source.wraps.iter().map(|w|w.at.to_string()).collect::<Vec<_>>().join("+");
    println!("chain\t{chain}");
    for m in &out.maps {
        println!("map\t{}\t{}\t{}\t{}\t{}\t{}",m.kind,m.from,m.to,m.source_from,m.source_to,m.depth);
    }
    if source.body=="ERROR" {
        let outer=source.wraps.first().map(|w|w.at).unwrap_or(source.start);
        for m in out.maps.iter().filter(|m|m.kind=="copy") {
            println!("diag\t{}\t{}\t{}\t{}\t{}\t{}",m.from,m.to,m.source_from,m.source_to,outer,source.boundary);
        }
    }
    Ok(())
}

use std::{collections::BTreeMap, env, fs, process};

#[derive(Clone, Copy)]
enum Key { Public, Private }
impl Key {
    fn parse(value: &str) -> Option<Self> {
        match value { "public" => Some(Self::Public), "private" => Some(Self::Private), _ => None }
    }
    fn name(self) -> &'static str {
        match self { Self::Public => "public", Self::Private => "private" }
    }
    fn allows_public(self) -> bool { matches!(self, Self::Public) }
}

#[derive(Clone, Copy)]
struct Row { id: u32, public: u32, private: u32 }
impl Row {
    fn key(self, field: Key) -> u32 {
        match field { Key::Public => self.public, Key::Private => self.private }
    }
}
type Input = BTreeMap<(String, String), (Vec<Row>, Vec<Row>)>;

fn load(path: &str) -> Result<Input, String> {
    let file = fs::read_to_string(path).map_err(|_| "could not read fixture")?;
    let mut lines = file.lines();
    if lines.next() != Some("scenario,world,side,id,pub,priv") {
        return Err("unexpected fixture schema".into());
    }
    let mut tables = Input::new();
    for line in lines {
        let fields: Vec<_> = line.split(',').collect();
        let [scenario, world, side, id, public, private] = fields.as_slice() else {
            return Err("unexpected row shape".into());
        };
        if scenario.is_empty() || !scenario.bytes().all(|b| b.is_ascii_lowercase()) ||
            !matches!(*world, "a" | "b") || !matches!(*side, "l" | "r")
        {
            return Err("invalid fixture labels".into());
        }
        let nat = |v: &str| v.parse::<u32>().map_err(|_| "invalid field");
        let row = Row {id: nat(id)?, public: nat(public)?, private: nat(private)?};
        let pair = tables.entry((scenario.to_string(), world.to_string())).or_default();
        let rows = if *side == "l" { &mut pair.0 } else { &mut pair.1 };
        if rows.iter().any(|x| x.id == row.id) {
            return Err("duplicate input id".into());
        }
        rows.push(row);
    }
    Ok(tables)
}

fn audit(path: &str) -> Result<(), String> {
    println!("scenario,world,key,lhs,rhs");
    for ((scenario, world), (left, right)) in load(path)? {
        for label in [Key::Private, Key::Public] {
            let mut matches = Vec::new();
            for a in &left {
                for b in &right {
                    if a.key(label) == b.key(label) { matches.push((a.id, b.id)); }
                }
            }
            matches.sort_unstable();
            for (a, b) in matches {
                println!("{scenario},{world},{},{a},{b}", label.name());
            }
        }
    }
    Ok(())
}

fn main() {
    let args: Vec<String> = env::args().skip(1).collect();
    let result = match args.as_slice() {
        [cmd, path] if cmd == "audit" => audit(path),
        [cmd, name] if cmd == "policy" => {
            if let Some(key) = Key::parse(name) {
                println!("{}", if key.allows_public() { "allow" } else { "deny" });
                Ok(())
            } else { Err("unknown key".into()) }
        }
        _ => Err("expected audit PATH or policy public/private".into()),
    };
    if let Err(error) = result {
        eprintln!("{error}");
        process::exit(2);
    }
}

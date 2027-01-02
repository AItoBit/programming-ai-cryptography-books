use std::io::{self, Read};

const LIMIT: usize = 4096;
struct Port(u16);
struct Workers(u8);
struct Config {
    port: Port,
    workers: Workers,
    label_present: bool,
}

#[derive(Clone, Copy)]
enum Fault { Size, Encoding, Syntax, Unknown, Duplicate, Port, Workers, Label, Io }
impl Fault {
    fn code(self) -> &'static str {
        match self {
            Self::Size => "too-large", Self::Encoding => "encoding", Self::Syntax => "bad-line",
            Self::Unknown => "unknown-key", Self::Duplicate => "duplicate",
            Self::Port => "port", Self::Workers => "workers", Self::Label => "label", Self::Io => "io",
        }
    }
}

fn number(raw: &str, low: u16, high: u16, fault: Fault) -> Result<u16, Fault> {
    if raw.is_empty() || raw.len() > 5 || !raw.bytes().all(|b| b.is_ascii_digit()) {
        return Err(fault);
    }
    let parsed = raw.parse::<u16>().map_err(|_| fault)?;
    if !(low..=high).contains(&parsed) {
        return Err(fault);
    }
    Ok(parsed)
}

fn parse(bytes: &[u8]) -> Result<Config, Fault> {
    if bytes.len() > LIMIT { return Err(Fault::Size); }
    let text = std::str::from_utf8(bytes).map_err(|_| Fault::Encoding)?;
    let mut config = Config { port: Port(8080), workers: Workers(4), label_present: false };
    let mut seen = 0;
    for line in text.split('\n') {
        if line.contains('\r') { return Err(Fault::Syntax); }
        if line.is_empty() || line.starts_with('#') { continue; }
        let (key, value) = line.split_once('=').ok_or(Fault::Syntax)?;
        let bit = match key {
            "PORT" => 1, "WORKERS" => 2, "LABEL" => 4, _ => return Err(Fault::Unknown),
        };
        if seen & bit != 0 { return Err(Fault::Duplicate); }
        seen |= bit;
        match bit {
            1 => config.port = Port(number(value, 1024, 65535, Fault::Port)?),
            2 => config.workers = Workers(number(value, 1, 32, Fault::Workers)? as u8),
            _ => {
                if value.is_empty() || value.len() > 32 ||
                    !value.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-')
                {
                    return Err(Fault::Label);
                }
                config.label_present = true;
            }
        }
    }
    Ok(config)
}

fn read_config() -> Result<Config, Fault> {
    let mut bytes = Vec::new();
    io::stdin().take((LIMIT + 1) as u64).read_to_end(&mut bytes).map_err(|_| Fault::Io)?;
    parse(&bytes)
}

fn main() {
    match read_config() {
        Ok(v) => println!("port={} workers={} label_present={}", v.port.0, v.workers.0, v.label_present),
        Err(fault) => {
            eprintln!("ERR {}", fault.code());
            std::process::exit(2);
        }
    }
}

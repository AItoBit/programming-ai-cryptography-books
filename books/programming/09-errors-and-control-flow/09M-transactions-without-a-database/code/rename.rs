use std::collections::HashSet;
use std::fs::{self, OpenOptions};
use std::io::{self, Write};
use std::path::Path;

type Plan = Vec<(String, String)>;
type Result<T> = std::result::Result<T, Box<dyn std::error::Error>>;
const JOURNAL: &str = ".rename-journal";
const STAGE: &str = ".rename-stage";

fn parse(text: &str) -> Result<Plan> {
    let mut names = HashSet::new();
    let mut plan = Vec::new();
    for line in text.lines() {
        let (source, target) = line.split_once(',').ok_or("expected source,target")?;
        for name in [source, target] {
            if name.len() > 64
                || !name.as_bytes().first().is_some_and(u8::is_ascii_alphanumeric)
                || !name.bytes().all(|b| b.is_ascii_alphanumeric() || b".-_".contains(&b))
                || !names.insert(name)
            {
                return Err("invalid or reused name".into());
            }
        }
        plan.push((source.into(), target.into()));
        if plan.len() > 128 { return Err("plan too large".into()); }
    }
    if plan.is_empty() { return Err("empty plan".into()); }
    Ok(plan)
}

fn regular(path: &Path) -> Result<bool> {
    match fs::symlink_metadata(path) {
        Ok(metadata) if metadata.file_type().is_file() => Ok(true),
        Ok(_) => Err(format!("not a regular file: {}", path.display()).into()),
        Err(e) if e.kind() == io::ErrorKind::NotFound => Ok(false),
        Err(e) => Err(e.into()),
    }
}

fn decide(root: &Path, plan: &Plan, start: bool) -> Result<Vec<bool>> {
    plan.iter().map(|(from,to)| {
        match (regular(&root.join(from))?, regular(&root.join(to))?) {
            (true,false) => Ok(true),
            (false,true) if !start => Ok(false),
            _ => Err(format!("invalid pair state: {from},{to}").into()),
        }
    }).collect()
}

fn apply(root: &Path, plan: &Plan, stop: Option<usize>) -> Result<bool> {
    let actions = decide(root,plan,false)?;
    let mut renamed = 0;
    if stop == Some(0) { return Ok(false); }
    for ((from,to), move_needed) in plan.iter().zip(actions) {
        if move_needed {
            fs::rename(root.join(from), root.join(to))?;
            renamed += 1;
            if stop == Some(renamed) { return Ok(false); }
        }
    }
    fs::remove_file(root.join(JOURNAL))?;
    Ok(true)
}

fn run(args: &[String]) -> Result<bool> {
    let [command, directory, tail @ ..] = args else {
        return Err("usage: rename start ROOT PLAN [STOP] | rename resume ROOT".into());
    };
    let root = Path::new(directory);
    if !fs::symlink_metadata(root)?.is_dir() { return Err("root must be a real directory".into()); }
    let journal_path = root.join(JOURNAL);
    let temp_path = root.join(STAGE);
    match (command.as_str(),tail) {
        ("start",[file]) | ("start",[file,_]) => {
            let stop = tail.get(1).map(|x| x.parse::<usize>()).transpose()?;
            if regular(&journal_path)? || regular(&temp_path)? { return Err("existing journal or staging file".into()); }
            let input = fs::read_to_string(file)?;
            let plan = parse(&input)?;
            if stop.is_some_and(|k| k > plan.len()) { return Err("stop outside plan".into()); }
            decide(root,&plan,true)?;
            {
                let mut stage = OpenOptions::new().write(true).create_new(true).open(&temp_path)?;
                stage.write_all(input.as_bytes())?;
                stage.sync_all()?;
            }
            fs::rename(temp_path,&journal_path)?;
            apply(root,&plan,stop)
        }
        ("resume",[]) => {
            if regular(&temp_path)? { return Err("unpublished staging journal requires inspection".into()); }
            if !regular(&journal_path)? { return Ok(true); }
            apply(root,&parse(&fs::read_to_string(&journal_path)?)?,None)
        }
        _ => Err("usage: rename start ROOT PLAN [STOP] | rename resume ROOT".into()),
    }
}

fn main() {
    let args: Vec<_> = std::env::args().skip(1).collect();
    match run(&args) {
        Ok(true) => println!("complete"),
        Ok(false) => { eprintln!("injected process stop"); std::process::exit(75); }
        Err(error) => { eprintln!("{error}"); std::process::exit(1); }
    }
}

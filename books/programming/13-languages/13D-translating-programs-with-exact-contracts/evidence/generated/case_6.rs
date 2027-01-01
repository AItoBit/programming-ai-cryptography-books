fn fail() -> ! { eprintln!("contract error"); std::process::exit(65); }
fn w(n:i64) -> i64 { if !(-1_000_000..=1_000_000).contains(&n) { fail() } n }
fn main() {
    let args:Vec<_> = std::env::args().collect();
    if args.len() != 2 { fail() }
    let token = &args[1];
    let digits = token.strip_prefix('-').unwrap_or(token);
    if digits.is_empty() || !digits.bytes().all(|x| x.is_ascii_digit()) { fail() }
    let _x = w(token.parse::<i64>().unwrap_or_else(|_| fail()));
    let x = _x;
    let _ = x;
    println!("{}", w((w((-8i64) * (x))) + (w((x) - (4i64)))));
}

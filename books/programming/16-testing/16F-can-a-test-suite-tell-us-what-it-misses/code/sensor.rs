use std::io::{self, BufRead};

fn normalize(x: i32) -> (&'static str, i32) {
    match x {
        -120..=-100 => ("low", -100),
        -99..=-1 => ("negative", x),
        0 => ("zero", 0),
        1..=9 => ("small", 2 * x),
        10..=99 => ("middle", x + 10),
        100..=120 => ("high", 120),
        _ => unreachable!("caller validates the domain"),
    }
}

fn held_out(x: i32) -> [i32; 4] {
    let (region, value) = normalize(x);
    [
        value + i32::from(region == "low"),
        value - i32::from(region == "high"),
        value + i32::from(x == 5),
        value - i32::from(x == 42),
    ]
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let mode = std::env::args().nth(1).ok_or("expected baseline or holdout")?;
    if mode != "baseline" && mode != "holdout" {
        return Err("expected baseline or holdout".into());
    }
    for line in io::stdin().lock().lines() {
        let x: i32 = line?.parse()?;
        if !(-120..=120).contains(&x) {
            return Err("reading outside -120 to 120".into());
        }
        let (region, value) = normalize(x);
        if mode == "holdout" {
            let [a, b, c, d] = held_out(x);
            println!("{x},{region},{value},{a},{b},{c},{d}");
        } else {
            println!("{x},{region},{value}");
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn endpoints_and_singleton() {
        assert_eq!(normalize(-100), ("low", -100));
        assert_eq!(normalize(-99), ("negative", -99));
        assert_eq!(normalize(0), ("zero", 0));
        assert_eq!(normalize(99), ("middle", 109));
        assert_eq!(normalize(100), ("high", 120));
    }

    #[test]
    fn exact_witnesses() {
        assert_eq!(held_out(-100), [-99, -100, -100, -100]);
        assert_eq!(held_out(100), [120, 119, 120, 120]);
        assert_eq!(held_out(5), [10, 10, 11, 10]);
        assert_eq!(held_out(42), [52, 52, 52, 51]);
    }
}

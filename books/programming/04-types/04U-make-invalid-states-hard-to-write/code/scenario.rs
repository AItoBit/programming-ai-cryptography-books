use lending::{Available, Error};

fn code(error: Error) -> &'static str {
    match error {
        Error::BeforeActivity => "before",
        Error::Overdue => "overdue",
        Error::CalendarOverflow => "overflow",
    }
}
fn scenario(day: u32, renewal: Option<u32>, returned: u32) -> String {
    let fresh = match Available::new(19).checkout(day) {
        Ok(loan) => loan,
        Err((_, error)) => return code(error).into(),
    };
    let result = match renewal {
        Some(when) => match fresh.renew(when) {
            Ok(loan) => { let d = loan.due(); loan.give_back(returned).map(|(_, r)| (d, r)).map_err(|(_, e)| e) }
            Err((_, error)) => return code(error).into(),
        },
        None => {
            let d = fresh.due();
            fresh.give_back(returned).map(|(_, r)| (d, r)).map_err(|(_, e)| e)
        }
    };
    result.map_or_else(|e| code(e).into(), |(d, r)| format!("ok:{d}:{}:{}", r.days_late, r.id))
}
fn main() {
    let file = std::env::args().nth(1).expect("fixture path");
    let input = std::fs::read_to_string(file).unwrap();
    for line in input.lines().skip(1) {
        let v = line.split(',').collect::<Vec<_>>();
        let actual = scenario(v[1].parse().unwrap(), v[2].parse().ok(), v[3].parse().unwrap());
        assert_eq!(actual, v[4], "fixture {}", v[0]);
        println!("{},{}", v[0], actual);
    }
    let loan = Available::new(8).checkout(10).ok().unwrap();
    let (loan, error) = match loan.renew(25) {
        Ok(_) => panic!("overdue renewal succeeded"),
        Err(e) => e,
    };
    assert_eq!(error, Error::Overdue);
    assert_eq!(loan.give_back(25).ok().unwrap().1.days_late, 1);
    println!("Failed renewal still allows return of the original loan.");
}


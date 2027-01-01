use lending::Available;
fn main() {
    let first = Available::new(1).checkout(0).ok().unwrap();
    let renewed = first.renew(1).ok().unwrap();
    let _ = renewed.renew(2);
}

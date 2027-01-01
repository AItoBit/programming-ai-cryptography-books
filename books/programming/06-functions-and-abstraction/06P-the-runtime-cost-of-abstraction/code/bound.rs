fn main() {
    let worst = 2_000_000_u64 * (3 * 4095 + 1);
    assert_eq!(worst, 24_572_000_000);
    assert!(u32::try_from(worst).is_err());
    println!("{worst}");
}

include!(concat!(env!("OUT_DIR"), "/stamp.rs"));

pub fn core_name() -> &'static str {
    rs_core::NAME
}

#[cfg(feature = "extra")]
pub fn extra_name() -> &'static str {
    rs_extra::NAME
}

#[test]
fn generated_literal() {
    assert_eq!(STAMP, 23);
    assert_eq!(core_name(), "rs-core");
    #[cfg(feature = "extra")]
    assert_eq!(extra_name(), "rs-extra");
}

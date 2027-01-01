use verified_receipt::{Verifier, VerifyError};

struct Vector {
    key: Vec<u8>,
    message: Vec<u8>,
    signature: Vec<u8>,
}

fn decode(s: &str) -> Vec<u8> {
    assert!(s.is_ascii() && s.len() % 2 == 0);
    (0..s.len())
        .step_by(2)
        .map(|i| u8::from_str_radix(&s[i..i + 2], 16).expect("valid fixture hex"))
        .collect()
}

fn vectors() -> Vec<Vector> {
    include_str!("../../data/rfc8032.tsv")
        .lines()
        .skip(1)
        .map(|line| {
            let cols: Vec<_> = line.split('\t').collect();
            assert_eq!(cols.len(), 4);
            Vector {
                key: decode(cols[1]),
                message: decode(cols[2]),
                signature: decode(cols[3]),
            }
        })
        .collect()
}

#[test]
fn official_vectors_bind_original_slice_key_and_signature() {
    assert_eq!(vectors().len(), 2);
    for row in vectors() {
        let verifier = Verifier::from_bytes(&row.key).unwrap();
        let accepted = verifier.verify(&row.message, &row.signature).unwrap();
        assert!(std::ptr::eq(accepted.bytes(), row.message.as_slice()));
        assert!(std::ptr::eq(
            accepted.signature().as_slice(),
            row.signature.as_slice()
        ));
        assert_eq!(accepted.public_key().as_slice(), row.key);
    }
}

#[test]
fn mismatched_bytes_and_key_are_rejected() {
    let rows = vectors();
    let sample = &rows[1];
    let proper = Verifier::from_bytes(&sample.key).unwrap();
    let other = Verifier::from_bytes(&rows[0].key).unwrap();
    assert_eq!(
        proper.verify(b"R", &sample.signature).err(),
        Some(VerifyError::Rejected)
    );
    assert_eq!(
        other.verify(&sample.message, &sample.signature).err(),
        Some(VerifyError::Rejected)
    );
    let receipt = proper.verify(&sample.message, &sample.signature).unwrap();
    assert_eq!(receipt.bytes_for(&other), None);
    let same_key = Verifier::from_bytes(&sample.key).unwrap();
    assert_eq!(receipt.bytes_for(&same_key), Some(b"r".as_slice()));
}

#[test]
fn malformed_api_inputs_have_no_receipt() {
    let row = &vectors()[1];
    assert_eq!(
        Verifier::from_bytes(&row.key[..31]).err(),
        Some(VerifyError::InvalidPublicKey)
    );
    let mut weak = [0; 32];
    weak[0] = 1;
    assert_eq!(
        Verifier::from_bytes(&weak).err(),
        Some(VerifyError::InvalidPublicKey)
    );
    let key = Verifier::from_bytes(&row.key).unwrap();
    let mut long = row.signature.clone();
    long.push(0);
    for sig in [&row.signature[..63], long.as_slice(), &[]] {
        assert_eq!(
            key.verify(&row.message, sig).err(),
            Some(VerifyError::InvalidSignatureLength)
        );
    }
    let mut changed = row.signature.clone();
    changed[0] ^= 1;
    assert_eq!(
        key.verify(&row.message, &changed).err(),
        Some(VerifyError::Rejected)
    );
}

#[test]
fn cli_reads_exact_files_and_fails_closed() {
    use std::{fs, process::Command, time::SystemTime};
    let unique = SystemTime::now()
        .duration_since(SystemTime::UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    let path = std::env::temp_dir().join(format!("receipt-test-{}-{unique}", std::process::id()));
    fs::create_dir(&path).unwrap();

    let rows = vectors();
    let short = &rows[1].signature[..63];
    let cases: [(&[u8], &[u8], &[u8], i32, &str); 6] = [
        (
            &rows[0].key,
            &rows[0].message,
            &rows[0].signature,
            0,
            "verified 0 exact message byte(s)",
        ),
        (
            &rows[1].key,
            &rows[1].message,
            &rows[1].signature,
            0,
            "verified 1 exact message byte(s)",
        ),
        (
            &rows[1].key,
            b"R",
            &rows[1].signature,
            1,
            "signature verification failed",
        ),
        (
            &rows[0].key,
            &rows[1].message,
            &rows[1].signature,
            1,
            "signature verification failed",
        ),
        (
            &rows[1].key,
            &rows[1].message,
            short,
            1,
            "expected a 64-byte Ed25519 signature",
        ),
        (
            &rows[1].key[..31],
            &rows[1].message,
            &rows[1].signature,
            1,
            "invalid Ed25519 public key",
        ),
    ];
    let results: Vec<_> = cases
        .iter()
        .map(|(key, message, signature, _, _)| {
            fs::write(path.join("key"), key).unwrap();
            fs::write(path.join("message"), message).unwrap();
            fs::write(path.join("signature"), signature).unwrap();
            Command::new(env!("CARGO_BIN_EXE_verified-receipt"))
                .current_dir(&path)
                .args(["key", "message", "signature"])
                .output()
                .unwrap()
        })
        .collect();
    fs::remove_dir_all(path).unwrap();
    for ((_, _, _, status, expected), result) in cases.into_iter().zip(results) {
        assert_eq!(result.status.code(), Some(status));
        if status == 0 {
            assert!(result.stderr.is_empty());
            assert_eq!(String::from_utf8(result.stdout).unwrap().trim(), expected);
        } else {
            assert!(result.stdout.is_empty());
            assert_eq!(String::from_utf8(result.stderr).unwrap().trim(), expected);
        }
    }
}

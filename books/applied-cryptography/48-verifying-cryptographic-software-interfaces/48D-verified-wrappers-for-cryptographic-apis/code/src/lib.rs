//! A verification receipt borrowing the public key, signature and exact input.
//! The caller configures the trusted key. Cryptographic checks use ed25519-dalek.
#![forbid(unsafe_code)]

use ed25519_dalek::{Signature, VerifyingKey};
use std::fmt;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum VerifyError {
    InvalidPublicKey,
    InvalidSignatureLength,
    Rejected,
}

impl fmt::Display for VerifyError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(match self {
            Self::InvalidPublicKey => "invalid Ed25519 public key",
            Self::InvalidSignatureLength => "expected a 64-byte Ed25519 signature",
            Self::Rejected => "signature verification failed",
        })
    }
}

impl std::error::Error for VerifyError {}

/// The configured Ed25519 public key, fixed for the verifier's lifetime.
pub struct Verifier {
    key: VerifyingKey,
}

/// Evidence that the library accepted this tuple of inputs.
///
/// Only [`Verifier::verify`] constructs this value.
///
/// ```compile_fail,E0451
/// use verified_receipt::{Receipt, Verifier};
/// fn fabricate<'a>(key: &'a Verifier, sig: &'a [u8; 64]) -> Receipt<'a, 'a> {
///     Receipt { issuer: key, bytes: b"unchecked", signature: sig }
/// }
/// ```
///
/// The message cannot be mutated while the receipt is being used.
///
/// ```compile_fail,E0502
/// use verified_receipt::Verifier;
/// fn change(key: &Verifier, sig: &[u8; 64]) {
///     let mut message = vec![1];
///     let receipt = key.verify(&message, sig).unwrap();
///     message[0] = 2;
///     assert_eq!(receipt.bytes(), &[2]);
/// }
/// ```
///
/// The configured verifier must outlive every use of the receipt.
///
/// ```compile_fail,E0515
/// use verified_receipt::{Receipt, Verifier};
/// fn leave_scope<'a>(key: &[u8; 32], msg: &'a [u8], sig: &'a [u8; 64]) -> Receipt<'a, 'a> {
///     let local = Verifier::from_bytes(key).unwrap();
///     local.verify(msg, sig).unwrap()
/// }
/// ```
#[must_use]
pub struct Receipt<'key, 'data> {
    issuer: &'key Verifier,
    bytes: &'data [u8],
    signature: &'data [u8; 64],
}

impl Verifier {
    pub fn from_bytes(input: &[u8]) -> Result<Self, VerifyError> {
        let encoded = input
            .try_into()
            .map_err(|_| VerifyError::InvalidPublicKey)?;
        let key = VerifyingKey::from_bytes(encoded).map_err(|_| VerifyError::InvalidPublicKey)?;
        if key.is_weak() {
            return Err(VerifyError::InvalidPublicKey);
        }
        Ok(Self { key })
    }

    pub fn public_key(&self) -> &[u8; 32] {
        self.key.as_bytes()
    }

    /// Check the original byte slice using the pinned library's strict operation.
    pub fn verify<'key, 'data>(
        &'key self,
        bytes: &'data [u8],
        signature: &'data [u8],
    ) -> Result<Receipt<'key, 'data>, VerifyError> {
        let raw: &[u8; 64] = signature
            .try_into()
            .map_err(|_| VerifyError::InvalidSignatureLength)?;
        self.key
            .verify_strict(bytes, &Signature::from_bytes(raw))
            .map_err(|_| VerifyError::Rejected)?;
        Ok(Receipt {
            issuer: self,
            bytes,
            signature: raw,
        })
    }
}

impl<'key, 'data> Receipt<'key, 'data> {
    pub fn bytes(&self) -> &'data [u8] {
        self.bytes
    }

    pub fn signature(&self) -> &'data [u8; 64] {
        self.signature
    }

    pub fn public_key(&self) -> &'key [u8; 32] {
        self.issuer.public_key()
    }

    /// Recheck a downstream principal policy by comparing public key encodings.
    pub fn bytes_for(&self, required: &Verifier) -> Option<&'data [u8]> {
        (self.public_key() == required.public_key()).then_some(self.bytes)
    }
}

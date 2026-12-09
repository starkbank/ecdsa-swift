# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/)
and this project adheres to the following versioning pattern:

Given a version number MAJOR.MINOR.PATCH, increment:

- MAJOR version when **breaking changes** are introduced;
- MINOR version when **backwards compatible changes** are introduced;
- PATCH version when backwards compatible bug **fixes** are implemented.


## [Unreleased]
### Changed
- **BREAKING** (release as 3.0.0): `Hash.digest(_:)` takes and returns `Data` instead of `NSData`, and `Hash` conformances must provide `digestLength`
- **BREAKING**: `getCurveByOid(_:)` renamed to `getByOid(_:)`
- **BREAKING**: `Signature.toString()` and `Signature.fromString(string:)` removed; use `toDer()`/`fromDer(_:)` or `toBase64()`/`fromBase64(_:)`
- `Ecdsa.sign` returns low-S signatures built from hedged RFC 6979 nonces, so signing the same message twice gives different signatures
- A secp384r1 curve registered by the caller now signs and verifies with SHA-384 when no hash is given; pass SHA-256 explicitly to keep the previous default
### Added
- `Sha512` hash, compressed public keys, `Signature.recoveryId` with optional recovery byte in DER and base64, `p256` alias and `curveAdd(_:)` for custom curves
- secp384r1 (P-384) curve, signing and verifying with SHA-384 by default
### Security
- public key on-curve validation during verification and hash truncation for digests longer than the curve order

## [2.0.1] - 2026-11-11
### Fixed
- random integer generation filling only part of the buffer, which weakened private keys and signature nonces
- unchecked SecRandomCopyBytes status, which could produce predictable private keys and signature nonces

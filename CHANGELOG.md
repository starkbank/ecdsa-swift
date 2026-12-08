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
- **BREAKING**: custom `Hash` conformers must implement `hmac(key:message:)`; RFC 6979 nonces use it instead of a SHA-256/SHA-512 switch
- **BREAKING**: `getCurveByOid(_:)` renamed to `getByOid(_:)`; it registers the built-in curves on first use
- **Migration**: `toPem()` output now starts and ends with a `\n`
- **Migration**: verification truncates digests longer than the curve order, so 2.x signatures made with a custom hash longer than 256 bits no longer verify
- `Benchmark` moved out of the library into the `starkbank-ecdsa-benchmark` executable target (run with `swift run -c release starkbank-ecdsa-benchmark`); the `benchmark` product was removed
- `curveAdd(_:)` and `CurveFp.init` document that only prime-order (cofactor 1) curves are supported; the curve registry is lock-protected
- **BREAKING**: `Signature.toString()` and `Signature.fromString(string:)` removed; use `toDer()`/`fromDer(_:)` or `toBase64()`/`fromBase64(_:)`
- `Ecdsa.sign` returns low-S signatures built from hedged RFC 6979 nonces, so signing the same message twice gives different signatures
- A secp384r1 curve registered by the caller now signs and verifies with SHA-384 when no hash is given; pass SHA-256 explicitly to keep the previous default
### Added
- `Sha512` hash, compressed public keys, `Signature.recoveryId` with optional recovery byte in DER and base64, `p256` alias and `curveAdd(_:)` for custom curves
- secp384r1 (P-384) curve, signing and verifying with SHA-384 by default
### Security
- public key on-curve validation during verification and hash truncation for digests longer than the curve order
- `PublicKey.fromCompressed` validates length, hexadecimal, x < P and on-curve, and square roots of non-residues are rejected instead of looping
- malformed base64, hexadecimal, DER and recovery bytes throw `parserError` instead of crashing

## [2.0.1] - 2026-11-11
### Fixed
- random integer generation filling only part of the buffer, which weakened private keys and signature nonces
- unchecked SecRandomCopyBytes status, which could produce predictable private keys and signature nonces

---
title: "Blood post-quantum binary signing proof of concept"
source: "User-approved additive Blood/OpenSSL implementation request"
references:
  - "_bmad-output/spec-blood-skeleton-installer.md"
  - "_bmad-output/spec-blood-skeleton-installer-result.md"
---

## Intent & Invariants

Add an opt-in Blood CLI proof of concept that signs and verifies a built binary with NIST ML-DSA-65 through OpenSSL 3.5 or later. This supplements the current shell installer and does not change ordinary builds.

- INV-1: The normal `blood build` task and installer semantics remain unchanged except for the approved move of executable Blood modules under `src/`; signing remains opt-in.
- INV-2: Verification checks the exact artifact and detached signature against an explicitly supplied public key. A neighboring public key is not trusted automatically.
- INV-3: The Blood signer never generates, copies, logs, or stores private keys. Documentation may use OpenSSL to create disposable development keys outside the repository; production key management is out of scope.
- INV-4: Missing tools, unsupported ML-DSA, invalid inputs, and failed signing or verification never report success; failed signing leaves no signature that can be mistaken for a fresh valid output.

Out of scope: production key custody, key distribution/rotation/revocation, secure-release provenance, native Blood ML-DSA, and changing the default binary/build output path.

Must not change: `blood build`, package naming/rendering, fresh-project Git behavior, and exclusion of BMad files and the optional signing module from downstream installs. The approved `src/` layout change is intentional.

## Requirements

- REQ-01 WHEN the user invokes the signing command with an existing binary, an external private-key file, and an output path, the Blood program shall ask OpenSSL 3.5 or later to create a detached ML-DSA-65 signature for the binary.
- REQ-02 IF the binary or private key is absent or unreadable, OpenSSL is missing or lacks ML-DSA-65, or signing fails, THEN the Blood program shall exit non-zero and shall not leave a signature that appears to be a successful result.
- REQ-03 WHEN the user invokes verification with a binary, its detached signature, and an explicitly supplied public-key file, the Blood program shall report success only when OpenSSL verifies that exact binary/signature pair with that public key.
- REQ-04 IF the binary is modified, the signature is malformed or modified, the public key is wrong, or any verification input is absent or unreadable, THEN the Blood program shall exit non-zero and shall not report successful verification.
- REQ-05 WHEN the user runs the existing ordinary build or installer, THEN the project shall not invoke signing or verification; the installer shall place the application module at `src/main.blood` and keep the signer out of installed projects.
- REQ-06 WHEN the user follows the PoC documentation, THEN the documentation shall identify the OpenSSL/ML-DSA-65 prerequisites, key generation/export and invocation steps for `src/pq_signing.blood`, explicit public-key trust input, disposable-test-key guidance, and non-production limitations.
- REQ-07 WHEN the user builds the opt-in PoC test image from `.devcontainer-pq/`, THEN that image shall provide OpenSSL 3.5.10 built from the official release archive after SHA-256 verification and advertise ML-DSA-65, while the default Dev Container remains unchanged.

## Verification

- Add `tests/test-pq-signing.sh` as a real integration test using `src/pq_signing.blood` and OpenSSL 3.5.10 with disposable temporary keys and binaries. Verify a successful sign/verify round trip, unchanged input binary, wrong-key rejection, binary tampering rejection, malformed/truncated signature rejection, missing-input and unavailable-provider failures, and cleanup/no stale signature after failed signing.
- Build the opt-in image with `docker build -f .devcontainer-pq/Dockerfile -t bloodline-dev-skeleton-pq .devcontainer-pq/`; verify `openssl version` reports 3.5.10 and `openssl list -signature-algorithms` includes ML-DSA-65. Run the test inside that image so the tested Blood compiler/runtime matches the project environment.
- Confirm `.devcontainer/devcontainer.json` and the installer’s allowlist do not include the opt-in PQ image or signer source.
- Run `blood test` and `blood build` through the Dev Container; confirm the default build remains opt-in and unchanged.
- Run the existing `bash tests/test-install.sh` to verify the installer still excludes BMad and signing implementation files.
- Review output files and captured diagnostics for private-key or passphrase leakage; tests use synthetic disposable keys only.
- These checks establish only behavior for the tested image/provider. They do not establish production key custody, trust distribution, cryptographic audit, side-channel resistance, or release provenance.

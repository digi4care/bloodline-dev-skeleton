---
title: "Blood ML-DSA-65 signing PoC"
ticket: ""
source: "_bmad-output/spec-blood-pq-signing-poc.md"
status: built
interactive: true
review: "medium"
baseline_revision: "17e77f1bf356edb6d807acef5ca54627a4787b63"
---

## Verification & AC Proof

| ID | Implementation | Executed Test / Command | Observed Result |
|---|---|---|---|
| REQ-01 | `src/bin/pq_signing.blood`; `tests/test-pq-signing.sh` | `docker run --rm -v "$PWD:/workspace" -w /workspace bloodline-dev-skeleton-pq bash tests/test-pq-signing.sh` | PASS; signs the built binary, emits a 3,309-byte detached ML-DSA-65 signature, and verifies with the explicitly supplied public key. |
| REQ-02 | `src/bin/pq_signing.blood`; `tests/test-pq-signing.sh` | Same integration test | PASS; refuses to overwrite existing signatures, including one created while OpenSSL runs, leaves no signature after failed signing, and preserves the binary. |
| REQ-03 | `src/bin/pq_signing.blood`; `tests/test-pq-signing.sh` | Same integration test | PASS; rejects altered input, wrong key, truncated signature, and missing input/signature/public-key paths. |
| REQ-04 | `src/bin/pq_signing.blood`; `tests/test-pq-signing.sh` | Same integration test | PASS; rejects unavailable provider and invalid private-key material without exposing key contents. |
| REQ-05 | `scripts/install.sh`; `tests/test-install.sh`; default `.devcontainer/devcontainer.json` | `bash -n scripts/install.sh tests/test-install.sh tests/test-pq-signing.sh && bash tests/test-install.sh` | PASS; installer retains its rendering and repository behavior, places the app source at `src/main.blood`, and omits the signer, PoC docs, and opt-in PQ container. |
| REQ-06 | `PQ-SIGNING-POC.md` | Medium independent review | PASS; docs state prerequisites, usage, explicit trust input, disposable-key guidance, and non-production limits. |
| REQ-07 | `.devcontainer-pq/Dockerfile` | `docker build --tag bloodline-dev-skeleton-pq -f .devcontainer-pq/Dockerfile .devcontainer-pq` | PASS; verified the pinned OpenSSL 3.5.10 release SHA-256, built the image, and confirmed ML-DSA-65 availability. |

Additional checks: `blood build` passed in the opt-in image. `blood test` was run and exited 2 because this repository has no matching Blood unit tests (`listed=0 picked=0`); the CLI integration test above is the focused behavior coverage. The installer shell syntax check and fixture test passed after the final edits.

## Review

Medium independent two-pass review covered the signer, integration tests, PoC docs, image build, installer boundary, default Dev Container, source-layout migration, README, and specs. The prior POC spec retains its original source path as historical evidence; the current layout spec and this result record the relocated `src/bin/pq_signing.blood`.

---
title: "Blood skeleton installer"
ticket: ""
source: "_bmad-output/spec-blood-skeleton-installer.md"
status: built
interactive: true
review: "medium"
baseline_revision: "45c46b3097cf0bbf904a9a1ba9b3e50a06456e4b"
---

## Verification & AC Proof

| ID | Implementation (file:line) | Executed Test / Command | Observed Result |
|---|---|---|---|
| INV-1 | `scripts/install.sh:63-82` | `bash tests/test-install.sh` | PASS; copies the allowlist and omits BMad state, `AGENTS.md`, and installer source. |
| INV-2 | `scripts/install.sh:22-30` | `bash tests/test-install.sh` | PASS; non-empty target remains unchanged. |
| INV-3 | `scripts/install.sh:99-102` | `bash tests/test-install.sh` | PASS; creates an uncommitted `main` repository with no source remote. |
| REQ-01 | `scripts/install.sh:63-82` | `bash tests/test-install.sh` | PASS; only the declared skeleton paths are copied. |
| REQ-02 | `scripts/install.sh:22-30` | `bash tests/test-install.sh` | PASS; non-empty target is rejected before copying. |
| REQ-03 | `scripts/install.sh:43-58,89-102` | `bash tests/test-install.sh` | PASS; default, explicit, and reserved-keyword names render consistently; `blood run` succeeds for the keyword project in the opt-in image. |
| REQ-04 | `scripts/install.sh:43-44` | `bash tests/test-install.sh` | PASS; omitted name derives from target directory. |
| REQ-05 | `scripts/install.sh:32-41,99-102` | `bash tests/test-install.sh` | PASS; initializes a fresh repository when needed and preserves an existing target repository branch. |
| REQ-06 | `scripts/install.sh:63-77` | `bash tests/test-install.sh` | PASS; fetch and source-validation failures leave empty targets unchanged. |
| REQ-07 | `scripts/install.sh:32-40` | `bash tests/test-install.sh` | PASS; nested repository target is rejected without creating files or `.git`. |

Additional checks: `bash -n scripts/install.sh tests/test-install.sh` passed. The local fixture suite passed after the final code edit. A live run of the local installer fetched the public `main` skeleton and installed a clean target successfully. The README's raw-GitHub installer URL is **NOT VERIFIED** because this feature branch has not been pushed or merged.

## Review

Medium independent review covered the installer, tests, README, templates, and applicable project guidance. The reviewer found one P3 coverage gap for `REQ-07`; the nested-repository refusal test was added, and the full installer behavior test passed again. No other findings were reported.

## Source-layout follow-up

Baseline for this follow-up: `17e77f1bf356edb6d807acef5ca54627a4787b63`.

- `REQ-08` / `INV-4`: executable modules now live under `src/`; `package.blood` remains the root package manifest.
- Verification: `bash -n scripts/install.sh tests/test-install.sh tests/test-pq-signing.sh && bash tests/test-install.sh` passed. The fixture confirms the installer renders `src/main.blood`, omits `src/bin/pq_signing.blood`, and preserves package and project-name rendering.
- Verification: in the opt-in image, `blood build` passed and `blood run` printed `hello, world`; `tests/test-pq-signing.sh` passed using `src/bin/pq_signing.blood`.
- `blood test` still exits 2 because there are no matching Blood unit tests (`listed=0 picked=0`); the CLI integration test provides focused behavior coverage.
- Medium independent two-pass review of this follow-up found no actionable findings. It confirmed the installer copies only `src/main.blood`, keeps the manifest at root, and excludes the POC signer.

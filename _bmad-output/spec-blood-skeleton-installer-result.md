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
| REQ-03 | `scripts/install.sh:43-52,83-96` | `bash tests/test-install.sh` | PASS; default and explicit names render consistently. |
| REQ-04 | `scripts/install.sh:43-44` | `bash tests/test-install.sh` | PASS; omitted name derives from target directory. |
| REQ-05 | `scripts/install.sh:32-41,99-102` | `bash tests/test-install.sh` | PASS; initializes a fresh repository when needed and preserves an existing target repository branch. |
| REQ-06 | `scripts/install.sh:63-77` | `bash tests/test-install.sh` | PASS; fetch and source-validation failures leave empty targets unchanged. |
| REQ-07 | `scripts/install.sh:32-40` | `bash tests/test-install.sh` | PASS; nested repository target is rejected without creating files or `.git`. |

Additional checks: `bash -n scripts/install.sh tests/test-install.sh` passed. The local fixture suite passed after the final code edit. A live run of the local installer fetched the public `main` skeleton and installed a clean target successfully. The README's raw-GitHub installer URL is **NOT VERIFIED** because this feature branch has not been pushed or merged.

## Review

Medium independent review covered the installer, tests, README, templates, and applicable project guidance. The reviewer found one P3 coverage gap for `REQ-07`; the nested-repository refusal test was added, and the full installer behavior test passed again. No other findings were reported.

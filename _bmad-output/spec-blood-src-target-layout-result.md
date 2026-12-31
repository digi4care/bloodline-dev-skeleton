---
title: "Blood source and target layout"
ticket: ""
source: "_bmad-output/spec-blood-src-target-layout.md"
status: built
interactive: false
review: "medium"
baseline_revision: "17e77f1bf356edb6d807acef5ca54627a4787b63"
---

## Verification & AC Proof

| ID | Implementation (file:line) | Executed Test / Command | Observed Result |
|---|---|---|---|
| REQ-01 | `src/main.blood:1`; `src/bin/pq_signing.blood:33-83` | Container smoke command below | PASS; package entry runs and nested signing CLI passes its integration test. |
| REQ-02 | `.zed/tasks.json:3-5`; `README.md:73` | Container smoke command below | PASS; debug binary builds and runs at `target/debug/bloodline`. |
| REQ-03 | `.zed/tasks.json:7-9`; `README.md:74` | Container smoke command below | PASS; release binary builds and runs at `target/release/bloodline`. |
| REQ-04 | `.gitignore:2`; `tests/test-install.sh:68` | `bash -n scripts/install.sh tests/test-install.sh tests/test-pq-signing.sh && bash tests/test-install.sh && jq empty .zed/tasks.json` | PASS; target output is ignored in installed projects, shell tests pass, and task JSON parses. |
| REQ-05 | `scripts/install.sh:70-95`; `tests/test-install.sh:37-79` | Same installer command above | PASS; installer renders `src/main.blood` and omits `src/bin/`, while preserving package-name rendering. |
| REQ-06 | `README.md:73-75`; `PQ-SIGNING-POC.md:28-36`; `tests/test-pq-signing.sh:47-95` | Container smoke command below | PASS; package entry and nested signer invocation work with the documented paths. |

Container smoke command:

```bash
docker run --rm -v "$PWD:/workspace" -w /workspace bloodline-dev-skeleton-pq sh -lc 'blood run && blood build --dev -o target/debug/bloodline && test -x target/debug/bloodline && target/debug/bloodline && blood build --release -o target/release/bloodline && test -x target/release/bloodline && target/release/bloodline && bash tests/test-pq-signing.sh'
```

A separate clean-project smoke check confirmed that `blood run` plus explicit debug/release builds left no root `bloodline` binary and wrote executables only under `target/`. `blood build --help` confirmed the supported `-o OUT` option.

## Review

Medium independent two-pass review found no code or installer defects. It identified stale signer paths in older POC artifacts. The current result records now use `src/bin/pq_signing.blood`. The earlier `_bmad-output/spec-blood-pq-signing-poc.md` remains an immutable historical spec from the previous task; its old `src/pq_signing.blood` location describes that prior state. This follow-up spec is authoritative for the current layout.

Ruling: keep the primary entry at `src/main.blood` and put the separate POC CLI in `src/bin/`, matching Rust's conventional entry/additional-binary layout without inventing app submodules that do not yet exist. Use explicit Blood `-o` paths because the compiler does not provide a package-manifest output-directory setting.

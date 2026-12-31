---
title: "Blood source and target layout"
ticket: ""
source: "User request to organize Blood sources into subdirectories and use a Rust-style target directory"
status: ready-for-dev
interactive: false
review: "medium"
baseline_revision: "17e77f1bf356edb6d807acef5ca54627a4787b63"
---

## Intent & Invariants

Organize executable Blood sources and build outputs so the repository root contains project configuration rather than compiled artifacts, while preserving the package entry and installer semantics.

- INV-1: `package.blood` stays at the repository root as the package manifest; `bloodline.main` remains the default entry.
- INV-2: The primary application entry stays at `src/main.blood`; the optional standalone signer lives under `src/bin/` as a separate executable.
- INV-3: The recommended debug and release builds write binaries under ignored `target/debug/` and `target/release/` paths, never to the repository root.
- INV-4: Downstream installs contain only the application source; the optional signer and its POC container remain excluded.

## Requirements

- REQ-01 WHEN a developer inspects executable Blood code, THEN the application entry shall be `src/main.blood` and the optional signer shall be `src/bin/pq_signing.blood`.
- REQ-02 WHEN the developer uses the documented debug build task, THEN Blood shall write `bloodline` to `target/debug/bloodline`.
- REQ-03 WHEN the developer uses the documented release build command, THEN Blood shall write `bloodline` to `target/release/bloodline`.
- REQ-04 WHEN Git evaluates generated artifacts, THEN the whole `target/` directory shall be ignored.
- REQ-05 WHEN the installer creates a project, THEN it shall retain root `package.blood`, render `src/main.blood`, and exclude `src/bin/pq_signing.blood`.
- REQ-06 WHEN the developer runs the package or the signing POC, THEN the documented commands shall resolve the package entry and the nested standalone script respectively.

## Verification

- Build and run the package entry, then build debug and release outputs to their exact target paths and execute the debug binary.
- Run the ML-DSA-65 integration test against `src/bin/pq_signing.blood` in the opt-in container.
- Run installer shell syntax and behavior tests; assert `src/main.blood` is rendered, signer source is omitted, and `target/` is ignored.
- Validate `.zed/tasks.json` and review all source/build/installer references for stale paths.

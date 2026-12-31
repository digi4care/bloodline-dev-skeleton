---
title: Install the Blood development skeleton
source: User request to install this public skeleton into empty Blood-project directories
references: []
---

## Intent & Invariants

Provide a simple installer that populates an empty project directory from the public canonical skeleton while leaving the source repository's BMad state and Git history behind.

- INV-1: The installer copies only the Blood, Zed, Dev Container, README, and ignore files needed by a downstream project.
- INV-2: The installer never overwrites existing destination content.
- INV-3: The destination receives a fresh Git repository, not the skeleton source history.
- INV-4: Executable Blood source modules live under `src/`; the root `package.blood` remains the package manifest.

Out of scope: changing the skeleton's Blood build output task; adding BMad files to installed projects; committing the installed project automatically.

Must not change: the source project's existing package behavior and public repository visibility.

## Requirements

- REQ-01 WHEN the installer runs in an empty directory, it shall fetch the canonical public skeleton and copy `.devcontainer/`, `.zed/`, `.gitignore`, `README.md`, `src/main.blood`, and root `package.blood` only.
- REQ-02 WHEN the destination contains any non-Git entry, the installer shall stop before writing files and explain that the target must be empty.
- REQ-03 WHEN the user supplies a project name, the installer shall normalize it to a valid lowercase Blood package/namespace identifier, prefix reserved Blood keywords with `blood_`, and render the package name, entry point, namespace, container name, and root-binary ignore entry consistently.
- REQ-04 WHEN the user omits a project name, the installer shall derive it from the destination directory name.
- REQ-05 WHEN the destination is not already its own Git repository, the installer shall initialize a fresh `main` branch after copying; it shall not copy source repository Git history.
- REQ-06 WHEN the source fetch or validation fails, the installer shall stop with a non-zero status and leave the destination unchanged.
- REQ-07 WHEN the destination is inside another Git repository but is not its root, the installer shall refuse to initialize a nested repository.
- REQ-08 WHEN the canonical skeleton is built or installed, executable Blood modules shall reside under `src/`, while `package.blood` remains at the repository root as the package manifest.

## Verification

- Run shell behavior tests against a local fixture repository: successful install, default/custom/reserved-keyword name rendering, compile/run the generated reserved-keyword project when Blood is available, absence of `_bmad/`, `_bmad-output/`, and `AGENTS.md`, non-empty-target refusal, and fetch failure without destination writes.
- Verify the created destination has a fresh `main` branch and no source remote/history.
- Verify the installed project has `src/main.blood`, keeps `package.blood` at the root, and excludes the optional signing module from `src/`.
- Check the installer with `bash -n`; run `git check-ignore` against the generated root binary name and `build/`.

# Blood + Zed devcontainer skeleton

Minimal development environment for the [Blood](https://github.com/anomalyco/blood) programming language in Zed using a Dev Container.

## Contents

- `.devcontainer/devcontainer.json` — uses the image `ghcr.io/jzebedee/blood-devcontainer/image:latest` and runs `blood --version` after the container is created.
- `.zed/settings.json` — Zed configuration (bash terminal and notes on Blood LSP and file types).
- `.zed/tasks.json` — project tasks for building, running, testing, and checking the version.
- `src/main.blood` — application entry point; additional standalone programs belong in `src/bin/`.
- `package.blood` — root-level Blood package manifest (`Package { ... }`), not an application source module.
- `scripts/install.sh` — installs the allowlisted skeleton into an empty project directory.

## Installing into an empty project directory

From the empty directory where the new project should live, download and run the installer:

```bash
(
  set -e
  installer="$(mktemp)"
  trap 'rm -f "$installer"' EXIT
  curl -fsSL https://raw.githubusercontent.com/digi4care/bloodline-dev-skeleton/main/scripts/install.sh -o "$installer"
  bash "$installer" my_blood_project
)
```

Pass an optional project name; omit the final argument to derive it from the directory name. The installer normalizes the name and updates the Blood package, namespace, Dev Container name, and `.gitignore`. Reserved Blood keywords are prefixed with `blood_` so the generated namespace remains valid. It refuses non-empty directories, copies only the skeleton files, leaves BMad state and source Git history behind, and initializes a fresh `main` branch when needed without committing anything.

Requirements: Bash, Git, and `curl`.
## Prerequisites

- Docker must be running locally.
- Zed with Dev Container support.

## Opening in Zed

1. Open the command palette in Zed.
2. Choose **Project: Open Remote → Dev Container** (or search for `Open Remote` / `Dev Container`).
3. Select this project directory. Zed builds/starts the container based on `.devcontainer/devcontainer.json` and opens the project inside it.

By default, the Project Panel (right dock) and integrated Terminal (bottom dock) start open automatically. This is configured in `.zed/settings.json` via `project_panel` (`dock: "right"`, `starts_open: true`) and `terminal` (`dock: "bottom"`, `starts_open: true`).

### Devcontainer config changes are not reloaded automatically

Zed does not automatically reload changes to `.devcontainer/devcontainer.json` or rebuild the container on its own. After making a change, manually remove the existing container and then reopen the project:

```bash
docker ps   # find the container name for this project
docker rm -f <name>
```

Then reopen it in Zed via **Project: Open Remote → Dev Container**.

## Blood extension in Zed

`.devcontainer/devcontainer.json` specifies `customizations.zed.extensions: ["blood"]`. Whether the extension is available through the extension registry may vary. After opening the project, check that syntax highlighting for `.blood` is active.

If installation from the registry does not work, install the official dev extension locally:

1. Clone https://github.com/anomalyco/blood (the extension is located in `editors/zed/`). Do this somewhere Zed can access; install the dev extension from inside the container if you need it within the remote environment.
2. Open the command palette in Zed and choose **zed: install dev extension**.
3. Select the `editors/zed` directory from the clone.

See also the official editor documentation: https://github.com/anomalyco/blood/blob/dev/editors/README.md

## Running tasks

Open the command palette and choose **`task: spawn`** to run the tasks from `.zed/tasks.json`. The tasks run in the project root:

| Task label       | Command                   |
| ---------------- | ------------------------- |
| `Blood: build`         | `blood build --dev -o target/debug/bloodline`       |
| `Blood: build release` | `blood build --release -o target/release/bloodline` |
| `Blood: run`           | `blood run`                                          |
| `Blood: test`    | `blood test`              |
| `Blood: version` | `blood --version`         |

You can also run tasks directly in the Zed terminal (using the configured Bash shell).

## Known limitations and points of attention

- **Manifest is `package.blood`:** Blood uses `package.blood` with `Package { ... }`, not `blood.toml`. No `target` field has been established for this manifest; choose a target (for example native or WASM) via the CLI options of `blood` rather than an undocumented manifest field. See https://github.com/anomalyco/blood/blob/dev/docs/guide/packages.md
- **File extensions `.blood` and `.bld`:** The official Zed extension natively supports `*.blood` and associates it with the Blood grammar and syntax highlighting. Through `file_types` in `.zed/settings.json`, this project locally maps both `.blood` and `.bld` to Blood; `.bld` is therefore a local alias of this project and not native extension support from the official extension.
- **LSP not yet wired up in Zed:** The Blood binary does include a language server (`blood lsp`), but the current official Zed extension only provides syntax highlighting and language configuration; LSP support for Zed is on the roadmap. `.zed/settings.json` therefore deliberately does not configure a non-working LSP command.

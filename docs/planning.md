# Planning — DevEnv

> Updated: 2026-04-22
> Active branch: `feature/MAPP-DevContainer`

---

## Criticity Scale

| Level  | Definition                                                                           |
| ------ | ------------------------------------------------------------------------------------ |
| **C0** | Breaks the build / direct security risk / core functionality completely inoperative  |
| **C1** | Breaks expected behavior / blocks other users / reproducibility compromised          |
| **C2** | Potential silent bug / violation of a relevant principle / inconsistent data         |
| **C3** | Convention violation / misleading output / cosmetic with comprehension impact        |
| **C4** | Negligible — no functional impact, purely aesthetic                                  |

## Item Status

| Status          | Meaning                                                                              |
| --------------- | ------------------------------------------------------------------------------------ |
| `Open`          | Identified, not yet started                                                          |
| `In Progress`   | Currently being worked on                                                            |
| `Done`          | Implemented and verified                                                             |
| `Cancelled`     | Viability check failed — kept for traceability; includes justification in notes      |

---

## Current State

The project is in active refinement. The core structure is implemented and functional. Pending changes on the current branch include improvements to `Dockerfile`, `devcontainer.json`, `post-create.sh`, `init-environment.sh`, and `README.md`, plus the completion of dotfile migration to chezmoi.

### Completed

- [x] Dev Container base structure (Dockerfile + devcontainer.json)
- [x] Dual IDE support: VS Code and IntelliJ IDEA
- [x] Java (SDKMan), Python (PyEnv + Poetry), and Node.js (NVM) installation
- [x] Shell: Zsh + Oh-My-Zsh + Powerlevel10k + plugins
- [x] Persistence via named Docker volume (`DevEnv-dev-home`)
- [x] Read-only bind mounts for install and SSH files
- [x] Opt-in feature flags for runtimes (`INSTALL_NODE_LTS`, `INSTALL_PYTHON_VERSION`)
- [x] Graceful degradation in `post-create.sh`
- [x] Rootless Podman support (`--userns=keep-id`)
- [x] Dotfile migration to external chezmoi repository
- [x] `.editorconfig` with per-file-type rules

---

## Backlog

### P1 — Fix Now

| ID    | Criticity | File                 | Description                                                                                                                                                            | Status |
| ----- | --------- | -------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| DT-05 | **C0**    | `Dockerfile`         | Font Meslo requires a manual file — build fails for any new user; replace `COPY` with `curl` download from GitHub Releases                                             | Done   |
| DT-02 | **C1**    | `post-create.sh`     | chezmoi repository URL hardcoded — blocks any other user; parametrize via `CHEZMOI_REPO` env var in `devcontainer.json`                                                | Done   |
| DT-06 | **C1**    | `devcontainer.json`  | `--userns=keep-id` active with contradictory comment — comment should be improved, and documentation should mention when someone is using Docker                       | Done   |
| DT-22 | **C1**    | `README.md`          | Wrong Java version stated ("8 and 11" — actual is 25)                                                                                                                  | Done   |
| DT-23 | **C1**    | `README.md`          | Wrong customization instructions ("uncomment lines" — actual mechanism is env vars)                                                                                    | Done   |

### P2 — Fix Soon

| ID    | Criticity | File                  | Description                                                                                                                                 | Status |
| ----- | --------- | --------------------- | ------------------------------------------------------------------------------------------------------------------------------------------- | ------ |
| DT-04 | **C1**    | `devcontainer.json`   | `/home/ubuntu/` hardcoded — replaced with `${containerEnv:HOME}` in remoteEnv and VS Code settings; mount paths need manual update          | Done   |
| DT-11 | **C1**    | `devcontainer.json`   | `docker-in-docker` feature uses `"version": "latest"` — violates pinned version convention                                                  | Done   |
| DT-08 | **C2**    | `Dockerfile`          | `pyenv` cloned without `--depth=1` — only exception to the convention; increases image size unnecessarily                                   | Done   |
| DT-09 | **C2**    | `Dockerfile`          | Two `.m2` directories created (`~/.m2` and `~/Dev/.m2`) — only `~/Dev/.m2` should be used, as mentioned in `settings.xml`                   | Done   |
| DT-12 | **C2**    | `devcontainer.json`   | `redhat.telemetry.enabled: true` — telemetry enabled by default without explicit consent                                                    | Done   |
| DT-15 | **C2**    | `post-create.sh`      | `set -eo pipefail` missing `-u` flag — unset variables do not cause errors; `init-environment.sh` already uses `-euo pipefail` correctly    | Done   |
| DT-21 | **C2**    | `init-environment.sh` | `pip upgrade` may target the system Python instead of PyEnv's managed version                                                               | Done   |
| DT-07 | **C2**    | `README.md`           | Directory structure section references deleted files (`.zshrc`, `.p10k.zsh`, `aliases.sh`, etc.)                                            | Done   |
| DT-24 | **C2**    | `README.md`           | `<repository-url>` placeholder never replaced — clone instructions do not work                                                              | Done   |

### P3 — Fix Later

| ID    | Criticity | File                  | Description                                                                                                                        | Status |
| ----- | --------- | --------------------- | ---------------------------------------------------------------------------------------------------------------------------------- | ------ |
| DT-10 | **C3**    | `Dockerfile`          | Duplicate step numbering — two "Step 3" comments (1Password block + directory structure)                                           | Done   |
| DT-13 | **C3**    | `devcontainer.json`   | Port 1521 (Oracle DB) has no entry in `portsAttributes` — no label or forward behavior defined                                     | Done   |
| DT-16 | **C3**    | `post-create.sh`      | 1Password CLI check always produces a warning — `op` is never installed; permanent noise that may mask real errors                 | Done   |
| DT-17 | **C3**    | `post-create.sh`      | Setup summary always prints "1Password CLI" as installed — never true with current config                                          | Done   |
| DT-18 | **C3**    | `post-create.sh`      | Welcome message references wrong path (`install/script-files/init-environment.sh`) — script lives at `~/.local/bin/`               | Done   |
| DT-19 | **C3**    | `init-environment.sh` | Uses raw `echo` instead of `log_info` / `log_warning` functions — inconsistent output                                              | Done   |
| DT-20 | **C3**    | `init-environment.sh` | Tab indentation — violates `.editorconfig` (`indent_style = space`, `indent_size = 2`)                                             | Done   |
| DT-25 | **C3**    | `Dockerfile`          | No documented policy for updating pinned versions (Java, Maven, Gradle) — add comment stating who updates them and at what cadence | Done   |

### P4 — Backlog

| ID    | Criticity | File                                                       | Description                                                                                                                                                                         | Status    |
| ----- | --------- | ---------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------- |
| DT-01 | **C1**    | `devcontainer.json`                                        | `--privileged` without capability restrictions — cancelled: `docker-in-docker` requires `--privileged`; `SYS_ADMIN` alone insufficient (dind also needs `NET_ADMIN`, `MKNOD`, etc.) | Cancelled |
| DT-03 | **C4**    | `.editorconfig`                                            | `end_of_line = crlf` as default may produce spurious diffs when editing files inside the Linux container                                                                            | Done      |
| —     | —         | `.github/`                                                 | No CI/CD pipeline — add a GitHub Actions workflow to validate `docker build` on push                                                                                                | Done      |
| —     | —         | `install/tools/`                                           | Payara has no install logic — add `INSTALL_PAYARA=true` opt-in flag to `init-environment.sh` following the existing pattern                                                         | Done      |
| DT-26 | **C2**    | `Dockerfile`                                               | Add pyenv-doctor and pyenv-update plugins to pyenv installation (Step 5)                                                                                                            | Done      |
| DT-27 | **C2**    | `devcontainer.json`                                        | Remove JetBrains/IntelliJ block from `customizations` — project is VS Code only                                                                                                     | Done      |
| DT-28 | **C2**    | `Dockerfile`                                               | Remove Step 10 (JetBrains `/.jbdevcontainer` directory) — no longer needed                                                                                                          | Done      |
| DT-29 | **C1**    | `Dockerfile` / `init-environment.sh` / `devcontainer.json` | Move Java/Maven/Gradle installation from Dockerfile (build time) to `init-environment.sh` (post-create); declare versions in `remoteEnv`                                            | Done      |
| DT-30 | **C2**    | `devcontainer.json`                                        | Declare `INSTALL_PYTHON_VERSION` in `remoteEnv` — eliminates need to set env var manually before each rebuild                                                                       | Done      |
| DT-31 | **C2**    | `init-environment.sh`                                      | Extend Node.js logic to support: `INSTALL_NODE_LTS=true` (latest LTS), `INSTALL_NODE_LTS=<codename>` (specific LTS), or `INSTALL_NODE_VERSION=<version>` (exact version)            | Done      |
| DT-32 | **C2**    | `post-create.sh`                                           | Remove Java/Maven checks from section 1 (not installed by Dockerfile); add section 6 to verify all runtimes after `init-environment.sh` runs                                        | Done      |
| DT-33 | **C0**    | `Dockerfile`                                               | Fix stale `pyenv-update` plugin repository URL that breaks anonymous devcontainer builds under Podman/Docker                                                                        | Done      |
| DT-34 | **C1**    | `init-environment.sh`                                      | Improve runtime installation diagnostics: persist detailed logs, surface failed command/exit code, and continue remaining installs instead of aborting on first failure             | Done      |

---

## References

- [Architecture Analysis](architecture-analysis.md)
- [Dev Container Spec](https://containers.dev/)
- [SDKMan](https://sdkman.io/)
- [PyEnv](https://github.com/pyenv/pyenv)
- [Poetry](https://python-poetry.org/)
- [NVM](https://github.com/nvm-sh/nvm)
- [chezmoi](https://www.chezmoi.io/)
- [chezmoi-dotfiles](https://github.com/nonatorw/chezmoi-dotfiles)

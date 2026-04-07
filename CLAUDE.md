# DevEnv — Main Instructions

## Objective

Implement and maintain a Linux DevContainer for software development in Java, Python, and Node.js. This solution is primarily used on Windows via Visual Studio Code but must be compatible with other platforms, given its Docker-based nature.

---

## Reference Documentation

| Document                                               | Purpose                                       | Update when                                         |
| ------------------------------------------------------ | --------------------------------------------- | --------------------------------------------------- |
| [Architecture Analysis](docs/architecture-analysis.md) | Design decisions, patterns, technical debt    | Architecture changes or new debt identified         |
| [Planning](docs/planning.md)                           | Prioritized backlog and current project state | Task completed, new task added, or priority changes |

> Always read both documents before starting any task.

---

## Architecture: Phase Separation

The project divides initialization into three phases with distinct responsibilities. **Never mix logic between them.**

| Phase          | File                                       | Responsibility                                                    |
| -------------- | ------------------------------------------ | ----------------------------------------------------------------- |
| Build time     | `.devcontainer/Dockerfile`                 | System packages, SDK managers, shell, tools                       |
| Post-create    | `.devcontainer/post-create.sh`             | Validation, SSH setup, dotfiles via chezmoi, welcome message      |
| Runtime opt-in | `install/script-files/init-environment.sh` | Node.js and Python version installation via environment variables |

---

## Mandatory Conventions

### Shell Scripts

- Always start with `set -eo pipefail`
- Non-critical operations (chezmoi, init-environment.sh) must use graceful degradation — never abort the setup
- Use log functions (`log_info`, `log_warning`, `log_error`) to standardize output

### Dockerfile

- Java, Maven, and Gradle versions are **always explicitly pinned** — never use `latest` or version ranges
- APT cache cleanup in a single layer: `apt-get clean && apt-get autoremove -y && rm -rf /var/lib/apt/lists/*`
- All `git clone` commands use `--depth=1`

### devcontainer.json

- Editor settings are defined per language (`[java]`, `[python]`, `[shellscript]`)
- `tabSize: 2`, `insertSpaces: true` as global defaults

---

## Code Quality Standards

### Clean Code (applied to shell scripts and Dockerfiles)

- Functions must do one thing only — extract logic into named functions rather than inline blocks
- Function names must express intent: `install_java`, `validate_tools`, `copy_ssh_files`
- No magic strings — define constants or use environment variables with clear names
- Maximum function length: ~20 lines; extract if longer

### SOLID Principles (as applied to scripts)

- **SRP:** Each script has one purpose; each function has one responsibility
- **OCP:** Extend behavior via environment variable flags, not by modifying existing logic
- **DIP:** Scripts depend on abstractions (env vars, commands on PATH) not on hardcoded paths

---

## Commit Conventions

Format: `[N] Short imperative description`

Where `N` is the sequential commit number on the current feature branch.

```text
[7] Parametrize chezmoi repository URL via environment variable
[8] Fix --userns=keep-id inconsistency in devcontainer.json
```

- Message body is optional — use it for non-obvious decisions
- No period at the end of the subject line
- Keep subject line under 72 characters

---

## Implementation Workflow

Before writing any code for a backlog item:

1. **Verify viability** — confirm the change is technically feasible given the current project constraints (Docker/Podman compatibility, volume layout, dual IDE support)
2. **If viable** — proceed with implementation following the TDD cycle where applicable
3. **If not viable** — mark the item as `Cancelled` in `planning.md` with a short justification; do not remove it from the backlog

Cancelled items remain visible in the backlog as a record of decisions made.

---

## Definition of Done

A task is considered complete when all of the following are true:

- [ ] Viability verified before implementation
- [ ] Code follows the conventions in this document
- [ ] No hardcoded paths or values that should be parameterized
- [ ] Graceful degradation applied to non-critical operations
- [ ] `planning.md` updated (task status updated, backlog adjusted)
- [ ] `README.md` updated if architecture or file structure changed
- [ ] Manual smoke test passed: container builds and post-create runs without errors

---

## Ubiquitous Language

| Term                     | Definition                                                                                         |
| ------------------------ | -------------------------------------------------------------------------------------------------- |
| **Rebuild**              | Destroying and recreating the container from the image (post-create runs again)                    |
| **Opt-in**               | Feature disabled by default; enabled by setting an environment variable to `true`                  |
| **Graceful degradation** | Non-critical operation failure is caught, logged as warning, and execution continues               |
| **Pinned version**       | An explicit, immutable version string (e.g., `25.0.2.crac-zulu`) — never a range or alias          |
| **Dotfiles**             | Personal shell configuration files (`.zshrc`, `.p10k.zsh`, aliases) managed externally via chezmoi |
| **Dev home volume**      | The named Docker volume `DevEnv-dev-home` that persists `~/Dev` across rebuilds                    |

---

## What to Avoid

- **Do not hardcode `/home/ubuntu/`** — use the `USERNAME` build arg or environment variables
- **Do not commit personal dotfiles** (`.zshrc`, `.p10k.zsh`, aliases, functions) — they live in the external chezmoi repository
- **Do not install opt-in runtimes in the Dockerfile** — Node.js LTS and Python versions belong in `init-environment.sh`
- **Do not add binary files to the repository** — `Meslo.zip` and `payara5.zip` are user-provided

---

## Important Context

- The project supports **VS Code and IntelliJ IDEA** simultaneously — changes must not break either
- Must work with **Docker and rootless Podman**
- Personal dotfiles are managed externally via chezmoi (`github.com/nonatorw/chezmoi-dotfiles`)
- The Docker volume `DevEnv-dev-home` persists `~/Dev` between rebuilds — manually installed SDKs survive

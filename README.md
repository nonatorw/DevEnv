# DevEnv: A Functional Dev Environment based on Dev Containers

![SDKMan](https://img.shields.io/badge/SDKMan!-232F3E?logo=sdkman&logoColor=white)
![Java](https://img.shields.io/badge/Java-%23ED8B00.svg?logo=openjdk&logoColor=white)
![Maven](https://img.shields.io/badge/Maven-C71A36?logo=apachemaven&logoColor=white)
![PyEnv](https://img.shields.io/badge/PyEnv-232F3E?logo=python&logoColor=white)
![Python](https://img.shields.io/badge/Python-3670A0?&logo=python&logoColor=ffdd54)
![NVM](https://img.shields.io/badge/NVM-232F3E?&logo=node.js&logoColor=white)
![NodeJS](https://img.shields.io/badge/Node.js-6DA55F?&logo=node.js&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-%230db7ed.svg?&logo=docker&logoColor=white)
![Podman](https://img.shields.io/badge/Podman-892CA0?&logo=podman&logoColor=white)
![VS Code](https://img.shields.io/badge/VSCode-0078d7.svg?&logo=vscodium&logoColor=white)
![IntelliJ IDEA](https://img.shields.io/badge/IntelliJIDEA-000000.svg?&logo=intellij-idea&logoColor=white)
![Poetry](https://img.shields.io/badge/Poetry-60A5FA?&logo=poetry&logoColor=white)
![Zsh](https://img.shields.io/badge/Zsh%20+%20OMZ%20+%20Powerlevel10k-%23D0C6E8.svg?&logo=zsh&logoColor=black)

-------------------------

DevEnv is a containerized development environment designed to provide a consistent and reproducible workspace for Java, Python, and Node.js development. It leverages the Dev Container specification to ensure seamless integration with VS Code and IntelliJ IDEA.

## Features

- **Java 25:** Pre-installed via SDKMan (with Maven and Gradle).
- **Node.js:** NVM installed — opt-in version installation via environment variables.
- **Python:** PyEnv + Poetry installed — opt-in version installation via environment variables.
- **Shell:** Zsh with Oh My Zsh, Powerlevel10k theme, and productivity plugins.
- **Dotfiles:** Personal configuration managed externally via [chezmoi](https://www.chezmoi.io/).
- **Persistence:** Named Docker volume (`DevEnv-dev-home`) keeps `~/Dev` across rebuilds.

## Prerequisites

- [Docker](https://www.docker.com/) or [Podman](https://podman.io/) installed on your host machine.
- [VS Code](https://code.visualstudio.com/) with the "Dev Containers" extension OR [IntelliJ IDEA](https://www.jetbrains.com/idea/).

> **Podman users:** `--userns=keep-id` is active in `devcontainer.json`. Remove it if using standard Docker.

## Getting Started

### Installation

1. Clone this repository:

   ```bash
   git clone https://github.com/nonatorw/DevEnv.git
   cd DevEnv
   ```

2. Open the folder in VS Code:

   ```bash
   code .
   ```

3. When prompted, click **"Reopen in Container"**.

### Directory Structure

```text
./
├── .devcontainer/
│   ├── devcontainer.json
│   ├── Dockerfile
│   └── post-create.sh
├── docs/
│   ├── architecture-analysis.md
│   └── planning.md
├── install/
│   ├── fonts/
│   │   └── README.md
│   ├── script-files/
│   │   └── init-environment.sh
│   ├── ssh-files/
│   │   └── config.example
│   └── tools/
│       └── README.md
├── .editorconfig
├── .gitattributes
├── .gitignore
├── CLAUDE.md
├── LICENSE
└── README.md
```

### Customizing the Environment

To install specific versions of Node.js or Python, set the corresponding environment variables in `devcontainer.json` under `remoteEnv` and rebuild the container:

```json
"remoteEnv": {
  "INSTALL_NODE_LTS": "true",
  "INSTALL_PYTHON_VERSION": "3.12.4"
}
```

To use your own dotfiles repository, set `CHEZMOI_REPO`:

```json
"remoteEnv": {
  "CHEZMOI_REPO": "https://github.com/your-username/chezmoi-dotfiles"
}
```

### SSH Keys

Place your SSH files in `install/ssh-files/`. They are bind-mounted read-only into the container and copied to `~/.ssh/` during post-create with the correct permissions. See `install/ssh-files/config.example` for reference.

## License

This project is licensed under the Apache License 2.0 - see the LICENSE file for details.

## Authoring

This project follows the Dev Container Specification.

- **Metadata:** Defined in `.devcontainer/devcontainer.json`.
- **Lifecycle:** Uses `postCreateCommand` for environment setup.
- **User Permissions:** Configured for rootless execution (Podman compatible).

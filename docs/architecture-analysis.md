# Análise de Engenharia de Software e Arquitetura — DevEnv

> Documento produzido em 2026-04-07 com base na revisão completa dos arquivos do projeto.

---

## 1. Visão Geral da Arquitetura

O DevEnv é um **ambiente de desenvolvimento containerizado** baseado na especificação [Dev Container](https://containers.dev/). Seu objetivo é entregar um workspace consistente, reproduzível e portátil para desenvolvimento em Java, Python e Node.js, com integração nativa a VS Code e IntelliJ IDEA.

### Diagrama de camadas

```text
┌─────────────────────────────────────────────────────────────────┐
│                         HOST MACHINE                            │
│                  (Windows / macOS / Linux)                      │
│                                                                 │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │                        IDE (VS Code)                     │   │
│  │                  Dev Container Extension                 │   │
│  └──────────────────────────┬───────────────────────────────┘   │
│                             │ Dev Container spec                │
│  ┌──────────────────────────▼───────────────────────────────┐   │
│  │                    Docker / Podman                       │   │
│  │                                                          │   │
│  │  ┌─────────────────────────────────────────────────────┐ │   │
│  │  │              CONTAINER (ubuntu:24.04)               │ │   │
│  │  │                                                     │ │   │
│  │  │  ┌──────────────┐  ┌──────────────┐  ┌──────────┐   │ │   │
│  │  │  │  Java Stack  │  │ Python Stack │  │  Node.js │   │ │   │
│  │  │  │  SDKMan      │  │ PyEnv+Poetry │  │  Stack   │   │ │   │
│  │  │  │  Java 25     │  │              │  │  NVM     │   │ │   │
│  │  │  │  Maven 3.9   │  │              │  │          │   │ │   │
│  │  │  │  Gradle 9.4  │  │              │  │          │   │ │   │
│  │  │  └──────────────┘  └──────────────┘  └──────────┘   │ │   │
│  │  │                                                     │ │   │
│  │  │  ┌───────────────────────────────────────────────┐  │ │   │
│  │  │  │  Shell: Zsh + Oh-My-Zsh + Powerlevel10k       │  │ │   │
│  │  │  │  Plugins: autosuggestions, syntax-highlight,  │  │ │   │
│  │  │  │           history-search, completions, bat, z │  │ │   │
│  │  │  └───────────────────────────────────────────────┘  │ │   │
│  │  │                                                     │ │   │
│  │  │  ┌──────────────────┐  ┌────────────────────────┐   │ │   │
│  │  │  │  chezmoi         │  │  Docker-in-Docker      │   │ │   │
│  │  │  │  (dotfiles mgr)  │  │  (Moby feature)        │   │ │   │
│  │  │  └──────────────────┘  └────────────────────────┘   │ │   │
│  │  └─────────────────────────────────────────────────────┘ │   │
│  │                                                          │   │
│  │  Volume: DevEnv-dev-home ──────────► ~/Dev (persisted)   │   │
│  └──────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

---

## 2. Separação de Responsabilidades por Ciclo de Vida

O projeto divide a inicialização do ambiente em **três fases distintas**, cada uma com propósito e escopo bem definidos:

```text
BUILD TIME                  POST-CREATE TIME             RUNTIME (on-demand)
──────────────              ────────────────────         ───────────────────
Dockerfile                  post-create.sh               init-environment.sh
                                                          (chamado por post-create)

- Pacotes APT               - Verificação de managers    - Instala Java + Maven + Gradle
- Usuário e sudo            - Execução de init-env.sh    - Instala versão Node.js
- Estrutura de diretórios   - Cópia de arquivos SSH      - Instala versão Python
- SDKMan, PyEnv, NVM        - Aplicação de dotfiles      - Atualiza pip
- Poetry, chezmoi             via chezmoi                - Instala Payara (opt-in)
- Oh-My-Zsh + p10k          - Verificação de runtimes
- Plugins Zsh               - Mensagem de boas-vindas
```

**Consequência arquitetural:** O rebuild da imagem (Dockerfile) não destrói configurações pessoais, pois dotfiles e versões de runtime vivem fora da imagem — na camada de pós-criação e no volume nomeado.

---

## 3. Padrões de Engenharia Identificados

### 3.1 Persistência por Volume Nomeado

```text
devcontainer.json:
  "source=DevEnv-dev-home, target=/home/ubuntu/Dev, type=volume"
```

Todo o diretório `~/Dev` é um volume Docker nomeado. Isso significa que:

- SDKMan, PyEnv, NVM, Poetry e seus runtimes **sobrevivem a rebuilds de imagem**
- Projetos clonados em `~/Dev/repos/` também persistem
- O cache do Maven em `~/Dev/.m2` não é re-baixado a cada rebuild

**Trade-off:** Versões instaladas via `sdk install java X.Y` ou `nvm install` ficam no volume, podendo divergir do que está especificado no Dockerfile após um `sdk use` manual.

---

### 3.2 Bind Mounts Read-Only para Instalação

```text
install/script-files  ──►  /tmp/script-files  (bind, readonly)
install/ssh-files     ──►  /tmp/ssh-files     (bind, readonly)
install/tools         ──►  /tmp/tools         (bind, readonly)
```

Arquivos de configuração do host são injetados como read-only em `/tmp/`, sendo copiados para os destinos finais via `post-create.sh`. Isso garante:

- **Imutabilidade** dos arquivos de origem durante a execução
- **Nenhum dado sensível** (chaves SSH) fica embutido na imagem
- O contêiner pode ser recriado sem alterar arquivos no host

---

### 3.3 Feature Flags via Variáveis de Ambiente

```bash
# init-environment.sh
if [ "${INSTALL_NODE_LTS:-false}" = "true" ]; then
    nvm install --lts ...
fi

if [ -n "${INSTALL_PYTHON_VERSION:-}" ]; then
    pyenv install -s "$INSTALL_PYTHON_VERSION" ...
fi
```

Runtimes opcionais são controlados por flags de ambiente, aplicando o padrão **opt-in explícito**: o script não instala nada por padrão. O usuário declara intenção definindo variáveis antes do rebuild.

**Consequência:** O ambiente base é idêntico para todos; customizações de linguagem são aditivas e declarativas.

---

### 3.4 Resiliência com Degradação Graciosa no Post-Create

O `post-create.sh` usa `set -eo pipefail` globalmente (falha imediata em erros), mas bloqueia explicitamente falhas em operações não-críticas:

```bash
# Operações que podem falhar sem abortar o setup:
if ! bash "$HOME/.local/bin/init-environment.sh"; then
    log_warning "init-environment.sh failed. Continuing..."
fi

if chezmoi init --apply ...; then
    log_info "Dotfiles applied"
else
    log_warning "chezmoi apply failed (network/auth). Continuing."  # ← não aborta
fi
```

**Hierarquia de criticidade:**

| Operação                  | Falha aborta setup?         |
|---------------------------|-----------------------------|
| SDKMan não encontrado     | Não — aviso e continua      |
| Java/Maven não encontrado | Não — aviso e continua      |
| init-environment.sh falha | Não — aviso e continua      |
| Arquivos SSH ausentes     | Não — mensagem informativa  |
| chezmoi falha (rede/auth) | Não — aviso e continua      |

Somente erros inesperados (trap ERR) abortam com indicação da linha exata.

---

### 3.5 Externalização de Dotfiles via chezmoi

Arquivos pessoais (`.zshrc`, `.p10k.zsh`, `.gitconfig`, aliases, funções) **não estão versionados neste repositório**. Eles vivem em um repositório chezmoi separado (`github.com/nonatorw/chezmoi-dotfiles`) e são aplicados no pós-criação:

```bash
chezmoi init --apply https://github.com/nonatorw/chezmoi-dotfiles
```

**Vantagens:**

- O repo DevEnv é agnóstico em relação a preferências pessoais
- Dotfiles podem evoluir independentemente do ambiente base
- Secrets (tokens, chaves de API) podem ficar no chezmoi, nunca no DevEnv

**Risco:** Dependência de rede e autenticação no GitHub no momento do pós-criação. O script trata esse risco com degradação graciosa.

---

### 3.6 Build Args para Portabilidade de Usuário

```dockerfile
ARG USERNAME=ubuntu
ARG USER_UID=1000
ARG USER_GID=$USER_UID
```

A identidade do usuário no container é parametrizada via build args, permitindo:

- Alinhamento com o UID/GID do usuário do host (importante no Linux/Podman)
- Troca de nome de usuário sem alterar o Dockerfile
- Compatibilidade com ambientes corporativos com UIDs não-padrão

---

### 3.7 Suporte Dual: Docker e Podman Rootless

```json
"runArgs": [
    "--hostname=DevEnv",
    "--privileged",
    "--userns=keep-id"  // para Podman rootless
]
```

O projeto oferece suporte explícito a Podman rootless via `--userns=keep-id`, que mapeia o UID do usuário host para dentro do container sem escalada de privilégios. Isso é relevante em ambientes Linux corporativos onde Docker root não está disponível.

---

## 4. Análise dos Componentes Principais

### 4.1 Dockerfile — Construção da Imagem

**Estrutura em 10 etapas numeradas**, com separação clara de responsabilidades:

| Step          | Responsabilidade            | Padrão                                                                  |
|---------------|-----------------------------|-------------------------------------------------------------------------|
| 1             | APT + localização           | Dependências do sistema, cache limpo ao final                           |
| 2             | Criação de usuário          | Non-root com sudo; `\|\| true` para idempotência                        |
| 3 (comentado) | 1Password CLI               | Feature opcional desabilitada por padrão                                |
| 3             | Estrutura de diretórios     | Criação apenas dos pais; instaladores criam subdiretórios               |
| 4             | Fontes Meslo                | COPY + unzip + fc-cache; arquivo provido pelo usuário                   |
| 5             | SDK Managers                | SDKMan, PyEnv, NVM, Poetry, chezmoi instalados por scripts oficiais     |
| 6             | Java/Maven/Gradle           | Versões explícitas via SDKMan; comentário indica que são "mocked"       |
| 7             | Oh-My-Zsh + p10k + plugins  | `--depth=1` em todos os clones (imagem menor)                           |
| 8             | Scripts customizados        | COPY + chmod; apenas init-environment.sh                                |
| 9             | Preparação final            | Workdir, SHELL env                                                      |
| 10            | Permissões JetBrains        | Retorna a root para criar `/.jbdevcontainer`; volta para usuário        |

**Padrão de limpeza de cache APT:**

```dockerfile
apt-get clean && apt-get autoremove -y && rm -rf /var/lib/apt/lists/*
```

Aplicado após a única camada APT, mantendo a imagem menor.

**Variáveis de ambiente no PATH:**

```dockerfile
ENV PATH="${HOME}/.local/bin:${POETRY_HOME}/bin:${PYENV_ROOT}/bin:\
          ${SDKMAN_DIR}/candidates/java/current/bin:\
          ${SDKMAN_DIR}/candidates/maven/current/bin:\
          ${SDKMAN_DIR}/candidates/gradle/current/bin:${PATH}"
```

Todas as ferramentas são acessíveis sem `source` adicional em shells não-interativos.

---

### 4.2 devcontainer.json — Orquestração do Dev Container

Arquivo de 408 linhas que centraliza toda a configuração do ambiente de desenvolvimento. Pontos notáveis:

**Extensões VS Code (57 instaladas):**

| Categoria       | Extensões                                                                                                                             |
|-----------------|---------------------------------------------------------------------------------------------------------------------------------------|
| Java            | `redhat.java`, `vscjava.vscode-java-pack`, `vscjava.vscode-maven`, `vscjava.vscode-gradle`, `vscjava.vscode-lombok`, Spring Boot pack |
| Python          | `ms-python.python`, `ms-python.vscode-pylance`, `ms-python.black-formatter`, `ms-python.isort`, Jupyter                               |
| Node.js / Web   | Angular, REST client, OpenAPI                                                                                                         |
| DevOps          | Docker, Kubernetes, Terraform, Ansible, GitHub Actions                                                                                |
| Qualidade       | SonarLint, Checkstyle, `fabric8-analytics`                                                                                            |
| AI              | Claude Code, GitHub Copilot, Gemini                                                                                                   |
| Banco de dados  | Oracle SQL Developer                                                                                                                  |
| Produtividade   | GitLens, EditorConfig, Prettier, MarkdownLint                                                                                         |

**Configurações de editor padronizadas:**

- Réguas em 79 (PEP8) e 120 colunas
- `tabSize: 2`, `insertSpaces: true`
- Formatadores padrão definidos por linguagem (`[java]`, `[python]`, `[shellscript]`, etc.)
- `source.fixAll` e `source.organizeImports` no save (explícito, não automático)

**Configurações IntelliJ:**

| Setting                     | Valor          | Motivo                           |
|-----------------------------|----------------|----------------------------------|
| `builtInServerPort`         | 63236          | Porta fixa para Remote Dev       |
| `use_proxy_pac`             | true           | Ambientes corporativos com proxy |
| `show_changes_from_parents` | true           | VCS log mais informativo         |
| `patch_storage_location`    | `C:/Dev/repos` | Caminho no host Windows          |

---

### 4.3 post-create.sh — Inicialização Pós-Criação

Script de 198 linhas com 5 seções explicitamente numeradas. Aplica o padrão **verificar → executar → reportar**:

```text
1. Verificar managers instalados (SDKMan, NVM, PyEnv, Poetry, chezmoi)
2. Executar init-environment.sh (Java, Maven, Gradle, Python, Node.js)
3. Configurar SSH (copiar arquivos, ajustar permissões)
4. Aplicar dotfiles via chezmoi
5. Configuração final (welcome message, .zshrc hook)
6. Verificar runtimes instalados (Java, Maven, Gradle, Python, Node.js)
```

**Gestão de permissões SSH:**

```bash
chmod 700 "$HOME/.ssh"
chmod 600 "$HOME/.ssh/"*          # chaves privadas
chmod 644 "$HOME/.ssh/"*.pub      # chaves públicas
```

Segue o padrão de permissões SSH do OpenSSH com granularidade entre chaves públicas e privadas.

---

### 4.4 init-environment.sh — Inicialização de Runtimes

Script opt-in de 91 linhas. Três seções: Node.js, Python e pacotes adicionais.

**Padrão de verificação antes de usar:**

```bash
if [ -s "$NVM_DIR/nvm.sh" ]; then
    . "$NVM_DIR/nvm.sh"
fi

if command -v nvm >/dev/null 2>&1; then
    nvm install --lts
fi
```

Dupla verificação: primeiro carrega o script (se existir), depois verifica se o comando está disponível. Evita erros fatais em ambientes parcialmente configurados.

---

## 5. Pontos Fortes

| #   | Ponto Forte                                               | Impacto                                               |
|-----|-----------------------------------------------------------|-------------------------------------------------------|
| 1   | **Separação de fases** (build / post-create / runtime)    | Rebuilds parciais sem perda de estado                 |
| 2   | **Volume nomeado para ~/Dev**                             | SDKs e projetos sobrevivem a rebuilds                 |
| 3   | **Dotfiles externos via chezmoi**                         | Repositório DevEnv agnóstico a preferências pessoais  |
| 4   | **Feature flags para runtimes**                           | Node.js e Python são opt-in; base idêntica para todos |
| 5   | **Degradação graciosa no post-create**                    | Container funcional mesmo sem rede ou SSH             |
| 6   | **Dual IDE support** (VS Code + IntelliJ)                 | Flexibilidade de escolha sem reconfiguração           |
| 7   | **Suporte a Podman rootless**                             | Viabilidade em ambientes corporativos Linux           |
| 8   | **Versões explicitamente pinadas** (Java, Maven, Gradle)  | Builds reproduzíveis ao longo do tempo                |
| 9   | **`--depth=1` em todos os git clone**                     | Imagem mais compacta (sem histórico desnecessário)    |
| 10  | **Build args parametrizados** (USERNAME, UID, GID)        | Portabilidade entre usuários e hosts                  |

---

## 6. Débitos Técnicos e Riscos

### 6.1 `--privileged` sem restrição de capacidades (Médio)

```json
"runArgs": ["--privileged", "--userns=keep-id"]
```

`--privileged` concede ao container acesso total ao host — necessário para Docker-in-Docker, mas representa uma superfície de ataque ampla. A alternativa mais segura é usar capacidades específicas (`--cap-add SYS_ADMIN`) ou configurar o feature Docker-in-Docker para gerir isso isoladamente.

**Mitigação atual:** Uso em ambiente de desenvolvimento, não produção.

---

### 6.2 URL do chezmoi hardcoded (Baixo–Médio)

```bash
chezmoi init --apply https://github.com/nonatorw/chezmoi-dotfiles
```

O repositório de dotfiles está hardcoded no `post-create.sh`. Para outros usuários ou equipes, é necessário editar o script. Melhor seria parametrizar via variável de ambiente (`CHEZMOI_REPO`) ou build arg.

---

### 6.3 `end_of_line = crlf` no `.editorconfig` (Baixo)

```ini
[*]
end_of_line = crlf   ← padrão para todos os arquivos

[*.sh]
end_of_line = lf     ← exceção correta para shell scripts
```

O padrão CRLF é correto para desenvolvimento no Windows, mas gera ruído ao editar arquivos dentro do container Linux. Arquivos JSON, YAML, Markdown editados dentro do container terão LF; fora, CRLF. Pode causar diffs espúrios se o Git não estiver configurado com `core.autocrlf`.

---

### 6.4 Caminhos hardcoded com `/home/ubuntu/` (Baixo)

```json
"remoteEnv": {
    "JAVA_HOME": "/home/ubuntu/Dev/tools/java/sdkman/candidates/java/current"
}
```

Apesar de `USERNAME` ser um build arg, os caminhos em `remoteEnv` usam `/home/ubuntu/` literalmente. Se o username for alterado, essas variáveis ficam incorretas.

---

### 6.5 Font installation requer arquivo manual (Baixo)

```dockerfile
COPY --chown=${USERNAME}:${USERNAME} install/fonts/Meslo.zip ${HOME}/temp
```

O build falha se `install/fonts/Meslo.zip` não existir. O arquivo não está no repositório (é um placeholder) e o usuário precisa baixá-lo manualmente. Não há fallback ou skip condicional.

**Alternativa:** Download direto no Dockerfile via `curl` com a URL oficial do GitHub Releases.

---

### 6.6 `--userns=keep-id` sempre ativo (Baixo)

```json
"runArgs": [
    "--userns=keep-id"  // comentário diz "UNCOMMENT IF USING PODMAN"
]
```

O comentário instrui a descomentar para Podman, mas a linha já está ativa. Com Docker padrão, `--userns=keep-id` não é suportado e causa erro. O arquivo tem uma inconsistência entre o comentário e o estado real.

---

### 6.7 README desatualizado (Baixo)

O `README.md` lista arquivos que foram deletados do projeto (`.zshrc`, `.p10k.zsh`, `aliases.sh`, `dev_configs.sh`, `functions.sh`), pois a estrutura de diretórios na documentação não reflete a migração para chezmoi.

---

## 7. Recomendações

### Prioridade Alta

1. **Parametrizar o repositório chezmoi** — substituir URL hardcoded por variável de ambiente configurável em `devcontainer.json`:

   ```json
   "remoteEnv": {
       "CHEZMOI_REPO": "https://github.com/nonatorw/chezmoi-dotfiles"
   }
   ```

   E em `post-create.sh`:

   ```bash
   chezmoi init --apply "${CHEZMOI_REPO:-}"
   ```

2. **Atualizar README** — remover referências a arquivos deletados; documentar a migração para chezmoi; adicionar link para download do Meslo.zip.

3. **Corrigir inconsistência `--userns=keep-id`** — ou sempre incluir (com nota que falha no Docker padrão), ou comentar de fato e documentar como ativar para Podman.

### Prioridade Média

1. **Download automático das fontes no Dockerfile** — substituir `COPY install/fonts/Meslo.zip` por:

   ```dockerfile
   RUN curl -sL "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/Meslo.zip" \
       -o /tmp/Meslo.zip && \
       mkdir -p ${HOME}/.local/share/fonts/meslo && \
       unzip -q /tmp/Meslo.zip -d ${HOME}/.local/share/fonts/ && \
       fc-cache -f -v && \
       rm -f /tmp/Meslo.zip
   ```

2. **Corrigir caminhos hardcoded em `remoteEnv`** — usar `/home/${USERNAME}/` ou uma variável de ambiente que respeite o build arg `USERNAME`.

3. **Substituir `--privileged` por capacidades específicas** — avaliar se `--cap-add SYS_ADMIN` é suficiente para Docker-in-Docker no contexto de uso.

### Prioridade Baixa

1. **Adicionar `INSTALL_PAYARA=true` ao padrão de feature flags** — o Payara já é um placeholder; incluí-lo no `init-environment.sh` tornaria o padrão consistente.

2. **Documentar a decisão de versões pinadas** — comentário no Dockerfile sobre política de atualização (quem atualiza, com qual frequência).

---

## 8. Resumo da Maturidade Arquitetural

| Dimensão                        | Avaliação           | Observação                                                    |
|---------------------------------|---------------------|---------------------------------------------------------------|
| Separação de responsabilidades  | **Boa**             | Fases de build, post-create e runtime bem definidas           |
| Reprodutibilidade               | **Boa**             | Versões pinadas; volumes preservam estado                     |
| Segurança                       | **Adequada**        | `--privileged` é amplo; non-root user compensa parcialmente   |
| Portabilidade                   | **Boa**             | Suporta Docker e Podman; build args para usuário              |
| Manutenibilidade                | **Média**           | URLs e caminhos hardcoded reduzem flexibilidade               |
| Documentação                    | **Em progresso**    | README desatualizado; decisões arquiteturais não documentadas |
| Testabilidade                   | **Não endereçada**  | Sem testes de smoke, validação de image ou CI/CD pipeline     |

---

*Análise baseada nos arquivos: `Dockerfile` (264 linhas), `devcontainer.json` (408 linhas), `post-create.sh` (198 linhas), `init-environment.sh` (91 linhas), `install/ssh-files/config.example` (59 linhas), `.editorconfig`, `README.md`.*

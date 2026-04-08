# ==============================================================================
# DevContainer for DevEnv Project
# Base: Ubuntu 24.04 LTS
# ==============================================================================
FROM ubuntu:24.04

# Avoid interactive prompts during installation
ENV DEBIAN_FRONTEND=noninteractive

# ==============================================================================
# BUILD ARGUMENTS - Customizable during build
# ==============================================================================
ARG USERNAME=ubuntu
ARG USER_UID=1000
ARG USER_GID=$USER_UID

# ==============================================================================
# GLOBAL ENVIRONMENT VARIABLES
# ==============================================================================
ENV HOME=/home/${USERNAME}
ENV SDKMAN_DIR=${HOME}/Dev/tools/java/sdkman
ENV NVM_DIR=${HOME}/Dev/tools/node/nvm
ENV NPM_CONFIG_CACHE=${HOME}/Dev/tools/node/npm
ENV PYENV_ROOT=${HOME}/Dev/tools/python/pyenv
ENV POETRY_HOME=${HOME}/Dev/tools/python/poetry
ENV PATH="${HOME}/.local/bin:${POETRY_HOME}/bin:${PYENV_ROOT}/bin:${SDKMAN_DIR}/candidates/java/current/bin:${SDKMAN_DIR}/candidates/maven/current/bin:${SDKMAN_DIR}/candidates/gradle/current/bin:${PATH}"

# ==============================================================================
# STEP 1: System Update and Essential Packages
# ==============================================================================
RUN apt-get update                                                         && \
    apt-get install -y                                                        \
    build-essential                                                           \
    ca-certificates                                                           \
    curl                                                                      \
    eza                                                                       \
    locales                                                                   \
    fontconfig                                                                \
    git                                                                       \
    gpg                                                                       \
    htop                                                                      \
    iputils-ping                                                              \
    jq                                                                        \
    libbz2-dev                                                                \
    libffi-dev                                                                \
    libgtk-3-0                                                                \
    liblzma-dev                                                               \
    libncurses5-dev                                                           \
    libncursesw5-dev                                                          \
    libreadline-dev                                                           \
    libsqlite3-dev                                                            \
    libssl-dev                                                                \
    libxml2-dev                                                               \
    libxmlsec1-dev                                                            \
    libxtst6                                                                  \
    libxxf86vm1                                                               \
    llvm                                                                      \
    nano                                                                      \
    bat                                                                       \
    net-tools                                                                 \
    python3                                                                   \
    sudo                                                                      \
    tk-dev                                                                    \
    tree                                                                      \
    unzip                                                                       \
    vim \
    wget \
    xz-utils \
    zip \
    zlib1g-dev \
    zsh \
    zsh-doc && \
    apt-get clean && \
    apt-get autoremove -y && \
    rm -rf /var/lib/apt/lists/*

# Generate locales to avoid encoding problems
RUN echo "en_US.UTF-8 UTF-8" > /etc/locale.gen                             && \
    echo "pt_BR.UTF-8 UTF-8" >> /etc/locale.gen                            && \
    locale-gen
ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8

# ==============================================================================
# STEP 2: User Configuration
# ==============================================================================
# Create group if it doesn't exist
RUN groupadd --gid $USER_GID $USERNAME || true

# Create user if it doesn't exist
RUN useradd --uid $USER_UID --gid $USER_GID -m -s /bin/zsh $USERNAME || true

# Add user to sudo group
RUN echo "$USERNAME ALL=(root) NOPASSWD:ALL" > /etc/sudoers.d/$USERNAME &&    \
    chmod 0440 /etc/sudoers.d/$USERNAME &&                                    \
    usermod -aG sudo $USERNAME || true

# ==============================================================================
# OPTIONAL: 1Password CLI — uncomment the block below to install
# ==============================================================================
#RUN curl -sS https://downloads.1password.com/linux/keys/1password.asc | \
#    gpg --dearmor --output /usr/share/keyrings/1password-archive-keyring.gpg && \
#    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/1password-archive-keyring.gpg] https://downloads.1password.com/linux/debian/$(dpkg --print-architecture) stable main" \
#    | tee /etc/apt/sources.list.d/1password.list && \
#    apt-get update && \
#    apt-get install -y 1password-cli && \
#    apt-get clean && \
#    rm -rf /var/lib/apt/lists/*

# ==============================================================================
# STEP 3: Project Directory Structure
# ==============================================================================
USER $USERNAME
WORKDIR $HOME

# Create directory structure
# NOTE: ~/Dev will be mounted as a Docker volume (persists between rebuilds)
# Create only the parent directories for tools - tool-specific directories are created by installers
RUN mkdir -p ${HOME}/.local/bin      &&                                       \
    mkdir -p ${HOME}/.ssh            &&                                       \
    mkdir -p ${HOME}/Dev/.m2         &&                                       \
    mkdir -p ${HOME}/Dev/repos       &&                                       \
    mkdir -p ${HOME}/Dev/tools/java  &&                                       \
    mkdir -p ${HOME}/Dev/tools/node  &&                                       \
    mkdir -p ${HOME}/Dev/tools/python
# NOTE: ~/.m2 is intentionally omitted — Maven creates it automatically.
# ~/Dev/.m2 is pre-created because it lives on the named volume and persists between rebuilds.

# The Docker volume 'DevEnv-dev-home' will be mounted at ~/Dev
# This ensures EVERYTHING in ~/Dev persists between rebuilds

# ==============================================================================
# STEP 4: Font Installation for Powerlevel10k
# ==============================================================================
RUN mkdir -p ${HOME}/.local/share/fonts/meslo                              && \
    curl -sL "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/Meslo.zip" \
         -o /tmp/Meslo.zip                                                 && \
    unzip -q /tmp/Meslo.zip -d ${HOME}/.local/share/fonts/                 && \
    fc-cache -f -v                                                         && \
    rm -f /tmp/Meslo.zip

# ==============================================================================
# STEP 5: Install SDK Managers
# ==============================================================================
# NOTE: SDKMan, PyEnv, NVM, and Poetry are installed here.
# Specific versions are configured via scripts in install/script-files/

# Install SDKMan
RUN curl -sL "https://get.sdkman.io" -o /tmp/sdkman-install.sh             && \
    chmod +x /tmp/sdkman-install.sh                                        && \
    SDKMAN_DIR=${SDKMAN_DIR} bash /tmp/sdkman-install.sh                   && \
    rm -f /tmp/sdkman-install.sh

# Install PyEnv (Python version manager)
# NOTE: Specific Python versions must be installed via scripts
RUN GIT_CONFIG_NOSYSTEM=1 HOME=/tmp                                           \
    git clone --depth=1 https://github.com/pyenv/pyenv.git ${PYENV_ROOT}   && \
    cd ${PYENV_ROOT}                                                       && \
    src/configure                                                          && \
    make -C src 2>/dev/null

# Install NVM (Node Version Manager)
# NOTE: Specific Node.js versions must be installed via scripts
RUN curl -sL \
    "https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.4/install.sh"         \
    -o /tmp/nvm-install.sh                                                 && \
    mkdir -p "${NVM_DIR}"                                                  && \
    chmod +x /tmp/nvm-install.sh                                           && \
    PROFILE=/dev/null NVM_DIR=${NVM_DIR} bash /tmp/nvm-install.sh          && \
    rm -f /tmp/nvm-install.sh

# Install Poetry (Python dependency and packaging manager)
RUN curl -sSL "https://install.python-poetry.org" \
    -o /tmp/poetry-install.py                                              && \
    POETRY_HOME=${POETRY_HOME} python3 /tmp/poetry-install.py              && \
    rm -f /tmp/poetry-install.py                                           && \
    ${POETRY_HOME}/bin/poetry config virtualenvs.in-project true

# Install chezmoi (dotfiles manager)
RUN curl -fsLS https://get.chezmoi.io | sh -s -- -b ${HOME}/.local/bin

# ==============================================================================
# STEP 6: Install Java and Maven versions via SDKMan
# ==============================================================================
# VERSION PINNING POLICY
# ==============================================================================
# Versions are explicitly pinned for reproducibility.
# Update cadence: review quarterly or when a CVE requires immediate action.
# To list available versions: sdk list java | sdk list maven | sdk list gradle
#
# Java version format: MAJOR.MINOR.PATCH-VENDOR
#   Vendors: tem (Temurin), amzn (Amazon Corretto), zulu, crac-zulu (CRaC-enabled)
# ==============================================================================
RUN bash -c "source ${SDKMAN_DIR}/bin/sdkman-init.sh \
             && sdk install java 25.0.2.crac-zulu \
             && sdk default java 25.0.2.crac-zulu \
             && sdk install maven 3.9.14 \
             && sdk default maven 3.9.14 \
             && sdk install gradle 9.4.1 \
             && sdk default gradle 9.4.1"

# ==============================================================================
# STEP 7: Oh-My-Zsh, Powerlevel10k and ZSH Plugins
# ==============================================================================
# Install Oh-My-Zsh (unattended: no shell change, no interactive prompts)
RUN sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended

# Install Powerlevel10k theme
RUN git clone --depth=1 https://github.com/romkatv/powerlevel10k.git \
    ${HOME}/.oh-my-zsh/custom/themes/powerlevel10k

# Install external ZSH plugins
RUN git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions \
        ${HOME}/.oh-my-zsh/custom/plugins/zsh-autosuggestions && \
    git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting \
        ${HOME}/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting && \
    git clone --depth=1 https://github.com/zsh-users/zsh-history-substring-search \
        ${HOME}/.oh-my-zsh/custom/plugins/zsh-history-substring-search && \
    git clone --depth=1 https://github.com/zsh-users/zsh-completions \
        ${HOME}/.oh-my-zsh/custom/plugins/zsh-completions && \
    git clone --depth=1 https://github.com/fdellwing/zsh-bat \
        ${HOME}/.oh-my-zsh/custom/plugins/zsh-bat && \
    git clone --depth=1 https://github.com/agkozak/zsh-z \
        ${HOME}/.oh-my-zsh/custom/plugins/zsh-z

# ==============================================================================
# STEP 8: Custom Scripts
# ==============================================================================
COPY --chown=${USERNAME}:${USERNAME} \
     install/script-files/init-environment.sh \
     ${HOME}/.local/bin/

RUN chmod +x ${HOME}/.local/bin/init-environment.sh

# ==============================================================================
# STEP 9: Preparation for Custom Scripts and Configurations
# ==============================================================================
# These will be copied via post-create.sh
WORKDIR $HOME

# Set ZSH as default shell
ENV SHELL=/bin/zsh

# ==============================================================================
# STEP 10: Permissions Configuration for JetBrains Tools
# ==============================================================================
USER root

# Create directory and adjust permissions for IntelliJ IDEA
RUN mkdir -p /.jbdevcontainer/JetBrains/RemoteDev/remote-dev-worker && \
    chown -R $USERNAME:$USERNAME /.jbdevcontainer && \
    chmod -R 755 /.jbdevcontainer

USER $USERNAME

# ==============================================================================
# DEFAULT COMMAND
# ==============================================================================
CMD ["/bin/zsh"]

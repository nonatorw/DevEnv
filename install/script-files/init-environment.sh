#!/bin/bash

# ==============================================================================
# Environment Initialization Script - Example
# ==============================================================================
# This script is executed by post-create.sh if present.
# By default it is non-destructive and does not install runtimes.
# Enable optional installs by setting environment flags before rebuild:
#   INSTALL_NODE_LTS=true
#   INSTALL_PYTHON_VERSION=3.12.14
# ==============================================================================

set -euo pipefail

LOG_DIR="$HOME/.cache/devenv"
LOG_FILE="$LOG_DIR/init-environment.log"

mkdir -p "$LOG_DIR"
touch "$LOG_FILE"

# Mirror output to console and persistent log for easier troubleshooting.
exec > >(tee -a "$LOG_FILE") 2>&1

# ==============================================================================
# HELPER FUNCTIONS
# ==============================================================================
log_info() {
  echo -e "\n✅ $1"
}

log_warning() {
  echo -e "\n⚠️  WARNING: $1"
}

log_section() {
  echo ""
  echo "=========================================="
  echo "  $1"
  echo "=========================================="
}

log_command_failure() {
  local component="$1"
  local command_desc="$2"
  local exit_code="$3"
  log_warning "${component} failed while running: ${command_desc} (exit code: ${exit_code})"
}

run_with_warning() {
  local component="$1"
  local command_desc="$2"
  shift 2

  set +e
  "$@"
  local exit_code=$?
  set -e

  if [ "$exit_code" -ne 0 ]; then
    log_command_failure "$component" "$command_desc" "$exit_code"
    return 1
  fi

  return 0
}

trap 'log_warning "init-environment.sh failed at line $LINENO. Last command: ${BASH_COMMAND}"' ERR

# ==============================================================================
log_section "Initializing custom environment"
log_info "Detailed log file: $LOG_FILE"
log_info "Requested versions: JAVA_VERSION=${JAVA_VERSION:-<unset>}, MAVEN_VERSION=${MAVEN_VERSION:-<unset>}, GRADLE_VERSION=${GRADLE_VERSION:-<unset>}, INSTALL_PYTHON_VERSION=${INSTALL_PYTHON_VERSION:-<unset>}, INSTALL_NODE_LTS=${INSTALL_NODE_LTS:-<unset>}, INSTALL_NODE_VERSION=${INSTALL_NODE_VERSION:-<unset>}"
# ==============================================================================

# ==============================================================================
# 1. JAVA/MAVEN/GRADLE INSTALLATION (via SDKMan)
# ==============================================================================
# VERSION PINNING POLICY
# Versions are declared in devcontainer.json remoteEnv (JAVA_VERSION, MAVEN_VERSION,
# GRADLE_VERSION). Update cadence: review quarterly or when a CVE requires action.
# To list available versions: sdk list java | sdk list maven | sdk list gradle
# Java version format: MAJOR.MINOR.PATCH-VENDOR
#   Vendors: tem (Temurin), amzn (Amazon Corretto), zulu, crac-zulu (CRaC-enabled)
# ==============================================================================
log_section "1. Java setup"

export SDKMAN_DIR="$HOME/Dev/tools/java/sdkman"

# set +u: SDKMan scripts reference unbound positional variables ($3, etc.) internally;
# the guard must cover both the init source and all sdk invocations.
set +u

if [ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]; then
  source "$SDKMAN_DIR/bin/sdkman-init.sh"
else
  log_warning "SDKMan not available, skipping Java stack install"
fi

if command -v sdk >/dev/null 2>&1; then
  if [ -n "${JAVA_VERSION:-}" ]; then
    if run_with_warning "Java" "sdk install java $JAVA_VERSION" sdk install java "$JAVA_VERSION" && \
       run_with_warning "Java" "sdk default java $JAVA_VERSION" sdk default java "$JAVA_VERSION"; then
      log_info "Java $JAVA_VERSION installed"
    else
      log_warning "Java installation skipped after failure. Validate JAVA_VERSION with: sdk list java"
    fi
  fi

  if [ -n "${MAVEN_VERSION:-}" ]; then
    if run_with_warning "Maven" "sdk install maven $MAVEN_VERSION" sdk install maven "$MAVEN_VERSION" && \
       run_with_warning "Maven" "sdk default maven $MAVEN_VERSION" sdk default maven "$MAVEN_VERSION"; then
      log_info "Maven $MAVEN_VERSION installed"
    else
      log_warning "Maven installation skipped after failure. Validate MAVEN_VERSION with: sdk list maven"
    fi
  fi

  if [ -n "${GRADLE_VERSION:-}" ]; then
    if run_with_warning "Gradle" "sdk install gradle $GRADLE_VERSION" sdk install gradle "$GRADLE_VERSION" && \
       run_with_warning "Gradle" "sdk default gradle $GRADLE_VERSION" sdk default gradle "$GRADLE_VERSION"; then
      log_info "Gradle $GRADLE_VERSION installed"
    else
      log_warning "Gradle installation skipped after failure. Validate GRADLE_VERSION with: sdk list gradle"
    fi
  fi
else
  log_warning "SDKMan not found, skipping Java stack install"
fi

set -u

# ==============================================================================
# 2. PYTHON INSTALLATION (via PyEnv)
# ==============================================================================
log_section "2. Python setup"

export PYENV_ROOT="$HOME/Dev/tools/python/pyenv"
export PATH="$PYENV_ROOT/bin:$PATH"

# set +u: pyenv init outputs shell code that is eval'd in the current shell;
# that generated code is not guaranteed to be nounset-safe.
if command -v pyenv >/dev/null 2>&1; then
  set +u
  eval "$(pyenv init -)"
  set -u
fi

if [ -n "${INSTALL_PYTHON_VERSION:-}" ]; then
  if command -v pyenv >/dev/null 2>&1; then
    if run_with_warning "Python" "pyenv install -s $INSTALL_PYTHON_VERSION" pyenv install -s "$INSTALL_PYTHON_VERSION" && \
       run_with_warning "Python" "pyenv global $INSTALL_PYTHON_VERSION" pyenv global "$INSTALL_PYTHON_VERSION"; then
      log_info "Python $INSTALL_PYTHON_VERSION installed"
    else
      log_warning "Python installation skipped after failure. Validate INSTALL_PYTHON_VERSION with: pyenv install --list"
    fi
  else
    log_warning "PyEnv not available, skipping Python install"
  fi
else
  log_info "Skipping Python installation (set INSTALL_PYTHON_VERSION to enable)"
fi

# ==============================================================================
# 3. ADDITIONAL PACKAGE INSTALLATIONS
# ==============================================================================
log_section "3. Additional packages"

if command -v pyenv >/dev/null 2>&1 && \
   [ "$(pyenv version-name 2>/dev/null)" != "system" ] && \
   [ -n "$(pyenv version-name 2>/dev/null)" ]; then
  if run_with_warning "pip" "python3 -m pip install --upgrade pip" python3 -m pip install --upgrade pip; then
    log_info "pip upgraded"
  fi
else
  log_info "Skipping pip upgrade — no PyEnv-managed Python active"
fi

# Example Node.js globals:
# npm install -g typescript ts-node eslint

# ==============================================================================
# 4. NODE.JS INSTALLATION (via NVM)
# ==============================================================================
log_section "4. Node.js setup"

export NVM_DIR="$HOME/Dev/tools/node/nvm"

# set +u: NVM is explicitly incompatible with nounset — its shell functions use
# unbound positional arguments internally. Guard covers both the source and all nvm calls.
set +u

if [ -s "$NVM_DIR/nvm.sh" ]; then
  . "$NVM_DIR/nvm.sh"
fi

if ! command -v nvm >/dev/null 2>&1; then
  log_warning "NVM not available, skipping Node.js install"
elif [ "${INSTALL_NODE_LTS:-}" = "true" ]; then
  if run_with_warning "Node.js" "nvm install --lts" nvm install --lts && \
     run_with_warning "Node.js" "nvm use --lts" nvm use --lts && \
     run_with_warning "Node.js" "nvm alias default lts/*" nvm alias default "lts/*"; then
    log_info "Node.js latest LTS installed"
  fi
elif [ -n "${INSTALL_NODE_LTS:-}" ]; then
  if run_with_warning "Node.js" "nvm install lts/${INSTALL_NODE_LTS}" nvm install "lts/${INSTALL_NODE_LTS}" && \
     run_with_warning "Node.js" "nvm use lts/${INSTALL_NODE_LTS}" nvm use "lts/${INSTALL_NODE_LTS}" && \
     run_with_warning "Node.js" "nvm alias default lts/${INSTALL_NODE_LTS}" nvm alias default "lts/${INSTALL_NODE_LTS}"; then
    log_info "Node.js LTS/${INSTALL_NODE_LTS} installed"
  fi
elif [ -n "${INSTALL_NODE_VERSION:-}" ]; then
  if run_with_warning "Node.js" "nvm install ${INSTALL_NODE_VERSION}" nvm install "${INSTALL_NODE_VERSION}" && \
     run_with_warning "Node.js" "nvm use ${INSTALL_NODE_VERSION}" nvm use "${INSTALL_NODE_VERSION}" && \
     run_with_warning "Node.js" "nvm alias default ${INSTALL_NODE_VERSION}" nvm alias default "${INSTALL_NODE_VERSION}"; then
    log_info "Node.js ${INSTALL_NODE_VERSION} installed"
  fi
else
  log_info "Skipping Node.js (set INSTALL_NODE_LTS or INSTALL_NODE_VERSION to enable)"
fi

set -u

# ==============================================================================
# 5. PAYARA INSTALLATION (opt-in)
# ==============================================================================
log_section "5. Payara setup"

PAYARA_ZIP="/tmp/tools/payara5.zip"
PAYARA_INSTALL_DIR="$HOME/Dev/tools/payara"

if [ "${INSTALL_PAYARA:-false}" = "true" ]; then
  if [ -f "$PAYARA_ZIP" ]; then
    mkdir -p "$PAYARA_INSTALL_DIR"
    unzip -q "$PAYARA_ZIP" -d "$PAYARA_INSTALL_DIR"
    log_info "Payara installed at $PAYARA_INSTALL_DIR"
  else
    log_warning "INSTALL_PAYARA=true but $PAYARA_ZIP not found — place payara5.zip in install/tools/ and rebuild"
  fi
else
  log_info "Skipping Payara installation (set INSTALL_PAYARA=true to enable)"
fi

# ==============================================================================
log_section "Custom initialization completed"
# ==============================================================================
log_info "Runtime versions are declared in devcontainer.json remoteEnv.
   To change a version, update the variable and rebuild:
   - Java:    JAVA_VERSION
   - Maven:   MAVEN_VERSION
   - Gradle:  GRADLE_VERSION
   - Python:  INSTALL_PYTHON_VERSION
   - Node.js: INSTALL_NODE_LTS (true | codename) or INSTALL_NODE_VERSION
   - Payara:  INSTALL_PAYARA=true (requires payara5.zip in install/tools/)"

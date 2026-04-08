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

# ==============================================================================
# HELPER FUNCTIONS
# ==============================================================================
log_info() {
  echo -e "\n✅ $1\n"
}

log_warning() {
  echo -e "\n⚠️  WARNING: $1\n"
}

log_section() {
  echo ""
  echo "=========================================="
  echo "  $1"
  echo "=========================================="
}

# ==============================================================================
log_section "Initializing custom environment"
# ==============================================================================

# ==============================================================================
# 1. NODE.JS INSTALLATION (via NVM)
# ==============================================================================
log_section "1. Node.js setup"

export NVM_DIR="$HOME/Dev/tools/node/nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  . "$NVM_DIR/nvm.sh"
fi

if [ "${INSTALL_NODE_LTS:-false}" = "true" ]; then
  if command -v nvm >/dev/null 2>&1; then
    nvm install --lts
    nvm use --lts
    nvm alias default "lts/*"
    log_info "Node.js LTS installed"
  else
    log_warning "NVM not available, skipping Node.js install"
  fi
else
  log_info "Skipping Node.js installation (set INSTALL_NODE_LTS=true to enable)"
fi

# ==============================================================================
# 2. PYTHON INSTALLATION (via PyEnv)
# ==============================================================================
log_section "2. Python setup"

export PYENV_ROOT="$HOME/Dev/tools/python/pyenv"
export PATH="$PYENV_ROOT/bin:$PATH"

if command -v pyenv >/dev/null 2>&1; then
  eval "$(pyenv init -)"
fi

if [ -n "${INSTALL_PYTHON_VERSION:-}" ]; then
  if command -v pyenv >/dev/null 2>&1; then
    pyenv install -s "$INSTALL_PYTHON_VERSION"
    pyenv global "$INSTALL_PYTHON_VERSION"
    log_info "Python $INSTALL_PYTHON_VERSION installed"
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
  python3 -m pip install --upgrade pip
  log_info "pip upgraded"
else
  log_info "Skipping pip upgrade — no PyEnv-managed Python active"
fi

# Example Node.js globals:
# npm install -g typescript ts-node eslint

# ==============================================================================
log_section "Custom initialization completed"
# ==============================================================================
log_info "To install Node.js or Python during post-create:
   1. Set INSTALL_NODE_LTS=true and/or INSTALL_PYTHON_VERSION in devcontainer env
   2. Rebuild the container"

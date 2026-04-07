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

echo "=========================================="
echo "Initializing custom environment"
echo "=========================================="

# ==============================================================================
# 1. NODE.JS INSTALLATION (via NVM)
# ==============================================================================
echo "Node.js setup"

export NVM_DIR="$HOME/Dev/tools/node/nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then
	. "$NVM_DIR/nvm.sh"
fi

if [ "${INSTALL_NODE_LTS:-false}" = "true" ]; then
	if command -v nvm >/dev/null 2>&1; then
		nvm install --lts
		nvm use --lts
		nvm alias default "lts/*"
		echo "Node.js LTS installed"
	else
		echo "NVM not available, skipping Node.js install"
	fi
else
	echo "Skipping Node.js installation (set INSTALL_NODE_LTS=true to enable)"
fi

# ==============================================================================
# 2. PYTHON INSTALLATION (via PyEnv)
# ==============================================================================
echo "Python setup"

export PYENV_ROOT="$HOME/Dev/tools/python/pyenv"
export PATH="$PYENV_ROOT/bin:$PATH"

if command -v pyenv >/dev/null 2>&1; then
	eval "$(pyenv init -)"
fi

if [ -n "${INSTALL_PYTHON_VERSION:-}" ]; then
	if command -v pyenv >/dev/null 2>&1; then
		pyenv install -s "$INSTALL_PYTHON_VERSION"
		pyenv global "$INSTALL_PYTHON_VERSION"
		echo "Python $INSTALL_PYTHON_VERSION installed"
	else
		echo "PyEnv not available, skipping Python install"
	fi
else
	echo "Skipping Python installation (set INSTALL_PYTHON_VERSION to enable)"
fi

# ==============================================================================
# 3. ADDITIONAL PACKAGE INSTALLATIONS
# ==============================================================================
echo "Additional packages"

if command -v pyenv >/dev/null 2>&1 && \
   [ "$(pyenv version-name 2>/dev/null)" != "system" ] && \
   [ -n "$(pyenv version-name 2>/dev/null)" ]; then
	python3 -m pip install --upgrade pip
else
	echo "Skipping pip upgrade — no PyEnv-managed Python active"
fi

# Example Node.js globals:
# npm install -g typescript ts-node eslint

# ==============================================================================
# FINALIZATION
# ==============================================================================
echo "=========================================="
echo "Custom initialization completed"
echo "=========================================="
echo ""
echo "To install Node.js or Python during post-create:"
echo "1. Set INSTALL_NODE_LTS=true and/or INSTALL_PYTHON_VERSION in devcontainer env"
echo "2. Rebuild the container"
echo ""

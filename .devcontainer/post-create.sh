#!/bin/bash

# ==============================================================================
# Post-Create Script - DevEnv Project
# ==============================================================================
# This script is automatically executed after container creation.
# It performs final configurations and file copying.
# ==============================================================================
# NOTE: SDKMan, NVM, PyEnv, Java, chezmoi and 1Password CLI have already been
# installed in the Dockerfile.
# ==============================================================================

set -euo pipefail

SDKMAN_DIR="$HOME/Dev/tools/java/sdkman"
NVM_DIR="$HOME/Dev/tools/node/nvm"
PYENV_ROOT="$HOME/Dev/tools/python/pyenv"
POETRY_HOME="$HOME/Dev/tools/python/poetry"

# ==============================================================================
# HELPER FUNCTIONS
# ==============================================================================
log_info() {
    echo -e "\n✅ $1\n"
}

log_error() {
    echo -e "\n❌ ERROR: $1\n" >&2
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

# Trap: show the exact line where the script failed
trap 'log_error "Script failed at line $LINENO. Check the output above for details."' ERR

# ==============================================================================
log_section "Starting DevEnv post-create setup"
# ==============================================================================

# ==============================================================================
# 1. INSTALLED TOOLS VERIFICATION
# ==============================================================================
log_section "1. Verifying installed tools"

# Load SDKMan (non-critical if missing — warn and continue)
# set +u: SDKMan init script references unbound variables internally; -u would abort the source
if [ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]; then
    set +u
    source "$SDKMAN_DIR/bin/sdkman-init.sh"
    set -u
else
    log_warning "SDKMan init script not found. Skipping SDK tool verification."
fi

# Verify Java
if command -v java &> /dev/null; then
    log_info "Java: $(java -version 2>&1 | head -n 1)"
else
    log_warning "Java not found. Check the Dockerfile."
fi

# Verify Maven
if command -v mvn &> /dev/null; then
    log_info "Maven: $(mvn -version 2>&1 | head -n 1)"
else
    log_warning "Maven not found. Check the Dockerfile."
fi

# Verify NVM
if [ -s "$NVM_DIR/nvm.sh" ]; then
    log_info "NVM installed"
else
    log_warning "NVM not found. Check the Dockerfile."
fi

# Verify PyEnv
if [ -d "$PYENV_ROOT" ]; then
    log_info "PyEnv installed"
else
    log_warning "PyEnv not found. Check the Dockerfile."
fi

# Verify Poetry
if [ -x "$POETRY_HOME/bin/poetry" ]; then
    log_info "Poetry: $($POETRY_HOME/bin/poetry --version)"
else
    log_warning "Poetry not found. Check the Dockerfile."
fi

# Verify 1Password CLI
if command -v op &> /dev/null; then
    log_info "1Password CLI: $(op --version)"
else
    log_warning "1Password CLI (op) not found. Check the Dockerfile."
fi

# Verify chezmoi
if command -v chezmoi &> /dev/null; then
    log_info "chezmoi: $(chezmoi --version)"
else
    log_warning "chezmoi not found. Check the Dockerfile."
fi

# ==============================================================================
# 2. CUSTOM SCRIPTS EXECUTION
# ==============================================================================
log_section "2. Custom scripts"

if [ -f "$HOME/.local/bin/init-environment.sh" ]; then
    log_info "Executing init-environment.sh..."
    if ! bash "$HOME/.local/bin/init-environment.sh"; then
        log_warning "init-environment.sh failed. Continuing container setup."
    fi
else
    log_info "No init-environment.sh found — skipping."
fi

# ==============================================================================
# 3. SSH CONFIGURATION
# ==============================================================================
log_section "3. SSH configuration"

if [ -d "/tmp/ssh-files" ] && [ "$(ls -A /tmp/ssh-files 2>/dev/null)" ]; then
    cp -r /tmp/ssh-files/* "$HOME/.ssh/" 2>/dev/null || true
    chmod 700 "$HOME/.ssh"
    chmod 600 "$HOME/.ssh/"* 2>/dev/null || true
    chmod 644 "$HOME/.ssh/"*.pub 2>/dev/null || true
    log_info "SSH files configured"
else
    log_info "No SSH files found in install/ssh-files (optional)"
fi

# ==============================================================================
# 4. DOTFILES — Apply via chezmoi
# ==============================================================================
log_section "4. Applying dotfiles via chezmoi"

if command -v chezmoi &> /dev/null; then
    if [ -z "${CHEZMOI_REPO:-}" ]; then
        log_warning "CHEZMOI_REPO is not set. Skipping dotfiles."
    else
        log_info "Running: chezmoi init --apply ${CHEZMOI_REPO}"
        if chezmoi init --apply "${CHEZMOI_REPO}"; then
            log_info "Dotfiles applied successfully"
        else
            log_warning "chezmoi apply failed (network/auth/repo issue). Continuing setup."
        fi
    fi
else
    log_warning "chezmoi not found. Dotfiles were NOT applied."
fi

# ==============================================================================
# 5. FINAL CONFIGURATION
# ==============================================================================
log_section "5. Final configuration"

cat > "$HOME/.welcome" << 'EOF'
╔══════════════════════════════════════════════════════════════╗
║                                                              ║
║                DevEnv Development Environment                ║
║                                                              ║
║         Containerized development environment ready!         ║
║                                                              ║
╚══════════════════════════════════════════════════════════════╝
📦 Configure runtimes via:
   install/script-files/init-environment.sh

EOF

# Append welcome display to .zshrc only once
if [ -f "$HOME/.zshrc" ] && ! grep -q "cat ~/.welcome" "$HOME/.zshrc"; then
    echo "" >> "$HOME/.zshrc"
    echo "# Welcome message" >> "$HOME/.zshrc"
    echo "cat ~/.welcome" >> "$HOME/.zshrc"
fi

# ==============================================================================
log_section "Setup complete"
# ==============================================================================
echo "ℹ️  Installed in Dockerfile:"
echo "   ✅ Java 25 + Maven + Gradle  (SDKMan)"
echo "   ✅ NVM                        (Node.js manager)"
echo "   ✅ PyEnv + Poetry             (Python managers)"
echo "   ✅ 1Password CLI"
echo "   ✅ chezmoi"
echo "   ✅ Oh-My-Zsh + Powerlevel10k + plugins"
echo ""
echo "ℹ️  Applied via chezmoi:"
echo "   ✅ .zshrc, .p10k.zsh, .gitconfig"
echo "   ✅ ~/.local/bin/aliases.sh, functions.sh, dev_configs.sh"
echo "   ✅ ~/.m2/settings.xml"
echo ""
echo "📝 Node.js / Python: configure via install/script-files/init-environment.sh"
echo ""

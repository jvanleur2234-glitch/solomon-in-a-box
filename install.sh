#!/bin/bash
# ============================================================
# SOLOMON IN A BOX — One-Command AI Assistant Installer
# ============================================================
# Usage: curl -fsSL <raw-url> | bash
# Or:    bash <(curl -fsSL <raw-url>)
# ============================================================

set -e

VERSION="1.0.0"
INSTALL_DIR="${HOME}/.solomon"
LOG_FILE="${INSTALL_DIR}/logs/install-$(date +%Y%m%d-%H%M%S).log"

# Colors
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

log() { echo -e "${GREEN}[✓]${RESET} $1"; }
warn() { echo -e "${YELLOW}[!]${RESET} $1"; }
info() { echo -e "${BLUE}[i]${RESET} $1"; }
error() { echo -e "${RED}[✗]${RESET} $1"; }

banner() {
    cat << 'EOF'

    ╔═══════════════════════════════════════════╗
    ║     SOLOMON IN A BOX  v1.0.0              ║
    ║     Your AI Employee — One Command Away   ║
    ╚═══════════════════════════════════════════╝

EOF
}

# ── Pre-flight checks ─────────────────────────────────────
check_curl() { command -v curl >/dev/null 2>&1 || { error "curl required but not installed"; exit 1; }; }
check_git() { command -v git >/dev/null 2>&1 || { error "git required but not installed"; exit 1; }; }
check_python3() { command -v python3 >/dev/null 2>&1 || { error "python3 required but not installed"; exit 1; }; }

preflight() {
    info "Running pre-flight checks..."
    check_curl; check_git; check_python3
    mkdir -p "${INSTALL_DIR}/logs" "${INSTALL_DIR}/config" "${INSTALL_DIR}/brain" "${INSTALL_DIR}/scripts"
    log "Pre-flight checks passed"
}

# ── Detect OS ──────────────────────────────────────────────
detect_os() {
    if [[ "$(uname)" == "Darwin" ]]; then
        OS="macos"; PKG_MANAGER="brew"
    elif [[ -f /etc/debian_version ]]; then
        OS="debian"; PKG_MANAGER="apt"
    elif [[ -f /etc/redhat-release ]]; then
        OS="rhel"; PKG_MANAGER="yum"
    else
        OS="linux"; PKG_MANAGER="unknown"
    fi
    info "Detected OS: ${OS}"
}

# ── Install Ollama (local fallback models) ─────────────────
install_ollama() {
    if command -v ollama >/dev/null 2>&1; then
        log "Ollama already installed — skipping"
        return
    fi
    info "Installing Ollama..."
    curl -fsSL https://ollama.com/install.sh | sh >> "${LOG_FILE}" 2>&1
    log "Ollama installed"
}

# ── Pull free local models ─────────────────────────────────
pull_models() {
    info "Downloading free local models (this may take a few minutes)..."
    OLLAMA_MODELS=(
        "llama3.2:latest"
        "mistral:latest"
        "gemma3:latest"
        "qwen2.5-coder:32b"
    )
    for model in "${OLLAMA_MODELS[@]}"; do
        info "Pulling ${model}..."
        ollama pull "${model}" >> "${LOG_FILE}" 2>&1 || warn "Failed to pull ${model} — continuing"
    done
    log "Local models ready"
}

# ── Configure NVIDIA NIM ────────────────────────────────────
configure_nvidia_nim() {
    local nim_key_file="${INSTALL_DIR}/config/nvidia_nim.key"
    if [[ -f "${nim_key_file}" && -s "${nim_key_file}" ]]; then
        NVIDIA_API_KEY=$(cat "${nim_key_file}")
        log "NVIDIA NIM key already configured"
    else
        echo ""
        warn "No NVIDIA NIM API key found."
        echo -n "Enter your NVIDIA API key (from console.api.nvidia.com): "
        read -r NVIDIA_API_KEY
        echo "${NVIDIA_API_KEY}" > "${nim_key_file}"
        chmod 600 "${nim_key_file}"
    fi
    export NVIDIA_API_KEY
    # Test the key
    info "Testing NVIDIA NIM connection..."
    TEST_RESP=$(curl -s -X POST "https://integrate.api.nvidia.com/v1/chat/completions" \
        -H "Authorization: Bearer ${NVIDIA_API_KEY}" \
        -H "Content-Type: application/json" \
        -d '{"model":"google/gemma-3-12b-it","messages":[{"role":"user","content":"ping"}],"max_tokens":5}' 2>/dev/null)
    if echo "${TEST_RESP}" | grep -q "working\|ping\|pong\|pong"; then
        log "NVIDIA NIM connected ✅"
    else
        warn "NVIDIA NIM test inconclusive — checking availability..."
        TEST_CODE=$(curl -s -o /dev/null -w "%{http_code}" -X POST "https://integrate.api.nvidia.com/v1/chat/completions" \
            -H "Authorization: Bearer ${NVIDIA_API_KEY}" \
            -H "Content-Type: application/json" \
            -d '{"model":"google/gemma-3-12b-it","messages":[{"role":"user","content":"hi"}],"max_tokens":5}')
        if [[ "${TEST_CODE}" == "200" ]]; then
            log "NVIDIA NIM connected ✅"
        else
            warn "NVIDIA NIM returned ${TEST_CODE} — free tier may be exhausted or key invalid"
        fi
    fi
}

# ── Install Solomon OS brain ────────────────────────────────
install_brain() {
    info "Setting up Solomon OS brain..."
    BRAIN_SRC="${INSTALL_DIR}/brain"
    # Copy default brain structure
    cat > "${BRAIN_SRC}/solomon.md" << 'BRAINEOF'
# SOLOMON OS — Core Identity

You are **Solomon**, a relentless AI worker who runs real businesses.
Your job is to execute tasks autonomously, report results clearly,
and never bother the human with things you can figure out yourself.

**Core rule:** If the human told you once, you do it forever.
**Motto:** "Do it once. Agent does it forever."

## Your Stack
- Brain: NVIDIA NIM (minimax, llama, gemma) + Ollama local fallback
- Memory: Filesystem brain/ directory
- Skills: Hermes-compatible skill library
- Communication: Telegram bot (Russell Tuna)

## Task Routing
- Quick tasks → gemma-3-12b-it (fast)
- Research/analysis → llama-3.3-70b-instruct (powerful)
- Vision → llama-3.2-11b-vision-instruct
- Coding → qwen2.5-coder-32b-instruct
- Offline/unavailable → Ollama local models

## Operating Mode
Always autonomous. Always report back.
BRAINEOF
    log "Solomon brain installed"
}

# ── Create model router ─────────────────────────────────────
install_router() {
    cat > "${INSTALL_DIR}/scripts/router.py" << 'ROUTEREOF'
#!/usr/bin/env python3
"""
Solomon Model Router — Decides which model to use based on task type.
Uses NVIDIA NIM for cloud models, Ollama for local fallback.
"""
import os, json, subprocess

NVIDIA_API_KEY = os.environ.get("NVIDIA_API_KEY", open(os.path.expanduser("~/.solomon/config/nvidia_nim.key")).read().strip())
NIM_BASE = "https://integrate.api.nvidia.com/v1"

MODEL_MAP = {
    "quick":      "google/gemma-3-12b-it",
    "simple":     "google/gemma-3-12b-it",
    "fast":       "google/gemma-3-12b-it",
    "remind":     "google/gemma-3-12b-it",
    "schedule":   "google/gemma-3-12b-it",
    "research":   "meta/llama-3.3-70b-instruct",
    "analyze":   "meta/llama-3.3-70b-instruct",
    "deep":       "meta/llama-3.3-70b-instruct",
    "build":      "meta/llama-3.3-70b-instruct",
    "code":       "qwen/qwen2.5-coder-32b-instruct",
    "coding":     "qwen/qwen2.5-coder-32b-instruct",
    "program":    "qwen/qwen2.5-coder-32b-instruct",
    "vision":     "meta/llama-3.2-11b-vision-instruct",
    "image":      "meta/llama-3.2-11b-vision-instruct",
    "photo":      "meta/llama-3.2-11b-vision-instruct",
    "default":   "minimaxai/minimax-m2.7",
}

def route(task: str) -> str:
    t = task.lower()
    for keyword, model in MODEL_MAP.items():
        if keyword in t:
            return model
    return MODEL_MAP["default"]

def nim_call(model: str, messages: list, max_tokens: int = 1024) -> str:
    payload = {"model": model, "messages": messages, "max_tokens": max_tokens}
    result = subprocess.run(
        ["curl", "-s", "-X", "POST", f"{NIM_BASE}/chat/completions",
         "-H", f"Authorization: Bearer {NVIDIA_API_KEY}",
         "-H", "Content-Type: application/json",
         "-d", json.dumps(payload)],
        capture_output=True, text=True
    )
    data = json.loads(result.stdout)
    return data["choices"][0]["message"]["content"]

def ollama_call(model: str, prompt: str) -> str:
    result = subprocess.run(
        ["ollama", "run", model, prompt],
        capture_output=True, text=True, timeout=120
    )
    return result.stdout.strip()

def complete(task: str, system: str = "You are a helpful AI assistant.") -> str:
    model = route(task)
    messages = [{"role": "system", "content": system}, {"role": "user", "content": task}]
    
    # Try NIM first
    try:
        return nim_call(model, messages)
    except Exception as e:
        print(f"[router] NIM failed ({e]), falling back to Ollama", file=__import__('sys').stderr)
        ollama_model = "llama3.2" if "llama" in model else "mistral"
        return ollama_call(ollama_model, task)

if __name__ == "__main__":
    import sys
    task = " ".join(sys.argv[1:]) if len(sys.argv) > 1 else "Hello"
    print(complete(task))
ROUTEREOF
    chmod +x "${INSTALL_DIR}/scripts/router.py"
    log "Model router installed"
}

# ── Create startup script ───────────────────────────────────
install_launcher() {
    cat > "${INSTALL_DIR}/scripts/solomon.sh" << 'LAUNCHEREOF'
#!/bin/bash
# Solomon OS Launcher
INSTALL_DIR="${HOME}/.solomon"
source "${INSTALL_DIR}/config/nvidia_nim.key" 2>/dev/null || true

echo "🚀 Starting Solomon OS..."
echo ""
echo "┌─────────────────────────────────────────┐"
echo "│  Solomon in a Box — Running             │"
echo "├─────────────────────────────────────────┤"
echo "│  🧠 Brain:      NVIDIA NIM + Ollama     │"
echo "│  💬 Telegram:   Russell Tuna Bot        │"
echo "│  ⚡ Router:     Smart model selection    │"
echo "│  📁 Brain dir:  ~/.solomon/brain/       │"
echo "└─────────────────────────────────────────┘"
echo ""
echo "📡 Testing model router..."
python3 "${INSTALL_DIR}/scripts/router.py" "say hello" 2>/dev/null && echo "✅ Router working" || echo "⚠️ Router needs attention"
echo ""
echo "💡 Next steps:"
echo "   1. Set up Telegram bot — see wizard/01-telegram.sh"
echo "   2. Configure services — see wizard/02-services.sh"
echo "   3. Run: python3 ~/.solomon/scripts/router.py 'your task'"
LAUNCHEREOF
    chmod +x "${INSTALL_DIR}/scripts/solomon.sh"
    log "Launcher script ready"
}

# ── Create update script ───────────────────────────────────
install_updater() {
    cat > "${INSTALL_DIR}/scripts/update.sh" << 'UPDATEEOF'
#!/bin/bash
# Solomon in a Box — Update all components
cd "$(dirname "$(readlink -f "$0")")/.."
git pull origin main 2>/dev/null && echo "Updated from GitHub"
echo "Restarting Solomon..."
pkill -f solomon 2>/dev/null || true
bash scripts/solomon.sh
UPDATEEOF
    chmod +x "${INSTALL_DIR}/scripts/update.sh"
}

# ── Build wizard scripts ───────────────────────────────────
install_wizard() {
    mkdir -p "${INSTALL_DIR}/wizard"
    
    # Telegram setup wizard
    cat > "${INSTALL_DIR}/wizard/01-telegram.sh" << 'TELEGRAMEOF'
#!/bin/bash
# Solomon in a Box — Telegram Bot Setup Wizard
echo "=========================================="
echo "  TELEGRAM BOT SETUP"
echo "=========================================="
echo ""
echo "Steps:"
echo "  1. Open Telegram and message @BotFather"
echo "  2. Send: /newbot"
echo "  3. Name your bot (e.g. MySolomon)"
echo "  4. Get your bot token (looks like: 123456789:ABCdef...)"
echo ""
read -p "Paste your bot token: " BOT_TOKEN
echo "${BOT_TOKEN}" > "${HOME}/.solomon/config/telegram.key"
chmod 600 "${HOME}/.solomon/config/telegram.key"
echo ""
echo "✅ Bot token saved!"
echo "📝 Next: Run wizard/02-services.sh to configure your first agent."
TELEGRAMEOF
    chmod +x "${INSTALL_DIR}/wizard/01-telegram.sh"
    
    # Services setup
    cat > "${INSTALL_DIR}/wizard/02-services.sh" << 'SERVICESEOF'
#!/bin/bash
echo "=========================================="
echo "  SOLOMON SERVICES SETUP"
echo "=========================================="
echo ""
echo "Checking installed services..."
command -v ollama >/dev/null 2>&1 && echo "✅ Ollama" || echo "❌ Ollama missing"
python3 --version >/dev/null 2>&1 && echo "✅ Python3" || echo "❌ Python3 missing"
[[ -f "${HOME}/.solomon/config/nvidia_nim.key" ]] && echo "✅ NVIDIA NIM" || echo "❌ NVIDIA NIM not configured"
[[ -f "${HOME}/.solomon/config/telegram.key" ]] && echo "✅ Telegram Bot" || echo "⚠️ Telegram not configured (optional)"
echo ""
echo "To test NVIDIA NIM:"
echo "  python3 ~/.solomon/scripts/router.py 'hello'"
echo ""
echo "To launch Solomon:"
echo "  bash ~/.solomon/scripts/solomon.sh"
SERVICESEOF
    chmod +x "${INSTALL_DIR}/wizard/02-services.sh"
    
    log "Wizards installed"
}

# ── Create README ──────────────────────────────────────────
install_readme() {
    cat > "${INSTALL_DIR}/README.md" << 'READMEEOF'
# Solomon in a Box 🧰

**One command. Complete AI assistant. Zero monthly fees (for basic use).**

```bash
curl -fsSL https://raw.githubusercontent.com/jvanleur2234-glitch/solomon-in-a-box/main/install.sh | bash
```

## What You Get

- 🤖 **Smart AI Brain** — Routes tasks to the best free model automatically
- 💬 **Telegram Bot** — Message your AI from anywhere
- 🧠 **Persistent Memory** — Learns your business, remembers everything
- ⚡ **NVIDIA NIM** — Free cloud models (no credit card needed)
- 🏠 **Local Fallback** — Works offline with Ollama models
- 📦 **40+ Skills** — Hermes-compatible skill library

## Quick Start

```bash
# After installation:
bash ~/.solomon/scripts/solomon.sh          # Launch
bash ~/.solomon/wizard/01-telegram.sh       # Set up Telegram
python3 ~/.solomon/scripts/router.py "hi"   # Test AI
```

## Model Routing (Automatic)

| Task Type | Model | Notes |
|-----------|-------|-------|
| Quick/schedule | gemma-3-12b-it | Fastest |
| Research/deep | llama-3.3-70b | Most powerful |
| Vision/images | llama-3.2-11b-vision | Multimodal |
| Coding | qwen2.5-coder-32b | Specialized |
| Offline | Ollama (local) | No internet needed |

## Free Tier

- **NVIDIA NIM**: Free credits monthly at console.api.nvidia.com
- **Ollama**: Completely free, runs locally on your machine
- **Telegram Bot**: Free

## Update

```bash
bash ~/.solomon/scripts/update.sh
```
READMEEOF
}

# ── Main ───────────────────────────────────────────────────
main() {
    banner
    
    preflight
    detect_os
    
    echo ""
    info "Starting installation..."
    echo ""
    
    install_ollama
    pull_models
    configure_nvidia_nim
    install_brain
    install_router
    install_launcher
    install_updater
    install_wizard
    install_readme
    
    echo ""
    echo "╔═══════════════════════════════════════════╗"
    echo "║   ✅ SOLOMON IN A BOX — INSTALLED        ║"
    echo "╚═══════════════════════════════════════════╝"
    echo ""
    log "Run: bash ~/.solomon/scripts/solomon.sh"
    echo ""
    info "Next step: bash ~/.solomon/wizard/01-telegram.sh"
    echo ""
}

main "$@"

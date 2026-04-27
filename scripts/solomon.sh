#!/bin/bash
# Solomon OS Launcher
# Usage: bash ~/.solomon/scripts/solomon.sh

INSTALL_DIR="${HOME}/.solomon"

echo ""
echo "╔═══════════════════════════════════════════════════╗"
echo "║         🚀 SOLOMON IN A BOX                       ║"
echo "║         Your AI Employee — Running                ║"
echo "╚═══════════════════════════════════════════════════╝"
echo ""

# Load NVIDIA key if exists
if [[ -f "${INSTALL_DIR}/config/nvidia_nim.key" ]]; then
    export NVIDIA_API_KEY=$(cat "${INSTALL_DIR}/config/nvidia_nim.key")
    echo "✅ NVIDIA NIM: configured"
else
    echo "⚠️  NVIDIA NIM: not configured (run wizard/01-nvidia.sh)"
fi

# Check Ollama
if command -v ollama >/dev/null 2>&1; then
    echo "✅ Ollama: installed"
    echo "   Models: $(ollama list 2>/dev/null | grep -c SIZE || echo 0) installed"
else
    echo "⚠️  Ollama: not installed"
fi

# Check Telegram
if [[ -f "${INSTALL_DIR}/config/telegram.key" ]]; then
    echo "✅ Telegram bot: configured"
else
    echo "⚠️  Telegram bot: not configured (run wizard/01-telegram.sh)"
fi

echo ""
echo "┌───────────────────────────────────────────────────┐"
echo "│  📁 Brain dir:  ${INSTALL_DIR}/brain/         │"
echo "│  🔀 Model router: ${INSTALL_DIR}/scripts/router.py│"
echo "│  ⚡ Quick test:   python3 router.py 'hi'        │"
echo "└───────────────────────────────────────────────────┘"
echo ""
echo "💡 Try:"
echo "   python3 ~/.solomon/scripts/router.py 'research AI trends for real estate'"
echo "   python3 ~/.solomon/scripts/router.py 'write me a cold email to a realtor'"
echo "   python3 ~/.solomon/scripts/router.py 'code a landing page for my AI agency'"
echo ""

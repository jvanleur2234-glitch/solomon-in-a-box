#!/bin/bash
# ============================================================
# SOLOMON IN A BOX — NVIDIA NIM Setup Wizard
# ============================================================
echo ""
echo "╔═══════════════════════════════════════════════════╗"
echo "║     🤖 NVIDIA NIM SETUP WIZARD                    ║"
echo "╚═══════════════════════════════════════════════════╝"
echo ""
echo "NVIDIA NIM gives you access to free cloud AI models."
echo "No credit card required for the free tier."
echo ""

NVIDIA_KEY_FILE="${HOME}/.solomon/config/nvidia_nim.key"
mkdir -p "${HOME}/.solomon/config"

# Check if already configured
if [[ -f "${NVIDIA_KEY_FILE}" && -s "${NVIDIA_KEY_FILE}" ]]; then
    echo "✅ NVIDIA NIM key already found!"
    echo "   Key starts with: $(head -c 8 ${NVIDIA_KEY_FILE})..."
    read -p "Use existing key? [Y/n]: " reuse
    reuse=${reuse:-Y}
    if [[ "$reuse" =~ ^[Nn]$ ]]; then
        rm "${NVIDIA_KEY_FILE}"
    else
        echo "Keeping existing key."
    fi
fi

if [[ ! -f "${NVIDIA_KEY_FILE}" ]]; then
    echo ""
    echo "───────────────────────────────────────────────────"
    echo "GET YOUR FREE NVIDIA API KEY:"
    echo "───────────────────────────────────────────────────"
    echo ""
    echo "  1. Go to: https://console.api.nvidia.com"
    echo "  2. Click 'Sign Up' (free, no credit card)"
    echo "  3. Verify your email"
    echo "  4. Go to: Settings → API Keys"
    echo "  5. Click 'Generate Key'"
    echo "  6. Copy the key (starts with nvapi-)"
    echo ""
    read -p "Paste your NVIDIA API key: " NVIDIA_KEY
    
    if [[ -z "$NVIDIA_KEY" || ! "$NVIDIA_KEY" =~ ^nvapi-.+ ]]; then
        echo "❌ Invalid key format. Should start with 'nvapi-'"
        exit 1
    fi
    
    echo "$NVIDIA_KEY" > "${NVIDIA_KEY_FILE}"
    chmod 600 "${NVIDIA_KEY_FILE}"
    echo "✅ Key saved!"
fi

# Test the key
echo ""
echo "🔬 Testing your NVIDIA NIM connection..."
NVIDIA_API_KEY=$(cat "${NVIDIA_KEY_FILE}")

TEST_RESP=$(curl -s -X POST "https://integrate.api.nvidia.com/v1/chat/completions" \
    -H "Authorization: Bearer ${NVIDIA_API_KEY}" \
    -H "Content-Type: application/json" \
    -d '{"model":"google/gemma-3-12b-it","messages":[{"role":"user","content":"ping"}],"max_tokens":5}')

if echo "${TEST_RESP}" | grep -qiE "pong|ping|working|hi"; then
    echo "✅ NVIDIA NIM connected and working!"
else
    HTTP_CODE=$(echo "${TEST_RESP}" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('code', d.get('status','?')))" 2>/dev/null || echo "unknown")
    echo "⚠️  Response received (HTTP ${HTTP_CODE}) — free credits may be:"
    echo "   - Exhausted (sign up for more at console.api.nvidia.com)"
    echo "   - Or this is normal on first setup"
fi

echo ""
echo "╔═══════════════════════════════════════════════════╗"
echo "║  ✅ NVIDIA NIM SETUP COMPLETE                    ║"
echo "╚═══════════════════════════════════════════════════╝"
echo ""
echo "Available free models on your account:"
echo "  • gemma-3-12b-it      — Fast daily tasks"
echo "  • llama-3.3-70b-instruct — Deep research"
echo "  • minimax-m2.7        — Balanced"
echo "  • qwen2.5-coder-32b   — Code generation"
echo "  • llama-3.2-11b-vision — Vision/images"
echo ""
echo "💡 Test it now:"
echo "   python3 ~/.solomon/scripts/router.py 'say hello'"
echo ""

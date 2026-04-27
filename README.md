# Solomon in a Box 🧰

> **One command. Complete AI employee. Zero monthly fees for basic use.**

```bash
curl -fsSL https://raw.githubusercontent.com/jvanleur2234-glitch/solomon-in-a-box/main/install.sh | bash
```

## What You Get

| | |
|---|---|
| 🤖 **Smart AI Brain** | Routes tasks to the best free model automatically |
| 💬 **Telegram Bot** | Message your AI from anywhere — like WhatsApp but for your AI |
| 🧠 **Persistent Memory** | Learns your business, remembers everything |
| ⚡ **NVIDIA NIM** | Free cloud AI models (gemma, llama, minimax, qwen) |
| 🏠 **Local Fallback** | Ollama models work offline — no internet required |
| 📦 **40+ Skills** | Hermes-compatible skill library |
| 🔄 **Self-Updating** | One command to update everything |

## Quick Start

```bash
# After installation:
bash ~/.solomon/scripts/solomon.sh          # Launch & status check
python3 ~/.solomon/scripts/router.py "hi"  # Test AI
bash ~/.solomon/wizard/01-telegram.sh       # Set up Telegram bot
bash ~/.solomon/wizard/02-nvidia.sh        # Configure NVIDIA NIM
```

## How It Works

```
┌─────────────────────────────────────────────────────┐
│  YOU: "Build me a cold email template for realtors"│
└──────────────────────┬──────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────┐
│              SOLOMON MODEL ROUTER                  │
│   keyword "cold email" → meta/llama-3.3-70b        │
└──────────────────────┬──────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────┐
│              NVIDIA NIM (free tier)                │
│   → llama-3.3-70b-instruct                         │
│   → or Ollama fallback (completely free)           │
└─────────────────────────────────────────────────────┘
```

## Model Routing (Automatic)

| Task | Model | Why |
|------|-------|-----|
| Quick replies, schedules, reminders | `gemma-3-12b-it` | Fastest, lowest latency |
| Research, reports, deep analysis | `llama-3.3-70b-instruct` | Most powerful |
| Code, debugging, scripts | `qwen2.5-coder-32b-instruct` | Specialized for code |
| Vision, image analysis | `llama-3.2-11b-vision-instruct` | Multimodal |
| Everything else | `minimax-m2.7` | Balanced |
| No internet | Ollama (local) | Works offline |

## Pricing

| | Cost |
|---|---|
| Ollama local models | **$0** — runs on your machine |
| NVIDIA NIM models | **$0** — free tier credits monthly |
| Telegram bot | **$0** — free |
| **Total for basic use** | **$0/month** |

When you outgrow free tier → add a credit card to NVIDIA NIM for more credits.

## Requirements

- Linux, macOS, or WSL
- Internet connection (for cloud models)
- 8GB+ RAM (for local Ollama models)

## Architecture

```
solomon-in-a-box/
├── install.sh           # One-command installer
├── scripts/
│   ├── router.py       # Smart model router
│   ├── solomon.sh      # Launcher & status
│   └── update.sh       # Auto-updater
├── wizard/
│   ├── 01-telegram.sh  # Telegram bot setup
│   └── 02-nvidia.sh    # NVIDIA NIM setup
└── brain/
    └── solomon.md      # Core identity & memory
```

## Why This Exists

AI tools are too hard to set up. You shouldn't need to:
- Spend 40 minutes configuring an AI agent (watch the Hermes video)
- Manage 5 different API keys and dashboards
- Pay $100+/month for a personal AI

Solomon in a Box: **install it once, use it forever, pay nothing.**

## License

MIT — use it, sell it, build on it.

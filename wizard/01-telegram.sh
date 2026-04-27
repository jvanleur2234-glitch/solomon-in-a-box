#!/bin/bash
# ============================================================
# SOLOMON IN A BOX — Telegram Bot Setup Wizard
# ============================================================
echo ""
echo "╔═══════════════════════════════════════════════════╗"
echo "║     💬 TELEGRAM BOT SETUP WIZARD                  ║"
echo "╚═══════════════════════════════════════════════════╝"
echo ""
echo "This wizard creates your Telegram bot so you can"
echo "message Solomon from anywhere on any device."
echo ""
echo "───────────────────────────────────────────────────"
echo "STEP 1: Create your bot on Telegram"
echo "───────────────────────────────────────────────────"
echo ""
echo "  1. Open Telegram and search for: @BotFather"
echo "  2. Send this command: /newbot"
echo "  3. Give your bot a name (e.g. MySolomon)"
echo "  4. Give your bot a username (e.g. MySolomonBot)"
echo "  5. BotFather will give you a TOKEN like:"
echo "     123456789:ABCdefGHIjklMNOpqrsTUVwxyz_ABCDEFGHI"
echo ""
read -p "Paste your bot token here: " BOT_TOKEN
echo ""
if [[ -z "$BOT_TOKEN" || ! "$BOT_TOKEN" =~ ^[0-9]+:[A-Za-z0-9_-]+$ ]]; then
    echo "❌ Invalid token format. Should look like: 123456789:ABCdef..."
    exit 1
fi

mkdir -p "${HOME}/.solomon/config"
echo "$BOT_TOKEN" > "${HOME}/.solomon/config/telegram.key"
chmod 600 "${HOME}/.solomon/config/telegram.key"

echo ""
echo "✅ Bot token saved to: ${HOME}/.solomon/config/telegram.key"
echo ""
echo "───────────────────────────────────────────────────"
echo "STEP 2: Get your Telegram user ID"
echo "───────────────────────────────────────────────────"
echo ""
echo "  1. Search for: @userinfobot on Telegram"
echo "  2. Send any message to it"
echo "  3. It will reply with your numeric user ID"
echo ""
read -p "Enter your Telegram user ID (numbers only): " USER_ID
echo ""

if [[ -n "$USER_ID" ]]; then
    echo "$USER_ID" > "${HOME}/.solomon/config/telegram_allow.txt"
    chmod 600 "${HOME}/.solomon/config/telegram_allow.txt"
    echo "✅ User ID saved — only you can message the bot"
fi

echo ""
echo "╔═══════════════════════════════════════════════════╗"
echo "║  ✅ TELEGRAM SETUP COMPLETE                       ║"
echo "╚═══════════════════════════════════════════════════╝"
echo ""
echo "📝 NEXT STEPS:"
echo "   1. Message your bot on Telegram to activate it"
echo "   2. Run: wizard/02-services.sh  to test everything"
echo "   3. Run: scripts/solomon.sh     to launch Solomon"
echo ""

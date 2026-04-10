#!/bin/bash
# =============================================================
#  Design Week 2026 — One-Click Deploy Script
#  Run this from YOUR LOCAL MACHINE (not the server):
#    bash deploy.sh
# =============================================================

SERVER="75.119.140.78"
PORT="22"
USER="admin"
PASS="Asad9696"
REMOTE_DIR="/home/admin/designweek-bot"
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "=================================================="
echo "  Design Week 2026 Bot — Deploying to $SERVER"
echo "=================================================="

# Check sshpass
if ! command -v sshpass &> /dev/null; then
    echo ""
    echo "⚠️  'sshpass' not found. Install it first:"
    echo ""
    echo "   Mac:    brew install hudochenkov/sshpass/sshpass"
    echo "   Ubuntu: sudo apt install sshpass"
    echo "   Windows: Use Git Bash or WSL with apt install sshpass"
    echo ""
    exit 1
fi

SSH="sshpass -p '$PASS' ssh -o StrictHostKeyChecking=no -p $PORT $USER@$SERVER"
SCP="sshpass -p '$PASS' scp -o StrictHostKeyChecking=no -P $PORT"

echo ""
echo "📡 Step 1/4 — Testing connection..."
sshpass -p "$PASS" ssh -o StrictHostKeyChecking=no -p "$PORT" "$USER@$SERVER" "echo '✅ Connection OK'" || {
    echo "❌ Cannot connect. Check server/password."
    exit 1
}

echo ""
echo "📂 Step 2/4 — Creating remote directory..."
sshpass -p "$PASS" ssh -o StrictHostKeyChecking=no -p "$PORT" "$USER@$SERVER" "mkdir -p $REMOTE_DIR"

echo ""
echo "📤 Step 3/4 — Uploading project files..."
sshpass -p "$PASS" scp -o StrictHostKeyChecking=no -P "$PORT" -r \
    "$PROJECT_DIR/bot" \
    "$PROJECT_DIR/scripts" \
    "$PROJECT_DIR/requirements.txt" \
    "$PROJECT_DIR/.env" \
    "$PROJECT_DIR/deployment" \
    "$USER@$SERVER:$REMOTE_DIR/"

echo ""
echo "⚙️  Step 4/4 — Running server setup..."
sshpass -p "$PASS" ssh -o StrictHostKeyChecking=no -p "$PORT" "$USER@$SERVER" "bash $REMOTE_DIR/deployment/server_setup.sh"

echo ""
echo "=================================================="
echo "  ✅ Deploy complete!"
echo "  Bot is running as a systemd service."
echo "  Check status: ssh admin@$SERVER 'systemctl status designweek-bot'"
echo "=================================================="

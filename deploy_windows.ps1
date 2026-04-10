# =============================================================
#  Design Week 2026 — Windows PowerShell Deploy Script
#  Run in PowerShell:
#    cd "C:\Users\esadh\Downloads\designweek.telegram.support.bot-main\designweek.telegram.support.bot-main"
#    powershell -ExecutionPolicy Bypass -File deploy_windows.ps1
# =============================================================

$SERVER = "75.119.140.78"
$USER = "root"
$PASS = "DesignWeek2026!"
$REMOTE_DIR = "/home/admin/designweek-bot"

Write-Host ""
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host "  Design Week 2026 Bot - Deploying to $SERVER" -ForegroundColor Cyan
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Upload files via SCP
Write-Host "[1/3] Uploading files to server..." -ForegroundColor Yellow

# Create remote directory
ssh -o StrictHostKeyChecking=no "${USER}@${SERVER}" "mkdir -p $REMOTE_DIR/bot $REMOTE_DIR/scripts $REMOTE_DIR/deployment"

# Upload project files
scp -o StrictHostKeyChecking=no -r `
    ".\bot" `
    ".\scripts" `
    ".\requirements.txt" `
    ".\.env" `
    ".\deployment" `
    "${USER}@${SERVER}:${REMOTE_DIR}/"

if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: File upload failed. Check your SSH connection." -ForegroundColor Red
    exit 1
}
Write-Host "  Files uploaded successfully!" -ForegroundColor Green

# Step 2: Run setup on server
Write-Host ""
Write-Host "[2/3] Setting up server environment..." -ForegroundColor Yellow

$SETUP_SCRIPT = @'
#!/bin/bash
set -e
REMOTE_DIR="/home/admin/designweek-bot"
SERVICE_NAME="designweek-bot"

echo ""
echo "=== Server Setup Starting ==="

# System packages
echo "[1/5] Installing system packages..."
sudo apt-get update -qq 2>/dev/null
sudo apt-get install -y -qq python3 python3-pip python3-venv 2>/dev/null

# Virtual environment
echo "[2/5] Setting up Python virtual environment..."
cd "$REMOTE_DIR"
if [ ! -d "venv" ]; then
    python3 -m venv venv
fi
source venv/bin/activate

# Install dependencies
echo "[3/5] Installing Python dependencies..."
pip install --upgrade pip -q 2>/dev/null
pip install -r requirements.txt -q 2>/dev/null

# Create database and operators
echo "[4/5] Creating database and operators..."
python scripts/create_operators_sqlite.py

# Systemd service
echo "[5/5] Setting up systemd service..."
sudo tee /etc/systemd/system/$SERVICE_NAME.service > /dev/null << SVCEOF
[Unit]
Description=Design Week 2026 Telegram Bot
After=network.target

[Service]
Type=simple
User=admin
WorkingDirectory=$REMOTE_DIR
ExecStart=$REMOTE_DIR/venv/bin/python -m bot.main
Restart=always
RestartSec=10
Environment=PYTHONUNBUFFERED=1
EnvironmentFile=$REMOTE_DIR/.env

[Install]
WantedBy=multi-user.target
SVCEOF

sudo systemctl daemon-reload
sudo systemctl enable $SERVICE_NAME 2>/dev/null
sudo systemctl restart $SERVICE_NAME

echo ""
echo "=== Setup Complete ==="
sudo systemctl status $SERVICE_NAME --no-pager -l 2>/dev/null | head -15
echo ""
echo "Bot is running! Web panel: http://75.119.140.78:8000"
'@

ssh -o StrictHostKeyChecking=no "${USER}@${SERVER}" $SETUP_SCRIPT

if ($LASTEXITCODE -ne 0) {
    Write-Host "WARNING: Some setup steps may have had issues. Check output above." -ForegroundColor Yellow
} else {
    Write-Host "  Server setup complete!" -ForegroundColor Green
}

# Done
Write-Host ""
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host "  DEPLOY COMPLETE!" -ForegroundColor Green
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Bot:       Running on server" -ForegroundColor White
Write-Host "  Web Panel: http://75.119.140.78:8000/login" -ForegroundColor White
Write-Host "  Password:  DesignWeek@123 (all operators)" -ForegroundColor White
Write-Host ""
Write-Host "  Useful SSH commands:" -ForegroundColor Gray
Write-Host "    ssh admin@75.119.140.78 'journalctl -u designweek-bot -f'" -ForegroundColor Gray
Write-Host "    ssh admin@75.119.140.78 'sudo systemctl restart designweek-bot'" -ForegroundColor Gray
Write-Host ""

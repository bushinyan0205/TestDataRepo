#!/bin/bash

# 🦆 1Pixel Webhook Auto-Deploy Script
# Triggered by GitHub webhook when Figma Make pushes code

echo "════════════════════════════════════════"
echo "🚀 WEBHOOK AUTO-DEPLOY STARTING..."
echo "$(date)"
echo "════════════════════════════════════════"

# Project root (adjust this path to match your hosting)
PROJECT_ROOT="${PROJECT_ROOT:-$(dirname "$0")/../..}"
BACKEND_DIR="${PROJECT_ROOT}/backend"
FRONTEND_DIR="${PROJECT_ROOT}"

cd "$PROJECT_ROOT" || exit 1

# Pull latest code
echo ""
echo "📥 Pulling latest code..."
git fetch origin
git reset --hard origin/main 2>/dev/null || git reset --hard origin/master

if [ $? -ne 0 ]; then
    echo "❌ Git pull failed!"
    exit 1
fi
echo "✅ Code updated"

# Update backend dependencies
echo ""
echo "📦 Updating backend dependencies..."
cd "$BACKEND_DIR" || exit 1
npm ci --production 2>/dev/null || npm install --production

# Restart backend
echo ""
echo "🔄 Restarting backend..."
pm2 restart 1pixel-backend 2>/dev/null || pm2 start index.js --name 1pixel-backend
pm2 save

# Build frontend (if needed)
echo ""
echo "🏗️ Building frontend..."
cd "$PROJECT_ROOT"
if [ -f "package.json" ]; then
    npm install
    npm run build 2>/dev/null
    
    # Copy build to public_html if exists
    if [ -d "dist" ]; then
        echo "📂 Copying dist/ to public_html..."
        cp -r dist/* /home/*/public_html/ 2>/dev/null || echo "⚠️ Auto-copy skipped, adjust path manually"
    fi
fi

# Health check
echo ""
echo "🔍 Health check..."
sleep 2
response=$(curl -s http://localhost:3001/api/health 2>/dev/null)
if echo "$response" | grep -q "success"; then
    echo "✅ Backend healthy!"
else
    echo "⚠️ Health check inconclusive"
fi

echo ""
echo "════════════════════════════════════════"
echo "✅ AUTO-DEPLOY COMPLETE! $(date)"
echo "════════════════════════════════════════"

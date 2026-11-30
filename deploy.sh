
#!/bin/bash

set -Eeuo pipefail

# Project root directory
PROJECT_DIR="/home/ubuntu/projects/tarot-server"

BACKEND_DIR="$PROJECT_DIR/server"
ADMIN_DIR="$PROJECT_DIR/admin"

PM2_APP="tarot-backend"
ADMIN_PM2_APP="tarot-admin"
ADMIN_PORT="4173"

echo "================================"
echo "Starting deployment"
echo "================================"

# 1. Get latest GitHub code
cd "$PROJECT_DIR"
git pull --ff-only origin main

# 2. Install backend dependencies
echo "Installing backend dependencies..."
cd "$BACKEND_DIR"
npm ci

# 3. Run backend tests
echo "Running backend tests..."
npm test --if-present

# 4. Build admin frontend
echo "Building admin frontend..."
cd "$ADMIN_DIR"
npm ci
npm run build

# 5. Start or reload PM2 static server
if pm2 describe "$ADMIN_PM2_APP" >/dev/null 2>&1; then
    pm2 reload "$ADMIN_PM2_APP"
else
    pm2 serve "$ADMIN_DIR/dist" "$ADMIN_PORT" \
        --name "$ADMIN_PM2_APP" --spa
fi

# 6. Reload backend
echo "Reloading backend..."
pm2 reload "$PM2_APP" --update-env

# 7. Save PM2 processes
pm2 save

echo "================================"
echo "Deployment completed!"
echo "================================"

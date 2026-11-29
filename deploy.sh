
#!/bin/bash

set -Eeuo pipefail

echo "================================"
echo "Starting deployment"
echo "================================"

: "${PROJECT_DIR:?PROJECT_DIR is required}"
: "${BACKEND_DIR:?BACKEND_DIR is required}"
: "${DEPLOY_BRANCH:?DEPLOY_BRANCH is required}"
: "${PM2_APP:?PM2_APP is required}"

# 1. Get latest GitHub code
cd "$PROJECT_DIR"

echo "Pulling latest code..."

git fetch origin "$DEPLOY_BRANCH"
git merge --ff-only "origin/$DEPLOY_BRANCH"

# 2. Install backend dependencies
echo "Installing backend dependencies..."

cd "$BACKEND_DIR"
npm ci

# 3. Run backend tests
echo "Running backend tests..."

npm test --if-present

# 4. Build frontend if configured
if [[ -n "${FRONTEND_DIR:-}" ]]; then

    echo "Installing frontend dependencies..."

    cd "$FRONTEND_DIR"
    npm ci

    echo "Running frontend tests..."

    npm test --if-present

    echo "Building frontend..."

    npm run build

    echo "Frontend build completed."

fi

# 5. Reload backend using PM2
echo "Reloading backend..."

pm2 reload "$PM2_APP" --update-env

echo "================================"
echo "DEPLOYMENT SUCCESSFUL"
echo "================================"


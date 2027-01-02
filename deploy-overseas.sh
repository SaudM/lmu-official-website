#!/bin/bash
set -euo pipefail

# ==============================================================================
# Overseas Deployment Script for LMU Web (lmuai.ai on Singapore 8.222.155.17)
# Target: work@8.222.155.17:/home/work/lmu-web-overseas
# ==============================================================================

REMOTE_USER="work"
REMOTE_HOST="8.222.155.17"
REMOTE_PATH="/home/work/lmu-web-overseas"
LOCAL_PATH="./"
BUILD_DIR=".deploy_build_overseas"
VERSION=$(date +%Y%m%d%H%M%S)

EXCLUDE_PATTERNS=(
    ".git*"
    ".idea"
    ".claude"
    ".vscode"
    ".DS_Store"
    "deploy.sh"
    "deploy-overseas.sh"
    "*.log"
    ".deploy_build*"
    "implementation_plan.md"
)

GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}=== LMU Web Overseas Deployment (lmuai.ai) ===${NC}"
echo -e "Target: ${YELLOW}${REMOTE_USER}@${REMOTE_HOST}:${REMOTE_PATH}${NC}"
echo -e "Version ID: ${YELLOW}${VERSION}${NC}"

if [ ! -f "index.html" ]; then
    echo -e "${RED}Error: index.html not found. Run from repo root.${NC}"
    exit 1
fi

if [[ "${1:-}" != "--dry-run" ]]; then
    read -p "Are you sure you want to deploy overseas lmuai.ai? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${RED}Deployment cancelled.${NC}"
        exit 1
    fi
fi

echo -e "${GREEN}Preparing build directory...${NC}"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

RSYNC_EXCLUDES=""
for pattern in "${EXCLUDE_PATTERNS[@]}"; do
    RSYNC_EXCLUDES="$RSYNC_EXCLUDES --exclude='$pattern'"
done
eval "rsync -a $RSYNC_EXCLUDES $LOCAL_PATH $BUILD_DIR/"

echo -e "${GREEN}Injecting asset versions into HTML files...${NC}"
find "$BUILD_DIR" -name "*.html" -type f | while read -r html_file; do
    sed -i '' "s|href=\"\([^/][^\":]*\.css\)\"|href=\"\1?v=$VERSION\"|g" "$html_file"
    sed -i '' "s|href=\"/\([^\":]*\.css\)\"|href=\"/\1?v=$VERSION\"|g" "$html_file"
    sed -i '' "s|src=\"\([^/][^\":]*\.js\)\"|src=\"\1?v=$VERSION\"|g" "$html_file"
    sed -i '' "s|src=\"/\([^\":]*\.js\)\"|src=\"/\1?v=$VERSION\"|g" "$html_file"
done

if [[ "${1:-}" == "--dry-run" ]]; then
    echo -e "${YELLOW}Running in DRY-RUN mode...${NC}"
    RSYNC_OPTS="-avzn"
else
    RSYNC_OPTS="-avz"
fi

eval "rsync $RSYNC_OPTS --delete --chmod=Du=rwx,Dg=rx,Do=rx,Fu=rw,Fg=r,Fo=r $BUILD_DIR/ $REMOTE_USER@$REMOTE_HOST:$REMOTE_PATH/"
echo -e "${GREEN}✅ Overseas deployment successful! (Version: $VERSION)${NC}"
rm -rf "$BUILD_DIR"

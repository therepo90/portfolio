#!/usr/bin/env sh
# Deploy production build to GitHub Pages repo.
# Usage: npm run push-pages   (env overrides: PAGES_REPO, PAGES_BRANCH)
set -e

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/build"
REPO_URL="${PAGES_REPO:-git@github.com:therepo90/therepo90.github.io.git}"
BRANCH="${PAGES_BRANCH:-master}"
TARGET="$ROOT/tmp/$(basename "$REPO_URL" .git)"

if [ ! -f "$BUILD_DIR/index.html" ]; then
    echo "No build found in $BUILD_DIR. Run \"npm run build-prod\" first." >&2
    exit 1
fi

# 1. Clone or update the pages repo.
if [ -d "$TARGET/.git" ]; then
    # fetch + hard reset instead of pull: survives remote force pushes and local leftovers
    git -C "$TARGET" fetch origin "$BRANCH"
    git -C "$TARGET" checkout -B "$BRANCH" "origin/$BRANCH"
    git -C "$TARGET" reset --hard
    git -C "$TARGET" clean -fdx
else
    mkdir -p "$ROOT/tmp"
    git clone --branch "$BRANCH" "$REPO_URL" "$TARGET"
fi

# 2. Replace contents with the build output (keep .git, CNAME, .nojekyll).
find "$TARGET" -mindepth 1 -maxdepth 1 \
    ! -name .git ! -name CNAME ! -name .nojekyll \
    -exec rm -rf {} +
cp -R "$BUILD_DIR"/. "$TARGET"/

# 3. Commit and force push.
git -C "$TARGET" add -A
if [ -z "$(git -C "$TARGET" status --porcelain)" ]; then
    echo "Nothing changed, skipping commit."
else
    SRC_SHA="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || true)"
    MSG="Deploy $(date -u +%Y-%m-%dT%H:%M:%SZ)${SRC_SHA:+ (portfolio $SRC_SHA)}"
    git -C "$TARGET" commit -m "$MSG"
fi
git -C "$TARGET" push --force origin "HEAD:$BRANCH"
echo "Deployed to $REPO_URL ($BRANCH)."

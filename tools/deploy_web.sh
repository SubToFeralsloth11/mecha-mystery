#!/usr/bin/env bash
# Export the Web build (no threads: works on GitHub Pages without COOP/COEP headers)
# and publish it to the gh-pages branch.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$(pwd)"
OUT="$ROOT/build/web"
mkdir -p "$OUT"
~/.agents/bin/heavy 300 godot --headless --path "$ROOT" --export-release "Web" "$OUT/index.html"
touch "$OUT/.nojekyll"
REMOTE="$(git -C "$ROOT" remote get-url origin)"
TMP="$(mktemp -d)"
cp -R "$OUT/." "$TMP/"
cd "$TMP"
git init -q -b gh-pages
git add -A
git -c user.name="$(git -C "$ROOT" config user.name || echo deploy)" -c user.email="$(git -C "$ROOT" config user.email || echo deploy@local)" \
	commit -qm "Deploy web build $(git -C "$ROOT" rev-parse --short HEAD)"
git push -qf "$REMOTE" gh-pages
rm -rf "$TMP"
echo "deployed"

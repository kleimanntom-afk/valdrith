#!/bin/bash
# Publish build/win/Valdrith.exe + build/valdrith.apk to the "updates" branch (orphan, force-pushed).
# usage: tools/publish_update.sh <code> <name> "<notes>"
set -e
CODE=$1; NAME=$2; NOTES=$3
ROOT=$(cd "$(dirname "$0")/.." && pwd)
W=$(mktemp -d)
mkdir -p "$W/win"
split -b 45M -d "$ROOT/build/win/Valdrith.exe" "$W/win/Valdrith.exe.part"
cp "$ROOT/build/valdrith.apk" "$W/Valdrith.apk"
SHA=$(sha256sum "$ROOT/build/win/Valdrith.exe" | cut -d' ' -f1)
PARTS=$(cd "$W" && ls win/ | sed 's/^/"win\//;s/$/"/' | paste -sd, -)
python3 - "$W/version.json" "$CODE" "$NAME" "$NOTES" "$SHA" "$PARTS" <<'P'
import json, sys
out, code, name, notes, sha, parts = sys.argv[1:]
json.dump({"code": int(code), "name": name, "notes": notes,
  "win": {"parts": json.loads("[" + parts + "]"), "sha256": sha},
  "apk": {"file": "Valdrith.apk"}}, open(out, "w"), ensure_ascii=False, indent=1)
P
cd "$W"
git init -q -b updates
git add -A
git -c user.name="Valdrith Build" -c user.email="noreply@anthropic.com" commit -qm "Valdrith $NAME"
git push -f "$(cd "$ROOT" && git remote get-url origin)" updates:updates
echo "published $NAME ($CODE) from $W"

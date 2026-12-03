#!/usr/bin/env bash
# Esegue Godot 4.7 sul progetto, scaricandolo la prima volta in ~/.cache.
# Davide ha autorizzato in modo permanente Claude a scaricarlo ed eseguirlo:
# non va chiesto (vedi CLAUDE.md).
# Uso: tools/godot.sh [argomenti di Godot], per esempio:
#   tools/godot.sh --headless --path . --import
set -euo pipefail
VERSION="4.7-stable"
DIR="${GODOT_DIR:-$HOME/.cache/godot-$VERSION}"
BIN="$DIR/Godot_v${VERSION}_linux.x86_64"
if [ ! -x "$BIN" ]; then
  mkdir -p "$DIR"
  curl -sSL --retry 3 -o "$DIR/godot.zip" \
    "https://github.com/godotengine/godot/releases/download/${VERSION}/Godot_v${VERSION}_linux.x86_64.zip"
  unzip -oq "$DIR/godot.zip" -d "$DIR"
  rm -f "$DIR/godot.zip"
  chmod +x "$BIN"
fi
exec "$BIN" "$@"

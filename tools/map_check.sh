#!/usr/bin/env bash
# I controlli della vetrina della mappa su uno schermo finto (gli shader si compilano
# solo così). Esce con codice 1 se un controllo non passa o se c'è uno SHADER ERROR.
# Uso: tools/map_check.sh [file di log]
set -uo pipefail
cd "$(dirname "$0")/.."
LOG="${1:-${TMPDIR:-/tmp}/map_check.log}"
# Il limite di tempo: se uno script si rompe a metà, la scena non si chiude da sola.
timeout 2400 xvfb-run -a -s "-screen 0 1920x1080x24" tools/godot.sh --path . \
  res://scenes/tests/test_map_view.tscn -- --check --quit-at-end > "$LOG" 2>&1
CODE=$?
grep -E "^\[NO\]|^Vetrina della mappa" "$LOG"
if grep -E "SHADER ERROR|SCRIPT ERROR" "$LOG"; then CODE=1; fi
echo "Log completo: $LOG"
exit "$CODE"

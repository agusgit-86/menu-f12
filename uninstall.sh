#!/usr/bin/env bash
# Desinstala el menú f12. La configuración queda, salvo que uses --todo.
set -euo pipefail

rm -f "$HOME/.local/bin/menu-f12" "$HOME/.local/share/menu-f12/menu.qml" \
  "$HOME/.local/share/applications/menu-f12.desktop"
rmdir --ignore-fail-on-non-empty "$HOME/.local/share/menu-f12" 2>/dev/null || true
rm -rf "$HOME/.cache/menu-f12" # lo guarda Qt solo, para abrir más rápido
[ "${1:-}" = --todo ] && rm -f "$HOME/.config/menu-f12.json"
kbuildsycoca6 >/dev/null 2>&1

echo "Menú f12 desinstalado."

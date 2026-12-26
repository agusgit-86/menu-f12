#!/usr/bin/env bash
# Instala el menú f12 para el usuario actual (no necesita sudo).
set -euo pipefail
cd "$(dirname "$0")"

for cmd in kstart busctl kbuildsycoca6; do
  command -v "$cmd" >/dev/null || { echo "Falta '$cmd'. ¿Estás en KDE Plasma 6?" >&2; exit 1; }
done
/usr/bin/python3 -I -c 'import PySide6.QtQml, PySide6.QtWidgets, gi' 2>/dev/null || {
  echo "Falta PySide6 o PyGObject. En Fedora: sudo dnf install python3-pyside6 python3-gobject-base" >&2; exit 1; }
qml=$(/usr/bin/python3 -I -c 'from PySide6.QtCore import QLibraryInfo as L; print(L.path(L.LibraryPath.QmlImportsPath))')
[ -d "$qml/org/kde/layershell" ] || {
  echo "Falta LayerShellQt. En Fedora: sudo dnf install layer-shell-qt" >&2; exit 1; }

install -Dm755 menu-f12 "$HOME/.local/bin/menu-f12"
install -Dm644 menu.qml "$HOME/.local/share/menu-f12/menu.qml"
mkdir -p "$HOME/.local/share/applications" "$HOME/.config/autostart"
sed "s#@BIN@#$HOME/.local/bin#" menu-f12.desktop > "$HOME/.local/share/applications/menu-f12.desktop"
sed "s#@BIN@#$HOME/.local/bin#" menu-f12-inicio.desktop > "$HOME/.config/autostart/menu-f12.desktop"
kbuildsycoca6 >/dev/null 2>&1 # registra el atajo de teclado

# Cambia la barra que esté cargada por la nueva
pkill -f "^/usr/bin/python3 -I $HOME/.local/bin/menu-f12( --esperar)?$" || true
kstart -- "$HOME/.local/bin/menu-f12" --esperar >/dev/null 2>&1

echo "Listo. Tocá la tecla del lanzador (f12 en las HP). Si no abre, elegí otra tecla:"
echo "Preferencias del sistema > Atajos > Menú f12."

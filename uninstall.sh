#!/usr/bin/env sh
# GreenVapor Linux Manager (gvlinux) — Clean Zero-Root Uninstaller
# Reverts changes made by install.sh / gvlinux without touching installed games,
# game saves, CloudRedirect config, or ~/.local/share/Steam/config/stplug-in/*.lua.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/vaporgreen/greenvapor-linux/main/uninstall.sh | sh
#   sh uninstall.sh --full    # also removes ~/.local/share/GreenVapor snapshots/cache
set -eu

FULL_CLEAN=0
for arg in "$@"; do
  case "$arg" in
    --full) FULL_CLEAN=1 ;;
    -h|--help)
      echo "Usage: sh uninstall.sh [--full]"
      echo "  Default : removes gvlinux, SLSsteam, Lumen, CloudRedirect hooks, systemd units, and launchers."
      echo "            Preserves games, saves, stplug-in/*.lua, ~/.config/CloudRedirect, and snapshots."
      echo "  --full  : also removes ~/.local/share/GreenVapor (snapshots/cache) and ~/.config/SLSsteam."
      exit 0
      ;;
  esac
done

echo "============================================================"
echo "  GreenVapor Linux Manager — Clean Uninstaller"
echo "============================================================"

# 1. Save a final safety snapshot if gvlinux is still present (unless --full)
if [ "$FULL_CLEAN" = "0" ] && [ -x "${HOME}/.local/bin/gvlinux" ]; then
  echo "[gvlinux] Saving pre-uninstall safety snapshot..."
  "${HOME}/.local/bin/gvlinux" snapshot pre-uninstall >/dev/null 2>&1 || true
fi

# 2. Stop GreenVapor native sidecar & legacy Lumen, remove systemd units & Gaming Mode drop-in
if command -v systemctl >/dev/null 2>&1; then
  systemctl --user disable --now greenvapor-sidecar.service >/dev/null 2>&1 || true
  systemctl --user disable --now lumen.service >/dev/null 2>&1 || true
fi
pkill -f "gvlinux sidecar run" 2>/dev/null || true
pkill -f "/.local/share/Lumen/lumen" 2>/dev/null || true

remove_path() {
  target="$1"
  if [ -e "$target" ] || [ -L "$target" ]; then
    rm -rf "$target"
    echo "[gvlinux] Removed: $target"
  fi
}

remove_path "${HOME}/.config/systemd/user/greenvapor-sidecar.service"
remove_path "${HOME}/.config/systemd/user/lumen.service"
remove_path "${HOME}/.config/systemd/user/steam-launcher.service.d/greenvapor-gamemode.conf"
rmdir "${HOME}/.config/systemd/user/steam-launcher.service.d" 2>/dev/null || true
# slsteam-moon's setup.sh drop-in that makes the Desktop-mode autostart run its wrapper
for _c in "${HOME}/.config/systemd/user/app-steam@autostart.service.d"/*.conf; do
  [ -f "$_c" ] || continue
  if grep -q "X-SLSteamMoon-AutostartDropIn=true" "$_c" 2>/dev/null; then
    remove_path "$_c"
  fi
done
rmdir "${HOME}/.config/systemd/user/app-steam@autostart.service.d" 2>/dev/null || true

if command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload >/dev/null 2>&1 || true
fi

# 3. Remove GreenVapor / SLSsteam / Lumen / CloudRedirect binaries and wrappers
# The native engine module goes first: removing the wrapper afterwards drops the
# LD_AUDIT selection with it, so Steam can never be left pointing at a module
# that is no longer on disk.
remove_path "${HOME}/.local/share/GreenVapor/engine"
remove_path "${HOME}/.local/share/GreenVapor/path"
remove_path "${HOME}/.local/share/GreenVapor/steamless"
remove_path "${HOME}/.local/share/GreenVapor/steamless-prefix"
remove_path "${HOME}/.config/GreenVapor/launcher.conf"
remove_path "${HOME}/.local/share/SLSsteam"
remove_path "${HOME}/.local/share/CloudRedirect"
remove_path "${HOME}/.local/share/Lumen"
remove_path "${HOME}/.local/bin/gvlinux"
remove_path "${HOME}/.local/share/applications/greenvapor-linux.desktop"
remove_path "${HOME}/.local/share/icons/hicolor/256x256/apps/greenvapor.png"

# Opt-in Desktop shortcut (resolve the localized Desktop folder)
DESKTOP_DIR="$(xdg-user-dir DESKTOP 2>/dev/null || echo "${HOME}/Desktop")"
remove_path "${DESKTOP_DIR}/greenvapor-linux.desktop"

# Remove steam.desktop only when gvlinux or slsteam-moon wrote it; a user's own
# entry is pointed back at the plain "steam" command by the loop below.
USER_STEAM_DESKTOP="${HOME}/.local/share/applications/steam.desktop"
if [ -f "$USER_STEAM_DESKTOP" ] && grep -qE "X-GreenVapor-Launcher=true|X-SLSteamMoon-Patched=true" "$USER_STEAM_DESKTOP" 2>/dev/null; then
  remove_path "$USER_STEAM_DESKTOP"
fi

# Game shortcuts that were pointed at the GreenVapor (or old SLSsteam) launcher
# go back to the plain "steam" command.
case "$DESKTOP_DIR" in ""|"$HOME") DESKTOP_DIR="${HOME}/Desktop" ;; esac
for _d in "${HOME}/.local/share/applications"/*.desktop "${HOME}/.config/autostart"/*.desktop "${DESKTOP_DIR}"/*.desktop; do
  [ -f "$_d" ] || continue
  if grep -qE "/\.local/share/(GreenVapor|SLSsteam)/path/steam" "$_d" 2>/dev/null; then
    sed -i -E "s#[^ \"=]*/\.local/share/(GreenVapor|SLSsteam)/path/steam#steam#g" "$_d" 2>/dev/null || true
  fi
done

# PATH lines gvlinux added for the launcher
for _rc in "${HOME}/.bashrc" "${HOME}/.zshrc" "${HOME}/.profile"; do
  if [ -f "$_rc" ] && grep -qx "# GreenVapor Steam launcher (managed by gvlinux)" "$_rc" 2>/dev/null; then
    sed -i '/^# GreenVapor Steam launcher (managed by gvlinux)$/,+1d' "$_rc" 2>/dev/null || true
    echo "[gvlinux] Removed the GreenVapor launcher from PATH in $_rc"
  fi
  # ...and the one slsteam-moon's setup.sh added (its folder is removed below)
  if [ -f "$_rc" ] && grep -qx "# SLSsteam: Add wrapper to PATH" "$_rc" 2>/dev/null; then
    sed -i '/^# SLSsteam: Add wrapper to PATH$/{N;/\nexport PATH="\$HOME\/\.local\/share\/SLSsteam\/path:\$PATH"$/d}' "$_rc" 2>/dev/null || true
  fi
done

# Refresh desktop database so Steam / KDE menus immediately revert to stock /usr/bin/steam
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "${HOME}/.local/share/applications" >/dev/null 2>&1 || true
fi

# Remove Decky GreenVapor plugin if user-writable
DECKY_GV="${HOME}/homebrew/plugins/GreenVapor"
if [ -d "$DECKY_GV" ]; then
  if [ -w "$DECKY_GV" ] && [ -w "$(dirname "$DECKY_GV")" ]; then
    remove_path "$DECKY_GV"
  else
    echo "[gvlinux] Note: Decky plugin at ${DECKY_GV} is root-owned; remove it via Decky Loader -> Plugins -> Uninstall."
  fi
fi

# Optional --full cleanup of GreenVapor cache/snapshots and SLSsteam config
if [ "$FULL_CLEAN" = "1" ]; then
  remove_path "${HOME}/.local/share/GreenVapor"
  remove_path "${HOME}/.config/SLSsteam"
  remove_path "${HOME}/.config/GreenVapor/slots.json"
  remove_path "${HOME}/.config/GreenVapor/engine.yaml"
  remove_path "${HOME}/.cache/GreenVapor"
fi

echo ""
echo "============================================================"
echo "  GreenVapor Linux uninstalled cleanly!"
echo "  Preserved (untouched):"
echo "    - Installed Steam games & Proton prefixes (compatdata)"
echo "    - Game saves & ~/.config/CloudRedirect"
echo "    - Lua scripts (~/.local/share/Steam/config/stplug-in/)"
if [ "$FULL_CLEAN" = "0" ]; then
  echo "    - Rollback snapshots (~/.local/share/GreenVapor/)"
fi
echo "  Restart Steam to return to stock vanilla Steam."
echo "============================================================"

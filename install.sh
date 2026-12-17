#!/usr/bin/env sh
# GreenVapor Linux Manager (gvlinux) — Self-Contained Zero-Root Installer for SteamOS & Linux
# Installs or upgrades from SHA-256 verified vaporgreen/greenvapor-linux releases:
#   1. gvlinux binary (CLI + WebUI)
#   2. Payload bundle. 64-bit Steam (steamrt64): GreenTools engine, CloudRedirect,
#      Steamless kit. 32-bit Steam (ubuntu12_32): the SLSsteam.so engine.
#   3. 64-bit: gvlinux installs GreenVapor's own Steam launcher, menu entry and
#      Gaming Mode hook. 32-bit only: the curated slsteam-moon base stack (setup.sh).
set -eu

BIN_DIR="${HOME}/.local/bin"
TARGET="${BIN_DIR}/gvlinux"
REPO="${GVLINUX_REPO:-vaporgreen/greenvapor-linux}"
VERSION="${GVLINUX_VERSION:-latest}"

mkdir -p "$BIN_DIR"

dl_url() {
  if [ "$VERSION" = "latest" ]; then
    printf 'https://github.com/%s/releases/latest/download/%s' "$REPO" "$1"
  else
    printf 'https://github.com/%s/releases/download/%s/%s' "$REPO" "$VERSION" "$1"
  fi
}

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "[gvlinux] ERROR: '$1' is required." >&2
    exit 1
  fi
}

echo "============================================================"
echo "  GreenVapor Linux Manager — Self-Contained Linux Setup"
echo "============================================================"

require_cmd curl
require_cmd tar

TMP_WORK="$(mktemp -d)"
trap 'rm -rf "$TMP_WORK"' EXIT

# Download SHA256SUMS.txt (best-effort; enforced whenever the asset is listed)
SUMS_FILE="${TMP_WORK}/SHA256SUMS.txt"
curl -fsSL "$(dl_url SHA256SUMS.txt)" -o "$SUMS_FILE" 2>/dev/null || : > "$SUMS_FILE"

verify_asset() {
  asset_name="$1"
  file_path="$2"
  if [ ! -s "$SUMS_FILE" ] || ! command -v sha256sum >/dev/null 2>&1; then
    return 0
  fi
  expected="$(awk -v f="$asset_name" '$2 == f || $2 == ("*" f) { print tolower($1); exit }' "$SUMS_FILE")"
  if [ -z "$expected" ]; then
    return 0
  fi
  actual="$(sha256sum "$file_path" | awk '{ print tolower($1) }')"
  if [ "$actual" != "$expected" ]; then
    echo "[gvlinux] ERROR: SHA-256 mismatch for ${asset_name} (got ${actual}, want ${expected})" >&2
    exit 1
  fi
  echo "[gvlinux] Verified SHA-256: ${asset_name}"
}

# Returns the ELF class (32 or 64) of a binary from its EI_CLASS byte, or nothing
# if the file is absent/unreadable. Mirrors the wrapper's `od -An -tx1 -j4 -N1`.
elf_class() {
  f="$1"
  [ -f "$f" ] || return 0
  # First 5 bytes: ELF magic (7f 45 4c 46) + EI_CLASS (01=32, 02=64). Matching the
  # magic too avoids misreading a non-ELF `steam` (e.g. a shell wrapper).
  b="$(od -An -tx1 -N5 "$f" 2>/dev/null | tr -d ' \t\r\n')"
  case "$b" in
    7f454c4601) echo 32 ;;
    7f454c4602) echo 64 ;;
  esac
}

# Detect Steam client architecture (64-bit steamrt64 default, 32-bit ubuntu12_32 supplementary).
# Mirrors internal/steam.DetectClientArch: decide by the binary's actual ELF class,
# NOT by mere file existence — a 64-bit install commonly also ships steamrt3/ (Steam
# Linux Runtime 3 / sniper), which is ELF64 and must NOT be read as a 32-bit client.
detect_steam_arch() {
  for root in "${HOME}/.local/share/Steam" "${HOME}/.steam/steam" "${HOME}/.steam/debian-installation"; do
    [ -d "$root" ] || continue
    # Hybrid distros (e.g. CachyOS) where steamrt64/steam re-execs into a 32-bit
    # steamrt3/steam: only 32-bit when that binary is ACTUALLY ELF32.
    if [ "$(elf_class "${root}/steamrt3/steam")" = "32" ]; then
      echo 32; return
    fi
    if [ "$(elf_class "${root}/steamrt64/steam")" = "64" ] \
       && [ ! -f "${root}/.steam-disable-steamrt64-client" ] \
       && [ "${STEAM_FORCE_CLIENT:-}" != "ubuntu12_32" ]; then
      echo 64; return
    fi
    for p in "${root}/steamrt32/steam" "${root}/ubuntu12_32/steam"; do
      if [ "$(elf_class "$p")" = "32" ]; then
        echo 32; return
      fi
    done
  done
  echo 64
}

# Strip ~/.local/share/SLSsteam/path from PATH so setup.sh discovers the real /usr/bin/steam
clean_path_for_setup() {
  sls_path="${HOME}/.local/share/SLSsteam/path"
  out=""
  old_ifs="$IFS"
  IFS=":"
  for seg in $PATH; do
    if [ "$seg" != "$sls_path" ] && [ -n "$seg" ]; then
      if [ -n "$out" ]; then out="${out}:${seg}"; else out="$seg"; fi
    fi
  done
  IFS="$old_ifs"
  printf '%s' "$out"
}

# 1. Install gvlinux binary (from local path arg $1 or GitHub Releases)
LOCAL_BIN="${1:-}"
LOCAL_BUNDLE="${2:-}"
LOCAL_BASE="${3:-}"

if [ -n "$LOCAL_BIN" ] && [ -f "$LOCAL_BIN" ]; then
  echo "[gvlinux] Installing local gvlinux binary from $LOCAL_BIN..."
  cp "$LOCAL_BIN" "${TARGET}.tmp"
else
  URL="$(dl_url gvlinux-linux-amd64)"
  echo "[gvlinux] Downloading gvlinux from ${URL}..."
  curl -fsSL "$URL" -o "${TARGET}.tmp"
  verify_asset "gvlinux-linux-amd64" "${TARGET}.tmp"
fi
chmod 755 "${TARGET}.tmp"
mv -f "${TARGET}.tmp" "$TARGET"

# 2. Download and extract our patched payload bundle (SLSsteam.so + library-inject.so + CloudRedirect)
STEAM_ARCH="${GVLINUX_ARCH:-$(detect_steam_arch)}"
if [ "$STEAM_ARCH" = "32" ]; then
  BUNDLE_ASSET="greenvapor-linux-bundle-x86.tar.gz"
  echo "[gvlinux] Detected 32-bit Steam client (ubuntu12_32 / i386) — selecting supplementary x86 bundle"
else
  BUNDLE_ASSET="greenvapor-linux-bundle-x64.tar.gz"
  echo "[gvlinux] Detected 64-bit Steam client (steamrt64 / x86_64) — selecting primary x64 bundle"
fi

BUNDLE_ARCHIVE=""
if [ -n "$LOCAL_BUNDLE" ] && [ -f "$LOCAL_BUNDLE" ]; then
  BUNDLE_ARCHIVE="$LOCAL_BUNDLE"
elif [ -n "$LOCAL_BIN" ] && [ -f "$(dirname "$LOCAL_BIN")/${BUNDLE_ASSET}" ]; then
  BUNDLE_ARCHIVE="$(dirname "$LOCAL_BIN")/${BUNDLE_ASSET}"
elif [ "${GVLINUX_SKIP_BUNDLE:-0}" != "1" ]; then
  BURL="$(dl_url "${BUNDLE_ASSET}")"
  echo "[gvlinux] Downloading ${STEAM_ARCH}-bit payload bundle from ${BURL}..."
  if curl -fsSL "$BURL" -o "${TMP_WORK}/bundle.tar.gz"; then
    verify_asset "${BUNDLE_ASSET}" "${TMP_WORK}/bundle.tar.gz"
    BUNDLE_ARCHIVE="${TMP_WORK}/bundle.tar.gz"
  else
    echo "[gvlinux] WARN: ${STEAM_ARCH}-bit bundle not found at ${BURL}; keeping existing binaries."
  fi
fi

BUNDLE_DIR=""
if [ -n "$BUNDLE_ARCHIVE" ]; then
  mkdir -p "${TMP_WORK}/bundle"
  echo "[gvlinux] Extracting ${STEAM_ARCH}-bit payload bundle..."
  tar -xzf "$BUNDLE_ARCHIVE" -C "${TMP_WORK}/bundle"
  BUNDLE_DIR="${TMP_WORK}/bundle"
  if [ -d "${TMP_WORK}/bundle/bundle" ]; then
    BUNDLE_DIR="${TMP_WORK}/bundle/bundle"
  fi
fi

# Enable Steam CEF remote debugging so GreenVapor's native CDP sidecar can attach
for sroot in "${HOME}/.local/share/Steam" "${HOME}/.steam/steam" "${HOME}/.steam/debian-installation"; do
  if [ -d "$sroot" ] && [ ! -f "${sroot}/.cef-enable-remote-debugging" ]; then
    : > "${sroot}/.cef-enable-remote-debugging" 2>/dev/null || true
  fi
done

# Curated base stack (slsteam-moon setup.sh + Steamless kit), downloaded only when needed.
BASE_DIR=""
fetch_base_stack() {
  [ -n "$BASE_DIR" ] && return 0
  BASE_ARCHIVE=""
  if [ -n "$LOCAL_BASE" ] && [ -f "$LOCAL_BASE" ]; then
    BASE_ARCHIVE="$LOCAL_BASE"
  elif [ -n "$LOCAL_BIN" ] && [ -f "$(dirname "$LOCAL_BIN")/greenvapor-base-stack.tar.gz" ]; then
    BASE_ARCHIVE="$(dirname "$LOCAL_BIN")/greenvapor-base-stack.tar.gz"
  else
    BASE_URL="$(dl_url greenvapor-base-stack.tar.gz)"
    echo "[gvlinux] Downloading curated base stack from ${BASE_URL}..."
    curl -fsSL "$BASE_URL" -o "${TMP_WORK}/greenvapor-base-stack.tar.gz" || return 1
    verify_asset "greenvapor-base-stack.tar.gz" "${TMP_WORK}/greenvapor-base-stack.tar.gz"
    BASE_ARCHIVE="${TMP_WORK}/greenvapor-base-stack.tar.gz"
  fi
  mkdir -p "${TMP_WORK}/base"
  tar -xzf "$BASE_ARCHIVE" -C "${TMP_WORK}/base" || return 1
  BASE_DIR="${TMP_WORK}/base"
}

# 3a. 64-bit Steam: no slsteam-moon. gvlinux installs the launcher itself; the
#     Steamless kit comes from the bundle (older bundles: from the base stack).
if [ "$STEAM_ARCH" != "32" ] && [ "${GVLINUX_FORCE_BASE:-0}" != "1" ]; then
  if [ -n "$BUNDLE_DIR" ] && [ ! -f "${BUNDLE_DIR}/Steamless/Steamless.CLI.exe" ] \
     && [ ! -f "${HOME}/.local/share/GreenVapor/steamless/Steamless.CLI.exe" ]; then
    if fetch_base_stack && [ -f "${BASE_DIR}/slsteam-setup/tools/steamless-bin/Steamless.CLI.exe" ]; then
      mkdir -p "${BUNDLE_DIR}/Steamless"
      cp -R "${BASE_DIR}/slsteam-setup/tools/steamless-bin/." "${BUNDLE_DIR}/Steamless/"
    else
      echo "[gvlinux] WARN: could not fetch the Steamless kit; SteamStub removal stays unavailable until 'gvlinux update'."
    fi
  fi
fi

# 3b. 32-bit Steam (or GVLINUX_FORCE_BASE=1): the SLSsteam.so engine needs the
#     slsteam-moon base stack, installed with its setup.sh.
NEED_BASE=0
if [ "$STEAM_ARCH" = "32" ] || [ "${GVLINUX_FORCE_BASE:-0}" = "1" ]; then
  if [ ! -x "${HOME}/.local/share/SLSsteam/path/steam" ] || [ "${GVLINUX_FORCE_BASE:-0}" = "1" ]; then
    NEED_BASE=1
  fi
fi

if [ "$NEED_BASE" = "1" ]; then
  require_cmd bash
  echo "[gvlinux] Bootstrapping curated base stack for the SLSsteam engine (32-bit Steam client)..."
  fetch_base_stack || { echo "[gvlinux] ERROR: could not download the base stack" >&2; exit 1; }

  # Stop running Steam / legacy Lumen cleanly before running setup
  pkill -f "/.local/share/Lumen/lumen" 2>/dev/null || true
  if pgrep -x steam >/dev/null 2>&1; then
    echo "[gvlinux] Stopping Steam..."
    pkill -x steam 2>/dev/null || true
    sleep 2
  fi

  # Inject OUR patched SLSsteam.so + library-inject.so into slsteam-setup/bin/
  # so setup.sh installs our verified binaries directly on step 1
  SLS_SETUP_DIR="${BASE_DIR}/slsteam-setup"
  if [ -d "$SLS_SETUP_DIR" ] && [ -n "$BUNDLE_DIR" ]; then
    mkdir -p "${SLS_SETUP_DIR}/bin"
    for lib in SLSsteam.so library-inject.so; do
      if [ -f "${BUNDLE_DIR}/SLSsteam/${lib}" ]; then
        cp -f "${BUNDLE_DIR}/SLSsteam/${lib}" "${SLS_SETUP_DIR}/bin/${lib}"
      elif [ -f "${BUNDLE_DIR}/${lib}" ]; then
        cp -f "${BUNDLE_DIR}/${lib}" "${SLS_SETUP_DIR}/bin/${lib}"
      fi
    done
  fi

  if [ -f "${SLS_SETUP_DIR}/setup.sh" ]; then
    chmod +x "${SLS_SETUP_DIR}/setup.sh" 2>/dev/null || true
    echo "[gvlinux] Running sanitized SLSsteam setup (using GreenVapor ${STEAM_ARCH}-bit libraries)..."
    CLEAN_PATH="$(clean_path_for_setup)"
    (cd "$SLS_SETUP_DIR" && PATH="$CLEAN_PATH" bash ./setup.sh install)
  fi
fi

# 4. Apply the payload bundle: launcher, Steam menu entry, Gaming Mode hook,
#    engine config, Steamless kit, shields and the GreenVapor app entry
if [ -n "$BUNDLE_DIR" ]; then
  "$TARGET" install --bundle "$BUNDLE_DIR"
else
  "$TARGET" install
fi

# 5. Enable GreenVapor's 100% native Go CDP sidecar (retiring legacy Lumen/LuaTools)
echo "[gvlinux] Enabling GreenVapor native Steam CDP sidecar..."
"$TARGET" sidecar enable --replace-lumen || true

# Ensure ~/.local/bin is in PATH for interactive shells
case ":${PATH}:" in
  *":${BIN_DIR}:"*) ;;
  *)
    for rc in "${HOME}/.bashrc" "${HOME}/.zshrc"; do
      if [ -f "$rc" ] && ! grep -q '\.local/bin' "$rc" 2>/dev/null; then
        printf '\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$rc"
      fi
    done
    ;;
esac

echo ""
echo "[gvlinux] Running diagnostics (gvlinux doctor)..."
"$TARGET" doctor || true

echo ""
echo "============================================================"
echo "  GreenVapor Linux Manager installed!"
echo "  Visual UI : ${TARGET} gui  (or open 'GreenVapor Linux Manager' in App Menu)"
echo "  Doctor    : ${TARGET} doctor"
echo "  Games/DRM : ${TARGET} games"
echo "  Cloud     : ${TARGET} cloud"
echo "  Vanilla   : steam --vanilla"
echo ""
echo "  Restart Steam (from the menu, or run: steam) to load GreenVapor."
echo "============================================================"
echo ""
echo "  Manifest-code donation is ON by default. GreenVapor shares manifest"
echo "  codes ONLY for games you OWN, helping the community download missing"
echo "  versions -- it never sends anything for games you do not own."
echo "  Turn it off anytime: the 'Donate manifest codes' toggle in the panel,"
echo "  or set 'DonateManifestCodes: no' in ~/.config/GreenVapor/engine.yaml"
echo "============================================================"

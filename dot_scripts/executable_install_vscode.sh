#!/usr/bin/env bash
# Install Visual Studio Code from Microsoft's official apt repository.
# Run from install_menu.sh: takes no options and asks no questions (sudo may ask for a password).
#
# - Runs on Ubuntu and Debian (amd64, arm64, armhf); other systems are skipped.
# - Skipped in WSL, where VS Code should be installed on Windows instead.
# - VS Code is upgraded later by the normal "apt upgrade".

set -euo pipefail

KEY_URL="https://packages.microsoft.com/keys/microsoft.asc"
REPO_URL="https://packages.microsoft.com/repos/code"
KEYRING="/usr/share/keyrings/microsoft.gpg"
SOURCES="/etc/apt/sources.list.d/vscode.sources"
OLD_LIST="/etc/apt/sources.list.d/vscode.list"

log()  { echo "==> $*"; }
die()  { echo "Error: $*" >&2; exit 1; }
skip() { echo "Skipping VS Code install: $*"; exit 0; }

# --- Checks -----------------------------------------------------------------
[ -r /etc/os-release ] || skip "not a supported Linux system."
. /etc/os-release
case "${ID:-}" in
  ubuntu|debian) ;;
  *) skip "unsupported distribution ${ID:-unknown}." ;;
esac

if grep -qi microsoft /proc/version 2>/dev/null; then
  skip "running in WSL. Install VS Code on Windows and add the WSL extension."
fi

ARCH="$(dpkg --print-architecture)"
case "$ARCH" in
  amd64|arm64|armhf) ;;
  *) skip "unsupported architecture $ARCH." ;;
esac

if [ "$(id -u)" -eq 0 ]; then
  SUDO=()
else
  command -v sudo >/dev/null 2>&1 || die "sudo is required when not running as root"
  SUDO=(sudo)
  sudo -v || die "sudo authentication failed"
fi
as_root() { ${SUDO[@]+"${SUDO[@]}"} "$@"; }
apt_get() { as_root env DEBIAN_FRONTEND=noninteractive apt-get "$@"; }

# --- Repository -------------------------------------------------------------
# An old vscode.list with a different key path makes apt fail, so disable it.
if [ -f "$OLD_LIST" ]; then
  log "Disabling old repository file: $OLD_LIST"
  as_root mv -f "$OLD_LIST" "$OLD_LIST.disabled"
fi

log "Installing prerequisites"
apt_get update
apt_get install -y ca-certificates curl gpg

log "Adding Microsoft's apt repository"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
curl -fsSL --retry 3 "$KEY_URL" -o "$TMP_DIR/microsoft.asc" || die "cannot download the signing key"
gpg --homedir "$TMP_DIR" --batch --yes --dearmor -o "$TMP_DIR/microsoft.gpg" "$TMP_DIR/microsoft.asc"
as_root install -D -o root -g root -m 0644 "$TMP_DIR/microsoft.gpg" "$KEYRING"

as_root tee "$SOURCES" >/dev/null <<EOF
Types: deb
URIs: $REPO_URL
Suites: stable
Components: main
Architectures: $ARCH
Signed-By: $KEYRING
EOF

apt_get update

# --- Install ----------------------------------------------------------------
log "Installing VS Code"
# Answer the package's question about adding the repository in advance.
echo "code code/add-microsoft-repo boolean true" | as_root debconf-set-selections
apt_get install -y code

if [ -e /snap/bin/code ]; then
  echo "Note: the snap version is also installed. To remove it: sudo snap remove code"
fi

echo
echo "Done. Installed VS Code $(dpkg-query -W -f='${Version}' code)"

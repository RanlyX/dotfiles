#!/usr/bin/env bash
# Install Docker Engine from Docker's official apt repository.
# Run from install_menu.sh: takes no options and asks no questions (sudo may ask for a password).
#
# - Runs on Ubuntu and Debian; other systems are skipped.
# - Removes conflicting distribution packages (docker.io, containerd, runc, ...).
# - Adds the current user to the docker group (root-equivalent access).

set -euo pipefail

KEYRING="/etc/apt/keyrings/docker.asc"
SOURCES="/etc/apt/sources.list.d/docker.sources"
OLD_LIST="/etc/apt/sources.list.d/docker.list"
PACKAGES=(docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin)
CONFLICTS=(docker.io docker-compose docker-compose-v2 docker-doc docker-buildx podman-docker containerd runc)

log() { echo "==> $*"; }
die() { echo "Error: $*" >&2; exit 1; }

# --- Checks -----------------------------------------------------------------
if [ ! -r /etc/os-release ]; then
  echo "Skipping Docker install: not a supported Linux system."
  exit 0
fi
. /etc/os-release
case "${ID:-}" in
  ubuntu) CODENAME="${UBUNTU_CODENAME:-${VERSION_CODENAME:-}}" ;;
  debian) CODENAME="${VERSION_CODENAME:-}" ;;
  *)      echo "Skipping Docker install: unsupported distribution ${ID:-unknown}."; exit 0 ;;
esac
[ -n "$CODENAME" ] || die "cannot detect the release codename"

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
REPO_URL="https://download.docker.com/linux/$ID"
ARCH="$(dpkg --print-architecture)"

log "Installing prerequisites"
apt_get update
apt_get install -y ca-certificates curl

log "Checking Docker repository for $ID $CODENAME"
curl -fsSL --retry 3 -o /dev/null "$REPO_URL/dists/$CODENAME/Release" \
  || die "cannot reach the Docker repository for $ID $CODENAME (release unsupported or network blocked)"

log "Adding Docker's apt repository"
as_root install -m 0755 -d /etc/apt/keyrings
as_root curl -fsSL --retry 3 "$REPO_URL/gpg" -o "$KEYRING"
as_root chmod a+r "$KEYRING"

# An old docker.list with a different key path makes apt fail, so disable it.
if [ -f "$OLD_LIST" ]; then
  log "Disabling old repository file: $OLD_LIST"
  as_root mv -f "$OLD_LIST" "$OLD_LIST.disabled"
fi

as_root tee "$SOURCES" >/dev/null <<EOF
Types: deb
URIs: $REPO_URL
Suites: $CODENAME
Components: stable
Architectures: $ARCH
Signed-By: $KEYRING
EOF

apt_get update

# --- Conflicting packages ---------------------------------------------------
found=()
for pkg in "${CONFLICTS[@]}"; do
  status="$(dpkg-query -W -f='${db:Status-Abbrev}' "$pkg" 2>/dev/null || true)"
  case "$status" in ii*) found+=("$pkg") ;; esac
done

if [ "${#found[@]}" -gt 0 ]; then
  echo "Removing packages that conflict with Docker Engine:"
  printf '  %s\n' "${found[@]}"
  apt_get remove -y "${found[@]}"
fi

# --- Install ----------------------------------------------------------------
log "Installing Docker Engine"
apt_get install -y "${PACKAGES[@]}"

if [ -d /run/systemd/system ]; then
  log "Enabling Docker service"
  as_root systemctl enable --now docker.service containerd.service
  as_root docker info >/dev/null || die "Docker is installed but not responding; run: sudo journalctl -u docker"
else
  echo "Note: systemd is not running, so Docker was not started. Try: sudo service docker start"
fi

target="${SUDO_USER:-$(id -un)}"
if [ "$target" = "root" ]; then
  echo "Note: running as root; no user was added to the docker group."
else
  log "Adding $target to the docker group"
  as_root groupadd -f docker
  as_root usermod -aG docker "$target"
  echo "Log out and back in to run docker without sudo."
fi

echo
docker --version
docker compose version
echo "Done. Test it with: sudo docker run --rm hello-world"

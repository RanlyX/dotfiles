#!/usr/bin/env bash
# Install dialog, needed by the install menu (run_once_10-install-menu.sh).
# If this fails, chezmoi stops here and does not run the scripts after it.

SCRIPT_DIR="${HOME}/.scripts"
source "${SCRIPT_DIR}/logger.sh" || exit 1
source "${SCRIPT_DIR}/install_apt_package.sh" || exit 1

installPackages "dialog"
if ! command -v dialog >/dev/null 2>&1; then
    logError "Cannot install dialog, stop here"
    exit 1
fi

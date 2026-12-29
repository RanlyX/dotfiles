#!/usr/bin/env bash
#
# Chezmoi install helpers. This file is meant to be sourced, not executed.
# Requires: logInfo, logError (source logger.sh before this file), git, wget
#
# Usage:
#   source "./logger.sh" || exit 1
#   source "./install_chezmoi.sh" || exit 1
#   installChezmoi

getChezmoiLatestVersion() {
    git ls-remote --tags --refs --sort=-v:refname https://github.com/twpayne/chezmoi | sed 's|.*refs/tags/v||' | head -n 1
}

installChezmoi() {
    logInfo "=== Install chezmoi ==="

    logInfo "--- Get chezmoi latest version ---"
    export CHEZMOI_VERSION=$(getChezmoiLatestVersion)
    if [ -z ${CHEZMOI_VERSION} ]; then
        logError "Cannot get chezmoi latest version! Terminate install!"
        exit 1
    fi

    echo "--- Download chezmoi ${CHEZMOI_VERSION} ---"
    wget "https://github.com/twpayne/chezmoi/releases/download/v${CHEZMOI_VERSION}/chezmoi_${CHEZMOI_VERSION}_linux_amd64.deb"

    echo "--- Install chezmoi ${CHEZMOI_VERSION} ---"
    sudo dpkg -i chezmoi_${CHEZMOI_VERSION}_linux_amd64.deb \
    && rm chezmoi_${CHEZMOI_VERSION}_linux_amd64.deb

    echo "--- Initial chezmoi ---"
    if command -v chezmoi &> /dev/null; then
        chezmoi init --apply git@github.com:RanlyX/dotfiles.git
    else
        echo 'Error, do not install "chezmoi" yet!'
        exit 1
    fi
}

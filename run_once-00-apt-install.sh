#!/usr/bin/env bash

SOURCE_DIR="${CHEZMOI_SOURCE_DIR:-${HOME}/.local/share/chezmoi}"
source "${SOURCE_DIR}/logger.sh" || exit 1

PKG_LIST=(
    "bat"
    "curl"
    "exa"
    "fd-find"
    "fzf"
    "net-tools"
    "openssh-client"
    "openssh-server"
    "ripgrep"
    "tmux"
    "vim"
    "zsh"
)

ALREADY_UPDATE=false

packageIsNotInstall() {
    local package=$1
    local status
    status=$(dpkg-query -W -f='${db:Status-Status}' "${package}" 2>/dev/null)
    [[ "${status}" != "installed" ]]
}

installPackage() {
    local package=$1
    if packageIsNotInstall "${package}"; then
        if [[ "${ALREADY_UPDATE}" == false ]]; then
            logInfo "--- Run apt update ---"
            sudo apt-get update
            ALREADY_UPDATE=true
        fi
        logInfo "--- Install ${package} ---"
        sudo apt-get install -y "${package}"
    else
        logInfo "--- ${package} is already installed, skip ---"
    fi
}

installPackages() {
    local package
    for package in "${PKG_LIST[@]}"; do
        installPackage "${package}"
    done
}

main() {
    logInfo "=== Install packages by apt command ==="
    installPackages
}

main "$@"

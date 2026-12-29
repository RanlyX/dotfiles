#!/usr/bin/env bash

SCRIPT_DIR="${HOME}/.scripts"
source "${SCRIPT_DIR}/logger.sh" || exit 1
source "${SCRIPT_DIR}/install_apt_package.sh" || exit 1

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

main() {
    installPackages "${PKG_LIST[@]}"
}

main

#!/usr/bin/env bash

source "./logger.sh" || exit 1
source "./install_apt_package.sh" || exit 1
source "./install_chezmoi.sh" || exit 1

PKG_LIST=(
    "git"
    "wget"
)

main() {
    installPackages "${PKG_LIST[@]}"
    installChezmoi
}

main "$@"
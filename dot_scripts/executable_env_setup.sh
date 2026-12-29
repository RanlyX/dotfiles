#!/usr/bin/env bash

source "./logger.sh" || exit 1

PKG_LIST=(
    "git"
    "wget"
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
    logInfo "=== Install packages by apt command ==="
    local package
    for package in "${PKG_LIST[@]}"; do
        installPackage "${package}"
    done
}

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

main() {
    installPackages
    installChezmoi
}

main "$@"

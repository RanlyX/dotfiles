#!/usr/bin/env bash
#
# Apt package install helpers. This file is meant to be sourced, not executed.
# Requires: logInfo (source logger.sh before this file)
#
# Usage:
#   source "./logger.sh" || exit 1
#   source "./install_apt_package.sh" || exit 1
#   installPackages "git" "wget"
 
_APT_ALREADY_UPDATE=false
 
_packageIsNotInstall() {
    local package=$1
    local status
    status=$(dpkg-query -W -f='${db:Status-Status}' "${package}" 2>/dev/null)
    [[ "${status}" != "installed" ]]
}
 
_installPackage() {
    local package=$1
    if _packageIsNotInstall "${package}"; then
        if [[ "${_APT_ALREADY_UPDATE}" == false ]]; then
            logInfo "--- Run apt update ---"
            sudo apt-get update
            _APT_ALREADY_UPDATE=true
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
    for package in "$@"; do
        _installPackage "${package}"
    done
}

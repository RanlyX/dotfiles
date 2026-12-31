#!/usr/bin/env bash
#
# Install menu (dialog): install everything (default) or pick items.
# Without a terminal, everything is installed.
#
# Exit status: 0 when done, 1 when cancelled or when an item failed. chezmoi
# then does not record the run_once script, so the next apply asks again.

SCRIPT_DIR="${HOME}/.scripts"
source "${SCRIPT_DIR}/logger.sh" || exit 1
source "${SCRIPT_DIR}/install_apt_package.sh" || exit 1

# tag|description. Items run in this order, apt packages first.
APT_ITEMS=(
    "bat|cat with syntax highlighting"
    "curl|HTTP client"
    "exa|Modern ls"
    "fd-find|Modern find"
    "fzf|Fuzzy finder"
    "net-tools|ifconfig, netstat"
    "openssh-client|SSH client"
    "openssh-server|SSH server"
    "ripgrep|Modern grep"
    "tmux|Terminal multiplexer"
    "vim|Text editor"
    "zsh|Z shell"
)
# "apt" opens the package submenu, the others are handled in runItem
ITEMS=(
    "apt|Apt packages (choose on the next page)"
    "auto-link|Link (replace) ~/.profile, ~/.gitconfig"
    "nerdfont|MesloLGS NF fonts"
    "docker|Docker Engine"
    "vscode|Visual Studio Code"
)

# Selected tags; everything is selected at the start
packages=("${APT_ITEMS[@]%%|*}")
items=("${ITEMS[@]%%|*}")

runItem() {
    case "$1" in
        auto-link) bash "${SCRIPT_DIR}/auto_link.sh" ;;
        nerdfont)  bash "${SCRIPT_DIR}/install_nerdfont.sh" ;;
        docker)    bash "${SCRIPT_DIR}/install_docker.sh" ;;
        vscode)    bash "${SCRIPT_DIR}/install_vscode.sh" ;;
        *)         logError "Unknown item: $1"; return 1 ;;
    esac
}

# Print the chosen mode: all or custom
chooseMode() {
    dialog --stdout --title "Dotfiles setup" --default-item all \
        --menu "What do you want to install?" 0 0 0 \
        all    "Install everything" \
        custom "Choose what to install"
}

# checklist <title> <cancel label> <selected array> <item array>
# Show a checklist and store the choice in the selected array.
# Returns non-zero, and keeps the array as it was, when cancelled.
checklist() {
    local title=$1 cancel_label=$2 item tag state output args=()
    local -n _selected=$3 _items=$4
    for item in "${_items[@]}"; do
        tag="${item%%|*}"
        state=off
        [[ " ${_selected[*]} " == *" ${tag} "* ]] && state=on
        args+=("${tag}" "${item#*|}" "${state}")
    done
    output=$(dialog --stdout --separate-output --title "${title}" \
        --cancel-label "${cancel_label}" \
        --checklist "Space: select or clear, Enter: confirm" 0 0 0 "${args[@]}") || return 1
    _selected=()
    [[ -z "${output}" ]] || mapfile -t _selected <<< "${output}"
}

# Main page, then the apt submenu if "apt" is selected. Back in the submenu
# returns to the main page.
chooseItems() {
    while true; do
        checklist "Custom install" "Cancel" items ITEMS || return 1
        [[ " ${items[*]} " == *" apt "* ]] || return 0
        checklist "Apt packages" "Back" packages APT_ITEMS && return 0
    done
}

cancel() {
    clear
    logWarn "Cancelled, nothing was installed"
    exit 1
}

main() {
    local mode="all" item package
    local selected=() failed=()

    if [[ -t 0 && -t 1 ]]; then
        mode=$(chooseMode) || cancel
        if [[ "${mode}" == "custom" ]]; then
            chooseItems || cancel
        fi
        clear
    else
        logInfo "No terminal, install everything"
    fi

    # Keep going when one item fails
    for item in "${items[@]}"; do
        if [[ "${item}" == "apt" ]]; then
            for package in "${packages[@]}"; do
                selected+=("${package}")
                installPackages "${package}" || failed+=("${package}")
            done
        else
            selected+=("${item}")
            runItem "${item}" || failed+=("${item}")
        fi
    done

    if (( ${#selected[@]} == 0 )); then
        logInfo "Nothing selected"
        return 0
    fi
    if (( ${#failed[@]} > 0 )); then
        logError "Failed: ${failed[*]}"
        return 1
    fi
    logInfo "All done: ${selected[*]}"
}

main "$@"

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

# tag|description. Tags starting with "apt:" are apt packages, the others are
# handled in runItem. Items run in this order.
ITEMS=(
    "apt:bat|cat with syntax highlighting"
    "apt:curl|HTTP client"
    "apt:exa|Modern ls"
    "apt:fd-find|Modern find"
    "apt:fzf|Fuzzy finder"
    "apt:net-tools|ifconfig, netstat"
    "apt:openssh-client|SSH client"
    "apt:openssh-server|SSH server"
    "apt:ripgrep|Modern grep"
    "apt:tmux|Terminal multiplexer"
    "apt:vim|Text editor"
    "apt:zsh|Z shell"
    "auto-link|Link (replace) ~/.profile, ~/.gitconfig"
    "nerdfont|MesloLGS NF fonts"
    "docker|Docker Engine"
    "vscode|Visual Studio Code"
)

runItem() {
    case "$1" in
        apt:*)     installPackages "${1#apt:}" ;;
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

# Print the chosen tags, one per line
chooseItems() {
    local item args=()
    for item in "${ITEMS[@]}"; do
        args+=("${item%%|*}" "${item#*|}" on)
    done
    dialog --stdout --separate-output --title "Custom install" \
        --checklist "Space: select or clear, Enter: confirm" 0 0 0 "${args[@]}"
}

cancel() {
    clear
    logWarn "Cancelled, nothing was installed"
    exit 1
}

main() {
    local mode="all" output item
    local selected=() failed=()

    if [[ -t 0 && -t 1 ]]; then
        mode=$(chooseMode) || cancel
    else
        logInfo "No terminal, install everything"
    fi

    if [[ "${mode}" == "custom" ]]; then
        output=$(chooseItems) || cancel
        [[ -n "${output}" ]] && mapfile -t selected <<< "${output}"
    else
        selected=("${ITEMS[@]%%|*}")
    fi
    [[ -t 1 ]] && clear

    if (( ${#selected[@]} == 0 )); then
        logInfo "Nothing selected"
        return 0
    fi

    for item in "${selected[@]}"; do
        # Keep going when one item fails
        runItem "${item}" || failed+=("${item}")
    done

    if (( ${#failed[@]} > 0 )); then
        logError "Failed: ${failed[*]}"
        return 1
    fi
    logInfo "All done: ${selected[*]}"
}

main "$@"

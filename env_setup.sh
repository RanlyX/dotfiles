#!/usr/bin/env bash

echo "===== Install 'git' and 'wget'... ====="
sudo apt update \
&& sudo apt install -y git wget

export CHEZMOI_VERSION=$(git ls-remote --tags --refs --sort=-v:refname https://github.com/twpayne/chezmoi | sed 's|.*refs/tags/v||' | head -n 1)
echo "===== Download chezmoi ${CHEZMOI_VERSION}... ====="
wget "https://github.com/twpayne/chezmoi/releases/download/v${CHEZMOI_VERSION}/chezmoi_${CHEZMOI_VERSION}_linux_amd64.deb"

echo "===== Install chezmoi ${CHEZMOI_VERSION}... ====="
sudo dpkg -i chezmoi_${CHEZMOI_VERSION}_linux_amd64.deb \
&& rm chezmoi_${CHEZMOI_VERSION}_linux_amd64.deb

if command -v chezmoi &> /dev/null; then
    chezmoi init --apply git@github.com:RanlyX/dotfiles.git
else
    echo 'Error, do not install "chezmoi" yet!'
    exit 1
fi

# Create link from config
createLink() {
    local src=$1
    local dst=$2
    if [[ ! -L "$dst"  ]]; then
        if [[ -f "$src" ]]; then
	    echo "Creating symlink for $(basename $dst)..."
            ln -sf "$src" "$dst"
        fi
    fi
}

CONF_HOME="$HOME/.config"

# Shell
SHELL_CONF_HOME="$CONF_HOME/shell"
# Bash
BASH_CONF_HOME="$SHELL_CONF_HOME/bash"
createLink "$BASH_CONF_HOME/profile" "$HOME/.profile"
# Zsh
ZSH_CONF_HOME="$SHELL_CONF_HOME/zsh"
createLink "$ZSH_CONF_HOME/zshenv" "$HOME/.zshenv"

# Git
GIT_CONF_HOME="$CONF_HOME/git"
createLink "$GIT_CONF_HOME/gitconfig" "$HOME/.gitconfig"

# Tmux
TMUX_CONF_HOME="$CONF_HOME/tmux"
createLink "$TMUX_CONF_HOME/tmux.conf" "$HOME/.tmux.conf"

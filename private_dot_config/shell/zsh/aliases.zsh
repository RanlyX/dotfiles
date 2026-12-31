# =========================================================
# zsh
# =========================================================
alias edz='vim "$ZDOTDIR/.zshrc"'
alias rlz='source "$ZDOTDIR/.zshrc"'
alias udz='omz update'

# =========================================================
# Git
# =========================================================

# gco: pick a branch with fzf; with arguments, same as `git checkout`
fzfGitCheckout() {
  if (( $# )); then
    git checkout "$@"
    return
  fi
  local branch
  branch=$({
    git for-each-ref --format='%(refname:lstrip=2)' refs/heads
    git for-each-ref --format='%(refname:lstrip=3)' refs/remotes
  } | grep -vx HEAD | sort -u | fzf) || return
  git checkout "$branch"
}
alias gco='fzfGitCheckout'

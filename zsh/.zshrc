# =========================================
# Homebrew
# =========================================

# Source a tool's init script, cached until the tool's binary changes. The script is generated
# in a clean environment (`brew shellenv` prints nothing once Homebrew is already on PATH), so
# this only suits tools whose init doesn't embed the current environment (not `mise activate`).
_cached_init() {
  local name=$1 bin=$2; shift 2
  local cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/$name.zsh" out
  if [[ ! -s "$cache" || "$bin" -nt "$cache" ]]; then
    out="$(env -i HOME="$HOME" PATH=/usr/bin:/bin "$bin" "$@")" && [[ -n "$out" ]] || return
    mkdir -p "${cache:h}" && print -r -- "$out" >| "$cache"
  fi
  source "$cache"
}

# Login shells already got this from .zprofile (same cache file). Like `brew shellenv` itself,
# do nothing when PATH already starts with Homebrew's bin and sbin.
for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
  [[ -x "$_brew" ]] || continue
  [[ "$PATH:" == "${_brew:h:h}/bin:${_brew:h:h}/sbin:"* ]] || _cached_init brew-shellenv "$_brew" shellenv zsh
  break
done
unset _brew

# =========================================
# tmux auto-start
# =========================================
# A new terminal becomes a tmux client right away; the shell inside the tmux pane loads the rest.

if [[ -z "${TMUX:-}" ]] && [[ -t 1 ]] && (( $+commands[tmux] )); then
  exec tmux
fi

export PATH="$HOME/bin:$PATH"

# Go toolchain binaries (gopls, etc.). GOPATH defaults to ~/go; set GOPATH in the environment
# (not with `go env -w`) to move it. Avoids running `go env` on every shell start.
if (( $+commands[go] )); then
  export PATH="${GOPATH:-$HOME/go}/bin:$PATH"
fi

# =========================================
# Runtimes (mise: Node + corepack's pnpm, per-project Go; rustup's cargo via .zshenv)
# =========================================

command -v mise >/dev/null 2>&1 && eval "$(mise activate zsh)"

# =========================================
# History
# =========================================

HISTSIZE=10000
SAVEHIST=10000
setopt HIST_IGNORE_DUPS
setopt SHARE_HISTORY
setopt HIST_REDUCE_BLANKS

# =========================================
# Completion
# =========================================

[ -d "$HOME/.docker/completions" ] && fpath=("$HOME/.docker/completions" $fpath)

autoload -Uz compinit
compinit

# =========================================
# fzf-tab (fuzzy tab completion; load after compinit)
# =========================================

FZF_TAB_DIR="${FZF_TAB_DIR:-$HOME/.zsh/plugins/fzf-tab}"
[ -f "$FZF_TAB_DIR/fzf-tab.zsh" ] && source "$FZF_TAB_DIR/fzf-tab.zsh"

# =========================================
# Aliases
# =========================================

alias cd="z"
alias ls="lsd"
alias ll="ls -la"
alias l="lsd -l"
alias la="lsd -a"
alias lla="lsd -la"
alias lt="lsd --tree"
alias gs="git status"
alias ga="git add"
alias gc="git commit"
alias gp="git push"
alias gl="git pull"
alias v="nvim"
alias cat="bat"

# =========================================
# fzf (Ctrl+R = fuzzy history, Ctrl+T = files, Alt+C = cd)
# =========================================

if [ -f ~/.fzf.zsh ]; then
  source ~/.fzf.zsh
elif command -v brew >/dev/null 2>&1 && [ -f "$(brew --prefix fzf)/shell/key-bindings.zsh" ]; then
  source "$(brew --prefix fzf)/shell/key-bindings.zsh"
fi

# =========================================
# zsh-autosuggestions (→ to accept suggestion)
# =========================================

ZSH_AUTOSUGGESTIONS="${ZSH_AUTOSUGGESTIONS:-$HOME/.zsh/plugins/zsh-autosuggestions}"
[ -f "$ZSH_AUTOSUGGESTIONS/zsh-autosuggestions.zsh" ] && source "$ZSH_AUTOSUGGESTIONS/zsh-autosuggestions.zsh"

# =========================================
# zsh-syntax-highlighting (must be sourced last)
# =========================================

ZSH_SYNTAX_HIGHLIGHTING="${ZSH_SYNTAX_HIGHLIGHTING:-$HOME/.zsh/plugins/zsh-syntax-highlighting}"
[ -f "$ZSH_SYNTAX_HIGHLIGHTING/zsh-syntax-highlighting.zsh" ] && source "$ZSH_SYNTAX_HIGHLIGHTING/zsh-syntax-highlighting.zsh"

# =========================================
# Prompt (simple, no background highlight for readability in Alacritty)
# =========================================
# Hostname in prompt: set PROMPT_HOST in .zshrc.local to override (e.g. PROMPT_HOST="home")
# Otherwise uses system hostname (%m). Requires prompt_subst so ${PROMPT_HOST:-%m} expands.

setopt prompt_subst
autoload -Uz promptinit
promptinit
PROMPT='%F{cyan}%n@${PROMPT_HOST:-%m}%f %F{blue}%~%f %# '

# =========================================
# Machine-specific overrides
# =========================================

LOCAL_ZSH="$HOME/dotfiles/zsh/.zshrc.local"
[ -f "$LOCAL_ZSH" ] && source "$LOCAL_ZSH"

if [[ -n "${DOTFILES_ENV:-}" ]]; then
  ENV_FILE="$HOME/dotfiles/env/${DOTFILES_ENV}.env"
  [ -f "$ENV_FILE" ] && source "$ENV_FILE"
fi

# =========================================
# zoxide (keep last)
# =========================================

if (( $+commands[zoxide] )); then
  _cached_init zoxide-init "$commands[zoxide]" init zsh
fi

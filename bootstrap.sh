#!/usr/bin/env bash
#
# Bootstrap: installs CLI tools and symlinks for this dotfiles setup.
# Run from repo root: ./bootstrap.sh
#
# What gets installed:
#   - Homebrew CLI: bat, zoxide, lsd, fzf, ripgrep, gitui, tmux, neovim, mise
#   - Font: JetBrains Mono Nerd Font (for Neovim/icons)
#   - Runtimes: mise (Node, global version in mise/config.toml; pnpm via corepack),
#     rustup (Rust; projects pin via rust-toolchain.toml), Homebrew (Go, Java/temurin)
#   - Go tooling: gopls (go install; for Neovim LSP when Go is present)
#   - Symlinks: Alacritty, Neovim config, tmux, gitui theme, zshrc/zshenv/zprofile, mise config
#   - Tmux: TPM + plugins (sensible, resurrect, continuum, vim-tmux-navigator, catppuccin, yank)
#   - Zsh: zsh-autosuggestions, zsh-syntax-highlighting, fzf-tab; Ctrl+R fuzzy history (fzf)
#   - Neovim: plugin build (Lazy)
#
# Prerequisites: none beyond macOS + curl (Homebrew is installed if missing).
# Projects pin their own Node/Go in .tool-versions; mise picks them up on cd.
#
set -euo pipefail

# Make Homebrew quieter during bootstrap runs (when present).
export HOMEBREW_NO_AUTO_UPDATE=1
export HOMEBREW_NO_ENV_HINTS=1

backup_path() {
  local target="$1"

  [ ! -e "$target" ] && return

  local backup="${target}.bak"
  if [ -e "$backup" ]; then
    backup="${backup}.$(date +%Y%m%d%H%M%S)"
  fi

  mv "$target" "$backup"
  echo "Backed up $target -> $backup"
}

# Symlink target -> source, backing up a plain file/dir already at target.
link_path() {
  local source="$1"
  local target="$2"

  mkdir -p "$(dirname "$target")"

  if [ -e "$target" ] && [ ! -L "$target" ]; then
    backup_path "$target"
  fi

  ln -sfn "$source" "$target"
  echo "Linked $target -> $source"
}

# Put an on-disk Homebrew on this script's PATH (fresh installs aren't on it yet).
load_brew_shellenv() {
  local brew_bin
  for brew_bin in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [ -x "$brew_bin" ]; then
      eval "$("$brew_bin" shellenv)"
      return
    fi
  done
}

ensure_homebrew() {
  load_brew_shellenv
  if command -v brew >/dev/null 2>&1; then
    echo "Homebrew: already installed at $(command -v brew)"
    return
  fi

  if [ "$(uname)" != "Darwin" ]; then
    echo "Homebrew: skipped (non-macOS; install manually)"
    return
  fi

  echo "Homebrew: installing..."
  if /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; then
    load_brew_shellenv
    echo "Homebrew: installed"
  else
    echo "Homebrew: install failed (continuing without it)"
  fi
}

build_neovim_plugins() {
  if ! command -v nvim >/dev/null 2>&1; then
    # Stay quiet; verification will already report Neovim status.
    return
  fi

  # restore, not sync: install plugins at the commits in nvim/lazy-lock.json instead of updating
  # them (and the lockfile) to their latest versions.
  if ! nvim --headless "+Lazy! restore" +qa >/dev/null 2>&1; then
    echo "Neovim: plugin restore (Lazy) failed"
  fi
}

verify_installations() {
  echo "==== Verification ===="

  # mise isn't activated in this script, so ask it directly for its Node/pnpm.
  local mise
  mise="$(mise_bin)"
  if [ -x "$mise" ]; then
    echo "mise: $("$mise" --version) ($mise)"
    if "$mise" which node >/dev/null 2>&1; then
      echo "Node: $("$mise" exec -- node --version) (from $("$mise" which node))"
    else
      echo "Node: not available via mise"
    fi
    if "$mise" exec -- sh -c 'command -v pnpm' >/dev/null 2>&1; then
      echo "pnpm: $("$mise" exec -- sh -c 'command -v pnpm') (corepack)"
    else
      echo "pnpm: not available"
    fi
  else
    echo "mise: not available"
    echo "pnpm: not available"
  fi

  if /usr/libexec/java_home >/dev/null 2>&1; then
    local jhome
    jhome="$(
      /usr/libexec/java_home 2>/dev/null || true
    )"
    if [ -n "${jhome:-}" ] && [ -x "$jhome/bin/java" ]; then
      echo "Java: $("$jhome/bin/java" -version 2>&1 | head -n 1) (java_home=$jhome)"
    else
      echo "Java: detected via java_home but could not determine version"
    fi
  else
    echo "Java: not available"
  fi

  if command -v go >/dev/null 2>&1; then
    echo "Go:   $(go version) (from $(command -v go))"
  else
    echo "Go:   not available"
  fi

  local gopath_bin=""
  if command -v go >/dev/null 2>&1; then
    gopath_bin="$(go env GOPATH)/bin"
  fi
  if [ -n "$gopath_bin" ] && [ -x "$gopath_bin/gopls" ]; then
    echo "gopls: $("$gopath_bin/gopls" version | head -n 1) ($gopath_bin/gopls)"
  elif command -v gopls >/dev/null 2>&1; then
    echo "gopls: $(command -v gopls)"
  else
    echo "gopls: not available (expected under \${GOPATH:-~/go}/bin after bootstrap)"
  fi

  if command -v rustc >/dev/null 2>&1; then
    echo "Rust: $(rustc --version) (from $(command -v rustc))"
  else
    echo "Rust: not available"
  fi

   if command -v rust-analyzer >/dev/null 2>&1; then
    echo "rust-analyzer: $(command -v rust-analyzer)"
  else
    echo "rust-analyzer: not available"
  fi

  if command -v nvim >/dev/null 2>&1; then
    echo "Neovim: $(nvim --version | head -n 1) (from $(command -v nvim))"
  else
    echo "Neovim: not available"
  fi
}

symlink_alacritty_config() {
  ALACRITTY_SOURCE_DIR="$HOME/dotfiles/alacritty"
  ALACRITTY_SOURCE_CONFIG="$ALACRITTY_SOURCE_DIR/alacritty.toml"
  ALACRITTY_CONFIG_DIR="$HOME/.config/alacritty"
  ALACRITTY_CONFIG_FILE="$ALACRITTY_CONFIG_DIR/alacritty.toml"
  ALACRITTY_THEMES_SOURCE="$ALACRITTY_SOURCE_DIR/themes"
  ALACRITTY_THEMES_TARGET="$ALACRITTY_CONFIG_DIR/themes"

  mkdir -p "$HOME/.config"

  if [ -L "$ALACRITTY_CONFIG_DIR" ]; then
    echo "WARNING: $ALACRITTY_CONFIG_DIR is a symlink. Skipping file-level Alacritty symlinks."
    return
  fi

  mkdir -p "$ALACRITTY_CONFIG_DIR"

  if [ -e "$ALACRITTY_CONFIG_FILE" ] && [ ! -L "$ALACRITTY_CONFIG_FILE" ]; then
    backup_path "$ALACRITTY_CONFIG_FILE"
  fi

  ln -sfn "$ALACRITTY_SOURCE_CONFIG" "$ALACRITTY_CONFIG_FILE"
  echo "Linked $ALACRITTY_CONFIG_FILE -> $ALACRITTY_SOURCE_CONFIG"

  if [ -e "$ALACRITTY_THEMES_TARGET" ] && [ ! -L "$ALACRITTY_THEMES_TARGET" ]; then
    backup_path "$ALACRITTY_THEMES_TARGET"
  fi

  ln -sfn "$ALACRITTY_THEMES_SOURCE" "$ALACRITTY_THEMES_TARGET"
  echo "Linked $ALACRITTY_THEMES_TARGET -> $ALACRITTY_THEMES_SOURCE"
}

symlink_neovim_config() {
  link_path "$HOME/dotfiles/nvim" "$HOME/.config/nvim"
}

install_jetbrains_mono_nerd_font() {
  if ! command -v brew >/dev/null 2>&1; then
    echo "Font: JetBrains Mono Nerd Font skipped (Homebrew not installed)"
    return
  fi

  if ! brew list --cask 2>/dev/null | grep -q "font-jetbrains-mono-nerd-font"; then
    brew tap homebrew/cask-fonts 2>/dev/null || true
    brew install --cask font-jetbrains-mono-nerd-font >/dev/null 2>&1
    echo "Font: JetBrains Mono Nerd Font installed"
  else
    echo "Font: JetBrains Mono Nerd Font already installed"
  fi
}

install_bat_and_alias() {
  if command -v brew >/dev/null 2>&1; then
    if ! brew list bat >/dev/null 2>&1; then
      brew install -q bat >/dev/null 2>&1
      echo "bat: installed"
    else
      echo "bat: already installed"
    fi
  else
    echo "bat: skipped (Homebrew not installed)"
  fi
}

install_zoxide() {
  if command -v brew >/dev/null 2>&1; then
    if ! brew list zoxide >/dev/null 2>&1; then
      brew install -q zoxide >/dev/null 2>&1
      echo "zoxide: installed"
    else
      echo "zoxide: already installed"
    fi
  else
    echo "zoxide: skipped (Homebrew not installed)"
  fi
}

install_lsd() {
  if command -v brew >/dev/null 2>&1; then
    if ! brew list lsd >/dev/null 2>&1; then
      brew install -q lsd >/dev/null 2>&1
      echo "lsd: installed"
    else
      echo "lsd: already installed"
    fi
  else
    echo "lsd: skipped (Homebrew not installed)"
  fi
}

install_fzf() {
  if command -v brew >/dev/null 2>&1; then
    if ! brew list fzf >/dev/null 2>&1; then
      brew install -q fzf >/dev/null 2>&1
      echo "fzf: installed"
    else
      echo "fzf: already installed"
    fi
  else
    echo "fzf: skipped (Homebrew not installed)"
  fi
}

install_ripgrep() {
  if command -v brew >/dev/null 2>&1; then
    if ! brew list ripgrep >/dev/null 2>&1; then
      brew install -q ripgrep >/dev/null 2>&1
      echo "ripgrep: installed"
    else
      echo "ripgrep: already installed"
    fi
  else
    echo "ripgrep: skipped (Homebrew not installed)"
  fi
}

install_gitui() {
  if command -v brew >/dev/null 2>&1; then
    if ! brew list gitui >/dev/null 2>&1; then
      brew install -q gitui >/dev/null 2>&1
      echo "gitui: installed"
    else
      echo "gitui: already installed"
    fi
  else
    echo "gitui: skipped (Homebrew not installed)"
  fi
}

install_tmux() {
  if command -v tmux >/dev/null 2>&1; then
    echo "tmux: already installed at $(command -v tmux)"
    return
  fi

  if command -v brew >/dev/null 2>&1; then
    if brew install -q tmux >/dev/null 2>&1; then
      echo "tmux: installed at $(command -v tmux || echo 'PATH may need a new shell')"
    else
      echo "tmux: install failed via Homebrew"
    fi
  else
    echo "tmux: skipped (Homebrew not installed)"
  fi
}

install_java() {
  # On macOS, /usr/bin/java exists even when no JDK is installed and prints
  # a noisy "Unable to locate a Java Runtime" message. Prefer java_home.
  if /usr/libexec/java_home >/dev/null 2>&1; then
    echo "Java: already installed (java_home=$(/usr/libexec/java_home 2>/dev/null))"
    return
  fi

  if command -v brew >/dev/null 2>&1; then
    if brew list --cask 2>/dev/null | grep -q "^temurin$"; then
      echo "Java: temurin JDK already installed"
      return
    fi

    if brew install --cask temurin >/dev/null 2>&1; then
      echo "Java: installed (temurin JDK)"
    else
      echo "Java: install failed via Homebrew (temurin)"
    fi
  else
    echo "Java: skipped (Homebrew not installed)"
  fi
}

install_go() {
  if command -v go >/dev/null 2>&1; then
    echo "Go: already installed at $(command -v go)"
    return
  fi

  if command -v brew >/dev/null 2>&1; then
    if brew install -q go >/dev/null 2>&1; then
      echo "Go: installed at $(command -v go || echo 'PATH may need a new shell')"
    else
      echo "Go: install failed via Homebrew"
    fi
  else
    echo "Go: skipped (Homebrew not installed)"
  fi
}

install_gopls() {
  if ! command -v go >/dev/null 2>&1; then
    echo "gopls: skipped (go not on PATH)"
    return
  fi

  local gopath_bin
  gopath_bin="$(go env GOPATH)/bin"
  mkdir -p "$gopath_bin"

  if [ -x "$gopath_bin/gopls" ]; then
    echo "gopls: already installed at $gopath_bin/gopls"
    return
  fi

  echo "gopls: installing (go install golang.org/x/tools/gopls@latest)..."
  if go install golang.org/x/tools/gopls@latest; then
    echo "gopls: installed at $gopath_bin/gopls"
  else
    echo "gopls: go install failed"
  fi
}

# PATH is handled by zsh/.zshenv (sources ~/.cargo/env), hence --no-modify-path.
install_rustup() {
  if [ -x "$HOME/.cargo/bin/rustup" ]; then
    echo "rustup: already installed"
    return
  fi

  echo "rustup: installing..."
  if curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs |
    sh -s -- -y --no-modify-path --default-toolchain stable >/dev/null 2>&1; then
    echo "rustup: installed"
  else
    echo "rustup: install failed (continuing without it)"
  fi
}

# mise may be installed but not on this script's PATH yet (fresh Homebrew).
mise_bin() {
  command -v mise 2>/dev/null || echo "$(brew --prefix 2>/dev/null)/bin/mise"
}

install_mise() {
  if command -v brew >/dev/null 2>&1; then
    if ! brew list mise >/dev/null 2>&1; then
      brew install -q mise >/dev/null 2>&1
      echo "mise: installed"
    else
      echo "mise: already installed"
    fi
  else
    echo "mise: skipped (Homebrew not installed)"
  fi
}

# Installs the global tools from ~/.config/mise/config.toml (Node + corepack).
# Runs from $HOME so .tool-versions files above the caller's cwd can't leak in.
install_mise_runtimes() {
  local mise
  mise="$(mise_bin)"

  # A leftover asdf-era ~/.tool-versions would make mise manage rust/go/neovim too.
  if [ -f "$HOME/.tool-versions" ]; then
    echo "mise: runtimes skipped (~/.tool-versions exists; move it away and re-run)"
    return
  fi

  if [ ! -x "$mise" ]; then
    echo "mise: runtimes skipped (mise not installed)"
    return
  fi

  if (cd "$HOME" && "$mise" install --yes) >/dev/null 2>&1; then
    echo "mise: runtimes installed"
  else
    echo "mise: runtime install failed (run 'mise install' to see why)"
  fi
}

install_neovim() {
  if command -v nvim >/dev/null 2>&1; then
    echo "Neovim: already installed at $(command -v nvim)"
    return
  fi

  if command -v brew >/dev/null 2>&1; then
    if brew install -q neovim >/dev/null 2>&1; then
      echo "Neovim: installed at $(command -v nvim || echo 'PATH may need a new shell')"
    else
      echo "Neovim: install failed via Homebrew"
    fi
  else
    echo "Neovim: skipped (Homebrew not installed)"
  fi
}

symlink_zshrc() {
  link_path "$HOME/dotfiles/zsh/.zshrc" "$HOME/.zshrc"
}

symlink_zshenv() {
  link_path "$HOME/dotfiles/zsh/.zshenv" "$HOME/.zshenv"
}

symlink_zprofile() {
  link_path "$HOME/dotfiles/zsh/.zprofile" "$HOME/.zprofile"
}

symlink_mise_config() {
  link_path "$HOME/dotfiles/mise/config.toml" "$HOME/.config/mise/config.toml"
}

symlink_tmux_config() {
  link_path "$HOME/dotfiles/tmux/.tmux.conf" "$HOME/.tmux.conf"
}

install_tpm() {
  local tpm_dir="$HOME/.tmux/plugins/tpm"
  if [ -d "$tpm_dir" ]; then
    echo "TPM already present at $tpm_dir"
    return
  fi
  mkdir -p "$(dirname "$tpm_dir")"
  git clone https://github.com/tmux-plugins/tpm "$tpm_dir"
  echo "Cloned TPM to $tpm_dir"
}

install_zsh_autosuggestions() {
  local plugin_dir="$HOME/.zsh/plugins/zsh-autosuggestions"
  if [ -f "$plugin_dir/zsh-autosuggestions.zsh" ]; then
    echo "zsh-autosuggestions already present at $plugin_dir"
    return
  fi
  mkdir -p "$(dirname "$plugin_dir")"
  git clone https://github.com/zsh-users/zsh-autosuggestions "$plugin_dir"
  echo "Cloned zsh-autosuggestions to $plugin_dir"
}

install_zsh_syntax_highlighting() {
  local plugin_dir="$HOME/.zsh/plugins/zsh-syntax-highlighting"
  if [ -f "$plugin_dir/zsh-syntax-highlighting.zsh" ]; then
    echo "zsh-syntax-highlighting already present at $plugin_dir"
    return
  fi
  mkdir -p "$(dirname "$plugin_dir")"
  git clone https://github.com/zsh-users/zsh-syntax-highlighting "$plugin_dir"
  echo "Cloned zsh-syntax-highlighting to $plugin_dir"
}

install_fzf_tab() {
  local plugin_dir="$HOME/.zsh/plugins/fzf-tab"
  if [ -f "$plugin_dir/fzf-tab.zsh" ]; then
    echo "fzf-tab already present at $plugin_dir"
    return
  fi
  mkdir -p "$(dirname "$plugin_dir")"
  git clone https://github.com/Aloxaf/fzf-tab "$plugin_dir"
  echo "Cloned fzf-tab to $plugin_dir"
}

symlink_gitui_config() {
  link_path "$HOME/dotfiles/gitui" "$HOME/.config/gitui"
}

main() {
  echo "==== Bootstrapping development environment ===="

  # --- core dependency: Homebrew (macOS) ---
  ensure_homebrew

  # --- config symlinks + Neovim ---
  symlink_alacritty_config
  symlink_neovim_config
  install_tmux
  install_neovim
  build_neovim_plugins
  symlink_tmux_config
  install_tpm
  symlink_gitui_config
  symlink_zshrc
  symlink_zshenv
  symlink_zprofile
  symlink_mise_config
  install_zsh_autosuggestions
  install_zsh_syntax_highlighting
  install_fzf_tab

  # --- all CLI / app dependencies (Homebrew) ---
  install_jetbrains_mono_nerd_font
  install_bat_and_alias
  install_zoxide
  install_lsd
  install_fzf
  install_ripgrep
  install_gitui

  # --- language runtimes: mise (Node), rustup (Rust), Homebrew (Go, Java) ---
  install_java
  install_go
  install_rustup
  install_gopls
  install_mise
  install_mise_runtimes

  # --- language/tooling verification (uses whatever is on PATH) ---
  verify_installations

  echo "==== Bootstrap Complete ===="
}

# Run only when executed, so the functions can be sourced for testing.
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
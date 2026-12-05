# AGENTS.md

Personal macOS dotfiles. `bootstrap.sh` installs tools and symlinks configs from `~/dotfiles`. See README.md for the layout.

## Rules for changes

- Every `bootstrap.sh` function must be safe to re-run. New symlinks go through `link_path <source> <target>`, which backs up plain files and leaves correct links alone.
- Symlink sources are always `$HOME/dotfiles/...`. Never derive them from the script's location: running from a worktree would point the live machine at the worktree.
- Never hardcode `/Users/<name>`. Use `$HOME`.
- Guard anything that may be absent (`[ -d ]`, `[ -f ]`, `command -v`), since the same files run on machines without Docker, Go, etc.
- `.zshrc` order matters: Homebrew → `exec tmux` guard (so the shell a terminal opens doesn't load everything just to hand off to tmux) → Go PATH → mise → … → zsh-syntax-highlighting (last plugin) → local overrides → zoxide init (last).
- Shell startup runs twice per new terminal tab (outer shell + tmux pane), so keep it cheap: no subprocesses per start where a cached or static value works. `_cached_init` caches a tool's init script; only use it for output that doesn't embed the current environment (`mise activate` does, so it isn't cached). Measure with `zsh -l -i -c exit` against master before and after.
- Runtime ownership: mise owns Node (and per-project Go), rustup owns Rust, Homebrew owns Go, Java and Neovim. Don't add `rust` or `neovim` to mise config, and don't add a standalone pnpm.
- Neovim plugins are pinned by `nvim/lazy-lock.json`. Commit it with plugin changes. `bootstrap.sh` runs `:Lazy! restore` (installs the pinned commits); updating is a deliberate `:Lazy update` plus a lockfile commit.
- nvim-treesitter stays on its `master` branch: `main` is a rewrite that needs Neovim 0.12+.

## Testing changes

- `bash -n bootstrap.sh` and `zsh -n zsh/.zshrc zsh/.zshenv zsh/.zprofile`.
- `bootstrap.sh` only runs `main` when executed, so you can source it to call single functions.
- To run it end to end without touching the real home folder, use a fake HOME:
  ```bash
  F=$(mktemp -d); ln -s "$PWD" "$F/dotfiles"; HOME=$F ./bootstrap.sh
  ```
- A zoxide "configuration issue" warning inside an agent's shell tool comes from that tool's shell snapshot, not `.zshrc`. Check with a real `zsh -i`.

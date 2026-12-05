# dotfiles

macOS dev environment: zsh, tmux, Neovim, Alacritty, gitui, and the language runtimes behind them.

## Setup

Clone to `~/dotfiles` (the bootstrap links from that path), then:

```bash
cd ~/dotfiles && ./bootstrap.sh
```

It's safe to re-run. Existing plain files at a link target are moved to `<file>.bak` first, and links that are already correct are left alone. Open a new terminal tab afterwards.

## What's here

| Dir | Linked to | Notes |
|---|---|---|
| `zsh/.zshrc`, `.zshenv`, `.zprofile` | `~/.zshrc`, `~/.zshenv`, `~/.zprofile` | Machine-only overrides go in `zsh/.zshrc.local` (git-ignored) |
| `mise/config.toml` | `~/.config/mise/config.toml` | Global runtime versions |
| `nvim/` | `~/.config/nvim` | Lazy-managed plugins, pinned by `nvim/lazy-lock.json` |
| `tmux/.tmux.conf` | `~/.tmux.conf` | Prefix is `C-a`; TPM plugins |
| `alacritty/` | `~/.config/alacritty/` | Uses JetBrains Mono Nerd Font |
| `gitui/` | `~/.config/gitui` | Theme |
| `git/`, `starship/` | not linked | See "Not wired up yet" |

## Runtimes

| Runtime | Managed by | Pinned where |
|---|---|---|
| Node | [mise](https://mise.jdx.dev) | Global: `mise/config.toml`. Per project: `.tool-versions` |
| pnpm | corepack (enabled by mise) | Each project's `package.json#packageManager` |
| Rust | rustup | Each project's `rust-toolchain.toml` |
| Go | Homebrew | A project can pin it in `.tool-versions` (mise) or with the `toolchain` line in `go.mod` |
| Java, Neovim | Homebrew | — |

To pin Node for a project, add `nodejs 22.23.2` to its `.tool-versions` and run `mise install`. mise switches versions on `cd`.

Useful checks: `mise ls --current`, `mise doctor`, `which node pnpm cargo go`.

## Not wired up yet

- `git/`: uses `includeIf` for `~/work/` and `~/personal/`, and the included files still have placeholder emails. Fill those in before linking.
- `starship/starship.toml`: not linked. `.zshrc` sets its own `PROMPT`.

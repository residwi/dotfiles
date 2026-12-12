# Dotfiles

My personal dotfiles for **macOS** and **Fedora Linux**.

## Requirements

- **macOS**: Homebrew (installer will offer to install it)
- **Fedora**: Fedora Desktop Workstation (installer handles all repo setup)

## Quick start

```bash
git clone --recurse-submodules https://github.com/residwi/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

The installer is interactive and will prompt before making changes.

## Structure

```
dotfiles/
├── install.sh
├── packages/
│   ├── Brewfile          # macOS (Homebrew)
│   └── dnf-list.txt      # Fedora (dnf)
├── config/               # shared configs (all platforms)
│   ├── ghostty/
│   ├── mise/
│   ├── nvim/             # git submodule -> residwi/nvim-configs
│   ├── tmux-sessionizer/ # sessionizer search paths
│   ├── tmux.conf
│   ├── gitconfig, gitignore, aliases, editorconfig, ...
├── bin/                  # utility scripts
├── scripts/              # one-time scripts (migrate-dev-layout)
├── tests/                # bash tests for bin/ and scripts/
├── gnupg/                # gpg-agent.conf (macOS: pinentry-mac, SSH support)
├── zsh/                  # zshrc, zprofile, path/env helpers
└── tools/
    └── compose.yaml      # local dev services (postgres, redis, etc.)
```

## How it works

### macOS

Installs packages from `packages/Brewfile`, symlinks configs, sets up zsh with oh-my-zsh.

### Fedora Linux

Enables external repositories (Docker CE repo, ghostty COPR, mise COPR), then installs packages from `packages/dnf-list.txt` via dnf. The installer also enables the Docker service and adds you to the `docker` group.

### Symlinks

| Source              | Target            |
| ------------------- | ----------------- |
| `config/<dir>`      | `~/.config/<dir>` |
| `config/<file>`     | `~/.<file>`       |
| `zsh/zshrc`         | `~/.zshrc`        |
| `zsh/zprofile`      | `~/.zprofile`     |
| `gnupg/gpg-agent.conf` | `~/.gnupg/gpg-agent.conf` (macOS only) |

## Development layout

Same on macOS and Fedora:

| Path | Contents |
| --- | --- |
| `~/Code/<project>` | personal repos and learning material, flat |
| `~/Code/<project>/.worktrees/<name>` | worktrees made by superpowers (git-ignored globally) |
| `~/Code/<project>/.claude/worktrees/<name>` | worktrees made by Claude Code (git-ignored globally) |
| `~/Work/<project>` | work repos; their worktrees are sibling folders |
| `~/.local/share/dev-tools` | data for the `tools` docker compose services |

One-time move from the old `~/Development/web`, `~/labs` and `~/Development/tools`: run `scripts/migrate-dev-layout` (dry run), then `scripts/migrate-dev-layout --apply`. Stop containers first with `tools down`.

## Sessionizer

`prefix F` in tmux (or `tmux-sessionizer` in a shell) opens an fzf picker of project folders; the pick opens as its own tmux session.

- Search paths live in `config/tmux-sessionizer/tmux-sessionizer.conf`: `TS_SEARCH_PATHS=(path[:depth] ...)`. Depth defaults to 1; `:0` adds the folder itself.
- Every git worktree of a repo is listed as `repo/worktree` and gets its own session, wherever the worktree lives (`.worktrees/`, `.claude/worktrees/`, or a sibling folder).
- Test: `bash tests/tmux-sessionizer_test.sh`

## Neovim

The nvim config is a git submodule pointing to [residwi/nvim-configs](https://github.com/residwi/nvim-configs). If you didn't clone with `--recurse-submodules`:

```bash
git submodule update --init --recursive
```

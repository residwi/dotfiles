#!/usr/bin/env bash
# Fixture test for bin/tmux-sessionizer --list. Run: bash tests/tmux-sessionizer_test.sh
# Run with /bin/bash on macOS to check bash 3.2 compatibility.
set -eu

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SCRIPT="$ROOT/bin/tmux-sessionizer"
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

mkdir -p "$T/real/home"
ln -s "$T/real" "$T/link"
export HOME="$T/link/home"
export XDG_CONFIG_HOME="$HOME/.config"
# keep any tmux call away from the real server
unset TMUX
export TMUX_TMPDIR="$T"
P=$(cd "$T/real/home" && pwd -P)

g() { git -c user.name=t -c user.email=t@t -c init.defaultBranch=main "$@" >/dev/null 2>&1; }
repo() { mkdir -p "$1" && g -C "$1" init && g -C "$1" commit --allow-empty -m init; }

repo "$HOME/Code/blog"
g -C "$HOME/Code/blog" worktree add "$HOME/Code/blog/.worktrees/feat-search" -b feat-search
g -C "$HOME/Code/blog" worktree add "$HOME/Code/blog/.claude/worktrees/agent-a1" -b agent-a1
mkdir -p "$HOME/Code/rustlings" "$HOME/Code/My Notes" "$HOME/Code/a.b" "$HOME/Code/a_b" "$HOME/Code/.hidden"
repo "$HOME/Work/orch"
g -C "$HOME/Work/orch" worktree add "$HOME/Work/orch-wt" -b orch-wt
g -C "$HOME/Work/orch" worktree add --detach "$HOME/Work/detached"
g -C "$HOME/Work/orch" worktree add "$HOME/Work/gone" -b gone
rm -rf "$HOME/Work/gone"
mkdir -p "$HOME/Work/blog"
repo "$HOME/dotfiles"

mkdir -p "$XDG_CONFIG_HOME/tmux-sessionizer"
# shellcheck disable=SC2088 # the quoted tilde is the case under test
echo 'TS_SEARCH_PATHS=("~/Code" ~/Work ~/dotfiles:0 ~/Missing)' >"$XDG_CONFIG_HOME/tmux-sessionizer/tmux-sessionizer.conf"

expected=$(
	cat <<EOF
Code_a_b	$P/Code/a_b
My Notes	$P/Code/My Notes
Work_blog	$P/Work/blog
a_b	$P/Code/a.b
blog	$P/Code/blog
blog/agent-a1	$P/Code/blog/.claude/worktrees/agent-a1
blog/feat-search	$P/Code/blog/.worktrees/feat-search
dotfiles	$P/dotfiles
orch	$P/Work/orch
orch/detached	$P/Work/detached
orch/orch-wt	$P/Work/orch-wt
rustlings	$P/Code/rustlings
EOF
)

fail=0
actual=$("$BASH" "$SCRIPT" --list 2>&1) || true
if [ "$actual" != "$expected" ]; then
	echo "FAIL: --list output differs"
	diff <(echo "$expected") <(echo "$actual") || true
	fail=1
fi

rm "$XDG_CONFIG_HOME/tmux-sessionizer/tmux-sessionizer.conf"
if ! out=$("$BASH" "$SCRIPT" --list 2>&1) || ! printf '%s\n' "$out" | grep -q "^dotfiles	$P/dotfiles\$"; then
	echo "FAIL: --list without config should use defaults and list dotfiles"
	echo "$out"
	fail=1
fi

[ "$fail" -eq 0 ] && echo PASS
exit "$fail"

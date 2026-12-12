#!/usr/bin/env bash
# Fixture tests for scripts/migrate-dev-layout. Run: bash tests/migrate-dev-layout_test.sh
# Uses a fake HOME and stub docker / xdg-user-dirs-update; never touches the real home.
set -u

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SCRIPT="$ROOT/scripts/migrate-dev-layout"
fails=0

enc() { printf '%s' "$1" | sed 's/[^A-Za-z0-9]/-/g'; }
g() { git -c user.name=t -c user.email=t@t -c init.defaultBranch=main "$@" >/dev/null 2>&1; }

# fresh fake HOME; sets HOME and PATH
setup() {
	T=$(mktemp -d)
	# HOME behind a symlink, like macOS /var -> /private/var: git stores physical paths
	mkdir -p "$T/real/home" "$T/stub"
	ln -s "$T/real" "$T/link"
	export HOME="$T/link/home"
	cat >"$T/stub/docker" <<'EOF'
#!/bin/sh
[ "$*" = "compose -p tools ps -q" ] && printf '%s' "${DOCKER_PS:-}" && exit 0
exit 1
EOF
	cat >"$T/stub/xdg-user-dirs-update" <<'EOF'
#!/bin/sh
echo "$*" >>"$HOME/xdg.log"
EOF
	chmod +x "$T/stub/docker" "$T/stub/xdg-user-dirs-update"
	export PATH="$T/stub:$ORIG_PATH"
	mkdir -p "$HOME/Development/web/blog" "$HOME/Development/web/oci-lab" "$HOME/labs/rustlings" "$HOME/Development/tools/database"
	g -C "$HOME/Development/web/blog" init
	g -C "$HOME/Development/web/blog" commit --allow-empty -m init
	g -C "$HOME/Development/web/blog" worktree add "$HOME/Development/web/blog/.worktrees/feat" -b feat
	echo data >"$HOME/Development/tools/database/x.db"
	mkdir -p "$HOME/.claude/projects/$(enc "$HOME/Development/web/blog")" \
		"$HOME/.claude/projects/$(enc "$HOME/Development/web/blog/.claude/worktrees/a1")"
}
ORIG_PATH=$PATH

tree() { (cd "$HOME" && find . -not -path '*/.git/*' | LC_ALL=C sort); }
run() { out=$("$BASH" "$SCRIPT" "$@" 2>&1); code=$?; }
check() { # name, condition...
	local name=$1
	shift
	if "$@"; then :; else
		echo "FAIL: $name"
		printf '%s\n' "$out"
		fails=$((fails + 1))
	fi
}
done_case() { rm -rf "$T"; }

# 1. dry run changes nothing
setup
before=$(tree)
run
check "dry run exit 0" [ "$code" -eq 0 ]
for n in blog oci-lab rustlings dev-tools; do
	check "dry run plans $n" grep -q "would: mv .*$n" <<<"$out"
done
check "dry run changes nothing" [ "$before" = "$(tree)" ]
done_case

# 2. apply moves everything
setup
mkdir -p "$HOME/.claude/projects/$(enc "$HOME/Development/web/blog-old")"
run --apply
check "apply exit 0" [ "$code" -eq 0 ]
for n in blog oci-lab rustlings; do check "apply moved $n" [ -d "$HOME/Code/$n" ]; done
check "worktree repaired" git -C "$HOME/Code/blog/.worktrees/feat" status --short
check "tools data moved" [ -f "$HOME/.local/share/dev-tools/database/x.db" ]
check "claude dir renamed" [ -d "$HOME/.claude/projects/$(enc "$HOME/Code/blog")" ]
check "claude worktree dir renamed" [ -d "$HOME/.claude/projects/$(enc "$HOME/Code/blog/.claude/worktrees/a1")" ]
check "similar claude dir untouched" [ -d "$HOME/.claude/projects/$(enc "$HOME/Development/web/blog-old")" ]
check "old claude dir gone" [ ! -e "$HOME/.claude/projects/$(enc "$HOME/Development/web/blog")" ]
check "Development removed" [ ! -e "$HOME/Development" ]
check "labs removed" [ ! -e "$HOME/labs" ]
check "xdg projects set" grep -qxe "--set PROJECTS $HOME/Code" "$HOME/xdg.log"

# 6. rerun is a no-op (same fixture, after case 2)
after=$(tree)
run --apply
check "rerun exit 0" [ "$code" -eq 0 ]
check "rerun changes nothing" [ "$after" = "$(tree)" ]
done_case

# 3. collision refuses
setup
mkdir -p "$HOME/Code/blog"
before=$(tree)
run --apply
check "collision exit 1" [ "$code" -eq 1 ]
check "collision moves nothing" [ "$before" = "$(tree)" ]
done_case

# 4. same name in web and labs refuses
setup
mkdir -p "$HOME/labs/blog"
before=$(tree)
run --apply
check "dup name exit 1" [ "$code" -eq 1 ]
check "dup name moves nothing" [ "$before" = "$(tree)" ]
done_case

# 5. running containers skip the tools step
setup
DOCKER_PS=abc123 run --apply
check "running containers exit 2" [ "$code" -eq 2 ]
check "repos still moved" [ -d "$HOME/Code/blog" ]
check "tools data left in place" [ -f "$HOME/Development/tools/database/x.db" ]
check "Development kept" [ -d "$HOME/Development" ]
check "reason printed" grep -qi "running" <<<"$out"
done_case

# 7. non-empty leftover kept
setup
echo note >"$HOME/Development/notes.txt"
run --apply
check "leftover exit 0" [ "$code" -eq 0 ]
check "leftover Development kept" [ -f "$HOME/Development/notes.txt" ]
check "leftover warned" grep -q "not empty" <<<"$out"
done_case

# 8. sibling worktree inside a moved parent is repaired
setup
g -C "$HOME/Development/web/blog" worktree add "$HOME/Development/web/blog-wt" -b sib
run --apply
check "sibling exit 0" [ "$code" -eq 0 ]
check "sibling worktree works" git -C "$HOME/Code/blog-wt" status --short
check "no prunable worktree" [ -z "$(git -C "$HOME/Code/blog" worktree list --porcelain | grep prunable)" ]
done_case

# 9. .DS_Store in both parents does not block and is not moved
setup
touch "$HOME/Development/web/.DS_Store" "$HOME/labs/.DS_Store"
run --apply
check "DS_Store exit 0" [ "$code" -eq 0 ]
check "repos moved despite DS_Store" [ -d "$HOME/Code/blog" ]
check "DS_Store not moved" [ ! -e "$HOME/Code/.DS_Store" ]
done_case

# 10. names differing only in case refuse (case-insensitive APFS would overwrite)
setup
mkdir -p "$HOME/labs/Blog"
before=$(tree)
run --apply
check "case dup exit 1" [ "$code" -eq 1 ]
check "case dup moves nothing" [ "$before" = "$(tree)" ]
done_case

# 11. a failed mv is reported and skips that repo's Claude rename; a rerun finishes it
setup
chmod a-w "$HOME/Development/web"
run --apply
check "failed mv exit 3" [ "$code" -eq 3 ]
check "failed repo not renamed in claude" [ -d "$HOME/.claude/projects/$(enc "$HOME/Development/web/blog")" ]
chmod u+w "$HOME/Development/web"
run --apply
check "rerun after failure exit 0" [ "$code" -eq 0 ]
check "rerun moved blog" [ -d "$HOME/Code/blog" ]
check "rerun renamed claude" [ -d "$HOME/.claude/projects/$(enc "$HOME/Code/blog")" ]
done_case

# 12. resume after a run interrupted right after a mv
setup
mkdir -p "$HOME/Code"
mv "$HOME/Development/web/blog" "$HOME/Code/blog"
run --apply
check "resume exit 0" [ "$code" -eq 0 ]
check "resume repairs worktree" git -C "$HOME/Code/blog/.worktrees/feat" status --short
check "resume renames claude" [ -d "$HOME/.claude/projects/$(enc "$HOME/Code/blog")" ]
done_case

[ "$fails" -eq 0 ] && echo PASS
exit "$fails"

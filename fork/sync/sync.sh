#!/bin/sh
# Brings the fork (origin) up to date with SekaiPop (upstream), keeping the custom commits.
# SekaiPop's "Update now" is pointed at the fork, so it then offers the merged version.
# On a conflict nothing is pushed. Run by sekaipop-fork-sync.timer; also safe by hand.
repo=${SEKAIPOP_FORK_DIR:-$HOME/SekaiPop-fork}
export GIT_TERMINAL_PROMPT=0

say() {
    echo "$1"
    [ -n "$SEKAIPOP_FORK_DIR" ] || notify-send -a sekaipop "SekaiPop fork" "$1" 2>/dev/null || true
}

git -C "$repo" remote get-url origin >/dev/null 2>&1 || { echo "no fork remote yet"; exit 0; }
git -C "$repo" fetch -q origin && git -C "$repo" fetch -q upstream || { echo "offline, trying later"; exit 0; }
git -C "$repo" merge-base --is-ancestor upstream/main origin/main && exit 0

# merged in a throwaway copy, so work in progress in the clone is left alone
tmp=$(mktemp -d) || exit 1
trap 'git -C "$repo" worktree remove --force "$tmp/w" >/dev/null 2>&1; rm -rf "$tmp"' EXIT
git -C "$repo" worktree add -q --detach "$tmp/w" origin/main || exit 1
if ! git -C "$tmp/w" merge -q --no-edit upstream/main >/dev/null 2>&1; then
    say "Update conflicts with your changes, not merged: $(git -C "$tmp/w" diff --name-only --diff-filter=U | tr '\n' ' ')"
    exit 1
fi
lint=/usr/lib/qt6/bin/qmllint
if [ -x "$lint" ]; then
    for f in $(git -C "$tmp/w" diff --name-only HEAD^1 HEAD -- '*.qml'); do
        [ -f "$tmp/w/$f" ] || continue
        "$lint" "$tmp/w/$f" >/dev/null 2>&1 || { say "Merged $f does not parse, not pushed"; exit 1; }
    done
fi
git -C "$tmp/w" push -q origin HEAD:main || { say "Could not push to the fork (check: gh auth status)"; exit 1; }
git -C "$repo" fetch -q origin
[ "$(git -C "$repo" branch --show-current)" = main ] && git -C "$repo" merge -q --ff-only origin/main 2>/dev/null
say "Fork updated. Install it from Settings > About / Update."

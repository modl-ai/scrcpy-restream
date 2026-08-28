#!/usr/bin/env bash
# Rebase our changeset (TCP restream + TCP control input) onto upstream scrcpy.
#
# Usage: ./rebase_upstream.sh [upstream-ref]
#   upstream-ref  Ref to rebase onto (default: latest upstream release tag).
#                 Examples: v4.2, upstream/master
#
# After a successful rebase, review/build, then:
#   git push --force-with-lease origin master
set -euo pipefail

UPSTREAM_URL=git@github.com:Genymobile/scrcpy.git

cd "$(git rev-parse --show-toplevel)"

if [[ -n "$(git status --porcelain)" ]]; then
    echo "Working tree is not clean, aborting." >&2
    exit 1
fi

if ! git remote get-url upstream >/dev/null 2>&1; then
    git remote add upstream "$UPSTREAM_URL"
fi
# Fork is private; never push anything upstream
git remote set-url --push upstream DISABLED-no-push
git fetch upstream --tags

# Default target: latest upstream release tag
# Only pure upstream release tags (vX.Y[.Z]), not our own fork tags
target=${1:-$(git tag --list 'v*' --sort=-version:refname \
    | grep -E '^v[0-9]+(\.[0-9]+)*$' | head -n1)}
echo "Rebasing onto: $target ($(git rev-parse --short "$target"))"

git checkout master

base=$(git merge-base master upstream/master)
echo
echo "Our changeset ($(git rev-list --count --no-merges "$base"..master) commits):"
git log --oneline --no-merges "$base"..master
echo

backup="backup/master-$(date +%Y%m%d-%H%M%S)"
git branch "$backup" master
echo "Backup branch: $backup"

git rebase --onto "$target" "$base" master

echo
echo "Rebase done. Changeset on top of $target:"
git log --oneline "$target"..master
echo
echo "Verify against the list above that nothing was dropped"
echo "(duplicates from old merges become empty and are dropped — that is fine)."
echo "Then push with: git push --force-with-lease origin master"

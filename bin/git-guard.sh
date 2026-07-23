#!/usr/bin/env bash
# pre-push guard: refuse non-fast-forward pushes to protected branches.
set -euo pipefail

zero="0000000000000000000000000000000000000000"
status=0
read -r -a protected_list <<< "${GIT_GUARD_PROTECTED:-main master release}"

if [ "${GIT_GUARD_ALLOW:-0}" = "1" ]; then
    printf 'guard: skipped via GIT_GUARD_ALLOW\n' >&2
    exit 0
fi

is_protected() {
    local branch="$1" name
    for name in "${protected_list[@]}"; do
        if [ "$branch" = "$name" ]; then
            return 0
        fi
    done
    return 1
}

while read -r local_ref local_sha remote_ref remote_sha; do
    [ -n "${remote_ref:-}" ] || continue
    branch="${remote_ref#refs/heads/}"
    is_protected "$branch" || continue
    [ "$remote_sha" = "$zero" ] && continue
    [ "$local_sha" = "$zero" ] && continue
    if ! git merge-base --is-ancestor "$remote_sha" "$local_sha" 2>/dev/null; then
        printf 'guard: %s would lose commits on %s\n' "$local_sha" "$branch" >&2
        printf 'guard: rerun with --force-with-lease or set GIT_GUARD_ALLOW=1\n' >&2
        status=1
    fi
done

exit "$status"

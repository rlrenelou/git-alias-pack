#!/usr/bin/env bash
# Local checks: syntax, JSON parsing, schema validation, guard behaviour.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
zero="0000000000000000000000000000000000000000"
failures=0

pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'fail %s\n' "$1" >&2; failures=$((failures + 1)); }

for script in "$root"/bin/*.sh "$root"/tests/run.sh; do
    if bash -n "$script"; then
        pass "syntax $(basename "$script")"
    else
        fail "syntax $(basename "$script")"
    fi
done

if python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$root/aliases.json"; then
    pass "aliases.json parses"
else
    fail "aliases.json parses"
fi

if python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$root/schema/aliases.schema.json"; then
    pass "schema parses"
else
    fail "schema parses"
fi

if "$root/bin/validate-aliases.sh" >/dev/null; then
    pass "validator accepts the pack"
else
    fail "validator accepts the pack"
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
printf '{"version": 1, "aliases": []}\n' > "$tmp/thin.json"

if "$root/bin/validate-aliases.sh" "$tmp/thin.json" >/dev/null 2>&1; then
    fail "validator rejects a thin pack"
else
    pass "validator rejects a thin pack"
fi

out="$(printf 'refs/heads/main aaa refs/heads/main %s\n' "$zero" | "$root/bin/git-guard.sh" 2>&1)" || true
if [ -z "$out" ]; then
    pass "guard allows a new branch"
else
    fail "guard allows a new branch"
fi

out="$(printf 'refs/heads/topic aaa refs/heads/topic %s\n' "$zero" | "$root/bin/git-guard.sh" 2>&1)" || true
if [ -z "$out" ]; then
    pass "guard ignores unprotected branches"
else
    fail "guard ignores unprotected branches"
fi

if printf 'refs/heads/main aaa refs/heads/main %s\n' "$zero" | GIT_GUARD_ALLOW=1 "$root/bin/git-guard.sh" >/dev/null 2>&1; then
    pass "guard honours GIT_GUARD_ALLOW"
else
    fail "guard honours GIT_GUARD_ALLOW"
fi

if [ "$failures" -ne 0 ]; then
    printf '%d checks failed\n' "$failures" >&2
    exit 1
fi
printf 'all checks passed\n'

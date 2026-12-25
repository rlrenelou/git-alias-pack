# git-alias-pack

A small pack of git aliases I actually use, plus a `pre-push` guard that refuses
non-fast-forward pushes to `main`, `master`, and `release`. Plain bash, plain git
config, nothing to install.

## Quick start

    git clone https://github.com/rlrenelou/git-alias-pack ~/.git-aliases
    git config --global include.path ~/.git-aliases/gitconfig.aliases
    ln -sf ~/.git-aliases/bin/git-guard.sh "$(git rev-parse --git-dir)/hooks/pre-push"

Then, from any repository:

    $ git st
    ## main...origin/main
     M bin/git-guard.sh
    $ git lg
    * 4c1e0aa guard: block non fast forward pushes to protected branches
    * 91b7d3f aliases: add lg, br, and wip
    * 2f6a10c scaffold the alias pack

## Alias reference

| Alias | Expands to | Why |
| --- | --- | --- |
| `st` | `status -sb` | one-line status |
| `co` / `sw` | `checkout` / `switch` | muscle memory |
| `br` | branch list sorted by commit date | find stale branches |
| `lg` | decorated graph log | readable history |
| `last` | `log -1 --stat` | what did I just commit |
| `unstage` | `reset HEAD --` | undo `git add` |
| `amend` | `commit --amend --no-edit` | keep the message |
| `fixup` | `commit --fixup` | pair it with `ri` |
| `ri` | `rebase -i --autosquash` | squash fixups |
| `wip` | `add -A` plus a `wip` commit | scratch checkpoints |
| `who` | `shortlog -sn --no-merges` | who touched this |
| `aliases` | `config --get-regexp alias` | list the pack |

## Force-push guard

`bin/git-guard.sh` is a `pre-push` hook. It reads the ref lines git sends on
stdin and stops any push that would drop commits from a protected branch.

- protected names default to `main master release`, override with `GIT_GUARD_PROTECTED`
- `GIT_GUARD_ALLOW=1` skips the check for one command
- branch deletions and brand new branches are left alone
- the hook prints the offending sha and the branch it protects

Limits: the hook only sees the refs git hands it for the remote being pushed, and
only when it is installed in that repository. Treat it as a local safety net, not
as server-side policy.

## Validating the pack

`aliases.json` is the machine-readable copy of the pack. It is checked against
`schema/aliases.schema.json`:

    $ bin/validate-aliases.sh
    aliases.json: 13 aliases ok

## Layout

    gitconfig.aliases            include target for ~/.gitconfig
    aliases.json                 alias data
    schema/aliases.schema.json   shape of the data file
    bin/validate-aliases.sh      schema check
    bin/git-guard.sh             pre-push hook
    tests/run.sh                 local checks

## Tests

    bash tests/run.sh

## License

MIT, see LICENSE.

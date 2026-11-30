---
name: git-branch-sync
description: |
  Bring develop back in line with main after a release. Use when syncing
  develop with main, or when asked to "sync branches", "llevar al mismo
  punto", or "synchronize develop with main". Uses a back-merge of main into
  develop. Never resets or force-pushes a shared branch.
---

# Git Branch Sync

After a release, `main` holds commits that `develop` does not: the release merge commit and any
hotfix. Syncing means bringing those commits into `develop` with a **back-merge**. History on a
shared branch is never rewritten.

## Critical Rule

**Never `git reset --hard` and never force-push `main` or `develop`.** Both rewrite history that
other clones, open pull requests, worktrees and consumer submodules already point to.
`claude-hooks/block-dangerous-git.sh` blocks both commands.

| Wrong | Right |
|-------|-------|
| `git reset --hard main` + `git push --force` | `git merge origin/main --no-ff` + `git push` |
| Rewrites `develop`; drops any commit not in `main` | Keeps every commit; adds one merge commit |

## What "in sync" means

`develop` is in sync when it **contains** `main`, not when both branches share a SHA. After the
back-merge `develop` is one merge commit ahead of `main`. That is the expected state.

## Standard Process

### 1. Let the workflow do it

`sync-develop.yml` runs on every push to `main` and merges `origin/main` into `develop` with
`--no-ff`. After merging a release PR, check that run before doing anything by hand:

```bash
gh run list --workflow sync-develop.yml --limit 1
```

### 2. Manual sync (the workflow failed or the repository does not have it)

```bash
git fetch origin
git checkout develop
git pull --ff-only origin develop
git merge origin/main --no-ff -m "chore: sync develop with main"
# Resolve conflicts if any, then commit
git push origin develop
```

If `develop` is protected against direct pushes, open a pull request from a branch instead:

```bash
git checkout -b chore/sync-develop-with-main origin/develop
git merge origin/main --no-ff -m "chore: sync develop with main"
git push -u origin chore/sync-develop-with-main
gh pr create --base develop --title "chore: sync develop with main"
```

### 3. Verify

```bash
git fetch origin
git merge-base --is-ancestor origin/main origin/develop && echo "in sync"
git rev-list --count origin/develop..origin/main   # must print 0
```

## Common Mistakes to Avoid

1. **Resetting `develop` to `main`.** Any commit merged into `develop` after the release branch
   was cut is lost, and every clone and open pull request diverges.
2. **Expecting identical SHAs.** A release merged with a merge commit always leaves `develop`
   one back-merge ahead. Check ancestry, not equality.
3. **Syncing in the wrong direction.** `main` only receives release and hotfix pull requests.
   Never merge `develop` into `main` to "sync".
4. **Skipping the fetch.** Merge `origin/main`, not a stale local `main`.

## Quick Reference

| Action | Command |
|--------|---------|
| Check the automated sync | `gh run list --workflow sync-develop.yml --limit 1` |
| Manual sync | `git checkout develop && git merge origin/main --no-ff && git push origin develop` |
| Verify | `git merge-base --is-ancestor origin/main origin/develop && echo "in sync"` |

## Related

- For Git workflow details → Use `/arc-workflow`
- For releases → Use `/arc-release`

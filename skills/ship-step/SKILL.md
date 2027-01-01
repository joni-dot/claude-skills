---
name: ship-step
description: Finish a feature branch in a Laravel + Sail project such as Procurement Hyperspace - code review, QA testing of changed pages, final checks, browser tests, docs, status notes, split Conventional Commits, and a pull request with security and performance notes - then wait for GitHub's check. Use when the user asks to commit, open a pull request, ship, or finish a step. Merges only when the user asks.
---

# Ship a step

Do the steps in order. Stop and tell the user if one fails and the fix isn't obvious; never commit around a failing check.

## 1. Make sure it's only your work

```bash
git branch --show-current     # a feature branch, never main
git status --short
git fetch
```

Every changed file must be part of this step. If you see changes you didn't make, another session may share the folder: stop and ask. Don't switch branches here and don't stage someone else's files. In a workspace (`bin/agents/workspace`, see the **workspace** skill), run every step from the workspace's folder.

## 2. Review

Run the **review-step** skill on the branch. It decides between a small and a big review, has fixes made with tests, and gives you the Review section for the pull request. Don't open a pull request while a confirmed high or medium finding is unfixed, unless the user accepted it. Never start anything billed extra (such as `/code-review ultra`); the user starts that themselves.

The work is usually not committed yet, so the review and QA compare the files as they are now, new files included, with the commit the branch started from. The review's fixes become part of the commits in step 7.

## 3. QA

Run the **qa-test** skill when the branch changes something a person sees or does in the browser (it decides, step 1). It gives you the QA section for the pull request, or the line saying QA wasn't needed and why. Don't open a pull request while a confirmed bug, security or serious accessibility finding is unfixed, unless the user accepted it.

## 4. Checks

If the project has `bin/check-changed`, run it (timeout 15 minutes):

```bash
./vendor/bin/sail composer lint              # PHP style (whole project: only when no agent is running)
./vendor/bin/sail pnpm run check:fix         # frontend style and lint
bin/check-changed                            # quick checks + the PHP and browser tests the changes can affect
```

It runs every quick check (frontend, TypeScript, Pint, PHPStan) and only the tests the branch's changes can affect; `--list` on `bin/test-changed` or `bin/browser-test --changed` shows which, and why. Don't also run `composer ci:check` or every browser test here: GitHub runs every test on the pull request (step 9), and only a passing run can be merged. Run everything locally only when the user asks.

Without `bin/check-changed`, run these one after the other, because `ci:check` and the browser tests may share the `testing` database:

```bash
bin/sync-check --fix                         # Docker Desktop sometimes misses edits
./vendor/bin/sail composer lint              # PHP style (whole project: only when no agent is running)
./vendor/bin/sail pnpm run check:fix         # frontend style and lint
./vendor/bin/sail composer ci:check          # timeout 10 minutes
bin/browser-test                             # all browser tests, timeout 10 minutes
```

Without the `bin/` scripts, compare `sha256sum` on the host and in the container by hand, and run `tests/Browser/run.sh`.

Fix what fails, then run the failed check again. Report test counts as they really are, and say which tests ran: the affected ones here, every one on GitHub.

## 5. Docs and notes

- README: the feature's section, kept short and in plain language. Mark the roadmap item done.
- CLAUDE.md: new invariants under "Things that are easy to break", and new commands.
- The status file in memory: what was built, decisions, numbers, what's next.

## 6. Look for secrets

```bash
git add -N . && git diff "$(git merge-base origin/main HEAD)" | grep -inE '^\+.*(password|secret|api[_-]?key|token|private[_-]?key)\s*[=:]' ; git reset -q
git status --short --ignored | grep -E '\.env|\.pem|\.key' || true
```

This covers the branch's commits as well as uncommitted and new files. Look at every hit. Test passwords such as `'password'` in factories are fine; real keys, `.env` files and real customer or supplier data are not. The repositories are public.

## 7. Commits

Split the work into logical Conventional Commits (`type(scope): short imperative summary`), for example:

1. `feat(<scope>): …`: the feature, with its tests
2. `chore(seeders): …`: demo data
3. `docs: …`: README and CLAUDE.md

Stage explicit paths for each commit (`git add <paths>`), not `git add -A` across someone else's files. Commit with `git commit -s` when the project asks for a sign-off (the DCO in `CONTRIBUTING.md`; Procurement Hyperspace does). End each message with the attribution lines your instructions give for commits.

## 8. Pull request

First take in main's newer work, if there is any, because GitHub may refuse to merge a branch that is behind:

```bash
git fetch && git log --oneline HEAD..origin/main   # empty: nothing to do
git merge --signoff origin/main                    # leave --signoff out if the project doesn't ask for it
```

If the merge had conflicts, or brought changes to dependencies, migrations or the code this branch touches, install and migrate as needed and run step 4 again.

```bash
git push -u origin <branch>
gh pr create --base main --head <branch> --title "<type(scope): summary>" --body-file <file>
```

Write the body to a file in the session scratchpad. If the project has `.github/PULL_REQUEST_TEMPLATE.md`, start from it and keep all its sections, because `--body-file` replaces the template. Go through its **Definition of done** against the full list it points to (`docs/standards.md` in Procurement Hyperspace): tick only what you checked, write "n/a" where a line doesn't apply, and leave an item that isn't met unticked with the reason. End the body with the attribution line your instructions give for pull requests.

Without a template, the sections are: what the step does in plain language, **What changes** (bullets), **Security** (who can reach each new route, what data a response leaves out, what the tests cover), **Performance** (queries added, whether they grow with data, measured times and sizes), **Review** (from review-step), **QA** (from qa-test), **Checks** (test counts, browser tests), and the attribution line.

## 9. Wait for GitHub

Run in the background and carry on:

```bash
gh pr checks <number> --watch --interval 30 >/dev/null 2>&1; gh pr checks <number>
```

This is the run of every test. If a test fails that the local checks didn't run, fix it with a commit on the branch, push, and watch again; then add the path that should have picked it to the selection rules (`tests/Impact`) with a test, so it is picked next time.

When it finishes, tell the user the result and the pull request link. Record the commit hashes, the pull request link and the check result in the status file.

## 10. Merge, only when the user asks

```bash
gh pr view <number> --json mergeStateStatus -q .mergeStateStatus
```

`BEHIND` means main moved on after the push and the project only merges up-to-date branches. Merge `origin/main` into the branch as in step 8, push, and wait for GitHub again (step 9). With several pull requests to merge, do them one at a time: each merge puts the others behind. Never go around a failing or missing check with `--admin`.

```bash
gh pr merge <number> --merge
git switch main && git pull && git branch -d <branch>
```

Switch branches only if `git status` shows no one else's uncommitted work. In a workspace, don't switch at all: remove it from another folder instead (`bin/agents/workspace remove <name>`, then `git branch -d <branch>`). Then mark the step merged in the status file and name the next step.

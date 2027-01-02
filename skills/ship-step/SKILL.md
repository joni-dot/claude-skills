---
name: ship-step
description: Finish a feature branch in a Laravel + Sail project such as Procurement Hyperspace - code review, QA testing of changed pages, final checks, browser tests, docs, status notes, split Conventional Commits, and a pull request with security and performance notes, opened early as a draft so GitHub tests meanwhile - then wait for GitHub and merge by itself once every test has passed. Use when the user asks to commit, open a pull request, ship, or finish a step, and as the last part of parallel-build. Doesn't merge when the user asked only for a commit or a pull request.
---

# Ship a step

Do the steps in order, without stopping to ask between them. When something fails, find the cause and fix it; stop and tell the user only when you can't. Never commit around a failing check.

## How far to go

| The user asked to | Go to |
| --- | --- |
| build, ship or finish something | the merge (step 10) |
| open a pull request, or not to merge | a pull request that is ready and green (step 9); the user merges |
| commit | the commits (step 7), without a push |

**Merging comes last, after all the testing:** the review and QA with their fixes made, then the local checks and every check on GitHub, both on the branch's final code. Until then nothing is merged, however small the change.

**Decisions on the way.** Where the README, the status file or an earlier answer of the user settles it, follow that. Otherwise take the most careful sensible choice, and list it in the pull request and the final report so the user can change it. Ask only when a wrong guess would be costly: who may see or do something, what data is kept or deleted, anything that costs money or sends data to an outside service. An open question of that kind holds back the merge: finish everything else first, then ask.

## 1. Make sure it's only your work

```bash
git branch --show-current     # a feature branch, never main
git status --short
git fetch
```

Every changed file must be part of this step. If you see changes you didn't make, another session may share the folder: stop and ask. Don't switch branches here and don't stage someone else's files. In a workspace (`bin/agents/workspace`, see the **workspace** skill), run every step from the workspace's folder.

### Open a draft pull request now

GitHub's run of every test takes minutes and none of this computer's power, so start it before the review, not after. Do this unless the user asked only for a commit:

1. Format and run the quick checks (`composer lint`, `pnpm run check:fix`, then `./vendor/bin/sail composer check:static`, or the project's own). A draft that fails these only wastes a run.
2. Look for secrets (step 6). **This comes before the first push, always:** what is pushed to a public repository stays readable even after it is removed.
3. Commit in logical parts (step 7) and push.
4. `gh pr create --draft …` with what the step does and "In progress" under Review, QA and Checks (step 8 has the command and the sections).
5. Watch GitHub's run in the background (step 9) and go on with step 2 straight away. A test that fails there is fixed together with the review's findings.

**Don't open a draft early** when the branch fixes a security hole in a product people already use and the repository is public: finish it first, and follow the project's disclosure rule. Without a draft, steps 2 to 8 work the same, and the pull request is opened in step 8.

## 2. Review

Run the **review-step** skill on the branch. It decides between a small and a big review, has fixes made with tests, and gives you the Review section for the pull request. Don't mark the pull request ready while a confirmed high or medium finding is unfixed, unless the user accepted it. Never start anything billed extra (such as `/code-review ultra`); the user starts that themselves.

The review and QA compare the files as they are now, new and uncommitted ones included, with the commit the branch started from. Their fixes become commits of their own (step 7). Push them together, not one by one: each push starts GitHub's run again.

## 3. QA

Run the **qa-test** skill when the branch changes something a person sees or does in the browser (it decides, step 1). It gives you the QA section for the pull request, or the line saying QA wasn't needed and why. Don't mark the pull request ready while a confirmed bug, security or serious accessibility finding is unfixed, unless the user accepted it.

## 4. Checks

Run these here too, also when GitHub's run of the draft is green: they cover the fixes made since, and a failure shows up sooner. They can run while reviewers read, but not while someone edits the code.

If the project has `bin/check-changed`, run it (timeout 15 minutes):

```bash
./vendor/bin/sail composer lint              # PHP style (whole project: only when no agent is running)
./vendor/bin/sail pnpm run check:fix         # frontend style and lint
bin/check-changed                            # quick checks + the PHP tests the changes can affect + the browser test files the branch edits
```

It runs every quick check (frontend, TypeScript, Pint, PHPStan), the PHP tests the branch's changes can affect (`bin/test-changed --list` shows which, and why) and only the browser test files the branch edits or adds. The other browser tests run on GitHub, on the draft pull request, so look at their result there. Run `bin/browser-test --changed` as well when the branch changes the browser tests' shared files (helpers, sign-in, Playwright settings): the check names those but doesn't test them. Before a heavy run, check that no other session is testing: two at once can run the computer out of memory and stop Docker. Don't also run `composer ci:check` or every browser test here: GitHub runs every test on the pull request (step 9), and only a passing run can be merged. Run everything locally only when the user asks.

Without `bin/check-changed`, run these one after the other, because `ci:check` and the browser tests may share the `testing` database:

```bash
bin/sync-check --fix                         # Docker Desktop sometimes misses edits
./vendor/bin/sail composer lint              # PHP style (whole project: only when no agent is running)
./vendor/bin/sail pnpm run check:fix         # frontend style and lint
./vendor/bin/sail composer ci:check          # timeout 10 minutes
bin/browser-test                             # all browser tests, timeout 10 minutes
```

Without the `bin/` scripts, compare `sha256sum` on the host and in the container by hand, and run `tests/Browser/run.sh`.

Fix what fails, then run the failed check again. Fix the cause: never delete, skip or loosen a test or a check to get past it. When the test itself is wrong, because the behaviour was changed on purpose, change the test and say so in the pull request. Report test counts as they really are, and say which tests ran: the affected ones here, every one on GitHub.

## 5. Docs and notes

- README: the feature's section, kept short and in plain language. Mark the roadmap item done.
- CLAUDE.md: new invariants under "Things that are easy to break", and new commands.
- The status file in memory: what was built, decisions, numbers, what's next.

## 6. Look for secrets

Before every push, the draft's first one included.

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

## 8. Finish the pull request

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

With a draft open, push the last commits, replace its text with the finished body, and mark it ready:

```bash
gh api -X PATCH repos/<owner>/<repo>/pulls/<number> -F body=@<file>
gh pr ready <number>
```

Without a template, the sections are: what the step does in plain language, **What changes** (bullets), **Security** (who can reach each new route, what data a response leaves out, what the tests cover), **Performance** (queries added, whether they grow with data, measured times and sizes), **Review** (from review-step), **QA** (from qa-test), **Checks** (test counts, browser tests), and the attribution line.

## 9. Wait for GitHub

Only the run of the branch's last commit counts. Run in the background and carry on:

```bash
~/.claude/skills/ship-step/all-tests-passed.sh <number> "$(git rev-parse HEAD)"
```

It waits until every check of that commit has finished, prints them, and succeeds only when all of them passed, the ones GitHub doesn't require for a merge included (`image` and `backups` in Procurement Hyperspace). It gives up after an hour. The required check is called `ci`; for another name set `REQUIRED_CHECK`. Don't judge this from `gh pr checks --watch`: it can end before the required check has even started.

This is the run of every test. If a test fails that the local checks didn't run, fix it with a commit on the branch, push, and watch again; then add the path that should have picked it to the selection rules (`tests/Impact`) with a test, so it is picked next time.

A test that fails only sometimes is a finding too: find out why. Run the failed jobs again (`gh run rerun <run id> --failed`) only when the cause was outside the code, such as a download that failed, and say so in the report.

When it finishes, record the commit hashes, the pull request link and the check result in the status file, and go on with step 10. If this run ends at the pull request, tell the user the result and the link instead.

## 10. Merge, when all the testing has passed

Merge only your own pull request from this run, never someone else's or Dependabot's, unless the user asked for that one. Every line must be true:

- The review is done, and no confirmed high or medium finding is unfixed, unless the user accepted it.
- QA is done the same way, or wasn't needed and the pull request says why.
- The local checks (step 4) passed after the last change to the code.
- The pull request is no draft, its text is finished, and every item of the Definition of done that isn't met is named with a reason that doesn't block a merge.
- No question for the user is open that holds back the merge ("How far to go").
- No work of the branch is left uncommitted or unpushed.
- `all-tests-passed.sh` succeeded for the last commit.

Then merge exactly the commit that was tested. `--match-head-commit` refuses if anything was pushed since:

```bash
commit="$(git rev-parse HEAD)"
~/.claude/skills/ship-step/all-tests-passed.sh <number> "$commit" &&
    gh pr merge <number> --merge --match-head-commit "$commit"
```

If a line isn't true and you can't make it true, leave the pull request open and tell the user which one and why. If GitHub refuses the merge, look at the reason:

```bash
gh pr view <number> --json mergeStateStatus -q .mergeStateStatus
```

`BEHIND` means main moved on after the push and the project only merges up-to-date branches. Merge `origin/main` into the branch as in step 8, push, and wait for GitHub again (step 9). With several pull requests to merge, do them one at a time: each merge puts the others behind. Never go around a failing or missing check with `--admin`.

After the merge:

```bash
git switch main && git pull && git branch -d <branch>
```

Switch branches only if `git status` shows no one else's uncommitted work. In a workspace, don't switch at all: remove it from another folder instead (`bin/agents/workspace remove <name>`, then `git branch -d <branch>`).

Then watch main's own run in the background, because it also runs jobs a pull request skips (`gh run list --branch main --commit <merge commit>`, then `gh run watch <id> --exit-status` for each). If one fails, tell the user at once and fix it on a new branch, the same way through these steps.

Mark the step merged in the status file and report: what was built, the decisions you took yourself, the review, QA and test results, what was left open, and the link. When the user asked for several steps, go straight on with the next one; otherwise name it and stop.

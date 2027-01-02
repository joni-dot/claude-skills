---
name: review-step
description: Review a finished branch before its pull request in a Laravel + Sail project such as Procurement Hyperspace - fresh reviewer agents (security, correctness, speed and house rules) that see only the code and the rules, a checker agent that proves or drops each finding, then fixes with tests. Use when the user asks for a code review of a branch or pull request, and as step 2 of ship-step. Never starts anything billed extra.
---

# Review a step

The goal is an outside look at the code before it reaches the user: reviewers who don't know the author's reasoning, and a check that throws out false alarms. Each rule below exists because the alternative went wrong once.

**Cost rule:** use only normal agents. Never run `/code-review ultra` or anything else billed on top of normal use. For a risky change (sign-in, permissions, API credentials) you may mention in one line that the user can start it themselves.

## 1. Scope and size

```bash
git status --short; git branch --show-current
git fetch
base="$(git merge-base origin/main HEAD)"; echo "$base"   # the commit the branch started from
git diff --stat "$base"                                   # committed and uncommitted changes
git ls-files --others --exclude-standard                  # new files, which git diff leaves out
```

Review everything the branch changes since that commit, committed or not. Don't use `git diff main...HEAD`: it leaves out uncommitted work, and the review usually runs before the commits. If both lists are empty, there is nothing to review: say so instead of reporting a clean review. Uncommitted changes that aren't yours mean another session shares the folder: stop and ask.

- **Small** (a fix or tweak, roughly under 300 changed lines, no new route, permission, migration or stored data): invoke the built-in `code-review` skill with `high`, check that it covered every file in the two lists above (read any it left out yourself), and skip to step 5.
- **Big or risky** (a roadmap step, or anything touching permissions, sign-in, routes, migrations, stored data, emails or outside APIs): steps 2-5. If unsure, it's big.

Tell the user which size you chose and that the big review uses more of their normal usage.

## 2. Three fresh reviewers

Copy [reviewer-brief.md](reviewer-brief.md) to the session scratchpad and fill in every `<…>`, with the commit from step 1 as `<base>`. Give the reviewers **the code and the rules, never your conclusions**: no design explanation, no "this should be fine", no list of things you already checked. An agent told what to expect tends to confirm it.

Spawn all three **in one message**, `subagent_type: general-purpose` (agents run in the background):

| Name | Lens | Model |
|---|---|---|
| `rs` | Security: who can reach each new route and action, what each response contains for each role, input validation, mass assignment, the README's security rules, account-enumeration and email-link rules in CLAUDE.md | default |
| `rc` | Correctness: does the code do what README and the user's decisions in the status file say; edge cases (empty, null, deleted/archived, time zones, today/midnight, very large numbers); every item under "Things that are easy to break" in CLAUDE.md; rules that exist twice (PHP and SQL, PHP and TypeScript) agreeing | default |
| `rp` | Speed and house rules: queries per request and whether they grow with data, missing indexes, work done in loops, payload size; CRUD and single-action controller naming, single-action Actions, comments explain why, tests and browser tests for new behaviour | `sonnet` (a second point of view; its false alarms are dropped in step 3) |

Each prompt is short: "You are reviewer <name>. Read the brief at <path>. Your lens: <lens text from the table>." While they work, don't review the same code yourself; wait.

## 3. Check every finding

When all three have reported:

1. Merge duplicates (same root cause = one finding). Drop findings outside the branch's changes unless the branch makes them worse.
2. For each remaining finding spawn one checker, all in one message, default model. Give it only: the file and line, the claimed problem and the failure scenario, the project path and the test commands from the brief. **Don't pass on the reviewer's severity, confidence or name.** Prompt:

   > You are checker <k> (test database name `k<n>`). Read CLAUDE.md in <project path>. A reviewer claims: <claim + scenario + file:line>. Try to prove it. Best proof is a temporary test in `tests/Feature/ReviewTmp/K<n>Test.php` (or `tests/Unit/ReviewTmp/`) that fails because of the problem; run it with `bin/agents/agent-test k<n> --filter=K<n>Test`. Then delete the test file and run `bin/agents/agent-test --drop k<n>`. Don't change any other file, don't commit, don't switch branches, never run `ci:check`, plain `artisan test` or `sail down`. Answer: CONFIRMED (with the failing assertion), REFUTED (why the scenario can't happen, with file:line), or PLAUSIBLE (can't be shown by a test, e.g. browser-only or timing; give your reasoning). Add severity high/medium/low from the user's point of view, and the smallest fix you'd suggest.

3. With more than 8 findings, group findings in the same file into one checker so there are at most 8.
4. Afterwards `ls tests/*/ReviewTmp 2>/dev/null` must be empty; remove the folders.

Without `bin/agents/agent-test`: checkers prove by reading code only and give a concrete scenario; offer the user to add the script on a `chore/` branch, from Procurement Hyperspace (`joni-dot/laravel-procurement-hyperspace`, folder `bin/agents/`).

## 4. Fix

- **CONFIRMED** high or medium: fix it, with a test that fails without the fix. Read the fix's security effect yourself.
- **CONFIRMED** low: fix it if small; otherwise note it in the status file as open and name it in the report.
- **PLAUSIBLE**: judge it yourself by reading the code; fix if you agree, otherwise list it in the report as "not proven".
- **REFUTED**: drop it, but count it in the report.
- A finding that needs a decision about behaviour (what the user sees, which rule applies) follows the README or what the user decided before. If neither settles it, it is the user's: ask, don't guess. In ship-step, its "How far to go" says which of these hold back the merge; the others get the most careful choice and a line in the report.

Run the tests for what you changed, then continue with the full checks in ship-step (they run after this review).

## 5. Report

In the pull request body, a **Review** section:

```
**Review** (big: 3 reviewers + checkers / small: code-review high)
- Found N, confirmed C, refuted R, not proven P.
- Fixed: <one line each, with the test that covers it>
- Left open: <one line each, and why / user's decision>
```

To the user, in plain language: what was found, what was fixed, what is left and needs their decision. Write the counts and any open items into the project's status file in memory.

Review an existing pull request the same way: check out its branch (only if `git status` is clean), review it from step 1, push the fixes as new commits on that branch, and add the Review section to the pull request: `gh pr view <n> --json body -q .body > <file>`, edit it, then `gh api -X PATCH repos/<owner>/<repo>/pulls/<n> -F body=@<file>` (`gh pr edit` fails on GitHub's retired classic Projects).

## Known pitfalls

- A finding two reviewers found independently, or one a reviewer already measured on real data, needs no separate checker: prove it with the fix's own test (it must fail before the fix).
- Don't edit the code while reviewers are still reading it; wait until all three have reported.
- A finding that is a known trade-off rather than a defect (for example "the dashboard is computed live on every visit") needs no checker: put it to the user as a choice in the report; the merge doesn't wait for it.
- Timing bugs (midnight, a clock read twice) can be proved with `Carbon::setTestNow(fn () => ...)`: a closure that moves to the next day after the app's own Nth reading. Try several N, because which reading comes first decides whether the bug shows.
- A browser test that fails only sometimes: rerun it a few times with and without the branch's changes before deciding whose it is, and keep the failing run's `tests/Browser/.output` (the next run deletes it). Its trace.zip names the step that hung.
- PHPStan "Could not write data to cache file": someone ran it as root in the container. `./vendor/bin/sail exec laravel.test chown -R sail:sail /tmp/phpstan`.

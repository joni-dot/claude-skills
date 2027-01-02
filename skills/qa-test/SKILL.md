---
name: qa-test
description: QA-test a branch or the whole product in a Laravel + Sail project such as Procurement Hyperspace - fresh tester agents use the real app in real browsers (Chrome, Firefox, Safari's engine, phone sizes) as each role, the way a person would, with an accessibility check on every page; every reported problem is reproduced before it is fixed with a test. Use when the user asks for QA, exploratory or hand testing, as step 3 of ship-step when a branch changes a page or user flow, and for a full pass over the product. Never starts anything billed extra.
---

# QA test

Automated tests check what someone thought of; a QA tester tries what nobody thought of. The goal is a person's view of the product: testers who don't know the code, use the app in a browser as each role, and report what is broken, confusing or inaccessible. Then every report is reproduced before anyone fixes it.

**Cost rule:** normal agents only, never anything billed on top of normal use.

## 0. Needs

The project must have `bin/agents/qa-app` (a copy of the app per tester, on a database of its own, with the browser test data and emails in Mailpit) and `tests/Qa/support/qa.ts` (sign-in, screenshots, axe-core, emails). Procurement Hyperspace has both. Without them, offer the user to add them on a `chore/` branch first.

## 1. Decide whether QA is needed (ship-step)

```bash
git fetch
git diff --name-only "$(git merge-base origin/main HEAD)"   # committed and uncommitted changes
git ls-files --others --exclude-standard                    # new files, which git diff leaves out
```

Not `main...HEAD`: in ship-step, QA runs before the commits, and that leaves out uncommitted work.

Run QA when the branch changes something a person sees or does in the browser: pages, components, layouts, web routes, controllers, policies or form requests behind a page, emails, translations. Skip it when the branch changes only the API, docs, dependencies, CI or tests, and say so in the pull request ("QA: not needed, API only"). If unsure, run it.

## 2. Write down what to test

For a branch, list the **user-visible changes in plain words**, from the README and the diff: what a person can now do, on which page, as which roles, and what the README says should happen. Not how the code works, not what you already checked: a tester told what to expect tends to confirm it.

For a **full pass**, split the product into areas that share little data, at most four, for example:

| Tester | Area |
|---|---|
| `q1` | Suppliers module: suppliers, contacts, certificates, contracts, ratings, spend, import, comments, supplier dashboard |
| `q2` | Projects module: projects, members, packages and the package tree, milestones and schedule, risk, sourcing, project dashboard, notifications |
| `q3` | Company and account: sign-in, password reset, two-factor, profile and email change, invitations, members and roles, settings, API clients, audit log, Home and onboarding, company switcher |
| `q4` | Platform pages, plus across the whole product: accessibility on every page, keyboard only, Firefox and Safari's engine, phone sizes |

One tester is enough for a small branch; two when it spans modules.

## 3. Start the copies, then the testers

Start every copy yourself first (they share one frontend build):

```bash
bin/agents/qa-app start q1     # and q2, q3 ... one after the other
```

Copy [tester-brief.md](tester-brief.md) to the session scratchpad and fill in every `<…>`, once per tester. Spawn all testers **in one message**, `subagent_type: general-purpose`, default model (agents run in the background). Prompt: "You are QA tester <name>. Read the brief at <path>." While they work, don't test the same area yourself; wait.

## 4. Reproduce every report

When all testers have reported, start from each tester's `tests/Qa/.work/<name>/findings.md` as well as its last message: a tester that was stopped early has only its file.

1. Merge duplicates (one root cause = one finding). Drop what the status file already lists as known or decided, but count it.
2. Reproduce each finding: reset a copy (`bin/agents/qa-app reset <name>`) and run the tester's script, or follow the steps yourself. A server bug is best proved by a feature test that fails (`bin/agents/agent-test <name>`); a page bug by the script, a screenshot, or a browser test that fails.
3. Sort each finding into one of:
   - **bug**: something doesn't work as the README says, data is wrong or lost, an error page, a console error on a page in use.
   - **security**: a role sees or changes what it may not, another company's data, anything the README's security rules forbid. Follow the project's disclosure rule (memory).
   - **accessibility**: axe-core serious or critical, no keyboard way to do a task, focus lost or invisible.
   - **suggestion**: works as designed but confusing, slow to use or worded badly. These are the user's to decide.
   - **not reproduced**: dropped, but counted.

## 5. Fix

- **bug, security, accessibility (serious or critical)**: fix with a test that fails without the fix: a browser test for a page or flow, a feature test for the server. Read the security effect of each fix yourself.
- **accessibility (moderate or minor)**: fix if small, otherwise list it as open.
- **suggestion**: list it in the report for the user to decide; never change behaviour on your own. In ship-step the merge doesn't wait for the answer.
- In ship-step, fixes go on the same branch. After a full pass, group the fixes into a few branches by area (`fix/qa-suppliers` …), each through ship-step, so no pull request is too big to review.

## 6. Clean up

```bash
bin/agents/qa-app stop q1      # and every other copy
bin/agents/qa-app list         # must be empty
```

`tests/Qa/.work/` is ignored by git. Move the findings and the scripts that reproduce open items to the session scratchpad, then delete the folder.

## 7. Report

In the pull request, a **QA** section:

```
**QA** (N testers: areas; browsers and sizes)
- Reported N, confirmed C (bugs B, security S, accessibility A), suggestions G, not reproduced R.
- Fixed: <one line each, with the test that covers it>
- Left open: <one line each, and why / user's decision>
```

To the user, in plain language: what was found, what was fixed, which suggestions need their decision. Write the counts and open items into the status file in memory.

## Known pitfalls

- Errors with the URL of the page a script just left (a font or the page itself "failed to load") come from leaving mid-load, not from a bug. Retest on the page itself before reporting.
- A page is empty in a screenshot taken before its data arrived; `screenshot()` waits until the page has settled, but a page that loads in parts may need a wait for a heading or a row.
- A rebuild of the frontend (browser tests, another `start`) swaps the script files under a running copy: a page that then fails to load a script needs a reload, not a finding.
- A stopped session loses the testers' last messages. They write findings to `findings.md` as they go; if a pass was stopped, read those files before deciding to rerun anything.
- QA scripts are most of a tester's waiting time. Signing in through the form and fixed waits were most of a script's; the brief says how to avoid both.
- The copies share Mailpit: testers use email addresses of their own (`<name>-…@qa.example`) and read only those.
- A copy can't test rate limits if its cache lives in memory, and shared seeded addresses make emails indistinguishable between copies. Leave those to automated tests, or give one tester the job alone.
- The browser test data was made for the browser tests. A tester who needs more (many suppliers, a big project) makes it through the app, the way a person would, or asks for the demo company on the platform pages.

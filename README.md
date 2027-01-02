# Claude Code skills

Skills for [Claude Code](https://claude.com/claude-code) that grew out of building [Procurement Hyperspace](https://github.com/joni-dot/laravel-procurement-hyperspace), a Laravel app, with Claude as the main developer. Each rule in them is there because something went wrong once without it.

**They merge by themselves.** Ask for something to be built and the skills go all the way to the merge, without stopping in between: first the review, QA, the local checks and every check in CI must have passed for the last commit. They ask you only at the start, and only what would be costly to guess. Ask for just a commit or a pull request, or say not to merge, and they stop there.

A skill is a folder with a `SKILL.md` file: instructions Claude loads when a task matches the skill's description. The first four cover the full path of a big change, from building it to merging it, and `workspace` lets several such changes go on at once:

```
parallel-build ──► ship-step ──► draft pull request ──► (review-step, then qa-test) ──► ready ──► every test passed ──► merge
```

| Skill | Use it when | What it does |
| --- | --- | --- |
| [parallel-build](skills/parallel-build/SKILL.md) | Building a roadmap step or a feature that needs database, server and pages | Asks the decisions only you can take, in one go, builds the shared foundation itself (schema, models, business rules), then splits the rest between 2–4 agents working in parallel, each with its own files and test database. Puts the results together and checks the security-relevant code itself. |
| [review-step](skills/review-step/SKILL.md) | Before a pull request, or when you ask for a code review | Small change: the built-in `code-review`. Big or risky change: three fresh reviewers (security, correctness, speed and house rules) who see the code and the rules but not the author's reasoning, then one checker per finding that proves it with a temporary failing test or drops it. Confirmed problems are fixed with a test. Never starts anything billed on top of normal use. |
| [qa-test](skills/qa-test/SKILL.md) | Before a pull request that changes pages, or for a full QA pass over the product | Fresh tester agents use the real app in Chrome, Firefox and Safari's engine, at desktop and phone sizes, as every role, the way a person would: odd input, double clicks, the Back button, keyboard only, an axe-core accessibility check on every page. They don't see the code; the README is their spec. Every report is reproduced before it is fixed with a test, and suggestions are listed for you to decide. |
| [ship-step](skills/ship-step/SKILL.md) | When you ask to commit, open a pull request or finish a step | Makes sure only this step's work is staged, runs the review and QA, all checks and browser tests, updates the docs and notes, scans for secrets, splits the work into Conventional Commits, opens the pull request early as a draft so CI runs during the review, finishes it with security and performance notes, waits for CI, and merges once every test has passed (`all-tests-passed.sh` checks that for the exact commit it merges). |
| [workspace](skills/workspace/SKILL.md) | Starting a feature or change while another is going on, or building several at once | Gives each change a workspace of its own: a git worktree on its own branch with its own containers, database and ports, made by the project's `bin/agents/workspace`. Says who works in it (a Claude session of its own, or a background agent once the decisions are made), how to keep the shared status notes straight, how to stay within Docker's memory, and how to remove it after the merge. |

## What they assume

They were written for a Laravel project run with [Sail](https://laravel.com/docs/sail) (Docker), and expect:

- **Helper scripts in the project's `bin/` folder**, with those only agents use in `bin/agents/`, for several agents sharing one folder and one set of containers: `agents/agent-test` (tests on an agent's own database), `browser-test` (browser tests behind a lock), `sync-check` (finds edits Docker Desktop missed), `agents/lint-files` (formats only the given files), and `test-changed` and `check-changed` (only the tests a change can affect). See [Procurement Hyperspace's `bin/`](https://github.com/joni-dot/laravel-procurement-hyperspace/tree/main/bin).
- **`bin/agents/workspace`** for `workspace`: a worktree per change with containers of its own, named by `COMPOSE_PROJECT_NAME` in its `.env`.
- **`bin/agents/qa-app` and `tests/Qa/support/qa.ts`** for `qa-test`: a copy of the app per tester on a database of its own, and helpers for signing in, screenshots, axe-core and emails.
- **`composer ci:check`** running every check (on GitHub for every pull request), and real-browser tests started by `tests/Browser/run.sh`.
- **A `CLAUDE.md`** with a "Things that are easy to break" list, and a **status file in Claude's memory** that records what's done and what the user decided.
- **The `gh` CLI**, signed in, for pull requests and CI.

For another stack, keep the method and change the commands.

## Install

```bash
git clone https://github.com/joni-dot/claude-skills.git
cd claude-skills
./install.sh
```

`install.sh` links each skill into `~/.claude/skills/`, so a `git pull` updates them. It doesn't replace a skill folder that's already there: move it away first.

## Not included

A `browser-test` skill also exists, but it lists one project's roles and test folders, so it belongs in that project's `.claude/skills/` folder.

## Licence

[MIT](LICENSE)

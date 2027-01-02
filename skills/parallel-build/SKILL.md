---
name: parallel-build
description: Plan and build a big step (a roadmap step, or a feature that needs database, server and pages) with several agents working in parallel, in a Laravel + Sail project such as Procurement Hyperspace. Use when the user asks to build a roadmap step or a large feature, or asks for parallel agents. Covers asking the user's decisions first, building the shared foundation yourself, splitting work so agents don't collide, the agent brief, putting the results together, and then shipping it with ship-step, which merges once every test has passed.
---

# Build a step with parallel agents

Work on your own from the user's answers (step 2) to the merge: build, test, ship and merge without stopping to ask in between. The **ship-step** skill says which decisions you take yourself, which few are the user's, and what must have passed before the merge.

The goal is speed without collisions. The agents of one step share one project folder and one set of Docker containers, each with its own test database. Separate features or changes don't share a folder: each gets a workspace of its own (the **workspace** skill, `bin/agents/workspace`). The rules below exist because each one was a real problem once.

## 1. Check the folder before touching anything

```bash
git status --short; git branch --show-current; docker info >/dev/null && echo docker up
```

- If there are uncommitted changes you didn't make, another session is working here. **Don't switch or create branches in this folder**: `git switch` takes their work along and moves their checkout. Build the step in a workspace of its own instead (the **workspace** skill: `bin/agents/workspace new <name> feat/<name>`), and run every command below from that folder. Without `bin/agents/workspace`, tell the user and ask how to go on.
- If Docker isn't running: `systemctl --user start docker-desktop`, wait for `docker info`, then `./vendor/bin/sail up -d`.
- Check that the helper scripts exist: `ls bin/agents/agent-test bin/test-changed bin/browser-test bin/sync-check bin/agents/lint-files`. If they're missing, offer to add them first in their own `chore/` branch; they are in Procurement Hyperspace (`joni-dot/laravel-procurement-hyperspace`, folders `bin/` and `bin/agents/`; `test-changed` also needs `bin/lib/` and `tests/Impact/`). Only `test-changed` can be done without: use `bin/agents/agent-test` with `--filter`, or without a filter for every test.

## 2. Understand, then ask once

- Read the project's status file in memory (it says what's done and what was decided), CLAUDE.md, and the README sections the step touches.
- Collect the decisions where a wrong guess would be costly and neither the README, the status file nor the request settles them: who may see or do what, what data is kept or deleted, anything that costs money or leaves our servers. Ask them **in one AskUserQuestion call**, recommended option first, because this is the last time you stop for the user. With none, don't ask. Take every other decision yourself, the most careful sensible choice. Write the answers and your own decisions into the status file straight away.
- Branch from an up-to-date main: `git switch main && git pull && git switch -c feat/<name>`.

## 3. Build the shared foundation yourself

Agents need a fixed base to build on; if they design the schema in parallel, they collide. Before spawning anyone, build and test:

- migrations, models, relations, factories (with states other tests will need)
- the core business rules as plain classes in one place (for example `app/Scheduling`), so no agent re-implements them in a controller or in Vue. Write their unit tests first, from the README and the user's decisions, run them and see them fail, then write the classes: tests written after the code tend to check what the code does, mistakes included
- new policy methods, the same way: tests first
- test seed data each agent needs. Give every agent whose browser tests change data **its own seeded record** (for example its own project), so their tests can't disturb each other. Update `tests/Browser/support/test-data.ts` to match.
- texts the foundation adds go into `lang/en.json`

Run `bin/test-changed --agent lead` (only the tests the foundation can affect, on a database of your own; after a migration that is often all of them) and PHPStan. If a result makes no sense, run `bin/sync-check --fix` first.

## 4. Split the rest

- 2–4 parts, each owning its own files: for example (A) a settings page, (B) a detail page and its form, (C) list columns, demo seeder and performance.
- Name the shared files every agent may touch (usually `lang/en.json`, the routes file, `resources/js/types/*`, a layout component) and the files only one agent may touch.
- Give each agent a short name for its test database: `a`, `b`, `c`.
- Keep README.md and CLAUDE.md for yourself; agents put suggested text in their report.

## 5. Brief and spawn

- Copy [brief-template.md](brief-template.md) into the session scratchpad and fill in every `<…>`: the user's decisions, what the foundation provides (file paths and method names), the parts and shared files.
- Each agent's prompt is short: "You are Agent X. Read the brief at <path> and CLAUDE.md. Your test database name is x." Then its part in detail: routes and their permission, validation rules, the pages and what they show, the feature tests to write (including access for every role and query counts), and which seeded record its browser test uses. Spell out the access each role gets, because the agent writes those tests first.
- Spawn all agents **in one message**, `subagent_type: general-purpose`. They run in the background, and you are told when each one is done.
- While they work, update the status file. Don't do their work yourself.

## 6. Put it together

When every agent has reported:

1. `bin/sync-check --fix`
2. Read each report. Look for things that now exist twice (a helper, a piece of wording, a label) and keep one. Settle anything one agent flagged for another.
3. Read the security-relevant code yourself, not just the reports: form requests, actions, routes and policies. Check that permissions are enforced on the server and that data the user may not see stays out of the response.
4. Write the README and CLAUDE.md text from the agents' suggestions. Add new invariants to "Things that are easy to break".
5. Remove the agent databases: `bin/agents/agent-test --drop a` (and b, c, and your own `lead`).
6. Continue with the **ship-step** skill: a draft pull request so GitHub starts testing, review, QA, checks, the finished pull request, and the merge once every test has passed.

Report to the user after the merge, in plain language: what was built, decisions you made and why, the security and performance checks, and anything left open.

## Known pitfalls

- Run `artisan wayfinder:generate --with-form`. Without `--with-form`, the `.form` helpers disappear for everyone.
- A feature test that renders a new Inertia page needs a frontend build, because the page must be in the Vite manifest. Build under the build lock the browser tests and QA copies also take, so no build runs during theirs: `flock "$(git rev-parse --git-dir)/frontend-build.lock" ./vendor/bin/sail pnpm run build --emptyOutDir=false` (in a project whose scripts still lock in `--git-common-dir`, use that).
- Docker Desktop misses edits made by replacing a file (`sed -i`, some editors). `bin/sync-check --fix` rewrites the file in place. Never run `sail down` while other agents are working.
- Agents never run `ci:check`, plain `artisan test`, or `bin/test-changed` without `--agent`: those share one set of test databases, so two runs at once empty each other's. They use `bin/agents/agent-test`, `bin/test-changed --agent <name>` and `bin/browser-test`.

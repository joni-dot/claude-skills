---
name: workspace
description: Work on several features or changes at the same time in a Laravel + Sail project such as Procurement Hyperspace - each change gets a workspace of its own (a git worktree with its own containers, database and ports, made by bin/agents/workspace), worked on by its own Claude session or a background agent. Use when the user wants to start something while another job or session is busy, asks to build several things in parallel, or when the main folder holds someone else's uncommitted work. Covers creating, working in, finishing and removing workspaces, and the limits of the computer.
---

# Work in a workspace

One project folder can hold only one branch at a time, and one set of containers serves it. So two sessions in the same folder end up on the same branch with their work mixed together. A **workspace** fixes that: a second checkout of the repository (a git worktree) on a branch of its own, in `../<project>-workspaces/<name>`, with its own containers, database, Redis, Mailpit and ports. Every command and script works inside it as in the main folder, and nothing it does reaches another workspace.

Use one workspace per change. The main folder stays as it is, usually for the change already going on there.

## 1. Check

```bash
ls bin/agents/workspace                     # the project has workspaces
bin/agents/workspace list                   # the workspaces that exist, their branches and whether they run
docker stats --no-stream --format '{{.Name}} {{.MemUsage}}'   # what the running containers use
```

- Without `bin/agents/workspace`: offer to add it on a `chore/` branch, copied from Procurement Hyperspace (`joni-dot/laravel-procurement-hyperspace`, `bin/agents/workspace`, and the per-checkout build and test map locks in `bin/agents/qa-app`, `bin/test-changed`, `tests/Browser/run.sh`). Don't start the parallel work until it exists.
- **Memory is the limit.** Docker Desktop's memory is fixed in its settings (Settings > Resources > Memory; `docker info --format '{{.MemTotal}}'` shows it). A workspace that is only running takes about 400 MB; one running tests takes 1 to 2 GB. With 4 GB, one change at a time can test; with 8 GB, about three. If the total would go past what Docker has, stop an idle workspace first (`bin/agents/workspace stop <name>`), or suggest more memory for Docker to the user: changing it restarts Docker, which cuts off every running test, so only while no session is testing.

## 2. Create it

From the main folder or any workspace (timeout 10 minutes; the first one copies `vendor/` and `node_modules/`):

```bash
bin/agents/workspace new <name> <type>/<short-name>              # a new branch from origin/main, or an existing branch
bin/agents/workspace new <name> <type>/<short-name> --demo-data  # also the large demo data, a few minutes more
```

- `<name>`: short, lowercase letters and digits, for example `export` or `sso`. The branch follows the project's naming (`feat/csv-export`).
- A branch that is checked out somewhere else can't be used: git refuses. Continuing another session's branch belongs in that session's folder.
- It prints the folder, the app's address (its own `http://<name>.localhost:<port>`, signed in separately from the main app) and the Mailpit address. Running `new` again picks up where an interrupted run stopped.

## 3. Who works in it

Pick one and tell the user which and why:

**A. Its own Claude session (best for a feature the user wants to follow or decide things in).** Give the user the exact way to open it, for example `code <folder>` for a new VS Code window, then start Claude there; or `cd <folder> && claude` in a terminal. That session reads the same CLAUDE.md and skills and uses parallel-build, ship-step and the others as usual. If it doesn't see the project's memory, it reads the status file from the main folder's memory folder.

**B. A background agent from this session (for a change whose decisions are already made).** Ask the user every question the change needs first: the agent can't ask. Spawn a `general-purpose` agent (it runs in the background) with a brief that says:

- Work only in `<folder>`, on branch `<branch>`, which is checked out there. Start every shell command with `cd <folder> &&`. Never touch the main folder or another workspace, and never switch branches.
- Read CLAUDE.md and the README sections the change touches. Follow the house rules: tests first for access and business rules, then the code.
- Checks from the workspace: `bin/check-changed` before reporting done (browser tests wait their turn behind a lock shared by the whole computer).
- Follow the ship-step skill up to a pull request that is ready and green (its step 9), and **don't merge**: report the pull request, the last commit, the review, QA and check results, and open questions. If the user asked for no pull request, leave the work uncommitted and report the same.

You do the merging, in this session and not in the agents, as ship-step's step 10 says: one pull request at a time, because each merge puts the others behind main and they must be tested again.

Several workspaces with several agents can run at once, within the memory limit above.

## 4. Inside a workspace

- Everything runs from the workspace folder: `./vendor/bin/sail ...`, `bin/check-changed`, `bin/agents/agent-test`, `bin/agents/qa-app`. The `sail` commands and `docker compose` reach the workspace's own containers, because its `.env` sets `COMPOSE_PROJECT_NAME`.
- One browser test run at a time on the whole computer (it uses several workers of its own): a run in another workspace makes `bin/browser-test` wait. Builds and the PHP test map are per workspace.
- **Main moves on.** When the branch needs main's newer work: `git fetch && git merge origin/main` (or rebase if the branch isn't pushed yet), then `./vendor/bin/sail composer install`, `./vendor/bin/sail pnpm install` and `./vendor/bin/sail artisan migrate --database=owner`.
- **The status file is shared.** Every session reads and writes the same memory. Keep one line per workspace under a `WORKSPACES` heading (name, branch, what it does, its state) and change only your own line. Read the file just before editing it, because another session may have changed it.
- Docker Desktop missing a quick edit happens here too: `bin/sync-check --fix` in the workspace.

## 5. Finish

1. Ship from the workspace with the **ship-step** skill (review, QA, checks, commits, pull request, waiting for GitHub). Its step 10 merges once every test has passed, unless the user wanted only a pull request.
2. After the merge, from the main folder or another workspace:

   ```bash
   bin/agents/workspace remove <name>      # containers, database and folder; refuses with uncommitted or unpushed work
   git branch -d <branch>           # the merged branch
   ```

   Don't `git switch main` inside a workspace: main is usually checked out in the main folder, and the workspace is removed anyway.
3. Update the workspace's line in the status file: merged, and the next step.

`bin/agents/workspace stop <name>` frees memory for a workspace that waits (for review, or for the user); `bin/agents/workspace start <name>` brings it back, also after Docker restarted.

## Known pitfalls

- `bin/agents/workspace remove --force` throws away uncommitted changes and keeps only the branch's commits. Use it only when the user says the work can go.
- A workspace's database starts with only `db:seed` (the Demo Company, test@example.com / password). Performance checks against the large demo data need `--demo-data`, or the demo seeders run there later.
- Ports are the main folder's plus 10 per slot (at most 9 workspaces). If another program on the computer already uses one, `new` fails while starting the containers: change that port in the workspace's `.env` (and `APP_URL` with `APP_PORT`), then run the same `bin/agents/workspace new` again. The ports are written only once, so the change stays.

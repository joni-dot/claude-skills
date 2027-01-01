# <Project> <step> – shared brief for parallel agents

App: <absolute project path> (<stack, e.g. Laravel 13, Inertia v3, Vue 3 + TS, Tailwind 4, PostgreSQL 19, Sail/Docker>).
Branch `<branch>` is checked out. Do NOT commit, push, switch branches, or run `git stash` or `git checkout -- .`.
Read CLAUDE.md first and follow it. Copy the style of the existing code closest to your part: <2–4 example files>.

## User decisions
- <each decision, in the user's terms>

## Foundation already built (don't redesign it; small fixes are fine, but mention them in your report)
- <migrations: tables and the meaning of non-obvious columns>
- <models, relations, factories and their states>
- <the class(es) where the business rules live: THE ONLY PLACE for those rules; never re-implement them in PHP or TypeScript>
- <policy methods>
- <seeded records for browser tests, and which agent uses which>

## Order of work
1. Write the access tests for your routes first, from the README and the user decisions above: every role, another company's record and a signed-out visitor, asserting on what each response contains. Include a role that is allowed in: a refusal test passes before the route exists, so only an allowed role proves anything.
2. Run them and see them fail. Write unit tests first for any business rule you add, the same way.
3. Build the routes, controllers and pages until they pass. Pages are built first and get their browser test afterwards, because their layout changes while you build.

## Working next to other agents in the same folder
- <Agent A: part>. <Agent B: part>. <Agent C: part>.
- Shared files: <list>. Edit them with small, unique Edit-tool replacements. If an edit fails because the file changed, read it again and retry. Never rewrite or reformat a whole shared file.
- Do NOT edit README.md or CLAUDE.md. Put the documentation you'd add (plain language, short) in your final report.
- Tests, on YOUR OWN database (created on first use): `bin/agents/agent-test <your name> --filter=<Class>` while you build. Once, before your final report: `bin/test-changed --agent <your name>`, which runs every PHP test the changes in this folder can affect (`--list` shows which). It sees the other agents' changes too, so a failure in their unfinished part isn't yours to fix: name it in your report. Never run plain `sail artisan test`, `composer ci:check` or `bin/test-changed` without `--agent`; they use the shared test databases.
- PHPStan: `./vendor/bin/sail composer exec phpstan -- analyse --no-progress --memory-limit=1G`. Errors in other agents' files aren't yours to fix.
- TypeScript: `./vendor/bin/sail pnpm run types:check`.
- Format and lint only your own files: `bin/agents/lint-files <files...>`.
- `TranslationsTest` may fail because of another agent's unfinished texts; make sure none of the failures are yours.
- Browser tests: `bin/browser-test <your spec path>`. It waits while another agent's run is going on. The run builds the frontend; if the build fails in someone else's file, wait a minute and retry. Don't fix other agents' files.
- If a result makes no sense, run `bin/sync-check --fix` (Docker Desktop sometimes misses an edit). Never run `sail down`.
- Wayfinder helpers are generated: `./vendor/bin/sail artisan wayfinder:generate --with-form`. Don't edit them by hand.
- <data-format conventions, e.g. dates travel as "YYYY-MM-DD" and are shown with formatDate() from resources/js/lib/format.ts>

## Final report (your last message, which the lead reads)
- files created and changed
- decisions you made and why
- test commands you ran, with results (feature, PHPStan, TypeScript, browser), including the failing run of your access tests before the code
- anything unfinished or worrying, including things another agent should know
- a short security check and a short performance check (with numbers when you measured)
- the README text you suggest

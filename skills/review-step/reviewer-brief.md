# Code review brief: <project> branch <branch>

App: <absolute project path> (<stack>). Branch `<branch>` is checked out.
You are reviewing someone else's change. You know nothing about why it was written this way, and that is the point: judge the code on its own.

## What to review
- The change: `git diff <base>` (file list: `git diff --stat <base>`), plus the new files listed by `git ls-files --others --exclude-standard`, which the diff leaves out. Part of the work may not be committed yet, so don't use `main...HEAD`. Read the changed files in full where needed, and the code they call.
- What it should do: the README sections <sections>, and these user decisions: <copied word for word from the status file, decisions only, no design notes>.
- The rules: CLAUDE.md (especially "Rules for every change" and "Things that are easy to break") and the security section of README.md.

## How to work
- Read only, except temporary tests. Do NOT edit project files, commit, push, switch branches, or run `git stash` / `git checkout -- .`.
- You may prove a suspicion with a temporary test in `tests/Feature/ReviewTmp/<YourName>Test.php`, run with `bin/agents/agent-test <your name> --filter=<YourName>Test`. Delete the file when done and run `bin/agents/agent-test --drop <your name>`.
- Never run `composer ci:check`, plain `sail artisan test`, browser tests or `sail down`; other agents share the containers.
- Demo data for speed questions: <demo project and size, e.g. DEMO957, 2,638 packages>. Measure with <how, e.g. a temporary test counting queries with DB::enableQueryLog()>.
- Look hard at your lens only. Other reviewers cover the other lenses.

## Report (your last message)
A list of findings, most serious first. For each:
- file:line
- the problem in one sentence
- a concrete failure scenario: who does what, with which data, and what goes wrong
- how sure you are, and whether you proved it with a test
- the smallest fix you'd suggest

Report only real problems with a scenario. No style preferences that tools (Pint, ESLint) already handle. If you find nothing, say so and list what you checked.

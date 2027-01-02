#!/usr/bin/env bash
# Waits for every check of a pull request's last commit, and succeeds only when all of them passed.
#
#   all-tests-passed.sh <pull request number> <commit>
#
# Exit codes: 0 every check passed, 1 a check failed, 2 the pull request isn't at this commit,
# 3 still not finished after the time limit, 4 wrong use.
#
# Why not only `gh pr checks --watch`: the required check starts after the jobs it waits for, so there
# is a moment when everything listed has finished and it isn't there yet. And a check GitHub doesn't
# require can still be running, or have failed, when the required one is green.
set -euo pipefail

if [ $# -ne 2 ]; then
    echo "Usage: $0 <pull request number> <commit>" >&2
    exit 4
fi

pull_request="$1"
commit="$2"
required="${REQUIRED_CHECK:-ci}"      # must be there and have passed, never skipped
interval="${CHECK_INTERVAL:-30}"      # seconds
deadline=$((SECONDS + ${CHECK_TIMEOUT:-3600}))

# One line per check: its result, a tab, its name. A check that was run again counts only once, by its
# newest run. A commit status (StatusContext) has other fields than a check run.
results='
    [.statusCheckRollup[] | {
        name: ((.workflowName // "") + " / " + (.name // .context)),
        check: (.name // .context),
        started: (.startedAt // ""),
        result: (if .__typename == "StatusContext" then .state
                 elif .status == "COMPLETED" then .conclusion
                 else "PENDING" end)
    }]
    | group_by(.name) | map(max_by(.started)) | .[]
    | [(if .result == "SUCCESS" then "passed"
        elif .result == "SKIPPED" or .result == "NEUTRAL" then "skipped"
        elif .result == "PENDING" or .result == "EXPECTED" then "waiting"
        else "failed" end), .check, .name] | @tsv'

while true; do
    # A failed request (network, GitHub down) is tried again until the time limit.
    if head="$(gh pr view "$pull_request" --json headRefOid --jq .headRefOid)" &&
        checks="$(gh pr view "$pull_request" --json statusCheckRollup --jq "$results")"; then
        if [ "$head" != "$commit" ]; then
            echo "Pull request $pull_request is at $head, not at $commit: push, or test the newer commit." >&2
            exit 2
        fi

        if grep -q '^failed' <<<"$checks"; then
            echo "Not every check passed:"
            cut -f1,3 <<<"$checks"
            exit 1
        fi

        required_result="$(awk -F'\t' -v name="$required" '$2 == name { print $1 }' <<<"$checks")"
        if [ "$required_result" = skipped ]; then
            echo "The required check \"$required\" was skipped, so nothing says the tests passed." >&2
            exit 1
        fi
        if [ "$required_result" = passed ] && ! grep -q '^waiting' <<<"$checks"; then
            echo "Every check passed for $commit:"
            cut -f1,3 <<<"$checks"
            exit 0
        fi
    fi

    if [ "$SECONDS" -ge "$deadline" ]; then
        echo "Still not finished:" >&2
        cut -f1,3 <<<"${checks:-}" >&2
        exit 3
    fi
    sleep "$interval"
done

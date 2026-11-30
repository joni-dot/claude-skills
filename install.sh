#!/usr/bin/env bash
# Links every skill in this repository into ~/.claude/skills, so `git pull` updates them.
set -euo pipefail

repo="$(cd "$(dirname "$0")" && pwd)"
target="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"
mkdir -p "$target"

for skill in "$repo"/skills/*/; do
    name="$(basename "$skill")"
    link="$target/$name"
    if [ -L "$link" ]; then
        ln -sfn "${skill%/}" "$link"
        echo "updated  $name"
    elif [ -e "$link" ]; then
        echo "skipped  $name: $link already exists and isn't a link; move it away first" >&2
    else
        ln -s "${skill%/}" "$link"
        echo "linked   $name"
    fi
done

#!/bin/sh
# cochange.sh - files that changed in the same (non-merge) commits as a target file.
# Usage (from the repository root): sh docs/impact-analysis/22117847/cochange.sh <file> [top_n]
target=${1:-perllib/FixMyStreet/App/Controller/Auth.pm}
top=${2:-15}
commits=$(git log --no-merges --format=%h -- "$target")
echo "$(echo "$commits" | wc -l | tr -d ' ') non-merge commits touch $target"
echo "count  co-changed file"
for c in $commits; do git show --format= --name-only "$c"; done \
  | grep -v -x "$target" | grep -v '^$' | sort | uniq -c | sort -rn | head -n "$top"

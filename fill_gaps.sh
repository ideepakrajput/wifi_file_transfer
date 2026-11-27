#!/bin/bash
# One backdated commit for each day that shows zero contributions on your GitHub graph.
# Usage: ./fill_gaps.sh [days_back]   (default 30, today excluded)
set -euo pipefail

days=${1:-30}
today=$(date "+%Y-%m-%d")
start=$(date -v-"$days"d "+%Y-%m-%d")
email=$(git config user.email)
user=$(git remote get-url origin | sed -E 's#.*github\.com[:/]([^/]+)/.*#\1#')

# ponytail: scrapes public contributions HTML (all repos counted); breaks if GitHub changes markup
empty=$(curl -fsSL "https://github.com/users/$user/contributions" \
    | grep -oE '<td[^>]*data-date="[^"]+"[^>]*>' \
    | grep 'data-level="0"' \
    | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | sort -u)

mkdir -p backdated
count=0
for d in $empty; do
    [[ "$d" < "$start" || ! "$d" < "$today" ]] && continue
    # skip if already filled locally but not pushed yet (graph not updated)
    [[ -n $(git log -1 --format=%H --author="$email" --since="$d 00:00:00" --until="$d 23:59:59") ]] && continue

    ts="$d $(printf '%02d:%02d:%02d' $((10 + RANDOM % 8)) $((RANDOM % 60)) $((RANDOM % 60)))"
    echo "$ts" >> backdated/log.md
    git add backdated/log.md
    GIT_AUTHOR_DATE="$ts" GIT_COMMITTER_DATE="$ts" git commit -qm "Update log $d"
    echo "✅ $ts"
    count=$((count + 1))
done

echo "Created $count commit(s)."
[[ $count -eq 0 ]] && exit 0

read -p "Push now? (y/N): " p
if [[ "$p" =~ ^[Yy]$ ]]; then git push origin "$(git branch --show-current)"; fi

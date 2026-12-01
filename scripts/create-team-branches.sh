#!/usr/bin/env bash
set -euo pipefail
git rev-parse --verify HEAD >/dev/null || { echo 'Make a baseline commit first.'; exit 1; }
for branch in feature/admin feature/customer feature/ai-integration; do
 if git show-ref --verify --quiet "refs/heads/$branch"; then
  echo "$branch already exists"
 else
  git branch "$branch"
  echo "Created $branch from current HEAD"
 fi
done

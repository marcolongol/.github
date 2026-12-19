#!/usr/bin/env bash
# Applies rulesets/main.json to the default branch of each public repo, and
# turns on "Automatically delete head branches" there.
# GitHub has no account-wide rulesets for personal accounts, so this keeps
# one file as the source and writes it to every repo.
#
# Each repo has to run a CI job named Check first, or the required check
# blocks every PR there.
#
# Usage: rulesets/apply.sh [repo...]   (default: the five public repos)
# Needs gh logged in as marcolongol.
set -euo pipefail

owner=marcolongol
ruleset="$(dirname "$0")/main.json"
repos=("$@")
[ ${#repos[@]} -gt 0 ] || repos=(homelab-cluster nix-config omninix nixievim nx-extensions)

for repo in "${repos[@]}"; do
  # The existing branch ruleset that covers the default branch, if any
  id=$(gh api "repos/$owner/$repo/rulesets?includes_parents=false" \
    --jq '[.[] | select(.target == "branch" and .source_type == "Repository")] | .[0].id // empty')
  for other in $(gh api "repos/$owner/$repo/rulesets?includes_parents=false" \
    --jq "[.[] | select(.target == \"branch\" and .source_type == \"Repository\" and .id != (${id:-0}))] | .[].name"); do
    echo "$repo: also has branch ruleset '$other'; left as is" >&2
  done
  if [ -n "$id" ]; then
    gh api -X PUT "repos/$owner/$repo/rulesets/$id" --input "$ruleset" \
      --jq "\"$repo: updated ruleset \(.id) (\(.name))\""
  else
    gh api -X POST "repos/$owner/$repo/rulesets" --input "$ruleset" \
      --jq "\"$repo: created ruleset \(.id) (\(.name))\""
  fi
  # Delete a PR's branch once it merges, so merged work doesn't pile up
  gh api -X PATCH "repos/$owner/$repo" -F delete_branch_on_merge=true \
    --jq "\"$repo: delete branch on merge = \(.delete_branch_on_merge)\""
done

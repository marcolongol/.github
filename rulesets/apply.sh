#!/usr/bin/env bash
# Applies the branch rulesets in this directory to each public repo, and
# turns on "Automatically delete head branches" there.
# GitHub has no account-wide rulesets for personal accounts, so this keeps
# one file per ruleset as the source and writes it to every repo.
#
#   main.json     the default branch, in every repo. Each repo has to run a
#                 CI job named Check first, or the required check blocks
#                 every PR there.
#   release.json  release-* branches, in the repos in release_repos.
#
# A repo's ruleset is found by the file's "name". For main, a repo with no
# ruleset of that name has its first other unmanaged branch ruleset
# replaced, as before release.json existed.
#
# Usage: rulesets/apply.sh [repo...]   (default: the five public repos)
# Needs gh logged in as marcolongol.
set -euo pipefail

owner=marcolongol
dir="$(dirname "$0")"
repos=("$@")
[ ${#repos[@]} -gt 0 ] || repos=(homelab-cluster nix-config omninix nixievim nx-extensions marcolongol-bot)
# Repos that keep a release-YY.MM branch per release
release_repos=(omninix)

# The repo's branch rulesets, as "id name" lines
branch_rulesets() {
  gh api "repos/$owner/$1/rulesets?includes_parents=false" \
    --jq '.[] | select(.target == "branch" and .source_type == "Repository") | "\(.id) \(.name)"'
}

# apply <repo> <name>: create or update the ruleset from <name>.json
apply() {
  local repo=$1 name=$2 id
  id=$(branch_rulesets "$repo" | awk -v n="$name" '$2 == n {print $1; exit}')
  if [ -z "$id" ] && [ "$name" = main ]; then
    id=$(branch_rulesets "$repo" | awk '$2 != "release" {print $1; exit}')
  fi
  if [ -n "$id" ]; then
    gh api -X PUT "repos/$owner/$repo/rulesets/$id" --input "$dir/$name.json" \
      --jq "\"$repo: updated ruleset \(.id) (\(.name))\""
  else
    gh api -X POST "repos/$owner/$repo/rulesets" --input "$dir/$name.json" \
      --jq "\"$repo: created ruleset \(.id) (\(.name))\""
  fi
}

for repo in "${repos[@]}"; do
  apply "$repo" main
  for r in "${release_repos[@]}"; do
    [ "$r" = "$repo" ] && apply "$repo" release
  done
  branch_rulesets "$repo" | while read -r _ name; do
    case $name in main | release) ;; *) echo "$repo: also has branch ruleset '$name'; left as is" >&2 ;; esac
  done
  # Delete a PR's branch once it merges, so merged work doesn't pile up
  gh api -X PATCH "repos/$owner/$repo" -F delete_branch_on_merge=true \
    --jq "\"$repo: delete branch on merge = \(.delete_branch_on_merge)\""
done

# Shared settings for my repos

Renovate presets and reusable GitHub Actions workflows that my repos share.

## Presets

| Preset                   | What it does                                                                                                   |
| ------------------------ | -------------------------------------------------------------------------------------------------------------- |
| `default.json5`          | Base for every repo: dashboard, semantic commits, labels, pinned action digests, 3-day npm wait. No automerge. |
| `automerge-minor.json5`  | Automerges `minor`, `patch`, `pin` and `digest` updates once checks pass, except the shared workflow pin.                                 |
| `k8s-critical.json5`     | For repos applied to a live cluster, after `automerge-minor.json5`: network, storage, Talos, Kubernetes, Flux, auth, secrets and database operators never merge on their own and get the `risk/critical` label, and 0.x charts merge on their own only for patches. |
| `nix.json5`              | Enables the `nix` manager and a weekly `flake.lock` refresh. Bumps nixpkgs, Home Manager, nix-darwin and OmniNix to a new NixOS release together in one PR (the shared workflow allows `nix flake lock` when called with `nix: true`). |
| `semantic-commits.json5` | Conventional commit messages and scopes (pulled in by `default.json5`).                                        |
| `labels.json5`           | `renovatebot` label plus `type/*` and `renovate/*` labels (pulled in by `default.json5`).                      |

## Usage

Add a Renovate config file (for example `.github/renovate.json5`) that extends the presets the repo needs:

```json5
{
  extends: [
    "github>marcolongol/.github:default.json5",
    // Only in repos where a merge to main is safe to happen unattended
    "github>marcolongol/.github:automerge-minor.json5",
    // Only in repos applied to a live Kubernetes cluster
    "github>marcolongol/.github:k8s-critical.json5",
    // Only in repos with a flake.nix
    "github>marcolongol/.github:nix.json5",
  ],
}
```

Repo-specific rules go after the `extends` list and override the presets.

## Shared workflows

Each repo keeps a short workflow with its own triggers and calls one of these, pinned to a commit (`@<commit> # main`). Renovate opens a PR when `main` moves, and that PR never merges on its own, because both workflows get the 1Password Connect secrets.

| Workflow                           | What it does                                                                                     |
| ---------------------------------- | ------------------------------------------------------------------------------------------------ |
| `.github/workflows/renovate.yaml`  | Runs Renovate as the GitHub App. `nix: true` installs Nix and allows `nix flake lock`.            |
| `.github/workflows/claude.yaml`    | Claude reviews each PR once, and answers PR comments that say `@claude` from the owner, members or collaborators. It can comment, never push. |

```yaml
on:
  pull_request:
    types: [opened, reopened, ready_for_review]
  issue_comment:
    types: [created]
  pull_request_review_comment:
    types: [created]
  pull_request_review:
    types: [submitted]

permissions: {}

jobs:
  claude:
    uses: marcolongol/.github/.github/workflows/claude.yaml@<commit> # main
    permissions:
      contents: read
      pull-requests: write
      issues: write
    with:
      repo-context: What the repo is and what a review should watch for.
    secrets:
      OP_CONNECT_HOST: ${{ secrets.OP_CONNECT_HOST }}
      OP_CONNECT_TOKEN: ${{ secrets.OP_CONNECT_TOKEN }}
```

## Branch ruleset

`rulesets/main.json` is the ruleset for the default branch of every public repo: changes go through a PR merged by rebase, history stays linear, `main` can't be deleted or force-pushed, and the CI job named `Check` must pass. Admins and the bot GitHub App can bypass it: release workflows use the App to push the version commit and tags to `main`. Renovate uses the same App, but its automerge goes through PRs and waits for `Check`.

`rulesets/release.json` protects `release-*` branches in the repos that keep one per release (`release_repos` in `rulesets/apply.sh`, today only omninix): they can't be deleted or force-pushed. Pushes that only move them forward still work, so a workflow can fast-forward them, and fixes can reach them by PR.

Personal accounts have no account-wide rulesets, so `rulesets/apply.sh` writes each file to each repo, updating the ruleset of the same name that is there:

```sh
rulesets/apply.sh               # the five public repos
rulesets/apply.sh nixievim      # one repo
```

Each repo needs a CI job named `Check` before the ruleset goes on, or every PR there is blocked. The script also turns on "Automatically delete head branches" in each repo, so merged PR branches go away.

# My renovate configuration

This is my personal [Renovate](https://renovatebot.com/) configuration. It is used to keep dependencies up-to-date in my personal projects.

## Presets

| Preset                   | What it does                                                                                                   |
| ------------------------ | -------------------------------------------------------------------------------------------------------------- |
| `default.json5`          | Base for every repo: dashboard, semantic commits, labels, pinned action digests, 3-day npm wait. No automerge. |
| `automerge-minor.json5`  | Automerges `minor`, `patch`, `pin` and `digest` updates once checks pass, except the shared workflow pin.                                 |
| `nix.json5`              | Enables the `nix` manager and a weekly `flake.lock` refresh. Bumps nixpkgs, Home Manager and nix-darwin to a new NixOS release together in one PR (the shared workflow allows `nix flake lock` when called with `nix: true`). |
| `semantic-commits.json5` | Conventional commit messages and scopes (pulled in by `default.json5`).                                        |
| `labels.json5`           | `renovatebot` label plus `type/*` and `renovate/*` labels (pulled in by `default.json5`).                      |

## Usage

Add a Renovate config file (for example `.github/renovate.json5`) that extends the presets the repo needs:

```json5
{
  extends: [
    "github>marcolongol/renovate-config:default.json5",
    // Only in repos where a merge to main is safe to happen unattended
    "github>marcolongol/renovate-config:automerge-minor.json5",
    // Only in repos with a flake.nix
    "github>marcolongol/renovate-config:nix.json5",
  ],
}
```

Repo-specific rules go after the `extends` list and override the presets.

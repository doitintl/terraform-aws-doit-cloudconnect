# Changelog

## v2.0.0 (2026-12-29)

**Full diff:** [`v1.1.0...v2.0.0`](../../compare/v1.1.0...v2.0.0)

### Breaking Changes

- The module now reads IAM policies from the DoiT Cloud Connect requirements API and registers Core alongside the selected features. By default, each plan uses the latest snapshot. To keep permissions fixed, set `policy_version` to a supported date such as `"2026-12-28"`.
- In the `2026-12-28` snapshot, Attribute requests 40 specific read actions. Its policy no longer grants wildcard actions, cost allocation tag updates or Savings Plans recommendation generation.
- Composer, Reflex and Findings also have upgrade considerations. Review the [upgrade notes](README.md#upgrading-from-hardcoded-policies) before applying.

Run `terraform init -upgrade` with the DoiT provider at 1.14.1 or later and review `terraform plan` for changes to existing roles and policies.

## v1.1.0 (2026-12-16)

**Full diff:** [`v1.0.0...v1.1.0`](../../compare/v1.0.0...v1.1.0)

### Features

- feat(findings): add optional hidden Findings IAM policy (`a1efbb8`)

### Upgrade Notes

- Minimum `doitintl/doit` provider version raised from `>= 1.5.0` to `>= 1.14.1`.

## v1.0.0 (2026-12-16)

**Full diff:** [`v0.3.0...v1.0.0`](../../compare/v0.3.0...v1.0.0)

### Features

- feat(billing-onboarding): add AWS billing onboarding submodule and example (`3534a0b`)


## v0.3.0 (2026-12-10)

**Full diff:** [`v0.2.1...v0.3.0`](../../compare/v0.2.1...v0.3.0)

### Features

- feat(ps4commitment): add reserved instance permissions (`eb820b0`)
- feat(cur-export): add AWS CUR 2.0 export submodule (`ef4d19d`)

### Bug Fixes

- fix(ps4commitment): scope ec2:CreateTags to reserved instances (`39e76c2`)

### Other Changes

- docs(cur-export): pin submodule usage examples to 0.3.0 (`f382ab1`)

## v0.2.1 (2026-11-24)

**Full diff:** [`v0.2.0...v0.2.1`](../../compare/v0.2.0...v0.2.1)

### Bug Fixes

- fix: aws readonly billing access intead of read-write (`d706849`)

### Chores

- chore(ci): improve ci add timeouts and better structure (`49491e3`)
- chore: support breaking changes and revert commits (`11f07ae`)
- chore: add pre-commit hooks pinned to commit hashes (`d1983bc`)
- chore: add release scripts, workflow and changelog (`3feeaa1`)
- chore: move policy parity check under scripts/tests (`4d81263`)

### Other Changes

- docs: document registry usage, development, releasing and agent guidance (`aecdb6c`)
- ci: add tflint, terraform-docs, examples and minimum terraform version checks (`ae4fdc6`)
- ci: check commit messages follow conventional commits (`3aa8822`)

## v0.2.0 (2026-11-17)

**Full diff:** [`v0.1.0...v0.2.0`](../../compare/v0.1.0...v0.2.0)

### Features

- feat: add missing attribute perms allow override expert advice vars (`8a35abd`)
- feat: allow restricting and/or extending the role trust policy (`3179811`)
- feat(reflex): attach a metadata-only policy instead of ReadOnlyAccess (`eb7ab36`)
- feat(module): add opt-in Reflex read-only feature (`827fc3b`)

### Bug Fixes

- fix(reflex): rebuild the policy on AWS-managed policies (`146ba0c`)
- fix(reflex): re-run the IAM propagation delay when the policy changes (`a996e98`)

### Chores

- chore: improve policy-check script with auto managing venv (`f6bf26e`)
- chore: add CI job for test and lock script dependencies (`29b3468`)
- chore: split attribute perms and add docs (`a68194e`)

### Other Changes

- docs: explain unscoped Spot Scaling PassRole and RunInstances (`b2570f1`)

## v0.1.0 (2026-06-15)

Initial release.

### Features

- feat(terraform): added role definition and policies (`1c2fa3e`)
- feat: register cloudconnect aws account (`1f3a6eb`)

### Bug Fixes

- fix(module): Updated the README with the correct aws version (`23d3982`)

### Other Changes

- refactor(module): added usage of doit api key (`4ba3893`)

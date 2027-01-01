# Repository Verification

## Status

Accepted

## Purpose

Provide reproducible checks for developers, implementation agents, and CI.
`make verify` covers the required PR gate plus the static analysis and Release
build that CI runs after the merge. UI journeys run separately so they remain
available without delaying every pull request.

## Setup

Run once per clone:

```bash
make setup
```

This installs `pre-commit`, creates the Git hook, and prepares the pinned
SwiftFormat and SwiftLint environments declared in `.pre-commit-config.yaml`.

## Commands

- `make format` formats every Swift file with SwiftFormat.
- `make lint` lints every Swift file with SwiftLint in strict mode.
- `make quality` runs all configured pre-commit checks.
- `make test-unit` runs the full `PickOneTests` target on iPhone.
- `make test-ui` runs all `PickOneUITests` journeys on iPhone.
- `make test` runs both test targets on iPhone when a full local run is useful.
- `make analyze` runs Xcode static analysis.
- `make build-release` builds and inspects the unsigned Release application.
- `make verify` runs format, all repository pre-commit checks, secret scanning,
  unit tests, static analysis, and a Release build with bundle inspection.

The required `iOS` workflow runs on every PR and push to `develop`. It always
checks secrets, formatting, and lint. For code, project, resource, workflow,
script, or other non-Markdown changes, it also runs unit tests. Static analysis
and the Release bundle check run only on pushes to `develop` and on demand,
because each one builds the app again from scratch. Only changes whose entire
diff consists of `.md` files skip the app build and test steps. Unknown diffs do
not skip them.

A PR can therefore merge with a problem that only those later steps detect. Run
`make verify` locally before handoff, and fix a red `develop` before merging
anything else.

The separate `iOS UI journeys` workflow runs on `develop` on weekdays and on
demand through GitHub Actions → **iOS UI journeys** → **Run workflow**. It does
not run on PRs. It runs the complete UI-test target on iPhone; v1.0 does not
support iPad. UI journeys never read live TMDB data: fixture movies keep their
fixture titles.

When a change affects a UI journey, onboarding, or navigation, run the affected
journeys locally before handoff and record them in the PR. Investigate every
scheduled failure. Both workflows must be green on the exact commit used for a
TestFlight or App Store build. The [Release workflow](release.md) enforces it.

Both workflows initialize CoreSimulator with
`Scripts/prepare-ci-simulator.sh`, resolve the iOS runtime matching the active
Xcode SDK, and target the booted device by identifier. This avoids depending
on an intermittently missing hosted-runner device registration.

PickOne deliberately applies formatting and lint to the complete repository
rather than only changed Swift files. The codebase is small enough to avoid
different local, branch, and CI scopes for those checks. The PR gate
runs all unit tests rather than selecting test targets by a dependency graph.

## Commit gate

The pre-commit hook runs SwiftFormat before SwiftLint. If formatting changes a
staged file, the commit stops so the resulting diff can be reviewed and staged
again. Do not use `--no-verify` to bypass the hook.

CI repeats all pre-commit checks and remains the final authority if a local hook
was missing or bypassed.

## Lint exceptions

Fix the underlying violation whenever practical. If an exception is genuinely
necessary, disable the narrowest possible scope and include a reason on the
same line:

```swift
// swiftlint:disable:next rule_name - explain why the rule is incorrect here
```

Do not exclude a source directory or disable a rule globally to hide an
isolated violation.

## Tool version changes

Tool upgrades belong in focused pull requests. Update the pinned revision in
`.pre-commit-config.yaml`, run `make verify`, and describe any resulting source
format changes separately from behavioral work.

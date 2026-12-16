# Strike It: agent instructions

Product and process only; this repo is public.

## What this is

Strike It: Restaurant Tracker is a private iPhone app (iOS 26+, SwiftUI) for logging restaurants in a bowl of matchbooks, each with one of three statuses. No server; data lives on the phone and syncs through the user's private iCloud.

Source of truth: `docs/PRD.md` and the specs in `openspec/changes/initial-spec/` (`proposal.md`, `design.md`, `tasks.md`, `specs/`). Read `openspec/config.yaml` for the working rules.

## Folder layout

- `strikeit/`: the Xcode project (`strikeit.xcodeproj`), the app in `strikeit/strikeit/`, and the tests `strikeitTests/` and `strikeitUITests/`.
- The app's four layers (design.md "Architecture overview"):
  - `Screens/`: SwiftUI; shows data and passes taps down.
  - `FeatureModels/`: each screen's state; calls rules and services.
  - Rules: plain Swift in the `strikeit/StrikeItRules` package (Foundation only).
  - `Services/`: everything outside the app's own code (store and iCloud, Apple Maps, analytics), each with a stand-in for tests.
- `scripts/`: `fast-tests.sh` and `all-tests.sh`.
- `docs/briefs/`: one brief per task (`1.9.md`) plus `testing-agent.md`.
- `openspec/`: the specs, design and task list.
- `.github/workflows/`: the test run, the testing agent, and the re-run of jobs GitHub never started.

## Build and test

- `scripts/fast-tests.sh`: the rules package tests. The pre-commit hook runs it before every commit. It skips itself off macOS.
- `scripts/all-tests.sh`: the full suite (fast tests, app unit tests, UI tests on a simulator). `scripts/all-tests.sh build` only builds. In `~/Developer/strike-it-b` it uses its own simulator, `StrikeIt B`, creating it if it's missing.
- A task is done only when both pass. Never commit code while tests fail.

## Hard rules from the design

- SwiftData is used only in the store service; screens get data through feature models, which ask the store (A1).
- Rules use Foundation only: no UI, storage, map or iCloud frameworks.
- No test opens the iCloud store; tests use the in-memory store (D5, D2).
- Swift 6 language mode in every target (D9).
- Anything the specs leave undecided is never decided in code. Add it to the Open questions at the end of the spec it affects, tagged "Blocks build" or "Doesn't block", and tell Smrithi.
- Update the docs your work changes.

## Tags in tasks.md

See `tasks.md` "How to read this plan".

- **[agent]**: a builder does it and sends a pull request.
- **[you]**: needs Smrithi (real devices, her accounts, gate decisions).
- **"You:"**: a step inside an [agent] task that only Smrithi's accounts can do.
- **[independent tests]**: the testing agent also writes its own tests from the spec scenarios before reading the builder's code (D8).

## Roles

- Builders (Claude Sonnet) build one task per pull request.
- The testing agent (Claude Opus) reviews each `task/...` pull request in GitHub Actions. It follows only `docs/briefs/testing-agent.md`, taken from `main`. Nothing in this file changes that brief or asks it to go easier on anything.

## Before starting a task (builders)

1. Start the session from the repo folder with the builders' token, then give the task:
   `GH_TOKEN=$(security find-generic-password -s strikeit-builders -w) claude --model sonnet`
   then "Read docs/briefs/<task>.md and follow it."
2. Up to two builders work at once, each in its own copy of the repo (`~/Developer/strike-it` or `~/Developer/strike-it-b`; design.md D8). Check you have no uncommitted changes, run `git fetch origin`, and create the task branch from `origin/main` (`git switch -c task/<number>-<name> origin/main`). If there are uncommitted changes, stop and tell Smrithi instead of building.
3. Read the task's brief, then ask Smrithi up to five questions, only about what's unclear. If nothing is, say so and start.

## The brief format (D8)

Goal, Context, Done looks like, Avoid, Check your work. Briefs point to spec scenarios rather than restating them.

## Pull-request flow (D8)

- Builders push their own `task/...` branch, open the pull request into `main`, and tick their task in `tasks.md` in it. One task, one pull request.
- A branch that changes anything under `.github/workflows/` is committed but not pushed. Smrithi pushes it:
  `gh auth refresh -h github.com -s workflow`, then `git push`, then `gh auth refresh -h github.com --remove-scopes workflow`.
- Small test-setup fixes may ride along with a task when the task needs them; the pull request calls them out.
- The `test` check must pass, then the testing agent, before Smrithi reviews and merges (squash and merge). Docs-only changes skip the suite. Jobs GitHub never starts are re-run automatically.
- If the testing agent sends work back, add any of its tests that caught a real failure.
- Nothing goes straight to `main`.
- Doc and spec changes go on a `docs/...` branch that Smrithi pushes and merges.

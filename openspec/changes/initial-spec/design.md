# Design

## Context

Greenfield iOS app built by one developer. Product behavior comes from docs/PRD.md and the specs in this change; see proposal.md for motivation. This document is filled in one capability at a time. Each decision lists its options, trade-offs and status; a decision is marked Decided only after Smrithi chooses.

## Goals / Non-Goals

**Goals:**
- To be added as capabilities are specced.

**Non-Goals:**
- To be added as capabilities are specced.

## Decisions

### D1. What the app stores about each place — Decided (Smrithi, Nov 17, 2026)

**Chosen: Option A — store only the Apple place ID** plus the app's own fields. Name, address, coordinates and other place details are looked up again from MapKit and kept only for the session.

| Option | Pros | Cons |
| --- | --- | --- |
| **A. Place ID only** (chosen) | Follows Apple's terms as written: the developer agreement says Map Data, which explicitly includes latitude and longitude coordinates, may not be cached, pre-fetched or stored except on a temporary and limited basis; the place ID is designed to be stored. Place details are always current. Less data in the user's iCloud. Matches the PRD. | A "near me" filter can't return complete results until every saved place has been looked up, not just those on screen. MapKit throttles frequent requests (limits undocumented), so large collections risk throttling. Names on matchbooks and in the results list wait for lookups. Needs a lookup queue, retries and partial-result handling. |
| B. Also store coordinates (and maybe name) | Instant filters before any lookup returns; names show immediately; fallback for places without an ID. | Appears to conflict with Apple's terms on storing Map Data; stored details go stale; more data in iCloud; reverses a PRD decision. |

**Consequences carried into other capabilities:**
- `place-lookup` must cover looking up every saved place, not only on-screen ones, before location filtering can be complete (when lookups run is an open decision there).
- `matchbook-display` and `filtering-results` need a defined state for a place whose details haven't loaded yet.
- A place returned without an Apple place ID can't be looked up again later, so a name-plus-coordinates fallback is no longer available without storing Map Data (see the `restaurant-entries` open questions).
- docs/PRD.md Req 9 (updated Nov 21, 2026) says the saved restaurant "keeps its location". The specs read this as: the entry keeps its Apple place ID, and the location is looked up from it (to confirm with Smrithi).

### D2. Testing before code is committed — Partly decided

**Decided (Smrithi, Nov 21, 2026):**
- Comprehensive automated tests run before code is committed, and code goes in only when they pass.
- Where tests run: fast tests run on the Mac before each commit; the full suite (including UI tests) runs in a cloud build on every pull request into `main`, and a pull request merges only when that run passes.
- Code is hosted in a public GitHub repo.
- The cloud build must not incur charges.

| Option considered for where tests run | Pros | Cons |
| --- | --- | --- |
| Pre-commit check on the Mac only | Instant feedback; no setup beyond git | Easy to bypass; the full suite slows every commit |
| Cloud build on each pull request only | Clean, repeatable run that can't be skipped by accident | Feedback takes minutes |
| **Both** (chosen) | Fast local feedback plus a check that can't be skipped | Most setup |

**Open: which cloud service.**

| Option | Pros | Cons |
| --- | --- | --- |
| Xcode Cloud | Built for iOS; set up inside Xcode; 25 compute hours/month included with the Apple Developer Program; builds stop at the limit rather than billing (paid plans must be started by the Account Holder) | Monthly cap; no reliable low-hours alert; usage checked in App Store Connect |
| GitHub Actions | Standard GitHub-hosted runners, including macOS, are free for public repos, so no monthly cap to watch | Setup is a workflow file in the repo; macOS runners can be slower |

**Proposed practices (not yet confirmed):**
- At least one automated test per spec scenario.
- Mostly fast tests on app logic; a few UI tests for the most important flows.
- Place lookups replaced by a stand-in during tests, so tests need no network and can simulate missing IDs, failed lookups and throttling.
- iCloud sync checked by hand on two devices before each release.

## Risks / Trade-offs

- [MapKit throttling during launch lookups] → Mitigation to be designed in `place-lookup`.

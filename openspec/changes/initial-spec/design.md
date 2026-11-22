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
- `map-view` can only place a pin once that place has been looked up, the same work the location filter needs.
- `matchbook-display` and `filtering-results` need a defined state for a place whose details haven't loaded yet.
- A place returned without an Apple place ID can't be looked up again later, so a name-plus-coordinates fallback is no longer available without storing Map Data (see the `restaurant-entries` open questions).
- docs/PRD.md Req 9 (updated Nov 21, 2026): the saved restaurant is linked to its Apple Maps place, so the app always knows its location. Under D1 that link is the stored place ID, and the location comes from looking it up.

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

**Decided (Smrithi, Nov 21, 2026): cloud services.**
- **GitHub Actions** runs the full test suite on every pull request into `main`. Standard GitHub-hosted runners, including macOS, are free for public repos, so there is no monthly cap.
- **Xcode Cloud** is used only for release builds to TestFlight and the App Store, because it handles Apple code signing and uploads. Expected use is well under the 25 compute hours/month included with the Apple Developer Program, and builds stop at that limit rather than billing.

| Option considered | Pros | Cons |
| --- | --- | --- |
| Xcode Cloud for everything | Built for iOS; handles signing and uploads | Monthly cap with no reliable low-hours alert |
| GitHub Actions for everything | Free and uncapped on a public repo | Signing and App Store uploads need certificates and keys stored as repo secrets |
| **Split** (chosen) | Free, uncapped test runs; easy release builds | Two services to set up |

**Proposed practices (not yet confirmed):**
- At least one automated test per spec scenario.
- Mostly fast tests on app logic; a few UI tests for the most important flows.
- Place lookups replaced by a stand-in during tests, so tests need no network and can simulate missing IDs, failed lookups and throttling.
- iCloud sync checked by hand on two devices before each release.

## Risks / Trade-offs

- [MapKit throttling during launch lookups] → Mitigation to be designed in `place-lookup`.

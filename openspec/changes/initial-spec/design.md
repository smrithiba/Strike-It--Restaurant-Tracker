# Design

## Context

Greenfield iOS app built by one developer. Product behavior comes from docs/PRD.md and the specs in this change; see proposal.md for motivation. This document is filled in one capability at a time. Each decision lists its options, trade-offs and status; a decision is marked Decided only after Smrithi chooses.

## Goals / Non-Goals

**Goals:**
- To be added as capabilities are specced.

**Non-Goals:**
- To be added as capabilities are specced.

## Architecture overview — Draft for Smrithi's review (Dec 11, 2026)

The app is one SwiftUI app with no server. It has four layers: screens, feature models, rules, and services. Screens show data and pass taps down to feature models. Feature models hold each screen's state and call the rules and services. Rules are plain Swift using Foundation only, with no UI, storage, map or iCloud frameworks, so most tests run in seconds on the Mac without a simulator (D2; Foundation allowed by Smrithi, Dec 13, 2026, since rules need dates, calendar days and IDs). Services wrap everything outside the app's own code: storage and iCloud, Apple Maps, and analytics. Each service has a stand-in for tests.

```mermaid
flowchart TB
  subgraph Screens["Screens (SwiftUI)"]
    Bowls["Bowls tab: shelves, bowl, empty bowl"]
    Find["Find tab: list, search, map, filter sheets"]
    Detail["Restaurant detail (open matchbook, Apple's place card)"]
    Add["Add flow: status, bowl, note"]
  end
  subgraph Models["Feature models"]
    BowlsModel
    FindModel["FindModel (one shared filter state for list and map)"]
    DetailModel
    AddModel
  end
  subgraph Rules["Rules (plain Swift, fast tests)"]
    Filter["Filters, search matching, fixed sort"]
    Fill["Fill levels"]
    Color["Matchbook color picker"]
    Suggest["Bowl suggestion from Apple category"]
    Dup["Duplicate check"]
    Gone["'Not found' days (D3)"]
    Cleanup["Sync cleanup decisions"]
  end
  subgraph Services["Services (each with a test stand-in)"]
    Store["Store: SwiftData + iCloud (D5)"]
    Queue["Lookup queue (D6)"]
    Places["Place service: Apple MapKit"]
    Caches["In-memory details and routes (D1)"]
    Analytics["Analytics: TelemetryDeck (D7)"]
  end
  Screens --> Models
  Models --> Rules
  Models --> Services
  Queue --> Places
  Queue --> Caches
  Store -. "iCloud changes" .-> Cleanup
```

### What is stored (SwiftData, synced through private iCloud)

Every field has a default or may be empty, and links are optional with an inverse, as iCloud sync requires (D5). After the first release, fields can only be added.

| Record | Fields | Notes |
| --- | --- | --- |
| Restaurant | Its own ID; Apple place ID; status (text); link to its bowl, plus the bowl's ID; note; matchbook palette entry (number); added time; last-edited time; "not found" days (calendar days) | No name, address or coordinates (D1). The place ID can be updated when Apple issues a new one (`place-lookup`). |
| Bowl | Its own ID; created time; name; starting-bowl key (empty for bowls the user creates); vessel color number (bowls the user creates); order on the home page; last-renamed time | The starting-bowl key matches copies made on different devices (`storage-sync`). |
| Deleted bowl | The deleted bowl's ID; its starting-bowl key, if any; deleted or merged; time | One record per deleted bowl (D5). A merged copy is marked merged, so late restaurants follow its starting key (A4). |

Kept on the phone only, not synced: the anonymous per-phone ID for analytics, whether iCloud was available at the last check and whether the iCloud notice has been dismissed since it was last turned off, and whether this device has already created the starting bowls (so deleting all bowls never brings them back).

### What lives in memory only

- **Place details** (name, category, address, coordinates) from the latest lookup, by place ID. They are looked up again after 24 hours in the background or on a new calendar day (`place-lookup`). Each place keeps its details until its new lookup answers: a success replaces them, a "not found" removes them so the place is hidden (D3), and any other failure leaves them (Smrithi, Dec 15, 2026). Not chosen: clearing every place first, which would empty every bowl each new day until lookups return, and leave nothing but the error with no connection.
- **Routes** for the location filter, by chosen location. They are requested again only when the user refreshes "near me", picks another location, or a new day starts.
- **Filter state** shared by the Find list and the map, including the location filter, so switching between them keeps the same filters (`map-view`).

### Services

- **Store.** It wraps SwiftData so screens and rules never depend on it directly. It reads and writes restaurants, bowls and deleted-bowl records, and runs the sync cleanup when iCloud delivers changes. Keeping it behind a small interface limits the work if the milestone 1 sync test forces a move to Core Data (D5, Accepted risks).
- **Place service.** It wraps MapKit: look up by place ID; type-ahead suggestions and full search; walking and driving routes; a city's area. The test stand-in can return any result, including missing IDs, "not found", throttling and no connection (D2).
- **Lookup queue.** It owns all lookups and route requests (D6): a few requests at once, the screen in view first and back-off when throttled. Type-ahead search goes straight to the place service and skips the queue (`place-lookup`).
- **Place lookups.** It keeps the in-memory details (D1), queues every saved restaurant at launch and each later arrival, runs the 24-hour and new-day refresh, and passes each result to the "not found" rules and the stored-ID update.
- **Analytics.** It wraps TelemetryDeck. Each count is a fixed type that can only hold the allowed fields (`analytics`), so a name, place ID or note can't be sent by mistake.

### Sync cleanup

iCloud can deliver records in any order and can't enforce uniqueness, so a cleanup pass runs at launch, when the app comes back, and when iCloud finishes a download (A2). The decisions are rules, tested without iCloud. The store applies them in this order:

1. Remove starting bowls whose key is on the deleted list, and bowls whose ID is on it.
2. Merge copies of each starting bowl into the copy created first, which takes the most recently renamed copy's name and other fields, moving their restaurants.
3. Restaurants whose bowl is missing: if the bowl was merged, move them to the bowl with its starting key, or delete them if that key has since been deleted (Smrithi, Dec 13, 2026); if it was deleted, delete them; otherwise keep them hidden until the bowl arrives.
4. Merge restaurants that share a place ID into the one added first, which takes the fields of the most recently added or edited one. A restaurant still hidden because its bowl hasn't arrived waits out of the merge until it does (Smrithi, Dec 14, 2026).

Missing bowls are settled before duplicates are merged (Smrithi, Dec 14, 2026): restaurants in a deleted bowl are gone, and late arrivals for a merged copy are in their bowl, before any duplicate is compared. Reason: otherwise a newer duplicate in a deleted bowl could win the merge and then be deleted with its bowl, losing the older entry in a bowl the user kept. Not chosen: merging duplicates first (the order until Dec 14), with that case accepted as a rare risk.

Every device applies the same rules, so all devices end in the same state. A merge keeps the oldest copy, then the lowest ID (`storage-sync`, Smrithi, Dec 11, 2026), and carries the newest changes onto it (Smrithi, Dec 14, 2026). Reason: what decides which copy is kept never changes, so two devices that merge before syncing can't each keep the copy the other deletes; the oldest copy survives everywhere, and the user still sees the latest name, status and note. Not chosen: keeping the most recently renamed or edited copy (the rule until Dec 14, under which two devices could delete both copies, hiding a bowl's places or deleting a restaurant); recreating a starting bowl whose copies were all merged away (repairs bowls only, and loses a custom name); checking it in the 1.12 sync test (a timing race a hand test rarely hits).

### Main flows

- **Launch.** Open the store. On this device's first launch, create the six starting bowls at once, without waiting for iCloud. Run the sync cleanup. Queue a lookup for every saved restaurant, the screen in view first. Matchbooks, list rows and pins appear as lookups succeed.
- **Add a place.** Search, using type-ahead outside the queue. Block duplicates by place ID and alternate IDs. Ask the status question, then pick a bowl (suggested from Apple's category) and an optional note. Pick a palette entry with the color rule, then save. The new record syncs.
- **Find.** The feature model joins stored restaurants with in-memory details, then applies filters, search and the fixed sort. The list and the map read the same results and the same filter state.
- **A lookup result.** Success: keep the details in memory, clear "not found" days, and update the stored ID if Apple returns a new one. "Not found": remove any details in memory, so the place is hidden, and record today's day; on the third day, delete the restaurant. Throttling or no connection: the queue backs off or shows the retry message; nothing is counted.

### Open questions (architecture)

- [x] **A1. How do screens read stored data? Decided (Smrithi, Dec 11, 2026): through the store only.** Screens get data from their feature model, which asks the store; only the store uses SwiftData. Reason: the milestone 1 sync test checks SwiftData early, and if it fails, moving to Core Data changes only the store. Not chosen: SwiftData queries in screens (least code, but every screen would depend on SwiftData).
- [x] **A2. When does the sync cleanup run? Decided (Smrithi, Dec 11, 2026): at launch, when the app comes back, and when iCloud finishes a download.** Reason: that covers when most duplicates arrive, including a new phone's first download just after launch, so the user never sees a duplicate or deleted bowl that's about to be removed. Not chosen: launch and return only (duplicates could show until the next return); after each batch using SwiftData's change history (most work).
- [x] **A3. How does a restaurant point to its bowl? Decided (Smrithi, Dec 11, 2026): a link plus the bowl's ID as a plain field**, set together by the store. Reason: when a restaurant syncs before its bowl, iCloud can leave the link empty, and the "bowl missing" rule needs the ID to check the deleted list. Not chosen: a link only.
- [x] **A4. What does the deleted list record when a merge removes a starting-bowl copy? Decided (Smrithi, Dec 11, 2026): a deleted-bowl record marked as merged, with the copy's starting key;** late restaurants move to whichever bowl now has that key. Reason: starting bowls are already matched by key everywhere else, so it's the most reliable. Not chosen: pointing at the surviving bowl's ID (needs chains), or treating a merge as a deletion (loses restaurants and removes the surviving bowl).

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

### D2. Testing before code is committed — Decided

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

**Decided (Smrithi, Dec 8, 2026): testing practices.**
- At least one automated test per spec scenario.
- Mostly fast tests on app logic, run on the Mac before each commit; a few UI tests for the most important flows (adding a restaurant, changing status, filtering), run on GitHub Actions for each pull request.
- Place lookups and route requests replaced by a stand-in during tests, so tests need no network and can simulate missing IDs, "not found", throttling and no connection.
- Test frameworks (Smrithi, Dec 13, 2026): Swift Testing for fast tests and unit tests, XCTest for UI tests.
- iCloud sync checked by hand on two devices signed in to the same Apple ID before each release, including adding the same place on both, renaming a starting bowl, and signing out of iCloud and back in.

### D3. Telling "gone from Apple Maps" apart from a failed lookup — Decided (Smrithi, Dec 3, 2026)

**Chosen: Option C, strikes over time.** A restaurant is removed only after its lookup returns a definite "not found" on several separate days. Connection, throttling and server errors never count. Options D (batch check) and E (soft removal) were not chosen. Details (Smrithi, Dec 3, 2026): removal after "not found" on 3 separate days the app is used (calendar days in the phone's time zone, Smrithi, Dec 11, 2026); a successful lookup resets the count; while collecting "not found" days, a restaurant shows the same as one whose lookup hasn't returned yet (decided Dec 6, 2026: its matchbook is hidden until a lookup succeeds; see `matchbook-display`). The "not found" days are synced through iCloud and counted across all the user's devices (Smrithi, Dec 8, 2026; `storage-sync`). A "not found" that MapKit sends because the app is over Apple's request limit (code 4 with `MKErrorGEOError` -8) is throttling, not a definite "not found" (Smrithi, Dec 17, 2026; D6, "A busy 'not found' is throttling").

PRD Req 9: a restaurant whose place can no longer be found is removed without telling the user, so a wrong removal is permanent and silent. What makes this hard:
- MapKit has no "closed" status; a saved ID that stops resolving with "not found" may mean the place closed, but that is a developer's observation, not Apple documentation.
- "Not found" (MapKit error code 4) has been reported in situations unrelated to a place being gone, such as one test machine and certain search text.
- A place's ID can change; the old ID can appear in the place's alternate IDs, which is a changed ID, not a gone place.
- Over Apple's request limit, place-ID lookups come back as "not found" (code 4, with GEO error -8), not as a throttling error (check 2.7, Dec 17, 2026; D6).

| Option | Pros | Cons |
| --- | --- | --- |
| A. Remove on the first definite "not found"; network, throttling and server errors never count | Simplest; gone places disappear quickly | One spurious "not found" deletes a restaurant forever, with no notice |
| B. Retry in the same session: remove only if "not found" repeats after a few spaced retries | Filters momentary glitches; simple | Doesn't protect against an Apple-side problem lasting hours; extra lookups add throttling risk |
| C. Strikes over time: remove only after "not found" on several separate days | Very safe; a glitch rarely lasts days | Gone places linger for days; stores a small miss count and date (the app's own data, allowed under D1); needs a rule for what shows meanwhile |
| D. Batch check (add to any option): count a "not found" only when other lookups in the same batch succeeded | Shows the connection and MapKit were working at the time | Can't be used when the user has only one saved place, or all lookups fail |
| E. Soft removal (add to any option): hide the restaurant right away, keep it stored for a set time, restore it if the place resolves again, then delete | Reversible if the call was wrong | Hidden data stays in storage and iCloud for a while; more logic |

### D4. How "near" is measured for the location filter — Decided (Smrithi, Dec 6, 2026)

**Chosen: Option B, walking distance.** A restaurant matches "near" when Apple Maps' walking route from the chosen location is about 1 mile or less (`filtering-results`).

| Option | Pros | Cons |
| --- | --- | --- |
| A. Straight-line distance | Needs only each place's position, which the lookup already returns; instant; no extra requests | Ignores rivers, highways and street layout, so a place 1 mile away in a straight line can be a much longer walk |
| **B. Walking distance** (chosen) | Matches how city users get around and what "near" means to them | Needs a walking route request from the chosen location to each candidate restaurant; MapKit throttles frequent requests (limits undocumented); results wait on routes and recompute when the location changes |
| C. Driving or transit distance | Fits suburbs or longer trips | Same request cost as B; doesn't fit the city-first MVP |

**Consequences carried into other capabilities:**
- `place-lookup`: walking distance is never shorter than straight-line distance, so only restaurants within about 1 mile in a straight line need a route request; the rest can be ruled out from the looked-up position alone. The request queue, retries and throttling handling cover route requests too.
- `filtering-results`: results with a location filter wait on route requests as well as place lookups; the loading note covers both. What happens when no walking route exists is an open question there.
- Tests: route requests are replaced by a stand-in, the same as place lookups (D2).
- When no walking route exists, the driving route is used instead (Smrithi, Dec 6, 2026), so some restaurants need a second route request.
- A searched city uses its area instead of walking distance (Smrithi, Dec 6, 2026), so no route requests are needed in that case. Apple's search returns an approximate area for a place, not exact city limits, so restaurants near the edge may be in or out.

### D5. Storage technology for on-device data and iCloud sync — Decided (Smrithi, Dec 8, 2026)

**Chosen: Option A, SwiftData with CloudKit.** At launch size (about 20 users, hundreds of restaurants each at most), performance doesn't separate the options; the choice is less everyday code versus more help on sync edge cases.

| Option | Pros | Cons |
| --- | --- | --- |
| **A. SwiftData with CloudKit** (chosen) | Least code: the model is plain Swift classes and screens read data directly. iOS 18+ change history supports a duplicate-merge step. Easy in-memory store for tests. | Newer, with reported sync and query bugs; some queries can't be expressed (for example on enums). Little visibility into sync events; no Apple sample for merging duplicates. |
| B. Core Data with CloudKit | Mature and well documented; Apple's sample merges duplicates using change history; sync events and debug logging are exposed. | More setup (model editor, generated classes); less natural in SwiftUI. |
| C. Local store plus CloudKit directly (CKSyncEngine) | Naming each iCloud record by its place ID prevents most duplicates; full control over conflicts. | Most code; sync state, conflicts and account changes are the app's job. |

A and B use the same iCloud sync engine, so the rules below and the open questions in `storage-sync` apply to both.

**Consequences carried into other capabilities:**
- iCloud sync requires every stored field to have a default or be allowed to be empty, every link between records to be optional with an inverse, no unique fields, no "deny" delete rule, and no ordered links. Required fields (place ID, status, bowl; `restaurant-entries`) are enforced by the app, not the store. Status is stored as text so an unknown value doesn't crash an older app version. Bowl order on the home page is a stored number.
- Duplicates are merged by app code (`storage-sync`), using SwiftData change history; iOS 26 is the minimum (PRD Constraints; D9).
- Starting bowls store a fixed internal key and the time they were last renamed, so copies from different devices can be matched; the copy created first is kept and takes the latest rename (`storage-sync`, Smrithi, Dec 14, 2026).
- Deleted bowls are stored as one record per deleted bowl, not one shared list, so deletes made on two devices at about the same time both survive and the list needs no merge rule of its own (Smrithi, Dec 11, 2026; `storage-sync`).
- After the first App Store release the iCloud schema can only gain fields; no renames, removals or type changes. Each restaurant stores a one-bowl link (Smrithi, Dec 8, 2026); post-MVP multi-bowl is accepted as a larger rework.
- A user's restaurant can't change places (`restaurant-entries`), so a stored place ID never changes through user edits. The app updates it only when Apple issues a new ID for the same place (`place-lookup`, Smrithi, Dec 11, 2026).
- Tests use an in-memory store; sync is checked by hand on two devices before each release (D2), including signing out of iCloud.

**Milestone 1 gate — SwiftData passed (Smrithi, Dec 15, 2026).** The two-device checks (tasks 1.12 and 1.13) lost nothing: merges, the deleted-bowl rules and download events all worked on real devices. Signing out of iCloud, or turning iCloud off for the app, empties the app until the user signs back in; that is Apple's sync engine, which Core Data uses too, so moving to Core Data wouldn't change it. It changes what the PRD and the iCloud notice promise, which are open questions in `storage-sync`. Building continues on SwiftData. Not chosen: fixing or working around it before Milestone 2; moving to Core Data.

### D6. Pacing place lookups and route requests — Decided (Smrithi, Dec 8, 2026)

**Chosen: Option A, a few at a time with back-off.** Apple doesn't publish its request limits for place lookups or routes; a throttled request fails with a throttling error. All lookups and route requests share one queue, in the order set in `place-lookup` (on-screen first).
- A small fixed number of requests run at once.
- On a throttling error, the whole queue pauses, then resumes; each throttle in a row doubles the wait, up to a cap.
- Server errors are retried a few times later in the session. A "not found" isn't retried that day, since a day counts once (D3).
- The exact numbers are constants tuned on a device during the build.

| Option | Pros | Cons |
| --- | --- | --- |
| **A. A few at a time, back off when throttled** (chosen) | Fast for typical collections; recovers by itself | Numbers have to be tuned on a device |
| B. One at a time with a fixed gap | Simplest; least likely to be throttled | Hundreds of restaurants could take minutes to fill the home page |
| C. Send everything, retry what's throttled | Fastest when Apple allows it | Large collections almost always get throttled, which can be slower overall |

**Tuning (confirmed by Smrithi, Dec 8, 2026):**
- Starting values: 3 requests at once; throttle waits of 2, 4, 8 and 16 seconds, capped at 60; server errors retried twice. A per-minute budget was added on Dec 17, 2026 (below).
- Throttles from one burst count once: the wait doubles only when a request sent after the last pause is throttled (Smrithi, Dec 15, 2026).
- Any answer other than a throttle resets the wait, since it shows Apple wasn't throttling then (Smrithi, Dec 15, 2026; task 2.3 changes the queue, which reset only on a success). Not chosen: a fix round on 2.2 (one more check round); leaving it until the 2.7 tuning.
- "From a cold start" means a fresh app launch: close and reopen the app before each tuning run, and let its own launch lookups finish before starting (Smrithi, Dec 15, 2026). Each run already uses a new lookup queue; relaunching also clears anything MapKit keeps in the app's memory. Not chosen: back-to-back runs in the running app (later runs may look better than a real launch); starting a run at launch in code (a follow-up task, and it would compete with the app's own launch lookups).
- Each server-error retry waits 2 seconds and goes behind what's already waiting; other requests carry on meanwhile. The 2 seconds is tuned with the other numbers in 2.7 (Smrithi, Dec 15, 2026).
- The queue remembers a "not found" place ID only while the app runs; after a relaunch the same day it is asked once more, which still counts as one day (Smrithi, Dec 15, 2026).
- A debug-only screen on a real phone loads test collections of 50, 200 and 500 restaurants from a cold start. It records the time until every lookup finishes and how many throttling errors occurred, trying 1, 2, 3, 5 and 8 requests at once, on Wi-Fi and cellular, on two different days.
- The screen also records what Apple sent for each request that didn't succeed, how long requests took by outcome, and which "not found" IDs repeat, and it can ask the last run's "not found" IDs again, one a second (task 2.6c, Smrithi, Dec 16, 2026). Counts and times are per request to Apple, retries included and waits in the queue left out; the repeat count and the recheck use how each lookup ended (Smrithi, Dec 16, 2026).
- What check 2.7 found (Dec 16–17, 2026, iPhone on Wi-Fi, tasks.md 2.7 Check results): Apple lets the app make about 50 place requests in any 60 seconds. Past that, a place-ID lookup doesn't come back as a throttling error. It comes back as MapKit's "not found" (`placemarkNotFound`, code 4) with `MKErrorGEOError` -8, answered on the phone in a few milliseconds without reaching Apple. After a rest, a 200-place run got exactly 50 successes and 150 "not found"; asked again one a second, 100 of those 150 were found. Other developers report the same limit of 50 in 60 seconds for searches and routes, where it comes back as a throttling error (`loadingThrottled`, GEO error -3). Apple doesn't document -8.
- A busy "not found" is throttling (Smrithi, Dec 17, 2026): a "not found" carrying `MKErrorGEOError` -8 is read as throttling, so the queue backs off and no "not found" day is counted (D3). Reason: early users have few restaurants, so this simple rule is safe enough for the MVP. Later, both: also confirm a "not found" with a slow re-ask before it counts (place-lookup Open questions). Not chosen for now: confirming before counting on its own (no undocumented code to rely on, but more requests and logic).
- A per-minute budget (Smrithi, Dec 17, 2026): lookups and route requests together start at most a set number in any 60 seconds, below Apple's 50, leaving the rest for search, which goes straight to Apple (place-lookup "Search requests skip the lookup queue"). Starting value: 40 a minute, still 3 at once within it; the tuning screen gets a choice of budget (task 2.6e), and check 2.7 sets the number. Reason: the queue never runs into the limit, and searching while lookups run keeps working. Cost: a large collection takes minutes to look up at every launch, about 5 minutes for 200 restaurants at 40 a minute (place-lookup Open questions). Not chosen: burst then back off (the first 50 come back fast, but the app keeps hitting the limit, and search fails during each wait).
- Superseded by the per-minute budget (Dec 17, 2026): pick the highest number at once with no throttling errors at 200 restaurants, then step down one. With Apple's limit showing up as "not found", that number measured nothing. The Dec 15 run plan for check 2.7 went with it (all five numbers at 200 places, then 50 and 500 only at the number the 200s pointed to; Smrithi, Dec 15, 2026).
- After launch, anonymous counts of throttling errors and time to finish launch lookups (`analytics`) show whether to retune.

### D7. Analytics service — Decided (Smrithi, Dec 8, 2026)

**Chosen: Option A, TelemetryDeck.** Expected volume at launch is roughly 1,000–2,000 counts a month (about 20 users), so every option is free; the choice is about privacy and setup.

| Option | Pros | Cons |
| --- | --- | --- |
| **A. TelemetryDeck** (chosen) | Built for Apple platforms; collects no personally identifiable information, so the privacy label can say data is not linked to the user and not used for tracking; one small Swift package; app ID in code is harmless in the public repo | Simpler charts than PostHog; small company; free allowance for new accounts was cut to 50,000 events a month in July 2026 (still far above launch volume) |
| B. PostHog | 1,000,000 free events a month; stronger funnel and retention charts | More setup; default setup records more, so anonymity and the privacy label need care |
| C. Firebase (Google Analytics) | Free and powerful | Gives each install an ID by default; larger SDK slows builds; more privacy-label entries; config file in the public repo sets off secret-scanning alerts; sends usage data to Google, against PRD Objective 4 |
| D. App Store Connect only | Free; no SDK | No custom counts, so it can't measure the PRD's metrics |

**Consequences carried into other capabilities:**
- Counts go through a small interface so tests use a stand-in, the same as lookups (D2).
- If volume ever nears the free allowance, data past it isn't shown; at launch size this isn't a concern.

### D8. How agents help build — Decided (Smrithi, Dec 12, 2026)

**Chosen: both.** The rules that change the plan are set now; the detailed instructions for agents are written in Milestone 1, once the Xcode project exists (`tasks.md` 1.11).

- Each task in `tasks.md` is tagged **[agent]** or **[you]**. [you] tasks need Smrithi: checks on real devices signed in to her Apple ID, the stop-and-decide gate, and anything done in her Apple or App Store Connect accounts. An [agent] task can include a "You:" step for something only her accounts can do.

**Who builds and who tests (Smrithi, Dec 12, 2026):**

- One building team of agents does the [agent] tasks. Builders run their own tests to check the work generally runs, as the apply guidance in `openspec/config.yaml` requires: a task is complete only when all tests pass, and no code is committed unless they do.
- A separate testing agent, outside the building team, checks every pull request before Smrithi reviews it. Reason: standards stay high, and no one approves work that they or their own team built.
- The testing agent starts fresh. It gets its brief, the spec and the code change, never the builder's conversation, notes or pull request description, so nothing nudges it to help the builder or let something pass that shouldn't.
- The testing agent posts its results as a comment on the pull request: what it checked, what passed and what failed. That comment is the lasting record to come back to if a problem turns up later; when the same kind of problem keeps getting through, the testing standards in the agent instructions file are raised.
- One task, one pull request. A task is one numbered line in `tasks.md`, such as 2.2 (the lookup queue), not a whole milestone such as place lookups. A task too big to check in one review is split before it starts.
- Agents update the docs their work changes. Product decisions still follow the working rules in `openspec/config.yaml`: anything undecided becomes an open question for Smrithi, added to the Open questions section of the spec it affects, never an agent's call.
- The flow for each task: a builder opens a pull request into `main`, GitHub Actions passes, the testing agent checks it, then Smrithi reviews and merges. Builders push only their own task branches, never `main` (see below).

**The brief every agent gets (Smrithi, Dec 12, 2026).** Each agent task, building or testing, starts from a brief in this format:

- **Goal:** what is wanted, and why it matters.
- **Context:** who it's for, what already exists, and the files to read first.
- **Done looks like:** the exact output, its format and its size. For a build task, this points at the task's spec scenarios instead of restating them.
- **Avoid:** mistakes seen before, and things not wanted.
- **Check your work:** how to test it before showing it.

Before starting, the agent asks Smrithi up to five questions, only about what the brief and spec leave unclear; if nothing is unclear, it says so and starts. The testing agent's questions go to Smrithi, never to the builder.

The agent instructions file is part of the public repo, so it covers only the product: folder layout, build and test commands, the tags, the roles, the brief format and the pull-request flow.

**Where agents build and test — Decided (Smrithi, Dec 12, 2026): Mac builds, Actions checks.**

- Builders work in Claude Code on Smrithi's Mac, building and running tests with Xcode and the iOS simulator there.
- GitHub Actions runs the full suite on a standard macOS runner on every pull request into `main` (D2).
- The testing agent runs as Claude Code's GitHub Action on a standard macOS runner, after that test run passes. It starts on a new machine with its brief, the spec and the change; the builder's session and anything left uncommitted on the Mac never reach it, though commit messages and code comments come with the change. It posts its comment with the workflow's own GitHub permission, so it never needs push access. It signs in with a token from Smrithi's Claude plan, kept as a repo secret, and runs only on pull requests from branches in this repo, never from forks.
- Reason: the testing agent starts fresh by design rather than by care, and standard runners cost nothing on a public repo.

| Option | Pros | Cons |
| --- | --- | --- |
| **Mac builds, Actions checks** (chosen) | Builders get Xcode and the simulator; the testing agent gets a new machine every time and needs no push access; no cost | The Mac must be awake while builders work; a Claude token stored as a repo secret; each check takes several minutes on a small runner |
| All on the Mac (builder and testing agent as separate sessions) | Simplest setup; fastest reruns | A fresh start depends on care, since both share one machine and its files; the testing session is started by hand; the Mac needs GitHub write access to post the comment |
| All in GitHub Actions (builders as @claude on issues) | The Mac can be off | Every try-and-fix round waits on a CI run; the action pushes commits by default; no simulator to look at |

Confirmed in task 1.2: Claude Code's GitHub Action runs on the macOS xcode-27 runner (its examples use Linux).

**How task branches reach GitHub — Decided (Smrithi, Dec 12, 2026): agents push task branches only.**

- A builder pushes its own task branch and opens the pull request. It never pushes to `main`.
- A ruleset on `main` makes that hold: changes arrive only through a pull request whose required check passed, and no one bypasses it, Smrithi included, because the builders' GitHub token acts as her.
- Builders use a GitHub token limited to this repo, with only the permissions to push branches and open pull requests, and no Workflows permission (Smrithi, Dec 13, 2026): builders can't change the checks that judge their work, so Smrithi pushes the rare branch that edits a workflow (task 1.2 first). Not chosen: Workflows permission (no exceptions, but a builder could weaken the checks in its own pull request).
- Builders tick their own task in `tasks.md` in the same pull request.
- Small test-setup fixes can ride along with a task when the task needs them and the pull request calls them out (Smrithi, Dec 13, 2026). Not chosen: always a separate pull request (a blocked task would wait a full run for its own fix).
- **Build once, test twice** (Smrithi, Dec 13, 2026): the `test` job builds once and the testing agent reruns the tests on that build instead of rebuilding, to cut each round's wait (task 1.4). Smrithi pushes that branch with the workflow permission briefly on; nothing else changes for her.
- **Docs-only pull requests skip the suite** (Smrithi, Dec 13, 2026): when every changed file is under `docs/` or `openspec/` or ends in `.md`, the required `test` job reports success without building, since docs can't change the app. Any other file runs the full suite. Task 1.4; confirmed on pull request #8 (Dec 14, 2026), where `test` passed in 10 seconds. Not chosen: running the suite on everything (a 10-minute wait on each docs merge). From task 1.5 (Smrithi, Dec 14, 2026), a small job on GitHub's Linux runners decides whether a change is docs-only, and `test` asks for a Mac only when it isn't, so docs merges never wait for one of the scarce `xcode-27` Macs; GitHub counts a required job skipped by a condition as passed. `test` must still run if that small job fails, so a broken check can never let code through untested.
- **Re-run jobs GitHub never started** (Smrithi, Dec 14, 2026): GitHub's free `xcode-27` Macs are sometimes all busy, and GitHub cancels a job that waits about 15 minutes for one ("The job was not acquired by Runner of type hosted even after multiple attempts"); task 1.4's fix round lost that race twice. A small workflow re-runs such a job automatically, up to three times per run. It re-runs only jobs that never got a Mac, never failed tests or a "Changes needed" verdict, and skips runs cancelled because a newer commit was pushed. It has permission to re-run jobs and read runs, and never checks out or runs pull-request code. It rides along with task 1.5. Task 1.7 adds read access to pull requests and check annotations, which it also needs (Smrithi, Dec 14, 2026: merged 1.5 with `actions: write` only, since the testing agent couldn't confirm a token with those set to none can read them even on a public repo; both are reads of public data). Not chosen: a fix round on 1.5 (one more round before 1.6); it was meant for 1.6, but 1.6's builder started before the brief was merged; waiting for the first real cancellation to show whether it works. Reason: the wait happens either way; this saves Smrithi starting each retry by hand. Not chosen: its own task (one more review round before 1.5); on a docs branch (the testing agent would never review a workflow holding a new permission); checks on Smrithi's Mac as a self-hosted runner (pull-request code would run beside the Claude token on a machine that isn't fresh).
- Smrithi's own GitHub login has no workflow permission either (Smrithi, Dec 13, 2026). Task 1.2 found that a builder on her Mac could fall back to her login, and a pull request runs the workflow from its own branch, so a changed workflow could run with the Claude token before review. For the rare branch that changes a workflow: `gh auth refresh -h github.com -s workflow`, push, then `gh auth refresh -h github.com --remove-scopes workflow`. Not chosen: a testing-agent check on `.github/` changes (comes after the changed workflow has run); replacing her login with the builders' token (breaks pushing her other repos).
- The testing agent's workflow keeps `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB` on, which keeps the Claude token out of the commands it runs; don't remove it. It also runs the test suite in the foreground, since the action ends at the agent's first pause.
- The fast-tests script skips itself when not on macOS (Smrithi, Dec 13, 2026), so spec and doc commits made from Claude's Linux shell on the Mac aren't blocked by the pre-commit hook. Every pull request still runs the full suite in the required `test` check, so nothing reaches `main` untested. Not chosen: Smrithi committing those changes herself each time.
- Spec and doc changes go through pull requests too: on a `docs/...` branch that Smrithi pushes and merges. The tests run on them; the testing agent runs only on `task/...` branches.
- Reason: what matters is that `main` never holds untested work, and the ruleset guarantees that; a task branch being public before review is acceptable.
- Not chosen: Smrithi pushes every branch (a human check before anything is public, but one extra step per task and each pull request waits on her).

**Two builders at a time — Decided (Smrithi, Dec 15, 2026, at the Milestone 1 gate; against Claude's lean).** From Milestone 2, up to two builders work at once on tasks that don't depend on each other, each in its own copy of the repo (a git worktree: `~/Developer/strike-it` and `~/Developer/strike-it-b`), each starting its task branch from an up-to-date `origin/main`. Smrithi's reason: it still saves time, and with Macs scarce across all of GitHub, one more request barely changes the wait. Briefs say which tasks can run alongside which. A pull request only needs updating when `main` changed the same lines; ticks in `tasks.md` clash only on neighbouring lines. Not chosen: one at a time until Milestone 3 (Claude's lean: Milestone 2 is mostly a chain).

**Models — Decided (Smrithi, Dec 13, 2026): Sonnet builds, Opus tests.** Builders use Claude Sonnet and the testing agent uses Claude Opus (5.5 at the time). Reason: start there and adjust; the stronger model sits where a miss is costly. After Milestone 1, count pull requests the testing agent sent back and anything it missed that reached Smrithi's review; if Sonnet's work on [independent tests] tasks keeps coming back, move those tasks to Opus builders. Not chosen for now: Opus builders on the riskiest tasks; Opus everywhere. Reviewed at the Milestone 1 gate (Smrithi, Dec 15, 2026): kept. All six [independent tests] tasks (1.5 to 1.9 and 1.7b) passed the testing agent's first review; work came back four times, all on 1.2 to 1.4; the real problems found came from gaps in the spec, which Opus builders wouldn't have prevented; and Sonnet uses less of Smrithi's Claude plan.

**Task 1.1's pull request — Decided (Smrithi, Dec 13, 2026): a one-off local tester.** GitHub Actions, the testing workflow, the ruleset and the builders' token only arrive in task 1.2. For 1.1 only, Smrithi pushes the branch, and the testing agent runs once as a new Claude Code session on Opus in a separate clone of the repo with no builder files, posting its comment as usual. From 1.2 on, GitHub Actions runs it. Reason: every pull request is checked, the first included. Not chosen: Smrithi reviews 1.1 alone.

**Where briefs live — Decided (Smrithi, Dec 13, 2026): in the repo,** one file per task in `docs/briefs/` (for example `1.1.md`) plus `testing-agent.md`. Reason: the testing agent in GitHub Actions can only read its brief from the repo, and a builder starts from a file instead of a pasted brief. Briefs cover only the product, since the repo is public. Not chosen: kept outside the repo and pasted in.

**Still open:**

- Which tool builders use: Claude Code in Terminal or Xcode's built-in Claude Agent (Xcode 26.3 or later). Doesn't block; decide in task 1.1.
- Where iOS 26, the minimum, gets tested. GitHub Actions' xcode-27 runner has only iOS 27 simulators (task 1.2); the Mac has an iOS 26.5 simulator. Doesn't block; decide before Milestone 7 (TestFlight).

**How the testing agent checks a pull request — Decided (Smrithi, Dec 12, 2026): both, scaled by risk.** Tasks that get independent tests are tagged [independent tests] in `tasks.md`. Reason: many screens are standard and well understood, so independent tests go only where a misread spec is risky, which saves usage and build time.

**Where the testing agent's own tests go — Decided (Smrithi, Dec 13, 2026): in its comment.** On [independent tests] tasks, the testing agent pastes the test files it wrote into a collapsed section at the end of its verdict comment; nothing is committed. A test of its that catches a real failure is added to the branch by the builder in the fix round. Reason: saves time (no workflow change, no extra testing round) and keeps a history with the pull request. Not chosen: a download on the run page (GitHub deletes it after 90 days at most, and it needs a workflow change); added to the branch after "Passes" (one more testing round per task, and two sets of tests to keep up).

| Option | Pros | Cons |
| --- | --- | --- |
| Review and rerun: reads the change, reruns the builder's tests, and checks that each of the task's spec scenarios has a test that really checks it | Fastest and cheapest | Shares the builder's blind spots: if the builder misread the spec, its tests and code agree with each other and still pass |
| Independent tests: writes its own tests from the task's spec scenarios before reading the builder's code or tests, then runs both | A true second reading of the spec; catches misread requirements | Slower and costlier; two sets of tests for the same scenarios to keep up |
| **Both, scaled by risk** (chosen): review and rerun on every pull request, plus independent tests where a mistake loses data or breaks a key flow (sync cleanup, "not found" removal, the duplicate check, the color rule, what an analytics count may carry, and D2's three key UI flows) | Most care where a bug would silently delete a user's places | Someone decides which tasks count as risky; they could be tagged in `tasks.md` |

How the build was split between now and later:

| Option | Pros | Cons |
| --- | --- | --- |
| Now, in the spec | The plan shows who does what before building starts | Folder names and commands would be guesses until the project exists |
| Later, at the start of building | Instructions describe real folders and commands, so nothing goes stale | Who does what is decided mid-build, and `tasks.md` never shows it |
| **Both** (chosen) | Who does what is in the plan now; the practical instructions are written against the real project | Two places to keep in step: D8 here and the instructions file |

### D9. App identity, devices and the Xcode project — Decided (Smrithi, Dec 13, 2026)

- **Bundle ID:** `smrithiba.strikeit`. **iCloud container:** `iCloud.smrithiba.strikeit`, created Dec 13, 2026. Apple never lets a container be deleted or renamed, and a bundle ID can't change after the first upload to App Store Connect, so both are permanent.
- All lowercase, because Apple's documentation disagrees on whether bundle IDs are case sensitive, and case mismatches cause signing errors. Not chosen: `SmrithiBa.StrikeIt` (mixed case); `com.smrithiba.strikeit` (Claude's lean, the usual convention; the `com.` prefix is optional).
- **Devices: iPhone only.** iPad support can be added in a later update, but an update can never remove a device family once shipped, so starting universal would be permanent. The app still runs on iPads in iPhone mode. Not chosen: iPhone and iPad.
- **The project** (`strikeit/`) was created by Smrithi from Xcode's SwiftUI template with SwiftData and Host in CloudKit, then given her team and the container. It uses Xcode 27's project format, so GitHub Actions uses the xcode-27 runner (confirmed in task 1.2). Product name: StrikeIt.
- **Names** (Smrithi, Dec 13, 2026): "Strike It" on the home screen; "Strike It: Restaurant Tracker" on the App Store, where the longer name helps it stand out.
- **Minimum iOS 26** (Smrithi, Dec 13, 2026; changed from iOS 18). iOS 26 and 27 run on the same iPhones (iPhone 11 and later, SE 2nd generation and later); iOS 18 only adds the 2018 iPhones XS, XS Max and XR. Most people on iOS 18 can update but haven't. iOS 26 is a version the Mac's simulator can test, and a minimum can be lowered later but raising one strands existing users. The project was raised from iOS 18.0 to 26.0 in task 1.3. Not chosen: keeping iOS 18 with manual iOS 18 simulator runs at milestone gates; keeping iOS 18 with an iOS 18 download on every GitHub Actions run.
- **Swift 6 language mode** in every target (Smrithi, Dec 13, 2026). The compiler refuses code where two parts of the app could change the same data at once, which matters for the lookup queue and sync cleanup running beside the screens; switching was free with no code yet, and would mean fixing every file later. Not chosen: Swift 5 mode (the template's default).

## Risks / Trade-offs

- [MapKit throttling during launch lookups] → Paced queue with back-off (D6).
- [SwiftData sync bugs or limits found during build] → Check SwiftData's sync on the current iOS before building; keeping storage behind a small interface would contain a move to Core Data (not decided).
- [Walking route requests for the location filter add to MapKit throttling] → Only restaurants within about 1 mile in a straight line need a route (D4); mitigation designed in `place-lookup`.

## Accepted risks and early checks

Each risk Smrithi accepted gets a check, placed in the first build milestone where it can run, so problems surface early instead of late (Smrithi, Dec 8, 2026). `tasks.md` turns each row into a task in that milestone, and a milestone isn't done until its checks have run and the results are noted. Checks that need a month of real use run in Milestone 8, First TestFlight month, so Milestone 7 closes when TestFlight ships (Smrithi, Dec 12, 2026: nothing sits half done, and it's clearer what's next).

| Accepted risk | Decision | Early check | Milestone |
| --- | --- | --- | --- |
| SwiftData sync bugs or limits | D5 | A spike on two real devices on one Apple ID: add restaurants on both, add the same place on each, rename a starting bowl, set up a second device from scratch, and sign out of iCloud and back in. Confirm data syncs, duplicates and starting bowls merge as `storage-sync` says, and nothing is lost on sign-out. If it fails, stop and decide between fixing, working around, or moving to Core Data before building more. | 1 |
| "Not found" days shared through iCloud can drop a day or undo a reset | `storage-sync`, D3 | With the stand-in for Apple Maps, record "not found" on two devices at about the same time and confirm the count never removes a restaurant early. | 2 |
| Lookup pacing numbers are guesses | D6 | The debug tuning screen with the per-minute budget (task 2.6e): 200 and 500 restaurants at the budget, with no throttling errors and no "not found"; Wi-Fi and cellular, two days (task 2.7). | 2 |
| Reading "not found" with GEO error -8 as throttling relies on a code Apple doesn't document (Smrithi, Dec 17, 2026). If Apple changes it, busy answers could count toward removal again; if a closed place also carries -8, it is never removed (the safe way to be wrong) | D3, D6 | In check 2.7, no run at the budget shows a "not found", and an over-the-limit run still shows -8. Later: confirm a "not found" with a slow re-ask before it counts (place-lookup Open questions). | 2 |
| The tuning screen's run time and number of requests at once have no tests, so a change that broke either would pass the suite (Smrithi, Dec 15, 2026: task 2.6 was merged with the testing agent's "Changes needed" for these two gaps; the code is debug-only and judged correct; not chosen: a follow-up task 2.6b adding the tests) | D6, task 2.6 | At the start of 2.7: a 200-place run at 1 at once takes clearly longer than one at 8, and no run shows 0 seconds. If either fails, fix it before tuning. | 2 |
| After the no-connection message closes, the app's main window may not get keyboard focus back (task 2.5's testing agent; its own window takes focus) | `place-lookup` | Once a screen with a text field exists (task 3.2's add flow), close the message and check typing works straight away. | 3 |
| Apple's city area is approximate | D4 | Filter by three real cities and compare edge restaurants with what a person would call "in the city". | 5 |
| Hiding restaurants until loaded can look like data loss | `matchbook-display` | Count hidden and found-again restaurants (`analytics`) and review them in the first TestFlight month. | 8 (counts sent from 7) |
| A deleted starting bowl can show briefly on a new device until sync arrives | `storage-sync` | In the two-device spike: delete drinks on one device, set up the other from scratch, and note how long drinks shows before it's removed. Also add a restaurant to it during that window and confirm it's deleted with the bowl (accepted as rare). | 1 |
| Search-as-you-type requests share Apple's throttling with place lookups | `place-lookup` | During the debug tuning runs, type searches in Find while 500 restaurants are being looked up, and note whether throttling or lookup time gets worse. | 5 |
| Multi-bowl later means a larger rework | `storage-sync` | None; accepted. Revisit only if multi-bowl moves into a release plan. | n/a |
| A Claude token kept as a secret in a public repo | D8 | In task 1.2, confirm the testing workflow skips pull requests from forks and never prints the token in its logs. | 1 |
| Task branches are public before Smrithi reviews them | D8 | In task 1.2, confirm a direct push to `main` with the builders' token is refused, and that a pull request can't merge before its required check passes. | 1 |
| Code on a `task/...` branch could reach the Claude token on the testing agent's runner, since the agent reruns that code (Smrithi, Dec 13, 2026; not chosen: splitting the jobs so the agent never runs code, which removes its independent tests; a capped API key, which costs per use) | D8 | The testing agent flags any code that reads environment variables or files outside the project, or makes network calls the specs don't call for; Smrithi replaces the token when flagged code could reach it: code that reads the environment broadly, reads files outside the project, or sends data anywhere (refined by Smrithi, Dec 13, 2026, after a flag on two named simulator settings). At the Milestone 1 gate, confirm no flags were missed. | 1 |
| UI tests launch with an in-memory store, so a launch that hangs while opening the iCloud store wouldn't be caught automatically (Smrithi, Dec 13, 2026: saves 35-minute CI rounds, and GitHub's unsigned build isn't a fair test of iCloud; not chosen: capturing the runner's app logs to find the cause first) | `storage-sync` | In task 1.12, close and reopen the app several times on each phone, once with iCloud signed out, and watch for a slow or stuck launch. | 1 |
| GitHub's free `xcode-27` Macs are sometimes unavailable, so a check can wait an hour or more (Smrithi, Dec 14, 2026: automatic re-runs instead of a self-hosted runner) | D8 | At the Milestone 1 gate (1.14), count runs re-run for lack of a Mac and the longest wait for one. If a task waited more than an hour, revisit the runner choice. At the Milestone 1 gate (Smrithi, Dec 15, 2026): task 1.4's fix round waited about 2 hours (Dec 14, before the automatic re-run), and the longest wait since was 10 minutes; GitHub's free Macs kept (not chosen: checks on Smrithi's Mac, which breaks D8's fresh machine; overnight runs, which delay every review). Recheck the waits at the end of Milestone 2. | 1, 2 |
| A run cancelled by hand after the docs-only check but before `test` starts leaves `test` skipped, which GitHub counts as passed, on code that never ran (Smrithi, Dec 14, 2026: only a manual cancel opens this window; not chosen: making `test` run even when cancelled, which would spend a scarce Mac on commits a newer push replaced). Smrithi's rule: never merge a pull request whose run she cancelled; re-run it first. | D8 | At the Milestone 1 gate (1.14), confirm no merged pull request had a cancelled run on its last commit. | 1 |
| TelemetryDeck's free allowance could shrink again | D7 | Check monthly event volume against the allowance after the first TestFlight month. | 8 |

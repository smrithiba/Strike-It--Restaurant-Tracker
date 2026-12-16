# Tasks

## How to read this plan

- Each milestone ends in something that runs on a real iPhone.
- Every task includes automated tests for the spec scenarios it implements: at least one per scenario, mostly fast tests on the rules, run on the Mac before each commit (design.md D2). Requirement names in quotes are from the specs in this change.
- A milestone is done only when all its tasks are ticked, its checks have run, and their results are written under "Check results" in that milestone (design.md, Accepted risks and early checks).
- "Design needed" lists screens not yet drawn on the design canvas (as of Dec 12, 2026). A task that needs one waits for it; the logic underneath can be built and tested first.
- "Waiting on" lists open questions that a task can't finish without. Open questions live at the end of each spec, so an agent sees the ones for its task in the specs it reads; an agent adds any new question there instead of deciding it.
- Each task is tagged [agent] or [you] (design.md D8). Agent work comes back as a pull request; GitHub Actions must pass and a separate testing agent must check it before Smrithi reviews and merges. "You:" marks a step inside an agent task that only Smrithi's accounts can do.
- [independent tests] marks a task where the testing agent also writes its own tests from the spec scenarios before reading the builder's code, because a misread spec there would lose data or break a key flow (D8). On every other agent task, the testing agent reviews the change and reruns the tests.

## 1. Storage and the two-device sync spike

Runs on a device: a debug build on two iPhones signed in to one Apple ID, showing bowls and restaurants as plain lists while they sync.
Design needed: none (debug screens only).
Gate: if the spike (1.12, 1.13) fails, stop and decide before starting Milestone 2 (1.14).

- [x] 1.1 [agent] Finish the Xcode project in `strikeit/` (design.md D9). Done by Smrithi on Dec 13, 2026: created it from Xcode's template with SwiftData and Host in CloudKit, set the team, created the container `iCloud.smrithiba.strikeit`. The agent: set the minimum to iOS 18.0 and iPhone only in every target; remove the template's sample model and its use in the screen (A1); set up the four layers in design.md's Architecture overview (screens, feature models, rules, services), with rules in a package using Foundation only so their tests run in seconds; add one passing placeholder test per test target; commit the project.
- [x] 1.2 [agent] Set up testing (D2): fast tests run before each commit, added to the local pre-commit hook without replacing what it already does; GitHub Actions runs the full suite, UI tests included, on every pull request into `main`, and a pull request merges only when it passes. Add the testing agent's workflow (D8): Claude Code's GitHub Action on a macOS runner, run after the test run passes, only for pull requests from `task/...` branches in this repo. Set the home-screen name to "Strike It" (D9). You: add a ruleset on `main` (pull requests only, that check required, no bypass, no force-push or deletion), add your Claude token as a repo secret, and make a GitHub token limited to this repo, without Workflows permission, for builders to push task branches and open pull requests.
- [x] 1.3 [agent] First set the minimum to iOS 26.0 in every target (D9), and make `scripts/fast-tests.sh` skip itself when not on macOS (D8). Build the store service behind a small interface (A1) on SwiftData with CloudKit (D5), with an in-memory stand-in for tests. Store the restaurant, bowl and deleted-bowl records with the fields in design.md "What is stored": every field defaulted or optional, links optional with inverses, status as text, bowl order as a number, and a restaurant's bowl link and bowl ID set together (A3). Specs: storage-sync "Stored on the phone, synced through private iCloud", "One bowl stored per restaurant", "A restaurant also stores its bowl's ID"; restaurant-entries "What is stored for each restaurant".
- [x] 1.4 [agent] Keep phone-only values out of sync (whether the iCloud notice was dismissed; whether this device created the starting bowls). Create the six starting bowls with their fixed keys on this device's first launch, without waiting for iCloud, and never again on this device. Specs: bowls "Starting bowls"; storage-sync "Phone only when iCloud is unavailable". Ride-alongs: build once, test twice in the workflow (D8); docs-only pull requests skip the suite (D8); the store's test-only members in `#if DEBUG`.
- [x] 1.5 [agent] [independent tests] Write the deleted-bowl rules as plain Swift: remove deleted bowls (starting bowls by key, others by ID), and settle restaurants whose bowl is missing (follow a merge, delete with a deleted bowl, otherwise stay hidden). Specs: storage-sync "Deleted starting bowls stay deleted", "Restaurants whose bowl is missing", "Merged copies are recorded as merged" (following a merge), "Merged into a bowl that was later deleted". Ride-alongs: re-run jobs GitHub cancels for lack of a Mac (D8); decide docs-only on a Linux runner, so docs-only changes never wait for a Mac (D8).
- [x] 1.6 [agent] [independent tests] Write the starting-bowl merge rule as plain Swift: merge copies into the most recently renamed one and move their restaurants, break ties by oldest copy then lowest ID, and record removed copies as merged. Specs: storage-sync "Merge duplicate starting bowls", "Breaking ties in merges", "Merged copies are recorded as merged".
- [x] 1.7 [agent] [independent tests] Write the duplicate-restaurant merge rule as plain Swift (keep the entry added first for a place ID, ties by lowest ID, carrying over the most recently edited entry's fields), change 1.6's bowl merge the same way (keep the copy created first, carrying over the most recently renamed copy's fields), then run all the cleanup rules in the order in design.md "Sync cleanup" and apply them. Specs: storage-sync "Merge duplicate restaurants created by sync", "Merge duplicate starting bowls", "Breaking ties in merges". Ride-along: the re-run workflow also reads pull requests and check annotations (D8).
- [x] 1.7b [agent] [independent tests] Leave restaurants hidden because their bowl hasn't arrived out of the duplicate merge until it does. Spec: storage-sync "Hidden restaurants wait to be merged".
- [x] 1.8 [agent] [independent tests] Run the cleanup at launch, when the app comes back from the background, and when iCloud finishes a download (A2). Spec: storage-sync "Cleanup soon after a download".
- [x] 1.9 [agent] [independent tests] Deleting a bowl writes one deleted-bowl record (with its starting key, if any) and deletes its restaurants (data only; the screens come in Milestone 4). Specs: bowls "Delete a bowl with a warning" (deletion part); storage-sync "Restaurants whose bowl is missing".
- [x] 1.10 [agent] Build a debug screen (debug builds only): list bowls and restaurants; add, rename and delete bowls; add a restaurant by typing a place ID with a status and bowl; show sync and cleanup events with times.
- [x] 1.11 [agent] Write the agent instructions file (D8) once the project exists: folder layout, build and test commands, the [agent] and [you] tags, the building and testing roles, the brief format, and the pull-request flow. Product content only, since the repo is public.
- [x] 1.12 [you] Check, SwiftData sync (D5): on two iPhones signed in to one Apple ID, add restaurants on both, add the same place on each, rename a starting bowl on one, set up one device from scratch (delete and reinstall), and sign out of iCloud and back in. Confirm data syncs, duplicates and starting bowls merge as storage-sync says, and nothing is lost on sign-out. Also confirm the app can tell when an iCloud download starts and finishes (needed for the cleanup in A2 and the new-device note), that a cleanup right after a download sees the downloaded changes (for example a rename made on the other phone), and note any download that ends in an error and whether duplicates stayed on screen until the next launch (storage-sync "Cleanup soon after a download"). Also note whether sync works with iCloud Drive turned off (storage-sync open question on the notice's steps). Note anything that bears on the storage-sync open questions about iCloud becoming available later and signing out or switching Apple IDs. Also close and reopen the app several times on each phone, once with iCloud signed out, and note any slow or stuck launch (Accepted risks).
- [x] 1.13 [you] Check, deleted starting bowl on a new device (storage-sync): delete drinks on one device, set up the other from scratch, and note how long drinks shows before it's removed. Add a restaurant to it during that window and confirm it's deleted with the bowl.
- [x] 1.14 [you] Gate: write the results of 1.12 and 1.13 below. Also revisit whether more than one builder can work at once (D8); count runs re-run for lack of a Mac and the longest wait for one, and revisit the runner choice if any task waited over an hour (Accepted risks); and confirm no merged pull request had a cancelled run on its last commit (Accepted risks). If either failed, stop and decide with Smrithi between fixing, working around, or moving to Core Data, and record the decision in design.md D5 before any Milestone 2 work.

Check results (task 1.2, Dec 13, 2026; 1.12 to 1.14, Dec 15, 2026):
- Task branches public before review (D8): a direct push to `main` with the builders' token was refused (GH013: changes must go through a pull request; the `test` check is required). The ruleset "Protect main" is active with an empty bypass list.
- Claude token as a repo secret (D8): the testing agent's job runs only for `task/...` branches from this repo (its `if` condition, confirmed by the testing agent); the token shows masked in logs. One flag so far (two named simulator settings), judged unable to reach the token.
- GitHub Actions needs Xcode 27 (D9): the free standard `xcode-27` runner works; it has only iOS 27 simulators. A pull request's test job takes about 8 minutes; the testing agent about 9.
- How 1.12 and 1.13 ran: an iPhone and an iPad (iPadOS 27.3) on one Apple ID, debug builds from Xcode; the iPad stood in for a second iPhone (no cable for it) and runs the app in iPhone mode. The app stays iPhone only (D9). Task 7.7 repeats the core checks on two devices with the TestFlight build.
- SwiftData sync (D5), 1.12: passed. Restaurants added on each device reached the other. The same place added on both while one was offline ended as one entry: the one added first, with the newest status and edited time (storage-sync "Merge duplicate restaurants created by sync"). A starting bowl renamed on one device ("sweets", "coffee") reached the other. A device set up from scratch showed six bowls, then about 2 seconds after launch its download finished and the cleanup merged its six new starting-bowl copies into the originals, keeping the renames, with every place back.
- Download events (A2, 1.8): the app can tell when an iCloud download starts and finishes; each finished download was followed by a cleanup in the same second, which saw the downloaded records. No download ended in an error.
- Sync with iCloud Drive turned off: works.
- Signing out of iCloud (on the iPad): the app showed no bowls and no places. This is Apple's design: SwiftData's iCloud sync wipes the device's copy when the user signs out or turns iCloud off for the app, and downloads it again on sign-in to the same account. Signing back in brought everything back within seconds. A bowl and a place added while signed out stayed and, on signing back in, synced to the other device. Not tested: switching to a different Apple ID. Changes not yet synced when the user signs out are lost, by Apple's design. While signed out, the app had no starting bowls, since this device had already made them once (task 1.4). Both raise open questions in storage-sync.
- Launches (Accepted risks): smooth on both devices, signed in and signed out, over several closes and reopens. The one stuck launch was Xcode's debugger never finishing its connection to the iPad (a frozen process, no output from the app); after a restart the app opened normally, and the iPad was then run with "Debug executable" off.
- Deleted starting bowl on a new device, 1.13: passed. Drinks deleted on the iPhone; the iPad, reinstalled while signed out of iCloud, made a fresh drinks bowl and a place in it. On signing in, its download finished at 6:23:15 PM, 16 seconds after it came back from Settings, and the same cleanup removed drinks, deleted the place with it and merged the other five new copies. Neither appeared on the iPhone. Run signed out rather than offline because a debug build that's just been reinstalled can't open offline (iOS checks the developer signature online).
- Gate, 1.14 (Smrithi, Dec 15, 2026): passed; Milestone 2 can start.
  - SwiftData stays (design.md D5): nothing was lost. The sign-out behaviour is Apple's sync engine, which Core Data uses too; what it changes in the PRD is open questions in storage-sync.
  - Two builders at a time from Milestone 2, each in its own worktree (D8).
  - Sonnet builders and the Opus testing agent kept (D8). The testing agent sent work back four times, all on 1.2 to 1.4; tasks 1.5 to 1.11 and 1.7b passed its first review. Its questions found three real gaps: the re-run workflow's permissions, the two-device merge race and the hidden-restaurant merge (1.7b). Real problems, little noise.
  - Claude token (Accepted risks): one flag, in task 1.2, judged unable to reach the token; none since. No flags missed.
  - Waiting for a Mac (Accepted risks): GitHub's free Macs kept; see that row.
  - Cancelled runs (Accepted risks): no pull request merged since Dec 14 had a cancelled run on its last commit.

## 2. Place lookups

Runs on a device: the debug list fills in real names, categories and positions from stored place IDs; the debug tuning screen runs.
Design needed: none. The no-connection message is a plain system message until the no-connection state is drawn (Milestone 7).

- [x] 2.1 [agent] Build the place service around MapKit behind an interface: look up by place ID (returning the current ID and alternate IDs), type-ahead suggestions and full search, walking and driving routes, and a searched city's area. Its test stand-in can return any result, including no place ID, "not found", throttling, server errors and no connection (D2).
- [x] 2.2 [agent] Build the lookup queue (D6): every lookup and route request goes through it; 3 at a time to start; on throttling the whole queue waits 2, 4, 8, then 16 seconds, capped at 60; server errors retried twice; a "not found" isn't retried that day; the screen in view moves to the front. Type-ahead search goes straight to the place service. Specs: place-lookup "Lookups start at launch, on-screen first", "Recover from throttling without the user", "Search requests skip the lookup queue".
- [ ] 2.3 [agent] Queue a lookup for every saved restaurant at launch; keep details in memory only; look every place up again after 24 hours in the background or on a new calendar day, each place keeping its details until its new lookup answers; send each result through the "not found" rules (2.4); show looked-up details and each lookup's outcome in the debug list. Also: any answer other than a throttle resets the queue's wait (D6), and offline tests for how MapKit's answers are read. Specs: place-lookup "Look up places by stored place ID", "Every saved place is looked up", "Lookups start at launch, on-screen first", "Details refresh after a long break", "Places keep showing during a refresh"; matchbook-display "Matchbook appears only after its place is looked up" (which places can show; no screen yet).
- [x] 2.4 [agent] [independent tests] Write lookup outcomes as rules (D3): a success clears "not found" days and stores Apple's new ID if it returns one, without changing last-edited; a definite "not found" records today's calendar day once; the third separate day deletes the restaurant with no notice; no other error counts. Specs: place-lookup "Keep the stored place ID current", "Only a definite "not found" counts toward removal", "A day the app is used"; restaurant-entries "Remove restaurants whose place no longer exists"; storage-sync ""Not found" days shared through iCloud".
- [ ] 2.5 [agent] With no connection, show a simple error with a retry; retry looks up only what hasn't loaded. Spec: place-lookup "No connection".
- [ ] 2.6 [agent] Build the debug tuning screen (D6): load test collections of 50, 200 and 500 restaurants from a cold start and record the time until every lookup finishes and the number of throttling errors, at 1, 2, 3, 5 and 8 requests at once. Add a debug switch that makes chosen restaurants return "not found" on a real device, for 2.8.
- [ ] 2.7 [you] Check, lookup pacing (D6): run the tuning screen on Wi-Fi and on cellular, on two different days. Pick the highest number with no throttling errors at 200 restaurants, step down one for margin, set it in code, and note the numbers. Also note how MapKit reports having no connection (Airplane Mode, Wi-Fi off, a timeout): which lookups come back "no connection" and which as another failure or a server error (task 2.1's testing agent).
- [ ] 2.8 [you] Check, "not found" days shared through iCloud (storage-sync, D3): with the debug switch, record "not found" on two devices at about the same time and confirm the count never removes a restaurant early.

Check results: not run yet.

## 3. Add a place and the Bowls home

Runs on a device: the real Bowls tab. Add a real place through Add a place and watch its bowl fill: the app's core loop, timed against the one-minute goal.
Design needed: none. All four Milestone 3 screens are drawn and decided (design decision log, Dec 12, 2026).
Waiting on: restaurant-entries open question on the after-save behavior.

- [ ] 3.1 [agent] Build the Bowls home: bowls two to a shelf in their stored order, the six starting vessels, the plain bowl in its color for bowls the user makes, fill levels that count only restaurants showing, and decorative matchbooks; the first-launch caption; and the new-device download note. The order itself is a bowls open question. Specs: bowls "Starting bowls", "A vessel per bowl", "Vessels for user-created bowls", "Fill levels", "Drawn matchbooks are decoration", "Fill level counts only shown restaurants", "First-launch caption"; storage-sync "New-device download note".
- [ ] 3.2 [agent] [independent tests] Build Add a place search: Apple Maps type-ahead with "Searching Apple Maps…" and the nothing-found message after a short pause, results with no place ID hidden, already-logged places shown as "Already added / in <bowl>" (place ID and alternate IDs), each chain location its own entry, no manual entry. Specs: restaurant-entries "Add only by place search", "Add search shows its progress", "Hide results without an Apple place ID", "Block duplicate entries".
- [ ] 3.3 [agent] Build Have you been?: one tap sets the status and moves on. Specs: restaurant-entries "Save starts with the status question", "Exactly one status", "No ratings or rankings".
- [ ] 3.4 [agent] Build Which bowl?: the pre-picked bowl on a clear category match, any bowl selectable, an optional note of up to 25 words, required fields enforced by the app, and saving with added and last-edited times. Specs: restaurant-entries "Suggest a bowl only on a clear category match", "Suggested bowl is pre-selected", "Required and optional fields", "Exactly one bowl", "Optional short note", "Added and last-edited times".
- [ ] 3.5 [agent] [independent tests] Pick and store the matchbook color on save: the palette entry used least in the bowl, skipping the bowl's own color, ties to the earliest entry. Specs: matchbook-display "Matchbook color is a palette entry", "Picking a matchbook's color".
- [ ] 3.6 [agent] Build the New bowl sheet, opened from the New bowl button on Bowls and the New bowl pill in Which bowl?: the bowl shown in its next plain-bowl color, the name rules, and the new bowl picked with the status and note kept. Specs: bowls "Add and rename bowls" (adding), "Make a bowl from Bowls or the add flow", "Bowl names", "Vessels for user-created bowls".
- [ ] 3.7 [agent] Show the iCloud notice each time data switches to phone-only, on first launch or a later launch after iCloud is turned off, once per switch. Specs: storage-sync "iCloud notice when places become phone-only", "iCloud notice explains how to turn it on".
- [ ] 3.8 [agent] Build what happens right after saving, once the after-save open question is answered.
- [ ] 3.9 [agent] [independent tests] UI test for adding a restaurant (one of D2's key flows), timing the whole add from tapping add to saving. Spec: restaurant-entries "Log in under a minute".

## 4. Restaurant detail and inside a bowl

Runs on a device: the whole Bowls tab. Open a bowl, open a matchbook, change its status, edit its note, move it, delete it; rename and delete bowls.
Design needed: edit or add a note; move to another bowl; delete a restaurant (copy is set). Still open on the design side: where you land after adding from inside a bowl.

- [ ] 4.1 [agent] Build inside a bowl: the vessel and name, matchbooks two to a row newest added first, hidden until looked up with the loading note, and the empty-bowl message. Specs: bowls "Bowl contents newest first"; matchbook-display "Matchbook appears only after its place is looked up", "Loading note and empty-bowl message", "Matchbook face".
- [ ] 4.2 [agent] Build the bowl's ••• menu: Rename bowl (same name rules as a new bowl), and Delete bowl with the warning. Specs: bowls "Rename and delete from inside a bowl", "Add and rename bowls" (renaming), "Bowl names", "Delete a bowl with a warning".
- [ ] 4.3 [agent] Build the match filter inside a bowl: list rows once a filter is on, Clear, the no-matches message, filters that start fresh. The location bubble joins in Milestone 5. Specs: filtering-results "Filter inside a bowl", "Inside a bowl, a filter turns matchbooks into a list", "A bowl's filters start fresh", "No matches".
- [ ] 4.4 [agent] Make Add a place inside a bowl pre-pick that bowl. Spec: restaurant-entries "Adding from inside a bowl picks that bowl".
- [ ] 4.5 [agent] Build the restaurant detail screen: the open matchbook for its status, name with bowl and date added, status in words, the status picker with the crossfade, the note only when there is one, and Apple's place card below, with no address line or Open in Maps. Specs: matchbook-display "Match shows status", "Opened matchbook in the tapped view", "Status change transition", "Tapped matchbook view", "Apple's place card below the app's info", "Color is never the only signal"; restaurant-entries "Change status freely".
- [ ] 4.6 [agent] Build adding and editing a note from the detail screen; there is no way to change a restaurant's place. Specs: restaurant-entries "Optional short note", "Added and last-edited times", "Edit and delete". Design needed (brief 5).
- [ ] 4.7 [agent] [independent tests] Build move to another bowl: the color is kept unless it clashes, and last-edited doesn't change. Specs: restaurant-entries "Exactly one bowl", "Added and last-edited times"; matchbook-display "Color when moving to another bowl". Design needed (brief 6).
- [ ] 4.8 [agent] Build delete restaurant, and confirm there's no export anywhere. Specs: restaurant-entries "Edit and delete", "No export". Design needed (brief 7).
- [ ] 4.9 [agent] [independent tests] UI test for changing a restaurant's status (one of D2's key flows).

## 5. Find

Runs on a device: the Bowls and Find tabs. Find lists every place, filters by the match, bowl and location, and searches your places and Apple Maps.
Design needed: the bowl filter sheet; location access turned off.

- [ ] 5.1 [agent] Add the bottom bar (Bowls and Find) and the Find list: every looked-up restaurant with its match icon, status words and bowl, the fixed sort, the loading note, the nothing-saved state, and a tap opening the detail screen. Specs: map-view "Bottom navigation"; filtering-results "Results in a plain list", "Results show only looked-up restaurants", "Find with nothing saved", "Fixed sort", "Tap a result".
- [ ] 5.2 [agent] Build the match and bowl filter sheets with several picks each, one filter state shared later with the map, Clear, applied bubbles that open their sheet, and the no-matches message. Specs: filtering-results "Filter across all bowls in Find", "Several statuses and bowls at once", "Clear filters", "No matches". Design needed: the bowl filter sheet.
- [ ] 5.3 [agent] Build the location sheet and "near me": a snapshot with its age ("near me · 12 min ago"), refresh by ↻ or pulling down, and refresh on a new day. Specs: filtering-results "Location filter", "Location sheet", "Refresh "near me" when the user asks", "How to refresh "near me"". Design needed: location access turned off.
- [ ] 5.4 [agent] Build Somewhere else: search, a draggable pin, and a searched city's area. Specs: filtering-results "Choose a different location", "A searched city covers the whole city".
- [ ] 5.5 [agent] Work out "near": a straight-line check of about 1 mile first, then the walking route, the driving route when there's no walking route, and routes kept per location for the session. Specs: filtering-results "One fixed distance for "near"", "Driving route when no walking route exists"; place-lookup "Route requests only for nearby candidates", "How long routes last", "City area from Apple's search result".
- [ ] 5.6 [agent] Add the location bubble to the filters inside a bowl. Spec: filtering-results "Filter inside a bowl".
- [ ] 5.7 [agent] Build search: your places and Apple Maps at once, yours first, the Everywhere / My places switch, results as you type with partial names, filters not narrowing search, and Add starting at Have you been?. Specs: filtering-results "Search your places", "Search as you type", "Empty Apple Maps group in search".
- [ ] 5.8 [agent] [independent tests] UI test for filtering (one of D2's key flows).
- [ ] 5.9 [you] Check, Apple's city area is approximate (D4): filter by three real cities and compare edge restaurants with what a person would call "in the city".
- [ ] 5.10 [you] Check, search shares Apple's throttling (place-lookup): while the tuning screen looks up 500 restaurants, type searches in Find, and note whether throttling or lookup time gets worse.

Check results: not run yet.

## 6. Map

Runs on a device: the map from Find, with tinted pins, the pin sheet, shared filters and search results.
Design needed: the white pin's card; location access turned off; places that fit the filters but sit outside the map's view.
Waiting on: map-view open question on where the map opens with location access off.

- [ ] 6.1 [agent] Build the map: the Map and List button, an Apple map with a standard pin per looked-up restaurant tinted by status, and the legend. Specs: map-view "Map of logged restaurants", "Open the map from Find", "Pins appear after lookup", "Pin color shows status".
- [ ] 6.2 [agent] Build the pin sheet: the restaurant's row, Open matchbook, and Apple's place card below. Spec: map-view "Tap a pin to open the place".
- [ ] 6.3 [agent] Share Find's match and bowl filters, open centered on Find's location filter or the user's location, and show the no-pins card (but no card when nothing is saved). Specs: map-view "Filter the map by status and type", "Map and Find share filters", "Map centers on Find's location filter", "Map opens on the user's location", "No matching pins", "Map with nothing saved".
- [ ] 6.4 [agent] Show search results on the map: white pins with "+", Add from Apple's place card, My places hiding them. Spec: map-view "Search results on the map". Design needed: the white pin's card.
- [ ] 6.5 [agent] Open the map with location access off, once the map-view open question is answered. Design needed.

## 7. Analytics, edge states and TestFlight

Runs on a device: a TestFlight build that testers install.
Design needed: no connection.
Waiting on: analytics open questions on which counts measure hidden restaurants and how filter use is counted.

- [ ] 7.1 [agent] [independent tests] Build the analytics service on TelemetryDeck behind an interface, with a test stand-in. Each count is a fixed type that can only hold the allowed fields; the anonymous per-phone ID stays on the phone. Specs: analytics "Anonymous counting through TelemetryDeck", "Anonymous per-phone ID", "What a count may carry".
- [ ] 7.2 [agent] Send the success-metric and tuning counts. Specs: analytics "Counts for the PRD's success metrics", "Counts for tuning lookups".
- [ ] 7.3 [agent] Send the hidden-restaurant counts chosen in the analytics open question, so 8.1 has data.
- [ ] 7.4 [agent] Build the no-connection states on Bowls, Find and the map. Specs: place-lookup "No connection"; matchbook-display "Matchbook appears only after its place is looked up" (No connection scenario). Design needed; see the matchbook-display open question on what shows at launch.
- [ ] 7.5 [you] Fill in the App Store privacy label: usage data, not linked to the user, not used for tracking. Spec: analytics "Anonymous counting through TelemetryDeck".
- [ ] 7.6 [you] Set up Xcode Cloud release builds to TestFlight (D2), kept within the included compute hours.
- [ ] 7.7 [you] Check before release (D2): on two devices on one Apple ID, add the same place on both, rename a starting bowl, and sign out of iCloud and back in.
- [ ] 7.8 [you] Ship the first TestFlight build and note the date; Milestone 8's month starts then.
- [ ] 7.9 [agent] Once the MVP is built and the first TestFlight build has shipped, archive this change with OpenSpec: it merges these specs into `openspec/specs/` and files the change away with a date. First confirm every Milestone 1 to 7 task is done, and make sure no open question is dropped, since archiving doesn't carry a spec's Open questions section. (Archiving after the MVP rather than before building: decided by Smrithi, Dec 12, 2026, so the build works from one copy of the specs.)

Check results: not run yet.

## 8. First TestFlight month

Runs on a device: the Milestone 7 TestFlight build, in testers' hands. No build work; this milestone holds the checks that need a month of real use.

- [ ] 8.1 [you] Check, hiding restaurants until loaded can look like data loss (matchbook-display): review the first month's hidden and found-again counts against the bar set in the analytics open question, and decide whether to revisit hiding.
- [ ] 8.2 [you] Check, TelemetryDeck's free allowance could shrink (D7): compare the month's event volume with the current free allowance.
- [ ] 8.3 [you] Write the results below, with what they mean for the next release.

Check results: not run yet.

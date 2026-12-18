# Spec Delta

## Purpose

Looks each saved restaurant's place up again in Apple Maps from its stored place ID, so the app can show names, place cards, pins and location filters without storing Apple's place data, and tells a gone place apart from a failed lookup.

## ADDED Requirements

### Requirement: Look up places by stored place ID
The app SHALL get each saved restaurant's details (name, address, category, position) by looking up its stored Apple place ID in Apple Maps. Details SHALL be kept only in memory while the app runs and SHALL NOT be stored or synced. (PRD Constraints, Req 9; design.md D1)

#### Scenario: App opened
- **WHEN** the user opens the app with saved restaurants
- **THEN** their details come from Apple Maps lookups, not from stored data

#### Scenario: App closed
- **WHEN** the app is closed and opened again
- **THEN** looked-up details are not on the phone or in iCloud, and are looked up again

### Requirement: Every saved place is looked up
The app SHALL look up every saved restaurant during a session, not only those on screen, because bowl fill levels, the location filter and the map all need every place. (design.md D1; `bowls`, `filtering-results`, `map-view`)

#### Scenario: Map opened after launch
- **WHEN** the user opens the map without first opening any bowl
- **THEN** pins appear for restaurants in every bowl as their lookups succeed

### Requirement: Lookups start at launch, on-screen first
At launch, the app SHALL queue a lookup for every saved restaurant. When the user opens a bowl, the map or the Find tab, the restaurants that screen needs SHALL move to the front of the queue. (Decided by Smrithi, Dec 8, 2026)

#### Scenario: Home after launch
- **WHEN** the user opens the app and stays on the home page
- **THEN** every bowl's restaurants are looked up, and fill levels rise as lookups succeed

#### Scenario: Bowl opened during launch lookups
- **WHEN** the user opens the dessert bowl while other bowls' lookups are still queued
- **THEN** the dessert bowl's restaurants are looked up next

### Requirement: Keep the stored place ID current
When a lookup returns a restaurant's place under a new current ID, the app SHALL store the new ID. This SHALL NOT change the restaurant's last-edited time. If it leaves two entries with the same ID, the duplicate merge in `storage-sync` applies. (Decided by Smrithi, Dec 11, 2026: keeps the duplicate check a simple ID match, with no lookups for alternate IDs)

#### Scenario: Apple issues a new ID
- **WHEN** a lookup by a restaurant's stored ID returns the place under a new current ID
- **THEN** the restaurant stores the new ID, and its status, bowl, note and times are unchanged

#### Scenario: Old ID stops working later
- **WHEN** Apple later stops resolving the old ID
- **THEN** nothing happens to the restaurant, because it already stores the new ID

#### Scenario: Sort order unchanged
- **WHEN** a restaurant's stored ID is updated
- **THEN** its place in the Find list doesn't change

### Requirement: Only a definite "not found" counts toward removal
Each lookup SHALL end as a success, a definite "not found", or another failure. Only "not found" SHALL count as a "not found" day; connection, throttling and server errors SHALL NOT count, and a success SHALL reset the count. Days are counted across devices (`storage-sync`); removal follows `restaurant-entries`. A "not found" that Apple Maps sends because the app is over its request limit (MapKit code 4 with GEO error -8) SHALL count as throttling. (PRD Req 9; design.md D3; the -8 rule decided by Smrithi, Dec 17, 2026, design.md D6)

#### Scenario: Throttled lookup
- **WHEN** Apple Maps rejects a lookup because too many requests were made
- **THEN** it does not count as a "not found" day, and the restaurant stays hidden until a later lookup succeeds

#### Scenario: Successful lookup after "not found" days
- **WHEN** a restaurant with "not found" days is looked up successfully
- **THEN** its "not found" record is cleared

#### Scenario: Over Apple's limit
- **WHEN** a lookup comes back "not found" with MapKit's GEO error -8
- **THEN** it is handled as throttling: the queue backs off, no "not found" day is recorded, and the restaurant keeps any details it had

### Requirement: Details refresh after a long break
Looked-up place details SHALL be kept in memory only (design.md D1). When the app returns after 24 hours or more in the background, or a new calendar day has started, it SHALL look every saved place up again through the paced queue, screen in view first. (Decided by Smrithi, Dec 11, 2026: iOS can keep the app alive for days, and details and "not found" days must stay current)

#### Scenario: Back after a long break
- **WHEN** the user leaves the app in the background for two days and then returns to it
- **THEN** the app looks every saved place up again, the screen in view first

#### Scenario: New day
- **WHEN** the user returns to the app on a new calendar day, after an hour in the background
- **THEN** the app looks every saved place up again, so a new "not found" day can be counted

#### Scenario: Short break
- **WHEN** the user returns to the app after 10 minutes in the background on the same day
- **THEN** the app keeps the details it already has

#### Scenario: Left open past midnight
- **WHEN** the app stays open on screen past midnight without going to the background, and the user later leaves and returns, however briefly
- **THEN** it looks every saved place up again on that return, not at midnight (Decided by Smrithi, Dec 15, 2026: no timer or day-change listener)

### Requirement: Places keep showing during a refresh
When the app looks every place up again (`Details refresh after a long break`), each place SHALL keep its details until its new lookup answers. A success SHALL replace them; a "not found" SHALL remove them, so the place is hidden (`matchbook-display`); throttling, server errors and no connection SHALL leave them. (Decided by Smrithi, Dec 15, 2026: bowls don't empty and refill each new day)

#### Scenario: New day refresh
- **WHEN** the app looks every place up again on a new day
- **THEN** places already showing keep showing until their new lookups answer

#### Scenario: Gone during a refresh
- **WHEN** a place that was showing comes back "not found" in a refresh
- **THEN** it is hidden, and its stored fields are kept

#### Scenario: Offline refresh
- **WHEN** a refresh's lookups fail because the phone has no connection
- **THEN** places already showing keep showing

### Requirement: A day the app is used
A "day the app is used" (design.md D3) SHALL be a calendar day in the phone's time zone. Several "not found" results for a restaurant on one such day count as one day. (Decided by Smrithi, Dec 11, 2026)

#### Scenario: Late night and next morning
- **WHEN** a lookup returns "not found" at 11 pm and again at 8 am the next morning
- **THEN** these count as two days

#### Scenario: Twice in one day
- **WHEN** a lookup returns "not found" at 9 am and again at 6 pm
- **THEN** these count as one day

### Requirement: Recover from throttling without the user
When Apple Maps throttles requests, the app SHALL pause and resume lookups and route requests by itself, with no error shown to the user; affected restaurants stay hidden or loading until their lookups succeed. Lookups and route requests SHALL stay under a per-minute budget below Apple's limit, leaving room for search. Pacing details are in design.md D6. (Decided by Smrithi, Dec 8, 2026; budget Dec 17, 2026)

#### Scenario: Throttled during launch
- **WHEN** Apple Maps throttles lookups partway through launch
- **THEN** the remaining lookups pause and resume on their own, and the loading note stays until they finish

#### Scenario: More restaurants than the budget
- **WHEN** the app opens with more saved restaurants than the per-minute budget allows
- **THEN** lookups go on minute by minute within the budget until every place is looked up, with none throttled or answered "not found" for being over Apple's limit

### Requirement: No connection
When lookups fail because the phone has no connection, the app SHALL show a simple error with a retry, and SHALL NOT count those failures as "not found" days. (PRD Constraints, Offline)

#### Scenario: Retry after reconnecting
- **WHEN** the user taps retry after the connection comes back
- **THEN** the app looks up the restaurants that haven't been looked up yet

### Requirement: Closing the no-connection message
The no-connection message SHALL show once for many failures, with Retry and Not now. Not now SHALL close it. It SHALL show again when a later lookup fails for no connection (not one already waiting when it was closed), or when the app returns from the background while places still haven't loaded for that reason, so Retry can be reached without relaunching. (Decided by Smrithi, Dec 15, 2026: with Retry only, an offline phone could get no further)

#### Scenario: Not now
- **WHEN** the user taps Not now while still offline
- **THEN** the message closes, and lookups already waiting don't bring it back

#### Scenario: Back with places still missing
- **WHEN** the user taps Not now, leaves the app and returns while places still haven't loaded for want of a connection
- **THEN** the message shows again

### Requirement: Search requests skip the lookup queue
Find's search-as-you-type requests to Apple Maps SHALL go straight to Apple, not through the paced lookup queue (design.md D6), so suggestions keep up with typing. They share Apple's throttling with place lookups; this is accepted. (Decided by Smrithi, Dec 11, 2026)

#### Scenario: Typing while lookups run
- **WHEN** the user types in Find's search bar right after launch, while saved places are still being looked up
- **THEN** Apple Maps suggestions appear without waiting for the queued lookups

### Requirement: Route requests only for nearby candidates
For the location filter, the app SHALL request a walking route only for restaurants about 1 mile or less in a straight line from the chosen location, since a walking route is never shorter. If there is no walking route, it SHALL request the driving route, with the same limit. (design.md D4; `filtering-results`)

#### Scenario: Far in a straight line
- **WHEN** a restaurant is 3 miles in a straight line from the chosen location
- **THEN** no route is requested and it does not match "near"

#### Scenario: Close in a straight line
- **WHEN** a restaurant is 0.8 miles in a straight line from the chosen location
- **THEN** a walking route is requested, and it matches if the route is about 1 mile or less

### Requirement: How long routes last
Routes SHALL be kept in memory for the session, for each chosen location. They SHALL be requested again only when the user refreshes "near me", picks another location, or a new calendar day starts; the app doesn't track movement in between (`filtering-results`). (Decided by Smrithi, Dec 11, 2026)

#### Scenario: Same spot
- **WHEN** the user turns the location filter off and on again without moving
- **THEN** the routes already requested are reused

#### Scenario: Walked across town
- **WHEN** the user walks a mile with "near me" on and doesn't refresh
- **THEN** no new routes are requested until they refresh or a new day starts

### Requirement: City area from Apple's search result
When the chosen location is a searched city, the app SHALL use the area Apple Maps returns with that search result and request no routes. Apple's area is approximate, so restaurants near the edge may fall in or out. (design.md D4; `filtering-results`)

#### Scenario: Searched city
- **WHEN** the user filters by a city they searched for
- **THEN** restaurants whose looked-up position is inside Apple's area for that city match, with no route requests

## Open questions

- [ ] **When is a lookup that ended in a server error (after its retries) or another failure tried again?** For now not until the next refresh or relaunch, so the restaurant stays hidden until then, or keeps its earlier details. The no-connection message's Retry (task 2.5) also asks again for every place with no details, so a place that failed this way and never loaded is retried then too. Doesn't block.
- [ ] **Should a "not found" also be confirmed before it counts?** For example, ask again slowly after the queue is quiet, and record the day only if it's still "not found". Smrithi wants this as well as the -8 rule eventually (Dec 17, 2026), since removal is permanent and silent and -8 isn't documented by Apple; the MVP uses the -8 rule alone, as early users have few restaurants. Doesn't block.
- [ ] **How fast should a large collection load at launch?** At Apple's limit of about 50 place requests a minute (the budget allows 40), 200 restaurants take about 5 minutes to look up and 500 about 12, at every launch, since details are kept in memory only (D1). Someone opening the app just to log a restaurant doesn't need every saved place looked up first. Options to weigh later: look up only what a screen shows, keep details between launches if Apple's terms allow (would change D1), or pause launch lookups while Add a place is open. Doesn't block.
- [ ] **Does search count against the queue's minute, and does it wait for a pause in typing?** Each search is one request however many results come back, but type-ahead sends one per change to the text. Searches go straight to Apple, outside the budget, and share Apple's limit; the 10 a minute left over is meant for them. Options: count searches in the queue's minute so a burst of typing slows lookups rather than failing, and wait for a short pause in typing before sending. Doesn't block.

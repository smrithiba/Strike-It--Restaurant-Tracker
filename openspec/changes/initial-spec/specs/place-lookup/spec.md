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
Each lookup SHALL end as a success, a definite "not found", or another failure. Only "not found" SHALL count as a "not found" day; connection, throttling and server errors SHALL NOT count, and a success SHALL reset the count. Days are counted across devices (`storage-sync`); removal follows `restaurant-entries`. (PRD Req 9; design.md D3)

#### Scenario: Throttled lookup
- **WHEN** Apple Maps rejects a lookup because too many requests were made
- **THEN** it does not count as a "not found" day, and the restaurant stays hidden until a later lookup succeeds

#### Scenario: Successful lookup after "not found" days
- **WHEN** a restaurant with "not found" days is looked up successfully
- **THEN** its "not found" record is cleared

### Requirement: Recover from throttling without the user
When Apple Maps throttles requests, the app SHALL pause and resume lookups and route requests by itself, with no error shown to the user; affected restaurants stay hidden or loading until their lookups succeed. Pacing details are in design.md D6. (Decided by Smrithi, Dec 8, 2026)

#### Scenario: Throttled during launch
- **WHEN** Apple Maps throttles lookups partway through launch
- **THEN** the remaining lookups pause and resume on their own, and the loading note stays until they finish

### Requirement: No connection
When lookups fail because the phone has no connection, the app SHALL show a simple error with a retry, and SHALL NOT count those failures as "not found" days. (PRD Constraints, Offline)

#### Scenario: Retry after reconnecting
- **WHEN** the user taps retry after the connection comes back
- **THEN** the app looks up the restaurants that haven't been looked up yet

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

### Requirement: City area from Apple's search result
When the chosen location is a searched city, the app SHALL use the area Apple Maps returns with that search result and request no routes. Apple's area is approximate, so restaurants near the edge may fall in or out. (design.md D4; `filtering-results`)

#### Scenario: Searched city
- **WHEN** the user filters by a city they searched for
- **THEN** restaurants whose looked-up position is inside Apple's area for that city match, with no route requests

## Open questions

- [ ] **What counts as "a day the app is used"?** For example, a calendar day in the phone's time zone. Doesn't block.
- [ ] **How long do looked-up details and routes last?** Only until the app closes, or also cleared after some time in the background; and when routes are recomputed. Apple allows keeping Map Data only on a temporary and limited basis. Doesn't block (technical).

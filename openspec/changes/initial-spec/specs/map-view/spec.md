# Spec Delta

## Purpose

Shows the user's logged restaurants on a map, so they can see at a glance where their places are and which ones they'd go back to.

## ADDED Requirements

### Requirement: Map of logged restaurants
The app SHALL include a map, on an Apple map, that shows each of the user's logged restaurants as a standard Apple Maps pin at its location. (PRD Req 13)

#### Scenario: Open the map
- **WHEN** the user opens the map
- **THEN** the map opens and each logged restaurant whose place has been looked up appears as a pin at its location

### Requirement: Bottom navigation
The bottom navigation SHALL have two tabs: Bowls (the home page) and Find (`filtering-results`). The map is not a tab; how the user opens it is an open question. (PRD Req 13; tabs decided by Smrithi, Dec 11, 2026, following the design)

#### Scenario: Switch views
- **WHEN** the user taps Bowls or Find
- **THEN** the home page with the bowls, or the Find list, opens

### Requirement: Pins appear after lookup
A restaurant's pin SHALL appear only after its place has been looked up, using the same lookup the location filter uses. (PRD Req 13; design.md D1)

#### Scenario: Lookup still pending
- **WHEN** the map is open and a restaurant's place hasn't been looked up yet
- **THEN** that restaurant has no pin until its lookup returns, and then its pin appears

### Requirement: Pin color shows status
Each pin SHALL use one of three distinct colors, one per status: Want to go, Would go back, Wouldn't go back. Color alone may show status on pins; this is the one exception to "color is never the only signal". A custom status symbol is post-MVP. (PRD Req 13, Req 9)

#### Scenario: Status colors
- **WHEN** the map shows restaurants with each of the three statuses
- **THEN** each status's pins share one color, and the three colors differ

#### Scenario: Status changed
- **WHEN** the user changes a restaurant's status
- **THEN** its pin changes to the new status's color

### Requirement: Tap a pin to open the place
Tapping a pin SHALL open Apple's place card for that restaurant, with a button that opens the restaurant's matchbook view (the app's own info, as when tapping its matchbook). (PRD Req 13)

#### Scenario: Tap a pin
- **WHEN** the user taps a restaurant's pin
- **THEN** Apple's place card for that restaurant opens, with a button to open its matchbook view

#### Scenario: Open the matchbook from a pin
- **WHEN** the user taps that button
- **THEN** the restaurant's matchbook view opens, the same as tapping its matchbook in a bowl

### Requirement: Filter the map by status and type
A user SHALL be able to filter the map's pins by status, type (bowl), or both, selecting more than one status and more than one bowl if they want, as in the Find list; only matching restaurants show as pins. The map has no location filter, since panning and zooming cover location. (PRD Req 13; same status and type filters as PRD Req 10; several at once decided by Smrithi, Dec 6, 2026)

#### Scenario: Filter by status and type
- **WHEN** the user filters the map to Would go back and the café bowl
- **THEN** only pins for Would go back restaurants in the café bowl show

#### Scenario: Several statuses and bowls
- **WHEN** the user selects Want to go and Would go back, and the café and bakery bowls
- **THEN** only pins for restaurants with either status in either bowl show

#### Scenario: Clear filters
- **WHEN** the user clears the map's filters
- **THEN** pins for all logged restaurants show again

### Requirement: Map and Find share filters
The map and Find SHALL share one set of status and bowl filters: filters set in Find show on the map, and filters changed on the map show in Find. (PRD Req 13; decided by Smrithi, Dec 11, 2026)

#### Scenario: Filter in Find, then open the map
- **WHEN** the user filters Find to Would go back and then opens the map
- **THEN** the map shows only Would go back pins, with that filter shown as on

#### Scenario: Change on the map
- **WHEN** the user adds the café bowl filter on the map and goes back to Find
- **THEN** Find shows Would go back restaurants in the café bowl

### Requirement: Map centers on Find's location filter
When Find has a location filter on, the map SHALL open centered on that location. The user can still pan and zoom anywhere; the map still has no location filter of its own. (PRD Req 13; decided by Smrithi, Dec 11, 2026)

#### Scenario: Near me, then the map
- **WHEN** the user has "near me" on in Find and opens the map
- **THEN** the map opens centered on their current location, showing pins that match the shared status and bowl filters

#### Scenario: Move away
- **WHEN** the map opened centered on the filter's location and the user drags or zooms out
- **THEN** the map moves freely and shows matching pins wherever the user looks

### Requirement: No matching pins
When the map's filters match no restaurants, the map SHALL still show, with no pins, and a short message suggesting the user try a different filter. Final wording is set in design. (New (not in PRD), decided by Smrithi, Dec 6, 2026)

#### Scenario: Filters match nothing
- **WHEN** the user filters the map to a status and bowl that no restaurant has
- **THEN** the map shows with no pins and a message suggesting a different filter

## Open questions

- [ ] **Where does the map open:** on the user's current location, or zoomed to fit all their pins? Doesn't block.
- [ ] **Which three colors?** Doesn't block (design).
- [ ] **How does the user open the map?** The bottom bar is Bowls and Find, and the design doesn't show a way to the map yet. Doesn't block (design).

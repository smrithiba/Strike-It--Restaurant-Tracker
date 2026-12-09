# Spec Delta

## Purpose

Shows the user's logged restaurants on a map, so they can see at a glance where their places are and which ones they'd go back to.

## ADDED Requirements

### Requirement: Map of logged restaurants
The app SHALL include a map, on an Apple map, that shows each of the user's logged restaurants as a standard Apple Maps pin at its location. (PRD Req 13)

#### Scenario: Open the map
- **WHEN** the user taps the map option in the bottom navigation
- **THEN** the map opens and each logged restaurant whose place has been looked up appears as a pin at its location

### Requirement: Bottom navigation
The bottom navigation SHALL have two options: the bowl view (the home page) and the map. (PRD Req 13)

#### Scenario: Switch views
- **WHEN** the user taps the bowl view option or the map option
- **THEN** the home page with the bowls, or the map, opens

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
A user SHALL be able to filter the map's pins by status, type (bowl), or both, selecting more than one status and more than one bowl if they want, as in the results list; only matching restaurants show as pins. The map has no location filter, since panning and zooming cover location. (PRD Req 13; same status and type filters as PRD Req 10; several at once decided by Smrithi, Dec 6, 2026)

#### Scenario: Filter by status and type
- **WHEN** the user filters the map to Would go back and the café bowl
- **THEN** only pins for Would go back restaurants in the café bowl show

#### Scenario: Several statuses and bowls
- **WHEN** the user selects Want to go and Would go back, and the café and bakery bowls
- **THEN** only pins for restaurants with either status in either bowl show

#### Scenario: Clear filters
- **WHEN** the user clears the map's filters
- **THEN** pins for all logged restaurants show again

### Requirement: No matching pins
When the map's filters match no restaurants, the map SHALL still show, with no pins, and a short message suggesting the user try a different filter. Final wording is set in design. (New (not in PRD), decided by Smrithi, Dec 6, 2026)

#### Scenario: Filters match nothing
- **WHEN** the user filters the map to a status and bowl that no restaurant has
- **THEN** the map shows with no pins and a message suggesting a different filter

## Open questions

- [ ] **Are the map's filters shared with the results list's filters**, so filters applied in one carry over to the other? Doesn't block.
- [ ] **Where does the map open:** on the user's current location, or zoomed to fit all their pins? Doesn't block.
- [ ] **Which three colors?** Doesn't block (design).
- [ ] **The design has no map tab.** Its bottom bar has Bowls and Find; the PRD (Req 13) and this spec have Bowls and Map. Is the map a third tab, reached from Find, or replaced by Find? Doesn't block. (Design vs PRD, found Dec 8, 2026.)

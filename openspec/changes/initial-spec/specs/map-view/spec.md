# Spec Delta

## Purpose

Shows the user's logged restaurants on a map, so they can see at a glance where their places are and which ones they'd go back to.

## ADDED Requirements

### Requirement: Map of logged restaurants
The app SHALL include a map, reached from a bottom navigation option, that shows each of the user's logged restaurants as a pin at its Apple Maps location. (PRD Req 9; moved into the MVP from Post-MVP by Smrithi, Nov 21, 2026)

#### Scenario: Open the map
- **WHEN** the user taps the map option in the bottom navigation
- **THEN** the map opens and each logged restaurant whose location is known appears as a pin at that location

### Requirement: Pin color shows status
Each pin SHALL use one of three distinct colors, one per status: Want to go, Would go back, Wouldn't go back. Pins are Apple's standard map pins, and color alone may show status on pins; a custom status symbol is post-MVP. (New (not in PRD), from Smrithi, Nov 21, 2026; PRD Req 9 color rule to be relaxed for this)

#### Scenario: Status colors
- **WHEN** the map shows restaurants with each of the three statuses
- **THEN** each status's pins share one color, and the three colors differ

#### Scenario: Status changed
- **WHEN** the user changes a restaurant's status
- **THEN** its pin changes to the new status's color

### Requirement: Tap a pin to open the place
Tapping a pin SHALL open Apple's place card for that restaurant, with a button that opens the restaurant's matchbook view (the app's own info, as when tapping its matchbook). (PRD Req 9; button decided by Smrithi, Nov 21, 2026)

#### Scenario: Tap a pin
- **WHEN** the user taps a restaurant's pin
- **THEN** Apple's place card for that restaurant opens, with a button to open its matchbook view

#### Scenario: Open the matchbook from a pin
- **WHEN** the user taps that button
- **THEN** the restaurant's matchbook view opens, the same as tapping its matchbook in a bowl

### Requirement: Filter the map by status and type
A user SHALL be able to filter the map's pins by status, type, or both; only matching restaurants show as pins. The map has no location filter, since panning and zooming cover location. (Decided by Smrithi, Nov 21, 2026; same status and type filters as PRD Req 10)

#### Scenario: Filter by status and type
- **WHEN** the user filters the map to Would go back and the café type
- **THEN** only pins for Would go back restaurants of that type show

#### Scenario: Clear filters
- **WHEN** the user clears the map's filters
- **THEN** pins for all logged restaurants show again

## Open questions

- [ ] **What else is in the bottom navigation** besides the map (for example, home with the bowls)? Blocks build (app navigation).
- [ ] **Are the map's filters shared with the results list's filters**, so filters applied in one carry over to the other? Doesn't block.
- [ ] **What does the map show when no pins match the filters?** Doesn't block.
- [ ] **What does the map show for a restaurant whose place hasn't been looked up yet?** Same as the loading-state question carried from the PRD. Blocks build.
- [ ] **Where does the map open:** on the user's current location, or zoomed to fit all their pins? Doesn't block.
- [ ] **Which three colors?** Doesn't block (design).

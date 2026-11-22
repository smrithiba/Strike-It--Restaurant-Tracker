# Spec Delta

## Purpose

Shows the user's logged restaurants on a map, so they can see at a glance where their places are and which ones they'd go back to.

## ADDED Requirements

### Requirement: Map of logged restaurants
The app SHALL include a map that shows each of the user's logged restaurants as a pin at its Apple Maps location. (PRD Req 9; moved into the MVP from Post-MVP by Smrithi, Nov 21, 2026)

#### Scenario: Logged restaurants on the map
- **WHEN** the user opens the map
- **THEN** each logged restaurant whose location is known appears as a pin at that location

### Requirement: Pin color shows status
Each pin SHALL use one of three distinct colors, one per status: Want to go, Would go back, Wouldn't go back. Pins are Apple's standard map pins; a custom status symbol is post-MVP. (New (not in PRD), from Smrithi, Nov 21, 2026)

#### Scenario: Status colors
- **WHEN** the map shows restaurants with each of the three statuses
- **THEN** each status's pins share one color, and the three colors differ

#### Scenario: Status changed
- **WHEN** the user changes a restaurant's status
- **THEN** its pin changes to the new status's color

### Requirement: Tap a pin to open the place
Tapping a pin SHALL open Apple's place card for that restaurant. (PRD Req 9)

#### Scenario: Tap a pin
- **WHEN** the user taps a restaurant's pin
- **THEN** Apple's place card for that restaurant opens

## Open questions

- [ ] **Color-only pins vs. "color is never the only signal" (PRD Req 9).** With color alone, the status needs to be readable another way, for example in words after tapping a pin, or with a stock (not bespoke) symbol. Blocks build (pin design).
- [ ] **Does tapping a pin show the app's own info (status in words, note) above Apple's place card, like tapping a matchbook, or only Apple's card?** Blocks build.
- [ ] **How does the user get to the map?** For example, a tab, a button on the home page, or from the results list. Blocks build.
- [ ] **Map filtering in the MVP?** Pending decision. Blocks build.
- [ ] **What does the map show for a restaurant whose place hasn't been looked up yet?** Same as the loading-state question carried from the PRD. Blocks build.
- [ ] **Where does the map open:** on the user's current location, or zoomed to fit all their pins? Doesn't block.
- [ ] **Which three colors?** Doesn't block (design).

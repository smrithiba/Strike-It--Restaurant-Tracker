# Spec Delta

## Purpose

Shows the user's logged restaurants on a map, so they can see at a glance where their places are and which ones they'd go back to.

## ADDED Requirements

### Requirement: Map of logged restaurants
The app SHALL include a map, on an Apple map, that shows each of the user's logged restaurants as a standard Apple Maps pin at its location. (PRD Req 13)

#### Scenario: Open the map
- **WHEN** the user taps Map in Find
- **THEN** the map opens and each logged restaurant whose place has been looked up appears as a pin at its location

### Requirement: Bottom navigation
The bottom navigation SHALL have two tabs: Bowls (the home page) and Find (`filtering-results`). The map is not a tab; it opens from Find. (PRD Req 13; tabs decided by Smrithi, Dec 11, 2026, following the design)

#### Scenario: Switch views
- **WHEN** the user taps Bowls or Find
- **THEN** the home page with the bowls, or the Find list, opens

### Requirement: Open the map from Find
Find SHALL show a Map button over its list, its search results and its empty state. On the map, the button becomes List and returns to the list. The map's header keeps "Find" and the shared filter bubbles for the match and bowl. (PRD Req 13; decided by Smrithi, Dec 11, 2026, following the design)

#### Scenario: List to map
- **WHEN** the user taps Map in Find
- **THEN** the map opens with Find's filters still applied, and the button now reads List

#### Scenario: Map to list
- **WHEN** the user taps List on the map
- **THEN** the Find list returns with the same filters

### Requirement: Pins appear after lookup
A restaurant's pin SHALL appear only after its place has been looked up, using the same lookup the location filter uses. (PRD Req 13; design.md D1)

#### Scenario: Lookup still pending
- **WHEN** the map is open and a restaurant's place hasn't been looked up yet
- **THEN** that restaurant has no pin until its lookup returns, and then its pin appears

### Requirement: Pin color shows status
Each pin SHALL be tinted by status: the app's red for Want to go, its golden yellow for Would go back and charcoal for Wouldn't go back, which also differ in lightness. A small legend on the map names them. Color alone may show status on pins; this is the one exception to "color is never the only signal". A custom status symbol is post-MVP. (PRD Req 13, Req 9; colors and legend decided by Smrithi, Dec 11, 2026, following the design)

#### Scenario: Status colors
- **WHEN** the map shows restaurants with each of the three statuses
- **THEN** each status's pins share one color, and the three colors differ

#### Scenario: Status changed
- **WHEN** the user changes a restaurant's status
- **THEN** its pin changes to the new status's color

### Requirement: Tap a pin to open the place
Tapping a pin SHALL open a sheet with the restaurant's row (match icon, name, status and bowl) and an "Open matchbook" button, with Apple's place card below them. The button opens the restaurant's matchbook view. (PRD Req 13; sheet layout decided by Smrithi, Dec 11, 2026, following the design)

#### Scenario: Tap a pin
- **WHEN** the user taps a restaurant's pin
- **THEN** a sheet opens with its name, status and bowl, an "Open matchbook" button, and Apple's place card below

#### Scenario: Open the matchbook from a pin
- **WHEN** the user taps that button
- **THEN** the restaurant's matchbook view opens, the same as tapping its matchbook in a bowl

### Requirement: Search results on the map
When the user has searched in Find and switches to the map, their matching restaurants SHALL show as status-tinted pins, and Apple Maps places they haven't saved SHALL show as white pins with a "+". Tapping a white pin opens Apple's place card with an Add button that starts the add flow (`restaurant-entries`). My places hides the white pins. (PRD Req 13; decided by Smrithi, Dec 11, 2026, following the design)

#### Scenario: Search, then the map
- **WHEN** the user searches "juniper" and taps Map
- **THEN** Juniper & Rye shows as a status-tinted pin, and unsaved Apple Maps matches show as white pins with a "+"

#### Scenario: Add from the map
- **WHEN** the user taps a white pin and then Add
- **THEN** the add flow starts with the status question, as when adding from search

#### Scenario: My places on the map
- **WHEN** the user switches the search to My places on the map
- **THEN** the white pins disappear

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

### Requirement: Map opens on the user's location
With no location filter on, the map SHALL open on the user's current location. (PRD Req 13; decided by Smrithi, Dec 11, 2026: with pins in several cities, fitting them all would zoom out too far)

#### Scenario: No location filter
- **WHEN** the user has pins in Washington and Chicago, is in Washington with no location filter on, and opens the map
- **THEN** the map opens on their location in Washington

### Requirement: No matching pins
When the map's filters match no restaurants, the map SHALL still show, with no pins, and a card on it saying "Nothing here fits these filters." and "Try a different match or bowl.", with a Clear filters button. (New (not in PRD), decided by Smrithi, Dec 6, 2026; card decided by Smrithi, Dec 11, 2026, following the design)

#### Scenario: Filters match nothing
- **WHEN** the user filters the map to a status and bowl that no restaurant has
- **THEN** the map shows with no pins and the "Nothing here fits these filters." card

#### Scenario: Clear from the map
- **WHEN** the user taps Clear filters on that card
- **THEN** the status and bowl filters turn off in both the map and Find, and every pin shows

### Requirement: Map with nothing saved
With no places saved, the map SHALL open with no pins and no "Nothing here fits these filters." card. (New (not in PRD), decided by Smrithi, Dec 12, 2026, following the design)

#### Scenario: Open the map with nothing saved
- **WHEN** a new user taps Map in Find
- **THEN** the map shows with no pins and no card

## Open questions

- [ ] **Where does the map open when location access is off and no location filter is on?** For example, the last place the map showed, or zoomed to fit the pins. The design leans towards where the user last left the map and, the first time, the area with the most matching pins (or the city with the most saved places, if simpler); how to find that area is the spec's call. Doesn't block (design).

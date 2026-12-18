# Spec Delta

## Purpose

Shows each restaurant as a matchbook whose match reflects its status, so the user can see at a glance where they'd go back, and shows the restaurant's details when they tap it.

## ADDED Requirements

### Requirement: Matchbook appears only after its place is looked up
A restaurant's matchbook SHALL NOT appear until a lookup of its place succeeds; it then appears in its bowl in its newest-first position. This also covers a restaurant collecting "not found" days (design.md D3): it stays hidden until a lookup succeeds or it is removed. (New (not in PRD), decided by Smrithi, Dec 6, 2026; to be revisited using counts of hidden restaurants, see the analytics open questions)

#### Scenario: Lookup pending
- **WHEN** the user opens a bowl and one of its restaurants hasn't been looked up yet
- **THEN** that restaurant has no matchbook in the bowl until its lookup succeeds, and then its matchbook appears in its newest-first position

#### Scenario: Collecting "not found" days
- **WHEN** a restaurant's lookup returns "not found"
- **THEN** its matchbook stays hidden, and its status, bowl, note and other stored fields are kept

#### Scenario: Found again
- **WHEN** a restaurant that was hidden while collecting "not found" days is then looked up successfully
- **THEN** its matchbook appears again with its status, bowl and note unchanged

#### Scenario: No connection
- **WHEN** lookups fail because the phone has no connection
- **THEN** the restaurants stay hidden and the app shows a simple error with a retry (PRD Constraints, Offline)

### Requirement: Loading note and empty-bowl message
When the user opens a bowl and any of its stored restaurants aren't showing yet, because their lookups haven't succeeded, the bowl SHALL show a small loading note, whether or not other matchbooks are already showing. When the bowl has no restaurants at all, it SHALL show an empty-bowl message instead. With no connection, the app's no-connection error with a retry applies (PRD Constraints, Offline). Final wording is set in design. (New (not in PRD), decided by Smrithi, Dec 6, 2026)

#### Scenario: Restaurants still loading
- **WHEN** the user opens a bowl right after launch and none of its restaurants have been looked up yet
- **THEN** the bowl shows a small loading note, and matchbooks appear as their lookups succeed

#### Scenario: Some restaurants still loading
- **WHEN** the user opens a bowl where some matchbooks are showing and others haven't been looked up yet
- **THEN** the shown matchbooks appear with the loading note, and the note goes away once every lookup has succeeded

#### Scenario: Truly empty bowl
- **WHEN** the user opens a bowl that holds no restaurants
- **THEN** the bowl shows an empty-bowl message, not the loading note

### Requirement: Match shows status
Each matchbook SHALL show its restaurant's status through its match. Covers are full color for every status. (PRD Req 5, Visual system; full-color covers and a burnt-out match with no smoke decided by Smrithi, Dec 6, 2026, following the design)

| Status | Matchbook | Match |
| --- | --- | --- |
| Want to go | Full color | Fresh, red-tipped, not yet struck |
| Would go back | Full color | Lit and glowing |
| Wouldn't go back | Full color | Burnt out |

#### Scenario: Want to go
- **WHEN** a Want to go restaurant's matchbook is shown
- **THEN** it is full color, with a fresh, red-tipped match that hasn't been struck

#### Scenario: Would go back
- **WHEN** a Would go back restaurant's matchbook is shown
- **THEN** it is full color, with a lit, glowing match

#### Scenario: Wouldn't go back
- **WHEN** a Wouldn't go back restaurant's matchbook is shown
- **THEN** it is full color, with a burnt-out match and no smoke

### Requirement: Matchbook face
In bowls, each matchbook SHALL be a closed cover in its own color with the restaurant's name on a cream label, and one torn-out match lying across the lower corner showing the status. The match has a cream keyline; the bottom flap is a pale tint of the cover. Covers are never dark, so a burnt match always stands out. (PRD Visual system; design set by Smrithi, Dec 6, 2026)

#### Scenario: Matchbook in a bowl
- **WHEN** a looked-up restaurant's matchbook is shown in its bowl
- **THEN** it shows a closed cover in its color, the name on a cream label, and its status match across the lower corner

### Requirement: Opened matchbook in the tapped view
The tapped matchbook view SHALL show the matchbook open: a full row of matches for Want to go, one match torn out and lit for Would go back, and a charred stub for Wouldn't go back. (Design set by Smrithi, Dec 6, 2026)

#### Scenario: Open a Would go back matchbook
- **WHEN** the user taps a Would go back restaurant's matchbook
- **THEN** the view shows the matchbook open with one match torn out and lit

### Requirement: Status change transition
When a restaurant's status changes, its match SHALL change to the new look with a simple crossfade. Full animations, such as the match being struck or burning out, are post-MVP. (PRD Visual system, Post-MVP; crossfade chosen over a quick flicker by Smrithi, Dec 6, 2026)

#### Scenario: Status changed
- **WHEN** the user changes a restaurant from Want to go to Would go back
- **THEN** the match changes from fresh to lit with a simple crossfade

### Requirement: Tapped matchbook view
Tapping a matchbook, in a bowl or the Find list, SHALL show the restaurant's name, the bowl it's in and the date it was added, its status in words and the user's note if there is one, then Apple's place card. It has no separate address line or "Open in Maps" button. Changing status, editing the note, moving to another bowl and deleting start from this view. A map pin's place card button opens this view. (PRD Req 9, 12, 13; decided by Smrithi Dec 6, 2026; bowl and date added Dec 11, 2026)

#### Scenario: Tap a matchbook
- **WHEN** the user taps a matchbook in a bowl
- **THEN** the restaurant's name, bowl, date added, status in words and note show, with Apple's place card below them

#### Scenario: No note
- **WHEN** the user taps the matchbook of a restaurant with no note
- **THEN** the view shows no note area or empty placeholder

#### Scenario: Tap a result
- **WHEN** the user taps a restaurant in the Find list
- **THEN** the same view opens as when tapping its matchbook in a bowl

### Requirement: Restaurant actions in a menu
In the tapped matchbook view, a ••• button in the top bar SHALL open a menu with Edit note (Add a note when there is none), Move to another bowl and Delete restaurant. (New (not in PRD), decided by Smrithi, Dec 12, 2026, following the design: they aren't needed often, so a little out of the way is fine, as with the bowl's ••• menu)

#### Scenario: Open the restaurant menu
- **WHEN** the user taps ••• on a restaurant that has a note
- **THEN** a menu offers Edit note, Move to another bowl and Delete restaurant

#### Scenario: Menu without a note
- **WHEN** the user taps ••• on a restaurant with no note
- **THEN** the menu offers Add a note in place of Edit note

### Requirement: Apple's place card below the app's info
The tapped matchbook view SHALL show Apple's place card (photo, cuisine, rating, hours, directions) below the user's own info. It is Apple's view, so the app does not store or restyle its contents. The app adds no price level of its own; if Apple's card shows one, it stays. (PRD Req 9; price clarified by Smrithi, Dec 11, 2026)

#### Scenario: Place card position
- **WHEN** the tapped matchbook view opens
- **THEN** Apple's place card shows below the status and note

### Requirement: Matchbook color is a palette entry
Each restaurant SHALL store its matchbook color as a palette entry number, not as color values. The palette, a set of cover and stripe color pairs, is set in design and can be retuned in an update, which changes every matchbook using that entry. Entries keep their numbers: new ones are added at the end, and a retired entry is mapped to another in code. A retired entry is never picked for a new restaurant, and restaurants storing it count as using the entry it's mapped to (Smrithi, Dec 16, 2026). (New (not in PRD), decided by Smrithi, Dec 11, 2026)

#### Scenario: Palette retuned
- **WHEN** an app update changes the colors of one palette entry
- **THEN** every matchbook storing that entry shows the new colors, and no stored data changes

#### Scenario: Entry retired
- **WHEN** an app update retires a palette entry
- **THEN** matchbooks storing it show the entry it's mapped to

### Requirement: Picking a matchbook's color
A new restaurant's matchbook SHALL get the palette entry used least among the restaurants already in its bowl, skipping the covers its bowl skips: café mint, dinner red, bakery yellow, dessert pink, drinks periwinkle (its drink); fast casual and bowls the user makes skip none. Ties go to the earliest entry. Entries 1 to 10 have covers red, yellow, yellow, mint, mint, periwinkle, periwinkle, pink, cream, cream. (PRD Visual system; Smrithi, Dec 11, 2026; skips Dec 16, 2026, from the design)

#### Scenario: First in a bowl
- **WHEN** the user adds the first restaurant to the dinner bowl
- **THEN** its matchbook gets entry 2, the earliest that doesn't have a red cover

#### Scenario: Least used in the bowl
- **WHEN** the user adds a restaurant to the dessert bowl, where one palette entry hasn't been used yet
- **THEN** its matchbook gets that unused entry, unless its cover is pink

#### Scenario: Drinks skips periwinkle
- **WHEN** the user adds a restaurant to the drinks bowl, where entries 1 to 5 are each used once and 6 to 10 not at all
- **THEN** its matchbook gets entry 8, since 6 and 7 are periwinkle

#### Scenario: A bowl the user made skips nothing
- **WHEN** the user adds the first restaurant to a bowl they made
- **THEN** its matchbook gets entry 1

### Requirement: Color when moving to another bowl
When a restaurant moves to another bowl, its matchbook SHALL keep its palette entry unless the new bowl skips that entry's cover ("Picking a matchbook's color"); then it SHALL get a new entry, picked as for a new restaurant in that bowl. (decided by Smrithi, Dec 11, 2026)

#### Scenario: No clash
- **WHEN** the user moves a mint matchbook from café to dinner
- **THEN** it stays mint

#### Scenario: Clash with the new bowl
- **WHEN** the user moves a red matchbook into the dinner bowl
- **THEN** it gets a new palette entry, picked the same way as for a restaurant added to dinner

### Requirement: Color is never the only signal
In matchbooks and the tapped matchbook view, color SHALL NOT be the only signal of status: the match's look differs by status, and the tapped view shows the status in words. Map pins are the one exception (map-view). (PRD Req 9, Req 13)

#### Scenario: Status without color
- **WHEN** a user who can't tell the matchbook colors apart taps a matchbook
- **THEN** they can still tell its status from the words in the tapped view and from the match's look

## Open questions

- [ ] **What shows at launch with no connection?** The design system's "Flows and states" checklist says names, matches and notes still show with no connection. Under the specs, names aren't stored (design.md D1) and a matchbook stays hidden until its lookup succeeds, so a launch with no connection shows no matchbooks, list rows or pins, only the error with a retry. Places already looked up earlier in the same session keep showing. Doesn't block (design not drawn yet).
- [ ] **What does a stored palette number the palette doesn't have show?** Restaurants made on the debug screen store 0, and the design's entries are numbered 1 to 10. Doesn't block (needed when matchbooks are drawn, Milestone 4).
- [ ] **Which covers does a starting bowl skip if this version doesn't know its key?** A key added in a later update is treated like a bowl the user made, so it skips nothing. Found by the testing agent on task 3.5. Doesn't block (no effect with today's six bowls).

# Spec Delta

## Purpose

Shows each restaurant as a matchbook whose match reflects its status, so the user can see at a glance where they'd go back, and shows the restaurant's details when they tap it.

## ADDED Requirements

### Requirement: Matchbook appears only after its place is looked up
A restaurant's matchbook SHALL NOT appear until a lookup of its place succeeds; it then appears in its bowl in its newest-first position. This also covers a restaurant collecting "not found" days (design.md D3): it stays hidden until a lookup succeeds or it is removed. (New (not in PRD), decided by Smrithi, Dec 6, 2026; to be revisited using counts of hidden restaurants, see Open questions)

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
Each matchbook SHALL show its restaurant's status through the matchbook and its match. (PRD Req 5, Visual system)

| Status | Matchbook | Match |
| --- | --- | --- |
| Want to go | Faded pencil sketch in a faded version of its color | Fresh, red-tipped |
| Would go back | Full color | Lit and glowing |
| Wouldn't go back | Full color | Curled and blackened, with a wisp of smoke |

#### Scenario: Want to go
- **WHEN** a Want to go restaurant's matchbook is shown
- **THEN** it is a faded pencil sketch in a faded version of its color, with a fresh red-tipped match

#### Scenario: Would go back
- **WHEN** a Would go back restaurant's matchbook is shown
- **THEN** it is full color, with a lit, glowing match

#### Scenario: Wouldn't go back
- **WHEN** a Wouldn't go back restaurant's matchbook is shown
- **THEN** it is full color, with a curled, blackened match and a wisp of smoke

### Requirement: Matchbook face
Each matchbook SHALL show the restaurant's name and a simple design or pattern. Each matchbook SHALL have its own color, stored with the restaurant, so matchbooks are easy to tell apart. (PRD Visual system; color stored: restaurant-entries)

#### Scenario: Matchbook in a bowl
- **WHEN** a looked-up restaurant's matchbook is shown in its bowl
- **THEN** it shows the restaurant's name, a simple design or pattern, and its own color

### Requirement: Status change transition
When a restaurant's status changes, its match SHALL change to the new look with a simple crossfade. Full animations, such as the match being struck or burning out, are post-MVP. (PRD Visual system, Post-MVP; crossfade chosen over a quick flicker by Smrithi, Dec 6, 2026)

#### Scenario: Status changed
- **WHEN** the user changes a restaurant from Want to go to Would go back
- **THEN** the match changes from fresh to lit with a simple crossfade

### Requirement: Tapped matchbook view
Tapping a matchbook, in a bowl or the results list, SHALL show the restaurant's name, address, category and location, the user's note and its status in words. Changing status, editing and deleting start from this view. The button on a map pin's place card opens this same view. (PRD Req 9, Req 12, Req 13)

#### Scenario: Tap a matchbook
- **WHEN** the user taps a matchbook in a bowl
- **THEN** the restaurant's location, note and status in words show, with Apple's place card below them

#### Scenario: Tap a result
- **WHEN** the user taps a restaurant in the results list
- **THEN** the same view opens as when tapping its matchbook in a bowl

### Requirement: Apple's place card below the app's info
The tapped matchbook view SHALL show Apple's place card (photo, cuisine, rating, hours, directions) below the user's own info. It is Apple's view, so the app does not store or restyle its contents. There is no price level. (PRD Req 9)

#### Scenario: Place card position
- **WHEN** the tapped matchbook view opens
- **THEN** Apple's place card shows below the location, note and status

### Requirement: Color is never the only signal
In matchbooks and the tapped matchbook view, color SHALL NOT be the only signal of status: the match's look differs by status, and the tapped view shows the status in words. Map pins are the one exception (map-view). (PRD Req 9, Req 13)

#### Scenario: Status without color
- **WHEN** a user who can't tell the matchbook colors apart taps a matchbook
- **THEN** they can still tell its status from the words in the tapped view and from the match's look

## Open questions

- [ ] **Which counts measure hidden restaurants, so option C can be revisited?** Candidates: how many restaurants are hidden while collecting "not found" days, and for how many days; how many come back after a successful lookup (hidden, then found again, which is the case most likely to look like data loss); how many are removed after 3 days; how long restaurants stay hidden after launch before their lookup returns. Counts would not say which restaurant or place. Doesn't block (answer with `analytics`).
- [ ] **What result would make option C worth revisiting?** Options considered were A, a full matchbook with a placeholder for the name; B, a neutral matchbook with no color, match or name; and C, hidden until loaded (chosen). C never shows a nameless matchbook and matches map pins, but a restaurant collecting "not found" days can be missing for days and look like data loss. A possible trigger, for example, a share of users who had a restaurant hidden and then found again in a month. Doesn't block (answer with `analytics`).
- [ ] **Does a restaurant that hasn't been looked up show in the results list?** A row needs the name, which comes from the lookup. Doesn't block (answer with `filtering-results`).
- [ ] **How is each matchbook's color chosen?** For example, the next color in a set palette, or random; colors will repeat once there are more matchbooks than colors. Doesn't block. (Moved from restaurant-entries.)
- [ ] **What design or pattern goes on the matchbook face?** One design for all, or several? Blocks build (matchbook visuals).

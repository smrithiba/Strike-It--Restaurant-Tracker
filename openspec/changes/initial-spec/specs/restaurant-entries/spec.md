# Spec Delta

## Purpose

Lets a user log a restaurant they want to try or have been to, with one status, one bowl and an optional note, and keep that entry accurate over time.

## ADDED Requirements

### Requirement: Required and optional fields
A restaurant entry SHALL require a place, a status and a bowl. A note SHALL be the only optional field; the user fills in no other fields. (PRD Req 1)

#### Scenario: Save with required fields only
- **WHEN** the user picks a place, a status and a bowl and saves without a note
- **THEN** the restaurant is saved

#### Scenario: Missing a required field
- **WHEN** the user tries to save without a place, a status or a bowl
- **THEN** the restaurant is not saved

### Requirement: Add only by place search
A user SHALL add a restaurant only by searching by name in Apple Maps and saving one of the results; each result has a save option. Restaurants SHALL NOT be added by hand. Places Apple Maps doesn't have are out of scope. (PRD Req 9)

#### Scenario: Save from search
- **WHEN** the user types a restaurant name and taps save on a matching result
- **THEN** the add flow starts for that place, and the entry shows its name, address and category without the user typing them

#### Scenario: Place not in Apple Maps
- **WHEN** a restaurant the user wants does not appear in search results
- **THEN** the app offers no way to enter it by hand

### Requirement: Hide results without an Apple place ID
Search results that have no Apple place ID SHALL NOT be shown, so a place with no ID can't be added; the app couldn't look it up again or check it for duplicates. (PRD Req 9; design.md D1)

#### Scenario: Result has no place ID
- **WHEN** Apple Maps returns a search result without an Apple place ID
- **THEN** that result does not appear in the search list

### Requirement: Save starts with the status question
Tapping save on a search result SHALL ask one question with three answers: haven't been but want to go, been and would go back, or been and wouldn't go back. The answer SHALL set the status (Want to go, Would go back, Wouldn't go back), and the bowl and optional note steps follow. (PRD Req 9, Req 2)

#### Scenario: Answer sets status
- **WHEN** the user taps save on a result and answers "been and would go back"
- **THEN** the restaurant's status is set to Would go back and the bowl step follows

### Requirement: Suggest a bowl only on a clear category match
In the bowl step, the app SHALL suggest a bowl when the place's Apple Maps category clearly matches one; the user can pick any bowl instead. When no category clearly matches, or the place has none, the app SHALL make no suggestion and the user picks the bowl. (PRD Req 9; decided by Smrithi Nov 21, 2026)

Clear matches: Cafe -> café; Bakery -> bakery; Nightlife, Brewery, Winery, Distillery -> drinks. Restaurant and Food market get no suggestion, since they can't tell dinner, fast casual and dessert apart. Winery and Brewery may later move to no suggestion once real Apple Maps categories have been reviewed.

#### Scenario: Clear match
- **WHEN** the user saves a place whose Apple Maps category is Cafe and a café bowl exists
- **THEN** the bowl step suggests the café bowl, and the user can pick a different bowl

#### Scenario: No clear match
- **WHEN** the user saves a place whose Apple Maps category is Restaurant, or that has no category
- **THEN** the bowl step suggests no bowl and the user picks one

### Requirement: What is stored for each restaurant
The app SHALL store only the restaurant's Apple place ID plus the app's own fields (status, bowl, note, matchbook color, added and last-edited times, and a record of days its lookup returned "not found"). Name, address, coordinates and other place details SHALL NOT be stored; they are looked up again from Apple Maps. (PRD Constraints; design.md D1; matchbook color stored: New (not in PRD), decided by Smrithi Nov 21, 2026)

#### Scenario: Saved entry contents
- **WHEN** a restaurant is saved
- **THEN** its stored record holds the Apple place ID, status, bowl, note (if any), matchbook color, added time and last-edited time, and no Apple Maps place details

### Requirement: Exactly one status
Each restaurant SHALL have exactly one status: Want to go, Would go back, or Wouldn't go back. A restaurant can be added with any of the three. (PRD Req 2)

#### Scenario: Add with any status
- **WHEN** the user adds a restaurant and picks any of the three statuses
- **THEN** the restaurant is saved with that status

### Requirement: Change status freely
A user SHALL be able to change a restaurant's status from any status to any other at any time. Only the current status is kept; repeat visits and status history are not tracked. (PRD Req 2)

#### Scenario: Change status
- **WHEN** the user changes a Want to go restaurant to Wouldn't go back
- **THEN** the restaurant's status is Wouldn't go back and no record of the earlier status is kept

### Requirement: Optional short note
A user SHALL be able to add an optional note of up to 25 words. Typing past 25 words SHALL be blocked. (PRD Req 7)

#### Scenario: Note at the limit
- **WHEN** the user has typed 25 words in the note and tries to type another word
- **THEN** the extra word is not accepted

### Requirement: Exactly one bowl
Each restaurant SHALL sit in exactly one bowl. A user SHALL be able to move a restaurant to a different bowl. (PRD Req 3, Req 12)

#### Scenario: Move between bowls
- **WHEN** the user moves a restaurant from the café bowl to the dessert bowl
- **THEN** the restaurant appears only in the dessert bowl

### Requirement: No ratings or rankings
Entries SHALL have no star rating, score or ranking field. (PRD Req 4)

#### Scenario: Add screen
- **WHEN** the user adds or edits a restaurant
- **THEN** no rating, score or ranking control appears

### Requirement: Block duplicate entries
Adding a place that is already logged SHALL be blocked with a message saying it has already been added. A duplicate is a match on the Apple place ID, including the picked place's alternate IDs. Each chain location is its own entry. (PRD Req 9; alternate IDs: New (not in PRD), from Smrithi)

#### Scenario: Same place again
- **WHEN** the user picks a place whose Apple place ID, or one of its alternate IDs, matches a logged restaurant
- **THEN** the app shows an "already added" message and does not save a second entry

#### Scenario: Another location of a chain
- **WHEN** the user picks a different location of a chain they've already logged
- **THEN** the new location is saved as its own entry

### Requirement: Added and last-edited times
The app SHALL record when each restaurant was added and when it was last edited, to support the "most recently added or edited first" sort. Only a status change or adding a note SHALL update the last-edited time; moving bowls and changing the place SHALL NOT. (New (not in PRD), from Smrithi; supports PRD Req 10)

#### Scenario: Status changed
- **WHEN** the user changes a restaurant's status
- **THEN** its last-edited time updates and its added time does not change

#### Scenario: Note added
- **WHEN** the user adds a note to a restaurant that had none
- **THEN** its last-edited time updates

#### Scenario: Moved to another bowl
- **WHEN** the user moves a restaurant to a different bowl, or changes its place
- **THEN** its last-edited time does not change

### Requirement: Edit and delete
A user SHALL be able to edit or delete a restaurant in any status, after tapping into its matchbook. Editing covers status, bowl, note and the place itself (for example, to fix a wrong pick). (PRD Req 12)

#### Scenario: Fix a wrong place
- **WHEN** the user changes a restaurant's place to a different search result
- **THEN** the entry points to the new place and keeps its status, bowl and note

### Requirement: No duplicate check when changing a place (MVP)
In the MVP, changing a restaurant's place SHALL NOT run the duplicate check, so an edit can point two entries at the same place. Blocking duplicates on edit is post-MVP. (Decided by Smrithi, Nov 21, 2026)

#### Scenario: Edit to an already-logged place
- **WHEN** the user changes a restaurant's place to a place another entry already uses
- **THEN** the change is saved and no "already added" message appears

#### Scenario: Delete
- **WHEN** the user deletes a restaurant
- **THEN** it no longer appears in any bowl or results list

### Requirement: Remove restaurants whose place no longer exists
When a saved restaurant's place can no longer be found in Apple Maps, the app SHALL remove the restaurant (its matchbook and its map pin) without notifying the user. A place counts as gone only after its lookup returns a definite "not found" on 3 separate days the app is used, with no successful lookup in between; a successful lookup resets the count. Connection, throttling and server errors SHALL NOT count. (PRD Req 9; design.md D3)

#### Scenario: Not found on one day only
- **WHEN** a saved restaurant's lookup returns "not found" on one day
- **THEN** the restaurant is not removed

#### Scenario: Not found on 3 separate days
- **WHEN** a saved restaurant's lookup returns "not found" on 3 separate days the app is used, with no successful lookup in between
- **THEN** the restaurant is removed from its bowl, the results list and the map, and no notice is shown

#### Scenario: Found in between
- **WHEN** a saved restaurant's lookup returns "not found" on two days, then succeeds, then returns "not found" again
- **THEN** the count restarts at one and the restaurant is not removed

#### Scenario: Two "not found" results on the same day
- **WHEN** a saved restaurant's lookup returns "not found" twice on the same day
- **THEN** it counts as one day

#### Scenario: Lookup fails without a connection
- **WHEN** a saved restaurant's lookup fails because the phone has no connection
- **THEN** that failure does not count toward removal and the restaurant is not removed

### Requirement: Log in under a minute
Logging a restaurant SHALL take less than a minute, timed from tapping add through picking the place, status and bowl, including the places search. (PRD Req 8)

#### Scenario: Timed add
- **WHEN** a user taps add, searches, picks a place, a status and a bowl, and saves
- **THEN** the whole flow takes under a minute

### Requirement: No export
Data SHALL NOT be exportable. (PRD Req 12)

#### Scenario: Looking for export
- **WHEN** the user looks through the app's options
- **THEN** there is no export option

## Open questions

- [ ] **What does a restaurant look like while it's collecting "not found" days?** Decided: the same as the loading state, before a lookup returns (Smrithi, Dec 3, 2026). The loading state itself is still open in `matchbook-display`. Blocks build.
- [ ] **Is the suggested bowl pre-selected, or only highlighted for the user to tap?** Pre-selecting saves a tap toward the under-a-minute goal. Doesn't block (set in design).
- [ ] **Does editing or clearing an existing note update the last-edited time, or only adding a note where there was none?** Doesn't block.
- [ ] **How is each matchbook's color chosen?** For example, the next color in a set palette, or random; colors will repeat once there are more matchbooks than colors. Doesn't block (answer with `matchbook-display`).
- [ ] **Duplicates created through iCloud sync:** the same place saved on two devices can become two entries after sync, because iCloud-synced storage can't enforce a unique place ID. How are they merged? Doesn't block (answer with `storage-sync`).
- [ ] **Does deleting a restaurant ask for confirmation?** The PRD specifies a warning only for deleting a bowl. Doesn't block.
- [ ] **When a lookup returns the place under a new primary ID, does the app update its stored ID?** Place IDs can change over time, and an old ID can show up in a place's alternate IDs. Doesn't block (technical; decide in design.md).

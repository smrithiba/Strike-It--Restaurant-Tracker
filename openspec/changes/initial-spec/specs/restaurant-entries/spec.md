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

### Requirement: Add search shows food and drink places only
The add search SHALL return only places in Apple Maps' food and drink categories: Cafe, Bakery, Restaurant, Food market, Nightlife, Brewery, Winery and Distillery (the categories "Suggest a bowl only on a clear category match" reads). A place Apple files under another category, such as a hotel bar filed as a hotel, can't be added; this is accepted for the MVP and checked in testing. (Decided by Smrithi, Dec 17, 2026: food and drink is what the app is for, and fewer results are easier to scan)

#### Scenario: Food and drink only
- **WHEN** the user searches a name that matches both a café and a parking garage
- **THEN** only the café appears in the results

### Requirement: Add search favors nearby places
When location access is allowed, the add search SHALL favor places near the user. The first time Add a place opens, the app SHALL ask for location access, unless it has already been asked. With access off, results SHALL NOT be biased by location, and the user can still find any place by name. (Decided by Smrithi, Dec 17, 2026: it narrows a common name to the right location instead of matches anywhere in the world; asking in Add a place makes that work from the first search, instead of waiting until someone opens the map)

#### Scenario: First time in Add a place
- **WHEN** the user opens Add a place for the first time and location access hasn't been asked for yet
- **THEN** the app asks for location access before the first search

#### Scenario: Location allowed
- **WHEN** location access is allowed and the user searches a chain's name
- **THEN** the nearest locations appear first

#### Scenario: Location off
- **WHEN** location access is off and the user searches a restaurant's name
- **THEN** matching places still appear, not ordered by distance

#### Scenario: Place not in Apple Maps
- **WHEN** a restaurant the user wants does not appear in search results
- **THEN** the app offers no way to enter it by hand

### Requirement: Add search shows its progress
While the user types in Add a place, the search SHALL show "Searching Apple Maps…". Only after a short pause with no results SHALL it show "Couldn't find that spot. Try the street or neighborhood.", so the message doesn't flash while typing. The pause is a constant tuned on a device; the design assumes about a second. (New (not in PRD), decided by Smrithi, Dec 12, 2026, following the design)

#### Scenario: Typing
- **WHEN** the user is typing a restaurant name
- **THEN** "Searching Apple Maps…" shows until results arrive

#### Scenario: Nothing found
- **WHEN** the user stops typing and no results come back after the pause
- **THEN** the nothing-found message shows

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

### Requirement: Suggested bowl is pre-selected
When the app suggests a bowl, the bowl step SHALL open with that bowl already picked and a short note saying why, for example "Apple Maps says café, so it's picked for you." The user can tap another bowl to change it, or save right away. With no suggestion and no starting bowl (see below), no bowl is picked. (New (not in PRD), decided by Smrithi, Dec 12, 2026: saves a tap toward logging in under a minute, PRD Req 8; follows the design)

#### Scenario: Save with the suggestion
- **WHEN** the user saves a place whose Apple Maps category is Cafe and reaches the bowl step
- **THEN** the café bowl is already picked, and they can save without tapping a bowl

#### Scenario: Change the suggestion
- **WHEN** the café bowl is pre-picked and the user taps the dessert bowl
- **THEN** the dessert bowl is picked instead, and the restaurant saves to dessert

#### Scenario: No suggestion
- **WHEN** the user saves a place whose Apple Maps category is Restaurant
- **THEN** no bowl is picked, and Save waits until they pick one

### Requirement: Adding from inside a bowl picks that bowl
When the user starts adding from inside a bowl, the bowl step SHALL open with that bowl picked, in place of any Apple Maps suggestion, with a note such as "You started in dessert, so it's picked for you." The user can tap another bowl to change it. (New (not in PRD), decided by Smrithi, Dec 12, 2026, following the design: someone who opened a bowl and tapped Add is already thinking of that kind of place)

#### Scenario: Start in a bowl
- **WHEN** the user taps Add a place inside the dessert bowl and saves a place whose Apple Maps category is Cafe
- **THEN** the bowl step opens with dessert picked, not café

#### Scenario: Start in Find
- **WHEN** the user adds a place from Find's search or a map pin
- **THEN** no starting bowl applies, and the Apple Maps suggestion rule decides what's picked

### Requirement: After adding from inside a bowl
When the user adds from inside a bowl, the add sheet SHALL stay open after each save so they can add more. On Done, they SHALL be back in that bowl with the new matchbooks first, and nothing drops into the bowl. (New (not in PRD), decided by Smrithi, Dec 12, 2026, following the design: adding several places to one bowl stays easy, and the bowl's vessel is too small at the top of the screen for a drop)

#### Scenario: Keep adding
- **WHEN** the user saves a place after tapping Add a place inside the dessert bowl
- **THEN** the add sheet stays open for another add

#### Scenario: Done
- **WHEN** the user has saved two places from inside the dessert bowl and taps Done
- **THEN** they are back in the dessert bowl with those two matchbooks first, and no drop animation plays

### Requirement: What is stored for each restaurant
The app SHALL store only the restaurant's Apple place ID plus the app's own fields (status, bowl, note, matchbook color as a palette entry (`matchbook-display`), added and last-edited times, and a record of days its lookup returned "not found"). Name, address, coordinates and other place details SHALL NOT be stored; they are looked up again from Apple Maps. (PRD Constraints; design.md D1; matchbook color stored: New (not in PRD), decided by Smrithi Nov 21, 2026)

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
The app SHALL record when each restaurant was added and when it was last edited, to support the "most recently added or edited first" sort. Only a status change or adding a note SHALL update the last-edited time; moving bowls SHALL NOT. (New (not in PRD), from Smrithi; supports PRD Req 10)

#### Scenario: Status changed
- **WHEN** the user changes a restaurant's status
- **THEN** its last-edited time updates and its added time does not change

#### Scenario: Note added
- **WHEN** the user adds a note to a restaurant that had none
- **THEN** its last-edited time updates

#### Scenario: Moved to another bowl
- **WHEN** the user moves a restaurant to a different bowl
- **THEN** its last-edited time does not change

### Requirement: Edit and delete
A user SHALL be able to edit or delete a restaurant in any status, after tapping into its matchbook. Editing covers status, bowl and note. A restaurant's place SHALL NOT be changeable; to fix a wrong pick, the user deletes the entry and adds the right place. (PRD Req 12; place changes removed by Smrithi, Dec 8, 2026)

#### Scenario: No place change
- **WHEN** the user opens a restaurant's edit options
- **THEN** they can change its status, bowl and note, and there is no option to change its place

#### Scenario: Fix a wrong pick
- **WHEN** the user saved the wrong place
- **THEN** they delete that entry and add the right place, which runs the usual duplicate check

#### Scenario: Delete
- **WHEN** the user deletes a restaurant
- **THEN** it no longer appears in any bowl or the Find list

### Requirement: Remove restaurants whose place no longer exists
When a saved restaurant's place can no longer be found in Apple Maps, the app SHALL remove the restaurant (its matchbook and its map pin) without notifying the user. A place counts as gone only after its lookup returns a definite "not found" on 3 separate days the app is used, with no successful lookup in between; a successful lookup resets the count. Connection, throttling and server errors SHALL NOT count. (PRD Req 9; design.md D3)

#### Scenario: Not found on one day only
- **WHEN** a saved restaurant's lookup returns "not found" on one day
- **THEN** the restaurant is not removed

#### Scenario: Not found on 3 separate days
- **WHEN** a saved restaurant's lookup returns "not found" on 3 separate days the app is used, with no successful lookup in between
- **THEN** the restaurant is removed from its bowl, the Find list and the map, and no notice is shown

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

- [ ] **Does editing or clearing an existing note update the last-edited time, or only adding a note where there was none?** Doesn't block.
- [ ] **Does deleting a restaurant ask for confirmation?** The PRD specifies a warning only for deleting a bowl. The design system's Voice table has confirmation copy for it ("Delete The Long Table? Its note goes with it."), though the screen isn't drawn yet. Doesn't block.
- [ ] **Does the spec take on the design's after-save behavior?** The design (decided Dec 2026) keeps the user where they started. From Bowls, the add sheet stays open on the same search with an "Added to café." note and Undo, and new matchbooks drop into their bowls when the sheet closes. From Find, a quiet confirm shows the same note. No spec covers staying on the search, Undo or the drop. Adding from inside a bowl is now decided ("After adding from inside a bowl"); the Bowls home and Find are still open. Doesn't block.

# Spec Delta

## Purpose

Groups each user's restaurants into categories shown as bowls, so they can browse by type of place and see at a glance how full each category is.

## ADDED Requirements

### Requirement: Starting bowls
A new user SHALL start with six bowls: café, dinner, fast casual, bakery, dessert and drinks. (PRD Req 3; confirmed as the defaults by Smrithi, Nov 21, 2026)

#### Scenario: First launch
- **WHEN** a user opens the app for the first time
- **THEN** the home page shows the six starting bowls, each empty

### Requirement: Add and rename bowls
A user SHALL be able to add new bowls and rename any bowl, including the starting bowls. (PRD Req 3)

#### Scenario: Add a bowl
- **WHEN** the user adds a bowl named "brunch"
- **THEN** a brunch bowl appears on the home page and can be picked when adding a restaurant

#### Scenario: Rename a bowl
- **WHEN** the user renames the drinks bowl to "bars"
- **THEN** the bowl shows as "bars" and keeps all its restaurants

### Requirement: Make a bowl from Bowls or the add flow
The New bowl button on Bowls and the New bowl pill in Which bowl? SHALL open the same sheet, which shows the new bowl in its color. A bowl made from Which bowl? SHALL be picked for the place being added, with the status and note kept. Cancel changes nothing. (New (not in PRD), decided by Smrithi, Dec 12, 2026, following the design)

#### Scenario: Make a bowl while adding
- **WHEN** the user picks Would go back, types a note, taps New bowl, names it "brunch" and taps Make bowl
- **THEN** Which bowl? shows brunch picked, with Would go back and the note still there

#### Scenario: Cancel
- **WHEN** the user opens New bowl and taps Cancel
- **THEN** no bowl is made and Which bowl? is unchanged

### Requirement: Bowl names
A bowl name SHALL keep the case it's typed in and be at most 20 characters. An empty name, or one already used by any bowl ignoring case, SHALL NOT be accepted: Make bowl stays unavailable, and a used name shows a message as it's typed. Renaming a bowl follows the same rules. (New (not in PRD), decided by Smrithi, Dec 12, 2026, following the design)

#### Scenario: Case kept
- **WHEN** the user makes a bowl named "Late Night"
- **THEN** the bowl is named "Late Night"

#### Scenario: Name already used
- **WHEN** the user types "Café" while a café bowl exists
- **THEN** a message says the name is used, and Make bowl can't be tapped

#### Scenario: Empty name
- **WHEN** the name field is empty
- **THEN** Make bowl can't be tapped

#### Scenario: Rename to a used name
- **WHEN** the user renames the dessert bowl to "dinner" while a dinner bowl exists
- **THEN** the rename isn't accepted and the same message shows

### Requirement: First-launch caption
Until the first place is saved, on any device, the Bowls home SHALL show "Add a place you love, or one you want to try." above Add a place. On a new device that is downloading the user's places from iCloud, the download note shows instead. (New (not in PRD), decided by Smrithi, Dec 12, 2026, following the design)

#### Scenario: Nothing saved yet
- **WHEN** a new user opens Bowls
- **THEN** the caption shows above Add a place

#### Scenario: First place saved
- **WHEN** the user saves their first place
- **THEN** the caption no longer shows

### Requirement: Delete a bowl with a warning
Deleting a bowl SHALL delete all its matchbooks. Before deleting, the app SHALL show a pop-up warning that all the bowl's restaurants will be deleted, with a button to move restaurants to another bowl first. (PRD Req 3; the move button decided by Smrithi, Dec 14, 2026)

#### Scenario: Delete a bowl with restaurants
- **WHEN** the user deletes a bowl that holds restaurants
- **THEN** a pop-up first warns that all its restaurants will be deleted, and offers a button to move restaurants to another bowl

#### Scenario: Confirm delete
- **WHEN** the user confirms the delete
- **THEN** the bowl and all its restaurants are removed

### Requirement: Rename and delete from inside a bowl
Inside a bowl, a ••• button in the top bar SHALL open a menu with Rename bowl and Delete bowl. Deleting shows the warning in "Delete a bowl with a warning". (PRD Req 3; decided by Smrithi, Dec 12, 2026, following the design: rare actions that shouldn't take space on the screen)

#### Scenario: Open the bowl menu
- **WHEN** the user opens the dessert bowl and taps •••
- **THEN** a menu offers Rename bowl and Delete bowl

### Requirement: Fill levels
Each bowl SHALL show how full it is by its number of restaurants, not an exact count: empty with none, one matchbook for 1, two matchbooks for 2, then growing (3 to 5), half full (6 to 8) and overflowing (9 or more). (PRD Req 6; growing range confirmed by Smrithi, Nov 21, 2026)

#### Scenario: Empty bowl
- **WHEN** a bowl has no restaurants
- **THEN** it shows as an empty bowl

#### Scenario: Growing
- **WHEN** a bowl has 4 restaurants
- **THEN** it shows the growing level

#### Scenario: Half full
- **WHEN** a bowl has 7 restaurants
- **THEN** it shows the half-full level

#### Scenario: Overflowing
- **WHEN** a bowl has 9 or more restaurants
- **THEN** it shows the overflowing level

### Requirement: Drawn matchbooks are decoration
The matchbooks drawn inside a bowl on the home page SHALL be decoration: they show only the fill level, not the bowl's restaurants' own colors or statuses. (New (not in PRD), decided by Smrithi, Dec 6, 2026)

#### Scenario: Bowl with restaurants
- **WHEN** a bowl holding three Would go back restaurants is shown on the home page
- **THEN** its drawn matchbooks show the growing level and need not match those restaurants' colors or statuses

### Requirement: Fill level counts only shown restaurants
A bowl's fill level SHALL count only restaurants whose matchbooks are showing; restaurants hidden until a lookup succeeds (`matchbook-display`) don't count. (New (not in PRD), decided by Smrithi, Dec 6, 2026)

#### Scenario: Hidden restaurants don't count
- **WHEN** a bowl holds 4 restaurants and 2 of them haven't been looked up yet
- **THEN** it shows two matchbooks, and moves to the growing level once their lookups succeed

### Requirement: Bowl contents newest first
Tapping a bowl SHALL show the matchbooks of its restaurants, newest added first. (PRD Req 6; newest first decided by Smrithi, Nov 21, 2026)

#### Scenario: Open a bowl
- **WHEN** the user taps a bowl holding restaurants added on Monday and Wednesday
- **THEN** the Wednesday restaurant's matchbook shows before the Monday one

### Requirement: No bowls on this device
When a device has no bowls, the Bowls home SHALL show "No bowls on this phone yet." with two buttons: New bowl, and Bring back the starting bowls. Bring back the starting bowls SHALL save whichever of the six starting bowls are missing, with their starting keys, so they merge with their iCloud copies when iCloud is on again, as on a new device (`storage-sync`). If that save fails, the home SHALL also show "Couldn't save. Your phone may be out of space." and keep both buttons. The same screen shows if the starting bowls couldn't be saved at first launch; the app also still tries again at the next launch. A starting bowl the user had deleted comes back this way until iCloud syncs its deleted list, as on a new device. (New (not in PRD), decided by Smrithi, Dec 16, 2026: someone who turns iCloud off after using the app still gets the starting bowls as scaffolding, and bowls brought back merge cleanly when iCloud returns, unlike a bowl they make themselves, such as a second "café", which never merges. One screen covers both cases, so there's no separate error screen.)

#### Scenario: iCloud turned off
- **WHEN** iCloud is turned off for the app and the phone's copy of the user's data is wiped
- **THEN** Bowls shows "No bowls on this phone yet." with New bowl and Bring back the starting bowls

#### Scenario: Bring back the starting bowls
- **WHEN** the user taps Bring back the starting bowls on a device with no bowls
- **THEN** the six starting bowls show, each empty, with their own vessels

#### Scenario: iCloud on again
- **WHEN** the user brought back the starting bowls and then turns iCloud back on
- **THEN** each starting bowl merges with its copy from iCloud, so no starting bowl shows twice

#### Scenario: Save fails
- **WHEN** the user taps Bring back the starting bowls and the save fails
- **THEN** "Couldn't save. Your phone may be out of space." shows, and both buttons stay

#### Scenario: Starting bowls not saved at first launch
- **WHEN** the starting bowls can't be saved on the app's first launch
- **THEN** Bowls shows the no-bowls screen, and the app tries again at the next launch

### Requirement: A vessel per bowl
Each starting bowl SHALL have its own vessel representing the type of place: café, a striped cup and saucer; dinner, an enamel cocotte; fast casual, a kraft takeout bag; bakery, a woven basket with a cloth over the front; dessert, a sundae dish; drinks, a martini glass with an olive. (PRD Visual system; set by Smrithi in the design canvas, Dec 6, 2026)

#### Scenario: Starting vessels
- **WHEN** a new user sees the home page
- **THEN** each starting bowl shows its own vessel, for example a sundae dish for dessert

### Requirement: Vessels for user-created bowls
A bowl the user creates SHALL get a plain glazed bowl in one of six colors, assigned automatically: terracotta, sage, lavender, cobalt, teal, rose. Colors repeat after six. (PRD Visual system; set by Smrithi, Dec 6, 2026)

#### Scenario: User-created bowl
- **WHEN** the user creates two new bowls
- **THEN** both are plain glazed bowls, each in a different color

#### Scenario: Seventh user-created bowl
- **WHEN** the user creates a seventh bowl
- **THEN** its color repeats one of the six

## Open questions

- [ ] **Are disabled buttons read out by VoiceOver, and is the used-name message announced as it appears?** The design asks for both; the PRD lists VoiceOver work under Post-MVP. Doesn't block.
- [ ] **When lookups return after launch and a bowl moves up a level, does it change instantly or with a short animation?** Doesn't block (design).
- [ ] **In what order are bowls shown on the home page?** Doesn't block.
- [ ] **What does the delete warning's move button do?** The pop-up has one (Smrithi, Dec 14, 2026); still open: whether it moves all the bowl's restaurants or lets the user pick some, and whether the destination can be a new bowl as well as an existing one. The screens need design. Doesn't block (needed by task 4.2).
- [ ] **Which bowl gets the Apple-category suggestion after a starting bowl is renamed or deleted?** For example, if "drinks" is renamed "bars", do Nightlife places still suggest it? Doesn't block.
- [ ] **Which color does a new bowl get after bowls have been deleted?** "Assigned automatically" and "colors repeat after six" don't say whether the next color follows the newest bowl still there, the number of bowls, or every bowl ever made. The debug screen (task 1.10) takes the color after the newest user-created bowl on the device; that isn't a product decision. Doesn't block; decide before task 3.6.

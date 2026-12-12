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

### Requirement: Delete a bowl with a warning
Deleting a bowl SHALL delete all its matchbooks. Before deleting, the app SHALL warn the user and suggest moving any matchbooks they want to keep to another bowl. (PRD Req 3)

#### Scenario: Delete a bowl with restaurants
- **WHEN** the user deletes a bowl that holds restaurants
- **THEN** the app first warns that its matchbooks will be deleted and suggests moving any to keep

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

- [ ] **When lookups return after launch and a bowl moves up a level, does it change instantly or with a short animation?** Doesn't block (design).
- [ ] **In what order are bowls shown on the home page?** Doesn't block.
- [ ] **How does the delete warning help move matchbooks?** For example, a "move first" option that opens a list to pick from. Doesn't block.
- [ ] **Which bowl gets the Apple-category suggestion after a starting bowl is renamed or deleted?** For example, if "drinks" is renamed "bars", do Nightlife places still suggest it? Doesn't block.

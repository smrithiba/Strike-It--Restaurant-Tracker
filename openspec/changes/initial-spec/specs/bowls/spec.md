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

### Requirement: Bowl contents newest first
Tapping a bowl SHALL show the matchbooks of its restaurants, newest added first. (PRD Req 6; newest first decided by Smrithi, Nov 21, 2026)

#### Scenario: Open a bowl
- **WHEN** the user taps a bowl holding restaurants added on Monday and Wednesday
- **THEN** the Wednesday restaurant's matchbook shows before the Monday one

### Requirement: A vessel per bowl
Each starting bowl SHALL have its own vessel representing the type of place (for example, a martini glass for drinks). A bowl the user creates SHALL get a baseline vessel, in a different color for each new bowl. (PRD Visual system)

#### Scenario: User-created bowl
- **WHEN** the user creates two new bowls
- **THEN** both use the baseline vessel, each in a different color

## Open questions

- [ ] **Does a bowl's fill level count restaurants whose matchbooks are hidden** (not looked up yet, or collecting "not found" days; see `matchbook-display`)? Blocks build.
- [ ] **Default vessel for each starting bowl.** Smrithi to provide (only drinks, a martini glass, is set so far). Blocks build (bowl visuals).
- [ ] **In what order are bowls shown on the home page?** Doesn't block.
- [ ] **How does the delete warning help move matchbooks?** For example, a "move first" option that opens a list to pick from. Doesn't block.
- [ ] **Which bowl gets the Apple-category suggestion after a starting bowl is renamed or deleted?** For example, if "drinks" is renamed "bars", do Nightlife places still suggest it? Doesn't block.

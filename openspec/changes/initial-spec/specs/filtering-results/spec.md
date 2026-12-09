# Spec Delta

## Purpose

Lets a user quickly find places they'd go back to, or want to try, by filtering their restaurants by location, status and type (bowl), with results in a plain list that's fast to scan when plans come together quickly (PRD P4).

## ADDED Requirements

### Requirement: Filter across all bowls from the home page
From the home page, a user SHALL be able to filter restaurants from every bowl by location, status, type (meaning bowl), or any combination, for example Would go back cafés near me. (PRD Req 10)

#### Scenario: Combined filters
- **WHEN** the user filters the home page by Would go back, the café bowl and their current location
- **THEN** the results show only Would go back restaurants in the café bowl near them

### Requirement: Several statuses and bowls at once
A user SHALL be able to select more than one status and more than one bowl in a filter. A restaurant matches when it has any selected status, is in any selected bowl and, if the location filter is on, is near the chosen location. (New (not in PRD), decided by Smrithi, Dec 6, 2026)

#### Scenario: Two statuses
- **WHEN** the user selects Want to go and Would go back
- **THEN** restaurants with either status appear, and Wouldn't go back restaurants don't

#### Scenario: Statuses and bowls together
- **WHEN** the user selects Would go back, the café bowl and the bakery bowl
- **THEN** only Would go back restaurants in the café or bakery bowl appear

### Requirement: Filter inside a bowl
Inside a bowl, a user SHALL be able to filter that bowl's restaurants by location and status. A bowl has no type filter, since type means bowl. (PRD Req 10)

#### Scenario: Filter one bowl
- **WHEN** the user opens the dessert bowl and filters by Want to go
- **THEN** the results list shows only Want to go restaurants from the dessert bowl

### Requirement: Results in a plain list
Filtered results, from the home page or inside a bowl, SHALL appear in a separate results view as a plain list showing each restaurant's name, status and bowl, not as matchbooks. Each row shows its status as a small match (fresh, lit or burnt out) beside the status in words. (PRD Req 10; match icon decided by Smrithi, Dec 6, 2026)

#### Scenario: Results view
- **WHEN** the user applies any filter
- **THEN** a separate results view opens listing each matching restaurant's name, status (a small match plus the status in words) and bowl

### Requirement: Results show only looked-up restaurants
A restaurant SHALL appear in the results list only after a lookup of its place succeeds, the same as matchbooks in bowls and pins on the map. While any restaurant that could match hasn't been looked up yet, the results view SHALL show a small loading note. (New (not in PRD), decided by Smrithi, Dec 6, 2026; follows `matchbook-display` and design.md D1)

#### Scenario: Lookups still pending
- **WHEN** the user filters by Would go back right after launch and some restaurants haven't been looked up yet
- **THEN** the list shows only looked-up matches, with a loading note, and the others join the list as their lookups succeed

#### Scenario: All lookups done
- **WHEN** every restaurant has been looked up
- **THEN** the loading note doesn't show

### Requirement: Location filter
The location filter SHALL use the user's current location by default. The user SHALL be able to choose a different location instead, for example when location access isn't allowed or when planning for a trip. The MVP has no other travel features. (PRD Req 10)

#### Scenario: Default location
- **WHEN** the user turns on the location filter with location access allowed
- **THEN** it uses their current location

#### Scenario: Location access not allowed
- **WHEN** the user turns on the location filter without location access
- **THEN** they can choose a different location to filter by

### Requirement: One fixed distance for "near"
In the MVP, the location filter SHALL match restaurants within one fixed walking distance, about 1 mile, of the chosen location; the user doesn't pick the distance. A few preset distances, for example walking, nearby and across town, are post-MVP. (New (not in PRD), decided by Smrithi, Dec 6, 2026: most expected users live in cities; about 1 mile of walking, decided by Smrithi, Dec 6, 2026; walking distance: design.md D4)

#### Scenario: Within the distance
- **WHEN** the user filters by location
- **THEN** only restaurants within about 1 mile of walking from that location appear, and no distance control is shown

### Requirement: Driving route when no walking route exists
When Apple Maps can't find a walking route from the chosen location to a restaurant, for example across water, the location filter SHALL use the driving route instead, with the same limit of about 1 mile. (New (not in PRD), decided by Smrithi, Dec 6, 2026; design.md D4)

#### Scenario: No walking route
- **WHEN** a restaurant can't be reached on foot from the chosen location
- **THEN** the filter checks its driving route instead, and the restaurant matches if that route is about 1 mile or less

### Requirement: Choose a different location
To filter by a location other than where they are, the user SHALL search for a place by name (for example a neighborhood, city, address or landmark) and can then adjust a pin on a map to set the exact spot. (New (not in PRD), decided by Smrithi, Dec 6, 2026)

#### Scenario: Search, then adjust
- **WHEN** the user searches for a hotel's address and drags the pin a block over
- **THEN** the location filter uses the pin's final spot

#### Scenario: Search only
- **WHEN** the user searches for a neighborhood and doesn't move the pin
- **THEN** the location filter uses the spot the search returned

### Requirement: A searched city covers the whole city
When the chosen location is a city the user searched for, the location filter SHALL match restaurants inside that city's area, as Apple Maps returns it, instead of within about 1 mile of walking. (New (not in PRD), decided by Smrithi, Dec 6, 2026: planning a trip needs more than a mile)

#### Scenario: Plan a trip to a city
- **WHEN** the user searches for Chicago as the location
- **THEN** restaurants anywhere in Chicago's area appear, not only those within a mile of downtown

#### Scenario: Search a hotel instead
- **WHEN** the user searches for a hotel's address
- **THEN** the filter uses about 1 mile of walking from the hotel

### Requirement: Clear filters
A user SHALL be able to clear filters with a clear-filters button and/or by tapping an applied filter again. (PRD Req 10)

#### Scenario: Remove one filter
- **WHEN** the user taps an applied status filter again
- **THEN** that filter is removed and the results update

### Requirement: Tap a result
Tapping a restaurant in the results list SHALL open the same view as tapping its matchbook in a bowl. (PRD Req 10; view defined in `matchbook-display`)

#### Scenario: Open from results
- **WHEN** the user taps a restaurant in the results list
- **THEN** its tapped matchbook view opens

### Requirement: Fixed sort
Results SHALL be sorted most recently added or edited first, by the later of each restaurant's added and last-edited times. "Edited" means a status change or adding a note; moving to another bowl doesn't count. Users SHALL NOT be able to change the sort. (PRD Req 10; last-edited rules in `restaurant-entries`)

#### Scenario: Recent edit moves up
- **WHEN** a restaurant added last month has its status changed today, and another was added yesterday
- **THEN** the restaurant changed today appears first

#### Scenario: Bowl move doesn't reorder
- **WHEN** the user moves a restaurant to another bowl
- **THEN** its place in the sort doesn't change

### Requirement: No matches
When no restaurants match the applied filters, the results view SHALL show a message such as "No restaurants match these filters." Final wording is set in design. (PRD Req 10)

#### Scenario: Nothing matches
- **WHEN** the user applies filters that no restaurant matches
- **THEN** the results view shows the no-matches message

## Open questions

- [ ] **If there is no driving route either, is the restaurant left out?** Doesn't block.
- [ ] **Do other large areas get the same treatment as a city**, for example a state or country, or a large neighborhood? Doesn't block.
- [ ] **If the user searches for a city and then drags the pin, does the filter switch to about 1 mile of walking around the pin, or keep the city's area?** Doesn't block.
- [ ] **Clear-filters button, tapping an applied filter again, or both?** The PRD says "and/or." Doesn't block.
- [ ] **Do filters stay applied when the user leaves the results view and comes back?** Doesn't block.
- [ ] **The design puts filtering in a Find tab, not on the home page.** Find opens as a list of all your places, newest first, with filters on top. The PRD (Req 10) filters from the home page and opens results once a filter is applied. Which way? Doesn't block. (Design vs PRD, found Dec 8, 2026.)
- [ ] **The design has no location filter.** Find shows exactly two filter bubbles, the match and bowl. The PRD (Req 10) and this spec require a location filter. A third bubble, or somewhere else? Doesn't block. (Design vs PRD, found Dec 8, 2026.)
- [ ] **The design adds a search of your own places by name** ("Search your places" in Find), which the PRD doesn't have. Add it to the spec? Doesn't block. (Design vs PRD, found Dec 8, 2026.)

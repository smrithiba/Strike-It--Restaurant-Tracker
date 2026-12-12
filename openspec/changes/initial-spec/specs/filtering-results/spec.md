# Spec Delta

## Purpose

Lets a user quickly find places they'd go back to, or want to try, by filtering their restaurants by location, status and type (bowl), with results in a plain list that's fast to scan when plans come together quickly (PRD P4).

## ADDED Requirements

### Requirement: Filter across all bowls in Find
In the Find tab, a user SHALL be able to filter restaurants from every bowl by location, status, type (meaning bowl), or any combination, for example Would go back cafés near me. (PRD Req 10; Find tab decided by Smrithi, Dec 11, 2026, following the design)

#### Scenario: Combined filters
- **WHEN** the user filters Find by Would go back, the café bowl and their current location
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
- **THEN** a list shows only Want to go restaurants from the dessert bowl

### Requirement: Inside a bowl, a filter turns matchbooks into a list
Inside a bowl with no filter on, its matchbooks SHALL show. Once any filter is on, they SHALL become a list of Find's rows without the bowl name, since every row is in this bowl, with a Clear button beside the bowl's name. An empty bowl SHALL show no filters. (PRD Req 10; decided by Smrithi, Dec 12, 2026, following the design)

#### Scenario: Filter on in a bowl
- **WHEN** the user turns on the Would go back filter inside the café bowl
- **THEN** the matchbooks become a list of rows showing the match icon, name and status, with no bowl name

#### Scenario: Clear in a bowl
- **WHEN** the user taps Clear beside the bowl's name
- **THEN** the filters turn off and the matchbooks show again

#### Scenario: Empty bowl
- **WHEN** the user opens a bowl with no restaurants
- **THEN** no filter bubbles show

### Requirement: A bowl's filters start fresh
A bowl's filters SHALL stay on while the user is in that bowl, including opening a restaurant from it and coming back. They SHALL clear when the user goes back to Bowls or the app is launched again. They are separate from Find's filters. (New (not in PRD), decided by Smrithi, Dec 12, 2026, following the design: coming back to a bowl later shouldn't show a filtered list the user forgot setting)

#### Scenario: Open a restaurant and come back
- **WHEN** the user filters the café bowl by Would go back, opens a restaurant and goes back
- **THEN** the Would go back filter is still on

#### Scenario: Back to Bowls
- **WHEN** the user filters the café bowl, goes back to Bowls and opens café again
- **THEN** no filters are on

#### Scenario: Separate from Find
- **WHEN** the user has the bakery filter on in Find and filters the café bowl by Want to go
- **THEN** Find still shows only its bakery filter, and the café bowl only its Want to go filter

### Requirement: Results in a plain list
The Find tab SHALL list the user's restaurants from every bowl as a plain list showing each restaurant's name, status and bowl, not as matchbooks; filters narrow the list. Filtering inside a bowl shows its results in the same kind of list. Each row shows its status as a small match (fresh, lit or burnt out) beside the status in words. (PRD Req 10; match icon decided by Smrithi, Dec 6, 2026; Find tab decided by Smrithi, Dec 11, 2026)

#### Scenario: Open Find
- **WHEN** the user opens the Find tab with no filters on
- **THEN** it lists every looked-up restaurant's name, status (a small match plus the status in words) and bowl

#### Scenario: Apply a filter
- **WHEN** the user applies any filter in Find
- **THEN** the list narrows to the matching restaurants

### Requirement: Results show only looked-up restaurants
A restaurant SHALL appear in the Find list only after a lookup of its place succeeds, the same as matchbooks in bowls and pins on the map. While any restaurant that could match hasn't been looked up yet, the list SHALL show a small loading note. (New (not in PRD), decided by Smrithi, Dec 6, 2026; follows `matchbook-display` and design.md D1)

#### Scenario: Lookups still pending
- **WHEN** the user filters by Would go back right after launch and some restaurants haven't been looked up yet
- **THEN** the list shows only looked-up matches, with a loading note, and the others join the list as their lookups succeed

#### Scenario: All lookups done
- **WHEN** every restaurant has been looked up
- **THEN** the loading note doesn't show

### Requirement: Location filter
The location filter SHALL use the user's current location by default. The user SHALL be able to choose a different location instead, for example when location access isn't allowed or when planning for a trip. The MVP has no other travel features. In Find, location is the third filter bubble, after the match and bowl. (PRD Req 10; bubble decided by Smrithi, Dec 11, 2026, following the design)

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

### Requirement: Location sheet
The location bubble SHALL open a sheet with two choices: Near me (the default) and Somewhere else, which shows a search field and a small map with a pin to drag. When the filter is on, the bubble names it, for example "near me", "near Dupont Circle" or "in Baltimore" for a city. (decided by Smrithi, Dec 11, 2026, following the design)

#### Scenario: Somewhere else
- **WHEN** the user picks Somewhere else, searches "Dupont Circle" and taps Done
- **THEN** the bubble reads "near Dupont Circle" and the list shows places near there

#### Scenario: A city
- **WHEN** the user picks Somewhere else and searches "Baltimore"
- **THEN** the bubble reads "in Baltimore" and the filter covers the whole city

### Requirement: Refresh "near me" when the user asks
"Near me" SHALL use the user's location from when they turned it on. It SHALL update, with new routes, only when the user asks, or when details refresh after a long break or on a new day (`place-lookup`). The bubble shows how long ago it was checked ("near me · 12 min ago"). (Decided by Smrithi, Dec 11, 2026: the list never shifts while being read, it uses less battery and fewer requests, and it's simpler to build; refreshing transit times by hand in Google Maps is a precedent)

#### Scenario: Walked away without refreshing
- **WHEN** the user turned on "near me", then walked a mile without refreshing
- **THEN** the list still shows places near where they turned it on, and the bubble shows how long ago that was

#### Scenario: Refresh
- **WHEN** the user refreshes "near me"
- **THEN** the app checks their current location, requests new routes, and the bubble's time resets

#### Scenario: Next day
- **WHEN** the user returns to the app on a new day with "near me" still on
- **THEN** their location is checked again without them asking

### Requirement: How to refresh "near me"
The user SHALL refresh "near me" by tapping the ↻ on the location bubble or by pulling down on the Find list. Tapping the rest of the bubble still opens the location sheet. (Decided by Smrithi, Dec 11, 2026, following the design)

#### Scenario: Refresh from the bubble
- **WHEN** the user taps the ↻ on the "near me · 12 min ago" bubble
- **THEN** their location is checked again and the bubble's time resets

#### Scenario: Pull to refresh
- **WHEN** the user pulls down on the Find list with "near me" on
- **THEN** "near me" refreshes the same way

#### Scenario: Change the location
- **WHEN** the user taps the bubble's label instead of the ↻
- **THEN** the location sheet opens

### Requirement: A searched city covers the whole city
When the chosen location is a city the user searched for, the location filter SHALL match restaurants inside that city's area, as Apple Maps returns it, instead of within about 1 mile of walking. (New (not in PRD), decided by Smrithi, Dec 6, 2026: planning a trip needs more than a mile)

#### Scenario: Plan a trip to a city
- **WHEN** the user searches for Chicago as the location
- **THEN** restaurants anywhere in Chicago's area appear, not only those within a mile of downtown

#### Scenario: Search a hotel instead
- **WHEN** the user searches for a hotel's address
- **THEN** the filter uses about 1 mile of walking from the hotel

### Requirement: Clear filters
While any filter is on, Find SHALL show a Clear button beside its title that turns every filter off; when nothing matches, the empty state's Clear filters button does the same. Each filter's sheet also has its own Clear. Tapping an applied filter bubble SHALL open its sheet to change the picks, not remove it. (PRD Req 10; decided by Smrithi, Dec 11, 2026, following the design)

#### Scenario: Clear everything
- **WHEN** the user has the Would go back and café filters on and taps Clear
- **THEN** both filters turn off and the full list shows

#### Scenario: Change one filter
- **WHEN** the user taps the applied "would go back" bubble
- **THEN** its sheet opens with Would go back still picked, so they can change or clear it

### Requirement: Search your places
Find SHALL have a search bar that searches, by name, the user's own restaurants and Apple Maps places at once. The user's matches come first as list rows; Apple Maps places follow, each with an option to add it (`restaurant-entries`). An Everywhere / My places switch, Everywhere by default, can limit the search to the user's own places. (PRD Req 10; decided by Smrithi, Dec 11, 2026, following the design)

#### Scenario: Search by name
- **WHEN** the user types "long" in Find's search bar
- **THEN** The Long Table shows among their own places first, followed by matching Apple Maps places, each with an option to add it

#### Scenario: My places only
- **WHEN** the user switches the search to My places
- **THEN** only their own restaurants show, with no Apple Maps places

#### Scenario: Not looked up yet
- **WHEN** one of the user's restaurants hasn't been looked up yet
- **THEN** it doesn't appear in search results until its lookup succeeds, since its name isn't stored (design.md D1); the list's loading note shows meanwhile

### Requirement: Search as you type
Search results SHALL update as the user types and match partial names, for example "long" finds The Long Table. Filters applied in Find SHALL NOT narrow search results. (Decided by Smrithi, Dec 11, 2026)

#### Scenario: Partial name
- **WHEN** the user types "bak" in Find's search bar
- **THEN** their own restaurants with "bak" in the name, such as Pocket Bakehouse, show right away, before they finish typing

#### Scenario: Filters on while searching
- **WHEN** the user has the Would go back filter on and searches for a Want to go restaurant by name
- **THEN** that restaurant appears in the search results

### Requirement: Tap a result
Tapping a restaurant in the Find list SHALL open the same view as tapping its matchbook in a bowl. (PRD Req 10; view defined in `matchbook-display`)

#### Scenario: Open from results
- **WHEN** the user taps a restaurant in the Find list
- **THEN** its tapped matchbook view opens

### Requirement: Fixed sort
Results SHALL be sorted most recently added or edited first, by the later of each restaurant's added and last-edited times. "Edited" means a status change or adding a note; moving to another bowl doesn't count. Users SHALL NOT be able to change the sort. (PRD Req 10; last-edited rules in `restaurant-entries`)

#### Scenario: Recent edit moves up
- **WHEN** a restaurant added last month has its status changed today, and another was added yesterday
- **THEN** the restaurant changed today appears first

#### Scenario: Bowl move doesn't reorder
- **WHEN** the user moves a restaurant to another bowl
- **THEN** its place in the sort doesn't change

### Requirement: Find with nothing saved
With no places saved, Find SHALL keep its usual layout (search, filter bubbles and the Map button) and show "Nothing saved yet. Search above to find your first place.", even with a filter on. (New (not in PRD), decided by Smrithi, Dec 12, 2026, following the design)

#### Scenario: Nothing saved
- **WHEN** a new user opens Find
- **THEN** the search, filter bubbles and Map button show, with the nothing-saved message

#### Scenario: Filter on with nothing saved
- **WHEN** a user with nothing saved turns on the Would go back filter
- **THEN** the nothing-saved message still shows, not the no-matches message

### Requirement: Empty Apple Maps group in search
When a Find search finds nothing on Apple Maps, its Apple Maps group SHALL show "Nothing on Apple Maps for that." (New (not in PRD), decided by Smrithi, Dec 12, 2026, following the design)

#### Scenario: Only your places match
- **WHEN** the user searches a name that matches one of their places and nothing on Apple Maps
- **THEN** their place shows, and the Apple Maps group says "Nothing on Apple Maps for that."

### Requirement: No matches
When no restaurants match the applied filters, the list SHALL show a message such as "No restaurants match these filters." Final wording is set in design. (PRD Req 10)

#### Scenario: Nothing matches
- **WHEN** the user applies filters that no restaurant matches
- **THEN** the list shows the no-matches message

## Open questions

- [ ] **If there is no driving route either, is the restaurant left out?** Doesn't block.
- [ ] **Do other large areas get the same treatment as a city**, for example a state or country, or a large neighborhood? Doesn't block.
- [ ] **If the user searches for a city and then drags the pin, does the filter switch to about 1 mile of walking around the pin, or keep the city's area?** Doesn't block.
- [ ] **Do filters stay applied when the user leaves Find and comes back?** Doesn't block.

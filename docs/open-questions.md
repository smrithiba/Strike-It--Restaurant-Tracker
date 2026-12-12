# Open questions

Undecided questions across the spec, grouped by capability. Each is tagged "Blocks build" or "Doesn't block". When one is answered, the decision goes into the right spec in `openspec/` (and `docs/PRD.md` if it changes the PRD), and the question is removed from here. Agents add questions here instead of deciding them (`openspec/changes/initial-spec/design.md` D8).

## restaurant-entries

- [ ] **Does editing or clearing an existing note update the last-edited time, or only adding a note where there was none?** Doesn't block.
- [ ] **Does deleting a restaurant ask for confirmation?** The PRD specifies a warning only for deleting a bowl. The design system's Voice table has confirmation copy for it ("Delete The Long Table? Its note goes with it."), though the screen isn't drawn yet. Doesn't block.
- [ ] **Does the spec take on the design's after-save behavior?** The design (decided Dec 2026) keeps the user where they started. From Bowls, the add sheet stays open on the same search with an "Added to café." note and Undo, and new matchbooks drop into their bowls when the sheet closes. From Find, a quiet confirm shows the same note. No spec covers staying on the search, Undo or the drop. Doesn't block.

## bowls

- [ ] **When lookups return after launch and a bowl moves up a level, does it change instantly or with a short animation?** Doesn't block (design).
- [ ] **In what order are bowls shown on the home page?** Doesn't block.
- [ ] **How does the delete warning help move matchbooks?** For example, a "move first" option that opens a list to pick from. Doesn't block.
- [ ] **Which bowl gets the Apple-category suggestion after a starting bowl is renamed or deleted?** For example, if "drinks" is renamed "bars", do Nightlife places still suggest it? Doesn't block.

## matchbook-display

- [ ] **What shows at launch with no connection?** The design system's "Flows and states" checklist says names, matches and notes still show with no connection. Under the specs, names aren't stored (design.md D1) and a matchbook stays hidden until its lookup succeeds, so a launch with no connection shows no matchbooks, list rows or pins, only the error with a retry. Places already looked up earlier in the same session keep showing. Doesn't block (design not drawn yet).

## filtering-results

- [ ] **If there is no driving route either, is the restaurant left out?** Doesn't block.
- [ ] **Do other large areas get the same treatment as a city**, for example a state or country, or a large neighborhood? Doesn't block.
- [ ] **If the user searches for a city and then drags the pin, does the filter switch to about 1 mile of walking around the pin, or keep the city's area?** Doesn't block.
- [ ] **Do filters stay applied when the user leaves Find and comes back?** Doesn't block.

## map-view

- [ ] **Where does the map open when location access is off and no location filter is on?** For example, the last place the map showed, or zoomed to fit the pins. The design leans towards where the user last left the map and, the first time, the area with the most matching pins (or the city with the most saved places, if simpler); how to find that area is the spec's call. Doesn't block (design).

## storage-sync

- [ ] **When iCloud becomes available later, does phone-only data start syncing?** Doesn't block.
- [ ] **Note for the notice's steps:** iOS has no system prompt that asks people to turn on iCloud for an app, so the notice explains the steps itself, as the design draws it. Older iOS versions turned off app syncing when iCloud Drive was off, but from iOS 17 the two are separate, so on iOS 18 the steps likely don't need iCloud Drive. To confirm in the Milestone 1 sync test (tasks.md 1.12). Doesn't block.
- [ ] **What happens to the phone's data when the user signs out of iCloud or switches Apple IDs?** To be tested on a device before release; if restaurants can disappear from the phone, the PRD's iCloud notice and phone-only behavior may need changes. Doesn't block (test, D2).

## analytics

- [ ] **Which counts measure hidden restaurants, so hiding until loaded can be revisited?** Candidates: how many restaurants are hidden while collecting "not found" days, and for how many days; how many come back after a successful lookup (hidden, then found again, which is the case most likely to look like data loss); how many are removed after 3 days; how long restaurants stay hidden after launch before their lookup returns. Doesn't block. (Moved from matchbook-display.)
- [ ] **What result would make hiding until loaded worth revisiting?** For example, a share of users who had a restaurant hidden and then found again in a month. Options considered in `matchbook-display` were a full matchbook with a placeholder name, a neutral matchbook, and hidden until loaded (chosen). Doesn't block. (Moved from matchbook-display.)
- [ ] **What target does each metric need to hit?** For example, typical logging time or filter use. Doesn't block. (From the PRD.)
- [ ] **What does the Objective 4 guardrail check, and when?** For example, before each release, confirming counts carry nothing from the user's entries. Doesn't block. (From the PRD.)
- [ ] **Is "filter use" one count per filter applied, or per user per month?** The PRD metric is active users who use filters each month. Doesn't block.

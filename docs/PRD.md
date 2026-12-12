# Strike It: Restaurant Tracker — PRD

Nov 17, 2026 · @Smrithi

This draft records only what has been stated so far. Anything not yet decided is listed under Open questions rather than filled in. It is the input to a later spec and build.

## Concept

A restaurant tracker where each restaurant is a matchbook and the match shows its status. Users log restaurants they want to try and places they've been, sorted by category. Each category is a bowl filled with its restaurants' matchbooks. There are no star ratings or rankings.

## Problem statement

Foodies eat out several times a week, and it's hard to remember every place they went and what they thought of it. Today's options either ask too much (reviews, photos, rankings) or capture too little (a saved list with no context), so many foodies don't track at all.

### Why now

Younger users are pulling back from the social apps they grew up with. Nearly 60% of Gen Z respondents identified as having a social media addiction in an April 2026 poll, and a third of the generation said they had deleted some of those apps in a 2025 survey ([The Guardian, Oct 2026](https://www.theguardian.com/technology/2026/oct/27/gen-z-digital-detox-apps)). In a 2025 YouGov survey, 47% of Americans under 30 said they were trying to reduce screen time, compared with 32% of older Americans ([Axios](https://www.axios.com/2026/04/24/phone-free-spaces-digital-detox-retreats-gen-z)). A private tracker with no feed fits that shift: logging takes under a minute, then users put the phone away and get back to the people they're with.

## Objectives

Let foodies track places they want to try and places they've been with one question: would I go back? When it's time to pick a spot or recommend one to a friend, they open the app, choose a category (such as drinks or dessert) and filter to "Would go back."

1. **Log a restaurant in under a minute,** without pulling attention from the people you're with. *(P2, P3 · Req 8)*
2. **Replace ratings and rankings with one question:** would you go back? *(P1 · Req 2, 4)*
3. **Help users quickly find places they'd return to,** filtered by category and location. *(P4, P5 · Req 9, 10)*
4. **Keep every entry private by default:** nothing is visible to anyone else unless the user chooses to share it. *(P6 · Constraints)*

## Non-goals

| Non-goal | Why | Related |
| --- | --- | --- |
| **Star ratings** | Logging should come down to one simple decision: would I go again, yes or no. | P1, P3 |
| **Rankings** | Ranking causes anxiety because restaurants differ so much in atmosphere, cuisine and more that comparing them doesn't make sense. | P1 |
| **Photos** | Adding photos adds time to logging. The target user isn't photographing every plate for Instagram stories (all three interviewees rarely or never post about food there or on Yelp); she wants to log and get back to her friends. | P2 |
| **In-app storage toggle** | No interviewee asked to choose where data is stored, and iOS Settings already lets users turn iCloud on or off for each app. | Constraints |
| **Social features** | This is a personal tracking app. The one exception is eventually sharing a restaurant with another user (see Post-MVP). | P6 |

- [ ] What else is explicitly out of scope (e.g., reviews, reservations, recommendations)?
- [ ] Are any of those out of scope only for the first version, or permanently?

## Constraints

- **Platform:** iOS 18 or later only, distributed through the Apple App Store. The Apple Developer Program fee is acceptable.
- **No paid hosting for user data:** data lives on the phone and syncs to the user's private iCloud. If iCloud isn't available (not signed in, storage full, or turned off for the app), data stays on the phone only. There is no in-app storage toggle.
- **Scale:** around 20 users at launch, with room to grow. Build so that adding users doesn't require a major rework.
- **Cost:** third-party services should cost little to nothing at launch size. The places service is Apple MapKit, which is free at any scale with the Apple Developer Program (decided Nov 17, 2026, over Google Places, Foursquare, Yelp and open data). Per Apple's terms, the app stores only each restaurant's Apple place ID plus its own fields: status, bowl, note, matchbook color, the times it was added and last edited, and a record of the days its lookup returned "not found." It looks place details up again from Apple Maps; details go in the spec.
- **Accounts:** no in-app accounts or sign-in. iCloud sync uses the Apple ID already on the phone.
- **Offline:** offline use is not required. With no connection, the app shows a simple error and a retry.

## Target user

People who eat out often, usually with friends or a partner, and want to remember where they've been and whether they'd go back, without spending time at the table doing it. They recommend places to others, so they want to remember where they've been and whether they'd go again.

Evidence from interviews so far:

| Interviewee | Who | How they eat out | Tracks restaurants today? | Recommends places? | Social media |
| --- | --- | --- | --- | --- | --- |
| 1 | Woman, 26 | Most days of the week; makes plans with friends quickly | No. Finds it too much effort | Yes | Doesn't post daily or weekly; rarely posts on Instagram stories or Yelp |
| 2 | Woman, 26 | Usually with friends or her boyfriend | Google Maps saved list, mixing been and want to go, with no details | Only right after she's been somewhere; not when others ask her for a spot | Doesn't post daily or weekly; rarely posts on Instagram stories or Yelp |
| 3 | Man, 26 | A few times a week with his girlfriend; with friends about once a month | No, relies on memory day to day. Keeps a Google list of places to try when traveling somewhere new | Sometimes, to friends | Posts only at concerts; nothing about food |

- [ ] Who could you realistically get using it in the first month?
- [ ] Can you run two or three more interviews to confirm the pattern?

## Current pain points

Source: three user interviews. **Addressed by** maps each pain point to the functional requirements that respond to it.

| ID | Pain point | Evidence | Current workaround | Addressed by |
| --- | --- | --- | --- | --- |
| P1 | **Comparative ranking creates friction.** Users find it stressful to rank dissimilar places against each other, such as a café against a Michelin-star restaurant. They want a simple record of whether they've been and whether they'd go back. Even when comparisons are skipped in Beli, it still assigns a rating that feels arbitrary. | Interviewee 1; own use of Beli | None; doesn't track | Req 2, 4 |
| P2 | **Logging competes with the social moment.** Existing tools such as Beli ask for reviews, photos, and pairwise rankings, which takes time and attention away from dining companions. Users want to log at the table without disrupting the meal. | Interviewee 2 | Google Maps saved list | Req 7, 8 |
| P3 | **High logging effort leads to no tracking at all.** A frequent diner who eats out most days of the week doesn't track restaurants because it's too much effort. The effort comes from indecisiveness, prompts to add details about the place or who she was with, and knowing others will see her entries, so she can't jot shorthand notes and has to think carefully about what she writes. | Interviewee 1 | None; doesn't track | Req 1, 2, 8; Objective 4 |
| P4 | **Recall is too slow for quick planning.** Plans with friends come together fast, and users need to quickly surface places nearby that they'd go back to. | Interviewees 1 and 2 | Interviewee 1 recalls from memory. Interviewee 2 scrolls her Google Maps list, which mixes been and want to go with no details on either | Req 9, 10 |
| P5 | **Generic saved lists lose the signal.** A Google Maps list mixes places she's been with places she wants to go, and holds no information on any of them. | Interviewee 2 | Google Maps saved list | Req 2, 7 |
| P6 | **Social features make logging feel performative.** Users don't need friends to know where they're going or what they're doing that day. Beli is built around friends, and keeping your restaurants off others' feeds is only available after sending invites. | Interviewee 1; own use of Beli | Not captured | Objective 4; no in-app accounts |

## Competitive landscape

| Product | What it offers | Where it falls short for our user | Evidence |
| --- | --- | --- | --- |
| **Beli** | Logs and ranks restaurants within categories (such as bakeries) through this-or-that comparisons, which produce a personal score out of 10. Includes photos, notes, a friends feed and a want-to-try list. | Still asks you to rank places against each other (P1). Skipping a comparison still feeds the score, so ratings can feel arbitrary (P1). Logging asks for photos, notes and comparisons (P2). Built around a friends feed (P6). | Interviewees 1 and 2; own use; [Pratt design critique](https://ixd.prattsi.org/2022/02/design-critique-beli-ios-app/) |
| **Google Maps lists** | Free and already on most phones. Default "Want to go" and "Favorites" lists, custom lists, notes on saved places, and private or shared lists. | Everything is manual: want to go, been and each category need their own list, kept up by hand (P5). There's no way to filter saved places by area; finding them means zooming and tapping around the map (P4). In practice, one interviewee's list mixes places she's been with places she wants to go (P5). | Interviewee 2; [Google Maps Help](https://support.google.com/maps/answer/7546473), [Android Central](https://www.androidcentral.com/how-use-saved-lists-google-maps) |
| **Yelp** | Public reviews and star ratings, plus Collections for saving places into lists. | Centered on public ratings and reviews, which are non-goals here. Both interviewees rarely post on Yelp. | Interviewees 1 and 2; [Gadget Hacks](https://smartphones.gadgethacks.com/how-to/use-yelp-collections-find-new-places-keep-your-bookmarked-locations-more-organized-0194859) |

**Our position:** one private question per place, would I go back, with no score to calculate, no feed to perform for, and no lists to maintain.

## Functional requirements

1. A user can log restaurants. Each restaurant needs a place (Req 9), a status and a bowl. The note (Req 7) is the only optional field; there are no other fields for the user to fill in.
2. Each restaurant has exactly one of three statuses: Want to go, Would go back, Wouldn't go back. A restaurant can be added with any of the three statuses. A user can change a restaurant's status to any other status at any time, for example to fix a mistake or after a return visit. Only the current status is kept; repeat visits and status history aren't tracked.
3. Restaurants are grouped into categories (bowls). The starting bowls are café, dinner, fast casual, bakery, dessert and drinks; these are the defaults, not just examples. If iCloud sync ends up with two copies of a starting bowl (for example, after setting up a second device), the app merges them into the most recently renamed copy with all their restaurants. Bowls the user creates are never merged, even if two have the same name. A restaurant sits in exactly one bowl. Users can add new categories and rename existing ones. If a restaurant fits no category, the user makes a new one. Users can delete a category, which deletes all its matchbooks; before deleting, the app warns them and suggests moving any matchbooks they want to keep to another category.
4. No star ratings and no rankings.
5. Each restaurant is shown as a matchbook whose match reflects its status.
6. Each category is shown as a bowl that fills with matchbooks as the user adds places. The fill isn't one matchbook per restaurant: each of the first 2 restaurants adds one matchbook, then the bowl moves through set levels: growing (3 to 5), half full (6 to 8) and overflowing (9 or more). A category with no restaurants shows an empty bowl. Tapping a bowl shows the matchbooks of the restaurants in that category, newest added first.
7. A user can optionally add a short note to a restaurant, up to 25 words, for example what they liked or the atmosphere.
8. Logging a restaurant takes less than a minute, timed from tapping add and including the places search. The timed steps are the required ones: picking the place, status and bowl.
9. A user searches for a restaurant by name in the places service (Apple MapKit), and each result has an option to save it. Tapping save asks one question: haven't been but want to go, been and would go back, or been and wouldn't go back. The answer sets the status (Req 2), and the rest of the add flow (bowl and optional note) starts from there. The app suggests a bowl when the place's Apple Maps category clearly matches: Cafe → café, Bakery → bakery, and Nightlife, Brewery, Winery or Distillery → drinks. The suggested bowl is already picked, so the user can save without tapping one. Other categories (including Restaurant) get no suggestion. Adding from inside a bowl picks that bowl instead. The user can always pick any bowl. The saved restaurant is linked to its Apple Maps place, so the app always knows its location (used by the location filter and map view), and the app fills in its name, address and category. The user doesn't enter these details. They show when the user taps a matchbook and in the Find list (Req 10). A tapped matchbook shows the restaurant's name, the bowl it's in and the date it was added, its status in words and the user's note if there is one, so color is never the only signal there (map pins, Req 13, may show status by color alone). Apple's place card (photo, cuisine, rating, hours, directions) shows below the user's own info whenever a matchbook is tapped (in a bowl or the Find list), and also opens from a map pin; it's Apple's view, so the app can't store or restyle its contents. The place card also covers the address and directions, so the tapped view has no separate address line or "Open in Maps" button. The app adds no price level of its own; if Apple's place card shows one, it stays, since the app can't change that card. Restaurants can't be added by hand. Each chain location is its own entry, so a user can add several locations of the same chain. Restaurants the places service doesn't have (such as pop-ups, food trucks or new openings) are out of scope. Adding a restaurant that's already logged is blocked, with a message saying it's already been added. Duplicates are checked per location using the Apple place ID and its alternate IDs. If iCloud sync still ends up with two entries for the same place (for example, added on two devices), the app keeps the most recently added or edited one and deletes the others. A place with no Apple place ID can't be added. If a saved restaurant's place can no longer be found in Apple Maps, the app removes it (its matchbook and its map pin) without notifying the user. A saved restaurant counts as no longer in Apple Maps only after its lookup returns "not found" on 3 separate days the app is used (calendar days in the phone's time zone), counted across all the user's devices. A successful lookup in between resets the count, and connection and other errors don't count. While a restaurant is collecting "not found" days, it shows the same as before its lookup returns. Until a restaurant's lookup succeeds, its matchbook, list row and map pin don't show and its bowl's fill level doesn't count it; a small loading note shows while places are still loading.
10. The Find tab lists the user's restaurants from every bowl as a plain list (name, status, bowl), not as matchbooks. In Find, a user can filter across all bowls by location, status, type (meaning bowl), or any combination (e.g., Would go back cafés near me), and the list narrows to the matches. The home page shows all the bowls. Inside a bowl, a user can also filter that bowl's matchbooks by location and status; those results also show in a list. Each row shows its status as a small match (fresh, lit or burnt out) beside the status in words. A list is faster to scan when plans come together quickly (P4); the matchbooks stay the look of the bowls. The location filter uses current location by default, and the user can choose a different location (for example, when location access isn't allowed). The location filter also covers planning for a trip; the MVP has no other travel features. "Near me" uses the user's location from when they turned it on and shows how long ago that was (for example, "near me · 12 min ago"); it updates only when the user asks, or on a new day, the way people refresh transit times in Google Maps. Filters are cleared with a Clear button (or a Clear filters button when nothing matches); tapping an applied filter opens it so the user can change their picks. Find also has a search bar that searches the user's own restaurants by name and, at the same time, Apple Maps places they can add (Req 9); the user's own restaurants come first. Tapping a result works the same as tapping its matchbook in a bowl. Results are sorted in one fixed order: most recently added or edited first. "Edited" means a status change or adding a note; moving to another bowl doesn't count. Users can't change the sort. When nothing matches, the list shows a message such as "No restaurants match these filters" (final wording set in design).
11. Whenever data switches to being stored on the phone only, on first launch or later if iCloud is turned off, the app shows a notice suggesting the user turn on iCloud to keep their matchbooks safe. It shows once each time, not on every launch.
12. A user can edit or delete a restaurant in any status, including moving it to a different bowl and editing its note. A restaurant's place can't be changed; to fix a wrong pick, the user deletes it and adds the right place. Changing status, editing and deleting all happen after tapping into a matchbook. Data can't be exported.
13. The bottom navigation has two tabs: Bowls (the home page) and Find (Req 10). Find also has a map view of the user's logged restaurants: a Map button in Find switches its list to the map, and a List button switches back. It uses an Apple map (which Apple's terms require for MapKit data). Each restaurant appears as a standard Apple Maps pin at its location, colored by status, one color each for Want to go, Would go back and Wouldn't go back. Color alone may show status on map pins. Tapping a pin shows the restaurant's name, status and bowl with a button that opens its matchbook view (the same as tapping its matchbook in a bowl), and Apple's place card below them. The map can be filtered by status and type (bowl), and it shares these filters with Find: filters set in one carry over to the other. It has no location filter, since panning and zooming cover location. When Find has a location filter on, the map opens centered on that location, and the user can still pan and zoom anywhere. With no location filter on, it opens on the user's current location. A pin appears only after its place has been looked up, the same lookup the location filter uses. Search results show on the map too: the user's matching places as status-colored pins, and Apple Maps places they haven't saved as separate pins they can add from.

## Visual system

The matchbook and its match are the visual indicator of each status. Each matchbook shows the restaurant's name and a simple design or pattern, and matchbooks come in a set of colors, each new one getting the color used least in its bowl; a matchbook never uses its own bowl's color, so it changes color if moved into a bowl that would clash. When a status changes, the match crossfades to the new look.

| Status | Matchbook | Match |
| --- | --- | --- |
| Want to go | Full color | Fresh, red-tipped, not yet struck |
| Would go back | Full color | Lit and glowing |
| Wouldn't go back | Full color | Burnt out |

Container: each category is a bowl filled with matchbooks. How full it looks reflects how many restaurants it holds (Req 6), not an exact count. Each category has its own vessel that represents the type of place, for example a martini glass for drinks. A category the user creates gets a plain bowl in one of six colors; past six, the colors repeat. "Bowl" is the general name for these vessels.

## Acceptance criteria

These restate the functional requirements as checks and add no new behavior. Criteria for anything still open come once it's decided.

| Req | Criterion |
| --- | --- |
| 1 | A user can add a restaurant to the tracker. It can't be saved without a place, a status and a bowl; it can be saved without a note. |
| 2 | Every restaurant has exactly one status: Want to go, Would go back, or Wouldn't go back. |
| 2 | A user can change a restaurant's status from any status to any other. |
| 3 | Every restaurant belongs to exactly one category. A user can add, rename and delete a category. Deleting one shows a warning that its matchbooks will be deleted too. |
| 4 | No star rating or ranking control or display appears anywhere. |
| 5 | A Want to go restaurant shows a full-color matchbook with a fresh, red-tipped match that hasn't been struck. |
| 5 | A Would go back restaurant shows a full-color matchbook with a lit, glowing match. |
| 5 | A Wouldn't go back restaurant shows a full-color matchbook with a burnt-out match. |
| 6 | Each category appears as a bowl whose fill matches its restaurant count: 1 matchbook for 1 restaurant, 2 for 2, then growing (3 to 5), half full (6 to 8) and overflowing (9 or more); with no restaurants, the bowl is empty. |
| 7 | A user can save a restaurant with no note, or with a note of up to 25 words. Typing past 25 words is blocked. |
| 8 | A user can log a restaurant in under a minute, timed from tapping add through picking the place, status and bowl. |
| 9 | Typing a restaurant name shows matching places, each with a save option. Tapping save asks whether the user wants to go, has been and would go back, or has been and wouldn't go back, then continues to the rest of the add flow; the saved restaurant has a location, name, address and category without the user typing them. Picking a restaurant that's already logged shows an "already added" message and doesn't save a second entry. Tapping a matchbook, in a bowl or the Find list, shows its name, its bowl and the date it was added, its status in words and its note (if it has one), with Apple's place card below them and no separate address line or "Open in Maps" button. A second location of the same chain can be added. A place with no Apple place ID can't be saved. A saved restaurant is removed, with no notice to the user, only after its lookup returns "not found" on 3 separate days the app is used, across all the user's devices; a successful lookup resets the count, and connection errors don't count. |
| 10 | The Find tab shows a plain list of the user's restaurants from every bowl; applying any combination of location, status and type (bowl) filters narrows it to only restaurants that match all applied filters; each row shows the name, the status as a small match plus words, and the bowl. |
| 10 | Filtering inside a bowl, by location and status, shows a list of only restaurants from that bowl. |
| 10 | Typing in Find's search bar shows the user's own restaurants whose names match first, then Apple Maps places, each with an option to add it. |
| 11 | Each time data switches to being stored on the phone only, on first launch or after iCloud is turned off later, the iCloud notice appears once; after it's dismissed, it doesn't appear again until iCloud is turned on and off again. |
| 12 | A restaurant in any status can be edited, deleted, or moved to a different bowl. |
| 13 | The bottom navigation shows two tabs, Bowls and Find; Find's Map button opens the map and its List button returns to the list. The map shows a pin for each logged restaurant whose place has been looked up, colored by status. Tapping a pin shows the restaurant's name, status and bowl with a button to the matchbook view, and Apple's place card below. The map filters by status and type (bowl), shared with Find's filters, and has no location filter. |

## Success metrics

**Launch target:** 20 installs who have logged at least 1 place, within the first 2 months after launch.

**How it's measured:** installs from App Store Connect. Logging is measured with anonymous counting in the app through TelemetryDeck (free at launch size; chosen Dec 8, 2026), declared in the App Store privacy label as not linked to the user and not used for tracking. Besides places logged, the app counts the time from tapping add to saving, adds started but not saved, filter use, Want to go places later marked Would go back or Wouldn't go back, and places marked either way, plus throttling errors and launch lookup time for tuning. Counts never carry restaurant names, place IDs, notes, names of bowls the user made, or location.

**Metrics by objective** (count = anonymous in-app counting; ask = asking users directly)

1. **Log a restaurant in under a minute**
   - Typical time from tapping add to saving a place, including the places search (count).
   - How many adds are started but never saved (count). A high number suggests logging takes too much effort or time to finish.
2. **Replace ratings and rankings with one question**
   - How often users ask for ratings, scores or rankings in feedback (ask).
3. **Help users quickly find places they'd return to**
   - How many active users use filters each month (count).
   - How many Want to go places later become Would go back or Wouldn't go back (count). This shows the list actually turns into visits.

**Retention**

- How many users mark at least one place Would go back or Wouldn't go back in month 2 after install (count), counted per user so one very active user can't inflate it. Users are told apart by an anonymous ID created on each phone; a reinstall or a second device counts as a new user. This shows people come back to the app to track places they've been.

**Guardrail**

- Objective 4 (private by default) is a guardrail to check, not a metric to grow.

* [ ] What target does each metric need to hit (e.g., typical log time, filter use)?
* [ ] What does the Objective 4 guardrail check, and when (e.g., before each release)?

## Post-MVP

- **Share a link** to a restaurant (not lists). For the MVP, users recommend places outside the app. A small hosting cost for shared links is acceptable post-MVP.
- **A restaurant in more than one bowl** (e.g., a dinner spot you also go to for dessert). Kept to one bowl in the MVP to simplify logging and filtering. The MVP stores one bowl per restaurant, so adding this later means a larger rework of storage and sync.
- **Import a Google Maps saved list.** Interviewees 2 and 3 keep one, so importing makes switching easier (P5).
- **Home-screen widget or Siri shortcut** to log a place right after a meal. Interviewee 2 recommends places right after a visit (P2, P3).
- **Pick for me:** suggests a random Would go back place nearby, for plans that come together fast (P4).
- **Nearby nudge** when the user is close to a Want to go place (P4). Needs background location, so weigh it against Objective 4.
- **More bowl fill levels**: once the app is mature and has more users, raise the number of matchbooks in each level (Req 6).
- **Status change animation**: replace the MVP crossfade with full animations, for example the match being struck or burning out.
- **More accessibility**: VoiceOver labels on matchbooks and bowls, and respecting iOS Reduce Motion.
- **Custom status symbol on map pins**: show status with a symbol on each pin instead of color alone (Req 13).

* [ ] What else belongs here rather than in v1?

## Open questions

Decisions still to make. Answered questions have moved into the sections above.

### Restaurant entries

### Categories (bowls)

### Matchbooks and bowls

### Finding and managing

### Accessibility

### 

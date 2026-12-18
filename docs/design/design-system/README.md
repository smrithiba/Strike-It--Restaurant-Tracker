# Strike It — design system

Strike It is a private iOS restaurant tracker. Every restaurant is a **matchbook**; its match shows where the place stands: a fresh match for *want to go*, a lit one for *would go back*, a burnt-out one for *wouldn't go back*. Every kind of place is a **bowl**: a vessel that fills up with matchbooks. There are no star ratings, rankings, photos or feed. People log a place in under a minute without pulling attention from the table, then come back later to find the places they'd go back to.

The illustrations (vessels, matchbooks, fill levels) are drawn on the design canvas **Matchbook starting vessels** (https://claude.ai/artifact/DkPXPWuLq4WXrWNqvmHb8L). That canvas is the source of truth for the drawings; this system is the source of truth for colour, type, shape and the rules every new screen follows. Every design decision, with its reason, is also listed in one place in the **Design decisions** section (`DECISIONS.md`), which the spec is checked against.

## The vision, in four lines

1. **Objects, not numbers.** Places live in bowls you can see filling up. A bowl never shows a count, only roughly how full it is. A matchbook never shows a score, only its match.
2. **Flat and printed.** Solid colour, a dark ink outline and a hard offset shadow, like a sticker on the back of an old matchbook. No gradients, no halftone dots, no dashed or stitched lines, no soft blurred shadows.
3. **Quiet chrome, loud objects.** Screens are cream paper, ink type and a few outlined pills. The vessels and matchbooks carry the colour and the character.
4. **Warm and lowercase.** The starting bowls and the statuses are lowercase; bowls people name keep the case they typed. Copy is short and plain.

## Voice

**Warm and plain by default, with a playful line now and then.**

- **Warm and plain** is the everyday voice: short, kind sentences that say what happened and what to do next. It is always the voice for anything serious, such as deleting, losing something, errors, permissions and settings.
- **Playful, leaning on the match**, is a seasoning, not the voice. Save it for a few light moments: an empty bowl, a first matchbook, a bowl that's overflowing, a match lit for the first time. One short line at a time, never two playful lines on the same screen, and never in a warning or an error.
- The starting bowl names and the statuses are lowercase: "café", "fast casual", "would go back". A bowl someone names keeps the case they typed ("Ramen", "BBQ"). Decided (Dec 2026): respect what they wrote; they can rename it any time, and a shelf with mixed case is fine.
- Status names are always exactly *want to go*, *would go back*, *wouldn't go back*. Together they're called **the match**: the status picker's heading, the filter bubble ("the match") and its sheet ("The match"). Don't use the verb "match" elsewhere in copy, so the word keeps one meaning.
- No exclamation marks, no emoji, no superlatives. Never say "rate", "rank", "score" or "stars".
- Captions and secondary notes are italic serif in `ink-muted`.
- Counts stay out of the interface (bowls show fill levels, not numbers). The exception is a warning, where the person needs to know exactly what they'd lose.

| Moment | What it says | Voice |
| --- | --- | --- |
| An empty bowl | "This bowl is empty. Go collect some matches." | playful |
| New bowl, name already used | "You already have a bowl called café." | warm and plain |
| Add a place, while searching | "Searching Apple Maps…" (italic caption where results go) | warm and plain |
| Find search, Apple Maps has nothing | "Nothing on Apple Maps for that." (italic caption under On Apple Maps) | warm and plain |
| First launch, on Bowls | "Add a place you love, or one you want to try." (italic caption above Add a place) | warm and plain |
| Find with nothing saved | "Nothing saved yet. Search above to find your first place." | warm and plain |
| New device, places still downloading | "Bringing your places from iCloud…" (italic caption under the title) | warm and plain |
| Places kept on this phone only (iCloud notice) | "Your places are only on this phone" then "Turn on iCloud for this app to keep your matchbooks safe if you change phones." with the steps under "How to turn it on" and a "Got it" button | warm and plain |
| After adding a place | "Added to dinner." | warm and plain |
| Marking a place "wouldn't go back" | "Got it. Moved to wouldn't go back." | warm and plain |
| Deleting a bowl | "Delete brunch? Its 4 matchbooks go with it. Move any you want to keep first." | warm and plain |
| Search finds nothing | "Couldn't find that spot. Try the street or neighborhood." | warm and plain |
| Filters find nothing | "Nothing here fits these filters." with a "Clear filters" button (the one wording, in Find and on the map) | warm and plain |
| Map finds nothing | "Nothing here fits these filters." then "Try a different match or bowl." and "Clear filters" | warm and plain |
| Already saved, in Add a place | "Already added" with "in drinks" under it, in place of the Add button | warm and plain |
| Deleting a restaurant | "Delete The Long Table? Its note goes with it." | warm and plain |

## Never feels like

- **A review site.** No stars, scores, ratings or rankings, and no "top 10" lists.
- **A social feed.** No likes, followers, public profiles or endless scrolling of other people's places. It's a private collection.
- **Anything corporate.** No grey dashboards, stock icons, jargon or upsell banners.

## Colour

One light theme today, on `paper`.

- **Ground and text:** pages are `paper`; labels, cards and the cream keyline are `card`. Text and every outline are `ink`. Secondary text is `ink-soft`, captions are `ink-muted`.
- **Accents:** `strike` (match-head red) and `flame` (yellow) are the brand's two accents. Use `strike` sparingly in UI: the primary button's shadow, a selected state. `strike-deep` is for hover and pressed text.
- **Furniture:** `shelf` is the shelves bowls stand on and the matchstick wood.
- **The match:** `glow`, `ash`, `char` and `smoke` exist only for drawing the match.
- **Vessels:** each starting bowl owns a colour (`vessel-*`). Don't use a vessel colour for UI.
- **Bowls people make:** they get the plain bowl in the next `bowl-*` colour, in order, skipping any colour already in use. With more than six bowls, colours start over and repeat.
- **Matchbook covers:** only light covers (`cover-*`). Never an ink or dark cover: the burnt match must always stand out. A matchbook in a bowl never uses that bowl's own colour.
- **Matchbook palette (stored by number):** each matchbook stores one entry number. An entry is a cover colour plus the stripe across the top of the cover.

  | # | Cover | Stripe |
  | --- | --- | --- |
  | 1 | `cover-red` #E8563F | `flame` #F5C84C |
  | 2 | `cover-yellow` #F5C84C | `strike` #E8563F |
  | 3 | `cover-yellow` #F5C84C | `ink` #2A1530 |
  | 4 | `cover-mint` #8FD3BF | `vessel-dessert` #F3A9BE |
  | 5 | `cover-mint` #8FD3BF | `ink` #2A1530 |
  | 6 | `cover-periwinkle` #A7B0F2 | `strike` #E8563F |
  | 7 | `cover-periwinkle` #A7B0F2 | `flame` #F5C84C |
  | 8 | `cover-pink` #F3A9BE | `vessel-fastcasual-stamp` #3E8E5A |
  | 9 | `cover-cream` #FFF8E8 | `vessel-fastcasual-stamp` #3E8E5A |
  | 10 | `cover-cream` #FFF8E8 | `strike` #E8563F |

  - **Numbers are permanent.** Never reorder or reuse one. A new pair goes at the end as the next number. A retired pair stays in the list, marked "retired, shows as #N", so old matchbooks still draw.
  - **Picking a pair for a new matchbook:** the app uses the pair used least in that bowl; a tie goes to the lowest number. It never picks a pair whose cover is the bowl's own colour: café skips mint (4, 5), dinner skips red (1), bakery skips yellow (2, 3), dessert skips pink (8), drinks skips periwinkle (6, 7, its drink colour). Fast casual and bowls people make skip nothing.
  - **Neighbours may share a cover.** The rule hands out same-cover pairs back to back (2 and 3 are both yellow), so two matchbooks side by side can share a cover and differ only in the stripe. Decided (Dec 2026): keep the rule anyway. Matchbooks move between bowls, so any careful side-by-side order would break as soon as one moves (Tin Cup moving to dessert, say); a simple rule that stays predictable is worth more.
- **Matchbook flap:** the bottom flap is a pale tint of its cover, about 30% cover colour over `card`. It is never ink.

## Type

- **Shrikhand** (display, `--font-display`) is for the wordmark, bowl names and restaurant names. The starting bowl names are lowercase; restaurant names and bowls people name keep their own casing. Add a little letter-spacing (0.03em); the face is tight.
- **Literata** (`--font-serif`) is for everything else: page titles at weight 600, body at 400, captions in italic with 0.02em letter-spacing.
- Both are Google Fonts.

## Shape and line

- **Outlines:** UI controls, cards and shelves take a `line-ui` (2.5px) `ink` outline. Illustrations scale their outline with the drawing, about 1.8% of a vessel's width.
- **Shadows:** illustrations carry `shadow-art`, a hard ink shadow offset down and to the right. In UI, only the one primary action gets a hard shadow (`shadow-primary`). Nothing else.
- **Radii:** buttons and pickers are pills (`radius-pill`). Matchbook covers take `radius-md`, shelves `radius-sm`.
- **Shelves:** bowls stand on a `shelf` bar with an ink outline. All vessels share one baseline, 92% of the way down their box, so a row of different vessels lines up.
- **Keyline:** a match (and its flame) always gets a cream (`card`) keyline, so it reads against black edges and shadows.

## Illustration rules

- **Starting vessels:**
  - café: striped mint cup and saucer
  - dinner: red enamel cocotte
  - fast casual: kraft takeout bag with a green stamp
  - bakery: butter-yellow woven basket with a gingham cloth over the front rim only
  - dessert: pink scalloped sundae dish with sprinkles and a cherry
  - drinks: martini glass with an olive
- **Bowls people make:** the plain glazed bowl, with one cream stripe under the rim and a small foot. Its colour comes from the `bowl-*` list.
- **Fill levels:** empty (0), one matchbook (1), two (2), growing (3–5), half full (6–8), overflowing (9+, a few spill onto the shelf). Never print the number.
- **Matchbooks in lists and bowls:** closed, with the restaurant name on a cream label, and one torn-out match lying across the lower corner.
  - want to go: a fresh red head.
  - would go back: the head sits inside a flame that wraps it and climbs up, with a small pool of `glow` underneath.
  - wouldn't go back: the end is charred and curled, the head is grey ash, and a wisp of smoke rises.
- **Matchbooks inside a bowl** are too small for a match: they show only their cover.
- **Match icon:** in plain lists (Results), a single small match, about 40pt, leaning at 45°, stands in for the matchbook: a fresh red head for *want to go*, a head wrapped in flame over a pool of `glow` for *would go back*, a charred curl with an ash head and a wisp of smoke for *wouldn't go back*. Always next to the status words, never alone. Built on the canvas as **Match icon component**.
- **Restaurant detail screen:** the matchbook opens.
  - want to go: a full, untouched row of matches.
  - would go back: one match is torn out and lit, leaning against the book.
  - wouldn't go back: a charred stub stands where one match used to be.
- **Motion:** a change of status crossfades from one match to the other.

## Layout

- Phone screens are 390pt wide with 20pt side margins.
- Two tabs, **Bowls** (the home shelves) and **Find**, in a bar along the bottom: `card` with an ink rule on top. The current tab's icon sits in a filled `ink` pill and its label is weight 600. "Add a place" stays the primary button on Bowls, just above the bar.
- The home screen stacks bowls two to a shelf.
- Tap targets are at least 44pt.
- Page sections are separated by space, not rules.

## Screens

- **Restaurant detail** keeps the tab bar. (One scrolling screen, top to bottom): back link to the bowl, with a round outlined ••• button on the right; the open matchbook; the restaurant name with "in <bowl> · added <date>"; the status picker; **your note**, shown only when there is one, as a `card` with an ink outline; **Apple's place card** (photo, cuisine, rating, hours, directions). The actions live in the ••• menu: *Edit note* (*Add a note* when there's none), *Move to another bowl* and, set apart, *Delete restaurant* in `strike-deep`. Decided (Dec 2026): a menu in the top bar, like inside a bowl, because these actions aren't needed often, so it's fine that they're a little out of the way. There is no "Open in Maps" button (the place card's directions and Maps link cover it) and no "Change place". The app adds no price of its own; if Apple's place card shows one, it stays.
- **Apple's place card is Apple's view.** It can't be restyled, so it is the one block on any screen that doesn't follow this system. Don't frame it, recolour it or draw over it; give it space above and below.
- **Find** (the Find tab): the title "Find" with "your places, newest first"; a search field, "Search your places"; three filter bubbles; then a plain list, newest added or edited first.
- **Map view (Find):** a floating "Map" pill (`ink`, `paper` text, `shadow-primary`, map icon) sits centred above the tab bar on the Find list, on search results once they show (hidden only while the keyboard is up), and on the empty state; on the map it becomes "List". Every list under it ends with enough space (about 16pt clear of the pill) that the last row never sits underneath it. The map is Apple's, full-bleed under a cream header holding "Find" and the same *the match* and *bowl* bubbles (no search, no location filter: panning covers location). **Find and the map share one set of filters:** a filter on in Find shows on when the map opens, and a change on the map carries back to Find. The map opens centred on Find's location filter when one is on, and on your current location when none is (even if your pins span several cities); people can still drag and zoom anywhere, and every pin that fits the match and bowl filters shows wherever they look. When no pins fit, a `card` with an ink outline and hard shadow sits on the map: the unlit match icon, "Nothing here fits these filters.", "Try a different match or bowl." and a "Clear filters" button. Each saved place is a standard Apple pin tinted by status: `strike` for want to go, `flame` for would go back, `char` for wouldn't go back (they differ in lightness, not just hue). A small legend card sits top-left. Tapping a pin opens a sheet: our row (match icon, name in Shrikhand, status and bowl) and an outlined "Open matchbook" button, then Apple's place card below.
- **Search results on the map:** the header keeps the search field and the Everywhere / My places switch. Your matching places show as status-tinted pins; Apple Maps results you haven't saved show as white pins with an ink outline and an ink "+" (not grey, which would read as `char`). The legend adds "not saved yet". Tapping a white pin opens Apple's place card with an "Add" button. My places hides the white pins.
- **Searching in Find** looks in two places at once. Under the search field, an Everywhere / My places switch (Everywhere by default; My places hides Apple Maps). Results come in two groups: "In your bowls" (your matchbook rows) first, then "On Apple Maps": a map-pin icon, the place's name in Literata 600 (not Shrikhand: it isn't a matchbook yet), "kind · neighborhood" as a caption, and an outlined "Add" pill. Results update as you type and match part of a name ("bak" finds Pocket Bakehouse). Filters don't narrow search results, so the filter bubbles step aside while a search is showing.
- **Filter bubbles:** three pills, *the match*, *bowl* and *location*, each with a down chevron. The row wraps onto a second line when the picks get long; it never runs off the edge. The map shows only *the match* and *bowl* (panning covers location). Tapping one opens a sheet. Off is an outlined pill showing the filter's name; on is filled `ink` with `paper` text showing what's picked ("would go back"; several picks are joined and cut short with an ellipsis). A "Clear" text button sits beside the "Find" title while any filter is on, except in the empty state, which has its own "Clear filters" button.
- **Location sheet:** opens from the *location* bubble. Two choices with radio circles: "Near me" ("about a 1-mile walk or a short drive"), the default, and "Somewhere else", which shows a search field ("Neighborhood, city, address or landmark") and a small Apple map with an ink pin to drag. A note under the map says near means about a 1-mile walk or a short drive and a city covers the whole city. "Clear" at the top, "Done" at the bottom. When on, the bubble reads "near me" or "near Dupont Circle" (or "in Baltimore" for a city).
- **"Near me" is a snapshot:** it uses where you were when you turned it on, and doesn't follow you as you move, so the list never shifts while you read it. It checks again only when you ask, and on its own on a new day. The bubble shows how old the check is in italic after a dot: "near me · just now", "near me · 12 min ago", "near me · 2 hr ago". Only "near me" shows a time; a chosen place doesn't move. When the bubble doesn't fit beside the others it wraps to its own line, where the time always fits. **To check again:** tap the ↻ on the bubble, or pull down on the list. The bubble is one pill split by a thin `paper` rule: the label and chevron open the location sheet like every other bubble, and the arrow has its own 44pt tap area. Decided (Dec 2026): the refresh symbol is familiar and it takes one tap, where refreshing your location in other map apps often takes several. While checking, it reads "near me · checking…", the arrow spins, and the list stays put until the new results crossfade in. The map's header shows no time: the map has no location bubble, and Apple's blue dot on it is live anyway.
- **Add a place** (from "Add a place" on Bowls): a tall sheet titled "Add a place" with "Cancel", a search field over Apple Maps ("Restaurant name"), and results with a map pin, the name in Literata 600, "kind · neighborhood" and an outlined "Add" pill. A place already saved shows its match icon and "Already added / in drinks" instead of Add, and tapping it opens its matchbook. Tapping Add opens **Have you been?**: the place's name and caption, then three tall outlined pills, each a match icon and the status words alone (no subtitle: the question makes them clear). One tap moves on, with no Done. Then **Which bowl?**: a back chevron, the name and the picked match, bowl pills (one pre-picked when Apple's category is clear, with "Apple Maps says café, so it's picked for you. Tap another bowl to change it."), a "New bowl" pill, an optional note, and "Save" as the primary button. Add buttons in Find's search and on map pins start at Have you been?
- **After saving a place:** you always land back where you started, so adding several in a row is easy.
  - **From Bowls ("Add a place"):** the sheet stays open on the same search. The saved place now shows its match icon and "Added / in café", a note at the bottom says "Added to café." with "Undo", and "Cancel" becomes "Done". When the sheet closes, each new matchbook drops into its bowl on the shelf and the bowl settles (about half a second). The drop isn't a separate screen: the sheet sat over the shelf the whole time, so closing it shows the shelf, the drop plays there, and you stay on the Bowls home screen.
  - **From Find (search or a map pin):** the quiet confirm. You stay in Find. The place moves up into "In your bowls" and the same "Added to café." note shows above the Map button. No animation, so adding many places from the map stays quick.
  - **From inside a bowl:** like Bowls. The sheet stays open for more adds (with this bowl picked each time), and on Done you're back in the bowl with the new matchbooks first in the grid. No drop animation: the bowl's vessel is small at the top of the screen.
  - Decided (Dec 2026): drop into the bowl from Bowls, because it's a fun moment where the bowls are on screen; quiet confirm from Find, where most adding is expected to happen; inside a bowl works like Bowls, so adding several to one bowl is easy.
- **Inside a bowl** (tap a bowl on Bowls; keeps the tab bar, Bowls selected). Top to bottom: a "Bowls" back link with a round outlined ••• button on the right; the bowl's vessel (84pt, at its current fill) beside its name in Shrikhand with "newest first" as a caption; two filter bubbles, *the match* and *location* (no *bowl*: you're already in one; same bubbles, sheets and near me refresh as Find); then the matchbooks, two to a row, lying-match style, newest added first, scrolling under a fixed "Add a place" primary button. Tapping a matchbook opens its detail screen.
  - **Any filter on turns the bowl into a list** (PRD Req 10): the Find row (match icon, name, status words), without "· bowl" because every row is in this bowl. "Clear" sits beside the bowl's name while a filter is on.
  - **Nothing fits:** the unlit match icon, "Nothing here fits these filters." and "Clear filters", as in Find.
  - **Empty bowl:** no filters (nothing to filter) and no vessel beside the name; instead the empty vessel stands large on a shelf in the middle with "This bowl is empty. Go collect some matches." under it.
  - A location bubble showing a place name may use the whole row before it's cut short ("near Dupont Circle" stays whole).
  - **The ••• menu** holds *Rename bowl* and *Delete bowl* (in `strike-deep`, set apart). Deleting uses the warning in the Voice table. Decided (Dec 2026): a menu in the top bar, because these are rare actions that shouldn't take space on the screen.
  - **"Add a place" inside a bowl picks that bowl for you** in Which bowl?, with "You started in dessert, so it's picked for you. Tap another bowl to change it." (in place of Apple's suggestion). Decided (Dec 2026): someone who opened a bowl and tapped Add is already thinking of that kind of place.
  - **The bowl's filters start fresh each time you open it.** They stay while you're in the bowl, including when you open a restaurant and come back, and clear when you go back to Bowls or the app is reopened. They are separate from Find's filters. Decided (Dec 2026): coming back to a bowl later shouldn't show a filtered list you've forgotten setting.
- **First launch with nothing saved.**
  - **Bowls:** the six starting bowls, all empty, and an italic caption right above "Add a place": "Add a place you love, or one you want to try." It shows only while nothing is saved and disappears once the first place is. Decided (Dec 2026): a plain nudge rather than a playful line, because it explains what goes in without being kitschy before the person understands the app.
  - **Find:** the usual layout (search, the three filter bubbles, the Map pill) with the unlit match icon and "Nothing saved yet. Search above to find your first place." in place of the list. The message stays the same with a filter on, and the map opens with no pins and no "nothing fits" card. Decided (Dec 2026): keep the layout so Find looks the same from day one, and point to search, which also finds Apple Maps places to add. This is not the "Nothing here fits these filters." state.
  - **New device for someone with places in iCloud:** the empty bowls show at once with "Bringing your places from iCloud…" as an italic caption under the title (in place of the first-launch nudge). Bowls fill as places arrive and the caption goes when the download finishes. Decided (Dec 2026): so someone who had places isn't alarmed by empty bowls. Depends on the app being able to tell a download is still running (the spec chat is checking); if it can't, the bowls simply fill.
- **iCloud notice.** A bottom sheet over the dimmed Bowls home: a cloud outline, "Your places are only on this phone" (Literata 600), "Turn on iCloud for this app to keep your matchbooks safe if you change phones.", then a `card` titled "How to turn it on" with four numbered steps (Open Settings and tap your name. / Tap iCloud. / Tap See All next to Saved to iCloud. / Tap Strike It and turn it on.) and "Got it" as the sheet's primary button. Closing it lands on the Bowls home as before; nothing in the app is blocked without iCloud.
  - Decided (Dec 2026): a sheet rather than a card or banner, because it makes people pause and read why we're asking. It shows once each time places switch to being kept on this phone only: on first launch, or months later if iCloud is turned off. Settled with the spec (Dec 2026): iCloud is usually on, so most people first need the notice when they turn it off later, and once each time informs without nagging. For example, someone who saw it at first launch, then turned iCloud on and later off again, sees it a second time.
  - The steps name Settings labels, which Apple can change; the last step says "turn it on" because the switch's label differs between iOS versions.
- **New bowl.** Tapping the "New bowl" pill on Which bowl?, or the "New bowl" button at the top of Bowls, opens the same small sheet over the dimmed screen: "Cancel" and the title "New bowl"; the plain bowl in the colour it will get, standing on a shelf, with the name under it in Shrikhand as you type ("your new bowl" in italic until then); a "Name" field (placeholder "ramen", lowercase like the starting bowls); and "Make bowl" as the primary button.
  - Names keep the case they're typed in and stop at 20 characters. While the name is empty, "Make bowl" can't be tapped (see Button). When the name matches any bowl, ignoring case, "You already have a bowl called café." appears under the field as you type, in `strike-deep`, the field's outline turns `strike-deep`, and "Make bowl" can't be tapped.
  - From Which bowl?, Make bowl returns there with the new bowl added before "New bowl" and picked for you ("Your new bowl is picked for you. Tap another bowl to change it."); the status and note stay as they were. Cancel returns with nothing changed. From Bowls, the new empty bowl joins the shelves.
  - Decided (Dec 2026): a small sheet because making a new kind of bowl deserves its own moment, and showing the bowl fits the rest of the app. Picked for you because someone who made a bowl in the add flow wants to put this place in it. Kept as typed to respect what they wrote. 20 characters so names fit under a bowl. Duplicates and empty names blocked so every bowl can be told apart in pickers and filters. A button that can't be tapped, plus a live message for a used name, so nobody taps a button that looks ready and wonders why nothing happened.
- **Searching Apple Maps** (Add a place, and the Apple Maps half of Find's search). While someone types, "Searching Apple Maps…" shows in italic where results go. Only after a short pause (about a second) with no results does the unlit match icon show with "Couldn't find that spot. Try the street or neighborhood." There is no extra line about places Apple Maps doesn't have. In Find, when your bowls match but Apple Maps has nothing, "On Apple Maps" stays with "Nothing on Apple Maps for that." under it; when nothing matches anywhere, the full "Couldn't find that spot" message shows.
  - Decided (Dec 2026): wait for a pause so the message never flickers on and off mid-word; keep the set line only, since Apple Maps has most places people search for and they'll stop on their own; in Find, a short line so people know Apple Maps found nothing rather than wondering.
- **Filter sheet:** slides up over a dimmed screen. A title ("The match" or "Bowl"), a "Clear" text button, "Pick one or more.", then one row per option with a ink-outlined checkbox on the right (filled `ink` with a `paper` tick when on). Statuses show their match icon. "Done" is the sheet's primary button.
- **Find list:** Each row: the match icon, the restaurant name in Shrikhand, then the status words (weight 600) and "· bowl" in an italic caption. Rows are separated by space, not rules, and the whole row opens the detail screen. When nothing fits: "Nothing here fits these filters." and a secondary "Clear filters" button.

## Components

- **Button:** a pill. Primary is `ink` with `paper` text and a `shadow-primary`, at most once per screen. Secondary is an outlined pill on `card` or transparent.
- **Can't tap yet** (a *disabled* button): the same pill in faded ink, #D5CBBD (about 18% `ink` over `paper`), with #6E5E68 text and no shadow. Not literally grey: it stays in the Strike It palette but is clearly not the ink button. Use it only where the reason shows on screen (an empty field) or a live message says why. Decided (Dec 2026): a button that looks tappable but does nothing confuses people who don't read the message. Faded ink chosen over a pale outline (too close to a secondary button) and shelf tan (could read as tappable); the comparison is on the canvas ("Can't tap yet").
- **Status picker:** three stacked pills, one per status. The selected one is filled `ink`.
- **Shelf:** the bar bowls stand on.
- **Vessel** and **Matchbook** are illustrations. Build them from the design canvas, not by hand.

## Still open

- The Strike It logo and wordmark are being redesigned. Until then, set "strike it" in Shrikhand as plain text.
- Dark mode is not designed yet.
- No icon set yet. The few icons so far (plus, back and forward chevrons, map pin, filter, pencil, move-to-bowl, bin) are simple 2.2–2.4px ink strokes.
- Apple's place card shows a rating, which sits awkwardly with "never a review site"; it can't be hidden.
- **Where the map starts when location access is off.** Decided so far: with location on, the map opens on Find's location filter if one is on, otherwise on your current location. With location off, the options are:
  - *Where you last left the map.* The least surprising, since it picks up where you were. Needs a fallback for the very first time.
  - *The area with the most pins that fit the filters.* Opens where your places cluster, such as the city you live in. Picking that area takes some working out; that's a question for the spec.
  - *Zoom out to fit every pin that fits the filters.* Simple, but if your places span several cities the map opens zoomed out too far to read a single pin.
  - *The city with the most saved places.* A simpler stand-in for the cluster option, if working out clusters costs too much.
  - Leaning towards: where you last left the map, and the first time, the area with the most pins (or the city with the most saved places if the spec prefers the simpler version). The design call is made here; how to find the area belongs in the spec.

## Flows and states

The checklist of what the app needs drawn. Ticked items are on the design canvas. "Needed by Milestone N" is the build milestone that waits on the screen, from the spec chat's design briefs (Dec 12, 2026); draw unticked items in milestone order.

**Core flows**
- [x] Find list, filters (the match, bowl, location), search results, nothing found
- [x] Map from Find and from search, a tapped pin, nothing to show
- [x] Restaurant detail
- [x] Add a place: search, already added, have you been, bowl and note
- [x] Right after saving a new place: drop into the bowl from Bowls, quiet confirm from Find
- [x] Inside a bowl: its matchbooks, plus its own location and match filters showing results as a list; empty bowl; nothing fits; the ••• menu, Add pre-picks the bowl, filters start fresh
- [x] A new bowl from the add flow ("New bowl" pill), and from the New bowl button on Bowls · needed by Milestone 3

**Actions with no screens yet**
- [ ] Edit or add a note · needed by Milestone 4
- [ ] Move to another bowl · needed by Milestone 4
- [ ] Delete a restaurant (copy is in the Voice table) · needed by Milestone 4
- [ ] A tapped white pin: Apple's place card with an Add button · needed by Milestone 6
- [ ] The bowl filter sheet (like the match sheet, one row per bowl) · needed by Milestone 5

**Edge states**
- [x] First launch with nothing saved: empty bowls and an empty Find; a new device while places arrive · needed by Milestone 3 (the iCloud notice over it is drawn with the notice)
- [x] The iCloud notice: each time places switch to being kept on this phone only (first launch, or iCloud turned off later) · needed by Milestone 3
- [ ] Location access turned off: "Near me" can't work, so the location sheet opens on Somewhere else, and the map needs another starting point (see Still open) · needed by Milestones 5 and 6
- [ ] Places that fit the filters but sit outside the map's view: should the map zoom out to fit them? · needed by Milestone 6
- [ ] No connection: Apple's card, pins and search can't load; your names, matches and notes still show · needed by Milestone 7
- [x] Search in Add a place finds nothing, and while it searches; Find's Apple Maps group finding nothing · needed by Milestone 3

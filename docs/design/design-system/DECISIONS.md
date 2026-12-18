# Design decisions

The log of design calls for Strike It, newest first: what was decided, why, and where it's drawn. Each decision also lives in the main design system section it belongs to; this page lists them all in one place so the spec can be checked against them.

**For the spec chat:** read this page, then the "Handed to the spec" list. If the spec disagrees with a decision here, raise it as a question rather than changing the spec quietly. Questions still open on the design side are under "Still open" in the main README.

## Decisions

| Date | Decision | Why | Drawn on the canvas |
| --- | --- | --- | --- |
| Dec 12, 2026 | Restaurant detail's actions (Edit note or Add a note, Move to another bowl, Delete restaurant) move into a ••• menu in the top bar, like inside a bowl. | They aren't needed often, so it's fine that they're a little out of the way. | Restaurant detail |
| Dec 12, 2026 | After adding from inside a bowl: like Bowls. The sheet stays open for more adds, and on Done you're back in the bowl with the new matchbooks first; no drop animation. | Adding several to one bowl stays easy; the bowl's vessel is too small at the top of the screen for a drop. | Not drawn (same as the Bowls flow) |
| Dec 12, 2026 | Searching Apple Maps shows "Searching Apple Maps…" while typing, and "Couldn't find that spot. Try the street or neighborhood." only after a short pause with no results; no extra line about places Apple Maps lacks. | The message never flickers mid-word; Apple Maps has most places, and people stop on their own. | Add search 1 and 2 |
| Dec 12, 2026 | In Find's search, an empty Apple Maps group stays, with "Nothing on Apple Maps for that." | People know Apple Maps found nothing instead of wondering. | Find search: Apple Maps has none |
| Dec 12, 2026 | A button that can't do anything yet can't be tapped and looks it (a *disabled* button): faded ink (#D5CBBD, #6E5E68 text), no shadow, in the Strike It palette rather than grey. | A button that looks tappable but does nothing confuses anyone who doesn't read the message; faded ink beat a pale outline (reads as a secondary button) and shelf tan (could read as tappable). | Can't tap yet: four button styles |
| Dec 12, 2026 | "New bowl" opens a small sheet showing the plain bowl in the colour it will get, with its name under it as you type. The New bowl button on Bowls opens the same sheet. | Making a new kind of bowl deserves its own moment, and showing the bowl fits the rest of the app. | New bowl 1 and 2; Same sheet from Bowls |
| Dec 12, 2026 | After Make bowl in the add flow, the new bowl is picked for you; status and note stay. | Someone who made a bowl here wants to put this place in it. | New bowl 3 |
| Dec 12, 2026 | Bowl names people type keep their case ("Ramen", "BBQ"); the starting bowls stay lowercase. | Respect what they wrote; they can rename it, and mixed case on the shelf is fine. | New bowl 2 |
| Dec 12, 2026 | Bowl names stop at 20 characters. While the name is empty or already used by any bowl (ignoring case), Make bowl can't be tapped; a used name also shows "You already have a bowl called café." as you type. | Names fit under a bowl on the shelf, and every bowl can be told apart in pickers and filters. | New bowl 1; Name already used |
| Dec 12, 2026 | The one-time iCloud notice is a bottom sheet with "Got it": "Your places are only on this phone", "Turn on iCloud for this app to keep your matchbooks safe if you change phones.", and four steps under "How to turn it on". | A sheet makes people pause and read why we're asking; the steps save them hunting through Settings. | iCloud notice |
| Dec 12, 2026 | The iCloud notice shows once each time places switch to this phone only: on first launch, or months later if iCloud is turned off. Settled with the spec. | iCloud is usually on, so most people first need it when they turn iCloud off later; once each time informs without nagging. | iCloud notice |
| Dec 12, 2026 | First launch, Bowls: an italic caption above Add a place, "Add a place you love, or one you want to try.", shown only until the first place is saved. | It explains what goes in without being kitschy or too playful before the person understands the app. | First launch: six empty bowls |
| Dec 12, 2026 | Find with nothing saved keeps its usual layout (search, filters, Map) and shows "Nothing saved yet. Search above to find your first place." | Find looks the same from day one, and search can already find Apple Maps places to add. | First launch: Find with nothing saved |
| Dec 12, 2026 | On a new device, "Bringing your places from iCloud…" shows under the title until the download finishes; the bowls fill as places arrive. | Someone who already had places shouldn't be alarmed by empty bowls. | New device 1 and 2 |
| Dec 12, 2026 | Inside a bowl, the ••• button in the top bar opens a menu with *Rename bowl* and *Delete bowl*. | Rare actions that shouldn't take space on the screen. | Inside a bowl |
| Dec 12, 2026 | "Add a place" inside a bowl picks that bowl for you in Which bowl? ("You started in dessert, so it's picked for you."), in place of Apple's suggestion. | Someone who opened a bowl and tapped Add is already thinking of that kind of place. | Inside a bowl (Which bowl? from a bowl not drawn yet) |
| Dec 12, 2026 | A bowl's filters start fresh each time it's opened: kept while you're in the bowl (opening a restaurant and coming back included), cleared when you go back to Bowls or reopen the app. Separate from Find's filters. | Coming back to a bowl later shouldn't show a filtered list you've forgotten setting. | Inside a bowl |
| Dec 12, 2026 | Inside a bowl, any filter on turns the matchbooks into a list (Find's row, without "· bowl"). | From the PRD (Req 10): a list is faster to scan. | Inside a bowl, a filter on |
| Dec 12, 2026 | Keep the matchbook colour rule (least used in the bowl, then lowest number, skipping the bowl's own colour), even though neighbours can share a cover. | Matchbooks move between bowls, so any careful side-by-side order breaks as soon as one moves; a simple, predictable rule is worth more. | Inside a bowl (Tin Cup and Paper Moon) |
| Dec 2026 | Refreshing "near me": tap the ↻ on the bubble, or pull down on the list. | The refresh symbol is familiar and takes one tap, where refreshing location in other map apps often takes several. | Near me: refresh arrow |
| Dec 2026 | After saving a place: from Bowls, the matchbook drops into its bowl when you tap Done; from Find (search or a map pin), a quiet "Added to café." with no animation. | The drop is a fun moment where the bowls are on screen; Find is where most adding is expected to happen, so it stays quick. | Drop 1–5; Find, after adding from search |
| Dec 2026 | Restaurant detail shows the open matchbook with its whole row of matches; lists and bowls show the closed matchbook with one match lying across it. | The open book is the favourite look but takes too much space for lists and bowls. | The matchbook; Restaurant detail |
| Dec 2026 | A matchbook's bottom flap is a pale tint of its cover, never ink. | The burnt "wouldn't go back" match must always stand out against it. | The matchbook |
| Dec 2026 | A status change crossfades from one match to the other (over a flickering flame). | Reason not recorded. | — |
| Dec 2026 | Bowls people make get the plain bowl in one of six colours, in order; past six bowls the colours repeat. | Reason not recorded. | New bowls |
| Dec 2026 | Copy is warm and plain, with a few playful match lines for light moments; serious moments (deleting, errors) stay plain. | The app should never feel like a review site, a social feed or anything corporate. | Throughout (see Voice) |

## Spec conflicts

Design calls that disagree with something the spec has already decided. Each is for the spec chat to accept or push back on; the design isn't drawn around them.

None open.

**Settled**

- **When the iCloud notice shows** (brief 2, settled Dec 12, 2026). The spec said first launch only; it now shows once each time places switch to this phone only, including later if iCloud is turned off. Someone who saw it at first launch, then turned iCloud on and later off again, sees it a second time.
- **An Apple prompt to turn on iCloud** (brief 2, settled Dec 12, 2026). The design wanted iOS's own prompt if one existed; settled with the spec chat, and the sheet with its steps stays.

## Handed to the spec

The design call is made; how to build it belongs in the spec.

- **Search pause:** how long "a short pause" is (the design assumes about a second) before "Couldn't find that spot" shows.
- **Buttons that can't be tapped:** they stay readable to VoiceOver and say why (for example, Make bowl reads as unavailable, with the used-name message announced as it appears).

- **Bowl names:** 20-character limit; reject empty names and names matching any existing bowl, ignoring case. Sync can still bring two same-named bowls together from two devices; they're kept, as the spec already says. Renaming follows the same rules.
- **Entry point on Bowls:** the Bowls home already has a "New bowl" button (drawn before the briefs); the brief said none was drawn.

- **New-device note:** needs to know whether an iCloud download is still running. If the app can't tell, drop the note and let the bowls simply fill.
- **First-launch nudge:** shows while no place is saved, on any device; on a new device it gives way to the download note.

- **Bowl filter lifetime:** what "leaving the bowl" means in navigation terms (popping back to Bowls clears; pushing a restaurant detail keeps; app relaunch clears).
- **Pre-picking the bowl:** the add flow needs to know which bowl it was started from, and that beats Apple's category suggestion.
- **Matchbook colour:** store the palette number; recompute with the same rule when a matchbook moves into a bowl whose colour it would clash with.
- **Where the map starts with location off:** the design leans towards where you last left the map, and the first time the area with the most matching pins (or the city with the most saved places, if that's simpler). How to find that area is the spec's call.

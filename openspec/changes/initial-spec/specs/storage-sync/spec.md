# Spec Delta

## Purpose

Keeps each user's restaurants and bowls on their phone and in their private iCloud, with no accounts and no paid hosting, and keeps that data consistent when it syncs between devices.

## ADDED Requirements

### Requirement: Stored on the phone, synced through private iCloud
The app SHALL store restaurants and bowls on the phone and sync them through the user's private iCloud, using the Apple ID already on the phone. There are no in-app accounts or sign-in and no paid hosting for user data. (PRD Constraints; design.md D5)

#### Scenario: Two devices on one Apple ID
- **WHEN** the user adds a restaurant on their phone and opens the app on another device signed in to the same Apple ID
- **THEN** the restaurant appears on the other device after sync

### Requirement: Phone only when iCloud is unavailable
If iCloud isn't available (not signed in, storage full, or turned off for the app), the app SHALL keep working with data stored on the phone only. There SHALL be no in-app storage toggle; iOS Settings controls iCloud per app. (PRD Constraints, Non-goals)

#### Scenario: Not signed in to iCloud
- **WHEN** the user adds a restaurant on a phone not signed in to iCloud
- **THEN** the restaurant is saved on the phone and the app works as usual

### Requirement: iCloud notice when places become phone-only
Each time the app finds data has switched to being stored on the phone only, on first launch or on a later launch after iCloud is turned off, it SHALL show a notice suggesting the user turn on iCloud to keep their matchbooks safe. It SHALL show once per switch: after it's dismissed, it SHALL NOT appear again until iCloud has been on and is turned off again. (PRD Req 11; decided by Smrithi, Dec 12, 2026: iCloud is on by default, so most people first meet this when they turn it off later)

#### Scenario: First launch without iCloud
- **WHEN** the user opens the app for the first time and iCloud isn't available
- **THEN** the iCloud notice appears

#### Scenario: Notice dismissed
- **WHEN** the user dismisses the iCloud notice and opens the app again later
- **THEN** the notice does not appear

#### Scenario: First launch with iCloud
- **WHEN** the user opens the app for the first time with iCloud available
- **THEN** no iCloud notice appears

#### Scenario: iCloud turned off later
- **WHEN** the user started with iCloud on, later turns iCloud off for the app, and opens the app again
- **THEN** the iCloud notice appears

#### Scenario: Turned off a second time
- **WHEN** the user saw the notice at first launch, later turned iCloud on, and then turned it off again
- **THEN** the notice appears once more

### Requirement: iCloud notice explains how to turn it on
The iCloud notice SHALL say that the user's places are only on this phone, give the steps to turn on iCloud for the app, and close with a single "Got it". iOS has no system prompt for turning on iCloud, so the app explains the steps itself. (decided by Smrithi, Dec 12, 2026, following the design)

#### Scenario: Read the notice
- **WHEN** the iCloud notice shows
- **THEN** it explains that places are only on this phone and lists the steps to turn on iCloud, with "Got it" to close it

### Requirement: New-device download note
While a device's first iCloud download of the user's places is running, Bowls SHALL show "Bringing your places from iCloud…" under the title, and bowls fill as places arrive. If the app can't tell when that download finishes, the note is left out. (New (not in PRD), decided by Smrithi, Dec 12, 2026, following the design: someone who already has places shouldn't be alarmed by empty bowls)

#### Scenario: Set up a new phone
- **WHEN** the user opens the app on a new phone while their places are still downloading from iCloud
- **THEN** the note shows under the title until the download finishes, and places appear in their bowls as they arrive

### Requirement: Merge duplicate restaurants created by sync
iCloud-synced storage can't enforce one entry per place, so the same place saved on two devices can become two entries. When entries share a place ID, the app SHALL keep the one added first, give it every field except ID and added time from the most recently edited one (the later of its added and last-edited times), and delete the others. Restaurants whose bowl was deleted SHALL be removed before duplicates are compared. (Smrithi, Dec 8, 2026; Dec 14, 2026: order, which entry is kept)

#### Scenario: Same place added on two devices
- **WHEN** the user adds a place as Want to go on their phone, then adds the same place as Would go back on another device, and the devices sync
- **THEN** one entry remains, with the Would go back status, bowl and note from the other device

#### Scenario: Older entry edited later
- **WHEN** two entries share a place ID and the earlier-added one had its status changed after the other was added
- **THEN** the earlier-added entry is kept, because its last-edited time is the latest

#### Scenario: Newer copy is in a deleted bowl
- **WHEN** the user has a place in dinner on their phone, adds the same place to brunch on their iPad, and deletes brunch on the phone, all before the devices sync
- **THEN** after sync, the entry in dinner remains on both devices

#### Scenario: Restaurant merged on two devices before they sync
- **WHEN** the user changes a place's status on their phone, and before the iPad receives that edit, both devices merge the place's two entries
- **THEN** after sync, one entry remains on both devices, the one added first, with the status from the phone's edit

### Requirement: Hidden restaurants wait to be merged
A restaurant hidden because its bowl hasn't arrived SHALL be left out of the duplicate merge until its bowl arrives. Then it is merged like any other entry. (Decided by Smrithi, Dec 14, 2026: otherwise the kept entry could take a bowl that turns out to be deleted, and be deleted with it, though the user kept the place in another bowl.) New (not in PRD).

#### Scenario: Newest entry's bowl turns out to be deleted
- **WHEN** a place is in dinner on the phone, the user adds it to brunch on the iPad and deletes brunch, and the phone receives the iPad's entry before it learns brunch was deleted
- **THEN** the dinner entry stays as it is, and the iPad's entry is deleted once the phone learns brunch was deleted

#### Scenario: Newest entry's bowl arrives
- **WHEN** the phone receives the iPad's newer entry for a place before its bowl, and the bowl then arrives
- **THEN** the two entries are merged, and the kept entry takes the newer entry's bowl and status

### Requirement: Merge duplicate starting bowls
Each starting bowl SHALL carry a fixed internal key, so copies created on different devices can be matched. When copies of a starting bowl meet after sync, the app SHALL keep the copy created first, give it every field except ID and created time from the copy renamed most recently, move every restaurant from the other copies into it, and delete them. Bowls the user creates SHALL never be merged, even with the same name. (Smrithi, Dec 8, 2026; which copy is kept: Dec 14, 2026)

#### Scenario: Two café bowls after sync
- **WHEN** a second device creates the starting bowls on first launch and syncs with a device that already has them
- **THEN** one café bowl remains, holding the restaurants from both copies, and the same for each starting bowl

#### Scenario: Renamed on one device
- **WHEN** the user renamed the dessert bowl to "sweets" on one device, and the other device's copy was never renamed
- **THEN** the merged bowl is named "sweets"

#### Scenario: Restaurants moved by a merge
- **WHEN** a bowl merge moves restaurants into the surviving copy
- **THEN** their status, note, added and last-edited times are unchanged

#### Scenario: User-created bowls with the same name
- **WHEN** the user creates a bowl named "brunch" on two devices and they sync
- **THEN** both "brunch" bowls remain, each with its own restaurants

#### Scenario: Bowl merged on two devices before they sync
- **WHEN** the user renames the café bowl to "coffee" on their phone, and before the iPad receives the rename, both devices merge their café copies
- **THEN** after sync, one café bowl remains on both devices, the copy created first, named "coffee" and holding every café restaurant

### Requirement: Breaking ties in merges
Every restaurant and bowl SHALL store its own ID, and each bowl its created time. A merge SHALL keep the oldest copy (earliest created bowl or earliest added restaurant), then the one with the lowest ID; when copies were renamed or edited at exactly the same time, the kept copy's own fields win. Every device applies the same rule. (Smrithi, Dec 11, 2026: the original copy usually holds most restaurants, so fewer move; Dec 14, 2026: it decides which copy is kept)

#### Scenario: Two café copies never renamed
- **WHEN** a new device's café copy, created today, meets the original café copy, created last month, and neither was renamed
- **THEN** the original copy is kept and the new copy's restaurants move into it

#### Scenario: Same created time
- **WHEN** two copies were also created at exactly the same time
- **THEN** the copy with the lower ID is kept, on every device

### Requirement: "Not found" days shared through iCloud
Each restaurant's record of "not found" days (design.md D3) SHALL be stored with the restaurant and synced through iCloud, so the 3 days are counted across all the user's devices. If two devices change it at about the same time, the later change wins, which can drop a day or undo a reset; this is accepted. (Decided by Smrithi, Dec 8, 2026)

#### Scenario: Days on two devices
- **WHEN** a restaurant's lookup returns "not found" on the user's phone on two days and on their iPad on a third day, with no successful lookup in between
- **THEN** the restaurant is removed, and the removal syncs to both devices

#### Scenario: Success on another device
- **WHEN** a restaurant has 2 "not found" days and a lookup on another device then succeeds
- **THEN** the count resets on every device once that change syncs

### Requirement: Deleted starting bowls stay deleted
When the user deletes a starting bowl, the app SHALL record its fixed key in the synced list of deleted bowls. Once a device has synced, it SHALL remove any starting bowl whose key is on the list, including a fresh copy it created on first launch. Until then, a new device can briefly show the deleted bowl; this is accepted. (Decided by Smrithi, Dec 11, 2026)

#### Scenario: New device after a delete
- **WHEN** the user deleted the drinks bowl, then sets up a new device
- **THEN** the new device may show a drinks bowl at first, and removes it once sync arrives

#### Scenario: Renamed, then deleted
- **WHEN** the user renamed drinks to "bars" and then deleted it
- **THEN** a new device's fresh drinks bowl is removed after sync, because the key matches

#### Scenario: Own bowl with the same name
- **WHEN** the user deleted the drinks bowl and later creates their own bowl named "drinks"
- **THEN** that bowl stays, with the plain bowl vessel, because bowls the user creates have no starting-bowl key

### Requirement: Restaurants whose bowl is missing
The synced list of deleted bowls SHALL cover every bowl, starting or user-created, stored as one record per deleted bowl (design.md D5). A restaurant whose bowl isn't on the device SHALL be hidden. If its bowl is on the deleted list, the restaurant SHALL be deleted, as deleting the bowl would have done; otherwise it stays hidden until its bowl arrives. Nothing is deleted because time passed. (Decided by Smrithi, Dec 11, 2026)

#### Scenario: Restaurant arrives before its bowl
- **WHEN** a new device downloads a restaurant before its bowl
- **THEN** the restaurant stays hidden, and appears in its bowl once the bowl arrives

#### Scenario: Bowl deleted on another device
- **WHEN** the user deletes the brunch bowl on their phone while adding a restaurant to it on their iPad, and the devices sync
- **THEN** that restaurant is deleted on both devices, as if it had been in the bowl when it was deleted

#### Scenario: Added to a deleted starting bowl's fresh copy
- **WHEN** on a new device, before sync arrives, the user adds a restaurant to the fresh copy of a starting bowl they had deleted
- **THEN** once sync arrives, the bowl is removed and that restaurant is deleted with it; this is accepted as rare

### Requirement: Unrecognised deleted-bowl reasons are ignored
A deleted-bowl record whose reason this version doesn't recognise SHALL be ignored: the bowl stays as it is until the app is updated. (Decided by Smrithi, Dec 13, 2026: the app only acts on what it understands, so an older version never deletes a bowl and its restaurants on a guess.) New (not in PRD).

#### Scenario: Reason from a later version
- **WHEN** a deleted-bowl record for a bowl on the device has a reason this version doesn't recognise
- **THEN** the record is ignored, and the bowl and its restaurants stay

### Requirement: One bowl stored per restaurant
Each restaurant SHALL store a link to exactly one bowl. A restaurant in more than one bowl stays post-MVP; because the stored model can only gain fields after the first App Store release, adding it later is accepted as a larger rework of storage and sync. (PRD Req 3, Post-MVP; decided by Smrithi, Dec 8, 2026)

#### Scenario: Move to another bowl
- **WHEN** the user moves a restaurant from dinner to dessert
- **THEN** the restaurant's stored bowl is dessert, and it is no longer linked to dinner

### Requirement: A restaurant also stores its bowl's ID
Beside the link, each restaurant SHALL store its bowl's ID as a plain field; the store sets both together. The ID still names the bowl when iCloud leaves the link empty, as when a restaurant syncs before its bowl, so "Restaurants whose bowl is missing" can check the deleted list. (Decided by Smrithi, Dec 11, 2026; design.md A3)

#### Scenario: Restaurant arrives before its bowl
- **WHEN** a restaurant syncs to a new device before its bowl and its link is empty
- **THEN** its stored bowl ID still says which bowl it belongs to

### Requirement: Cleanup soon after a download
The app SHALL apply the merge and deleted-bowl rules at launch, when it comes back from the background, and when iCloud finishes a download, so duplicates and deleted bowls disappear within seconds of arriving. A download that ends in an error SHALL NOT trigger it; the next trigger catches up. (Decided by Smrithi, Dec 11, 2026; design.md A2. Errors: Dec 14, 2026, nothing is lost, and a rare partial download's duplicates show only until the next trigger)

#### Scenario: New phone's first download
- **WHEN** a new phone creates the starting bowls at launch and iCloud finishes downloading the user's data a minute later, while the app is open
- **THEN** the duplicate and deleted starting bowls disappear within seconds, without leaving the app

### Requirement: Merged copies are recorded as merged
When a merge removes a starting-bowl copy, the app SHALL add a deleted-bowl record marked as merged, with the copy's ID and starting key. A restaurant that later arrives pointing at that copy SHALL move into whichever bowl now has the same starting key. Merged records SHALL NOT remove starting bowls the way deleted ones do. (Decided by Smrithi, Dec 11, 2026: starting bowls are already matched by key everywhere else; design.md A4)

#### Scenario: Restaurant added to a copy just before a merge
- **WHEN** the user adds a restaurant to a new iPad's café copy, and the phone's merge removes that copy before the restaurant syncs
- **THEN** the restaurant appears in the surviving café bowl on every device

#### Scenario: Surviving bowl stays
- **WHEN** a merge records the iPad's café copy as merged
- **THEN** no device removes the surviving café bowl

### Requirement: Merged into a bowl that was later deleted
When a restaurant arrives pointing at a merged copy, and the deleted list has a deleted (not merged) record with that copy's starting key, the restaurant SHALL be deleted, as if it had been in that bowl when it was deleted. (Decided by Smrithi, Dec 13, 2026: it matches what the user did; kept hidden, it would stay hidden forever, since a deleted starting bowl never comes back.) New (not in PRD).

#### Scenario: Café merged, then deleted
- **WHEN** the user adds a restaurant to a new iPad's café copy, the phone merges that copy away, the user deletes the café bowl, and only then the restaurant syncs
- **THEN** the restaurant is deleted on every device

## Open questions

- [ ] **What happens when the user switches to a different Apple ID?** Signing out and back in to the same account was tested in task 1.12: the device's copy is wiped on sign-out and comes back on sign-in, and places added while signed out join the iCloud data. A different Apple ID wasn't tested. Doesn't block (test, D2).
- [ ] **What should the PRD and the iCloud notice say, now that signing out or turning iCloud off for the app empties the app?** Found in task 1.12: Apple's sync wipes the device's copy in both cases (it comes back on sign-in), so places don't "stay on the phone" as the PRD's Constraints say; only places made while never signed in do. Changes not yet synced at that moment are lost, by Apple's design. Doesn't block (needed by task 3.7).
- [ ] **What should a device show when it has no bowls because iCloud was signed out or turned off?** The starting bowls are made once per device (task 1.4), so after a wipe the app has none, and a place can't be added until the user makes a bowl. Doesn't block (needed by task 3.1).
- [ ] **What should the app do when the store can't open?** It currently stops with an error (a crash, `fatalError`) at launch. Doesn't block.
- [ ] **Which copy's fields win when two copies, neither of them the kept one, were renamed or edited at the same latest time?** For now the older of the two, then the lower ID, so every device agrees. Doesn't block.
- [ ] **What if a device that merged without the newest change writes the kept record last?** Both devices can write the kept bowl or restaurant before they sync, and iCloud keeps one version. If it keeps the stale one, the newest name, status or note is lost, since the copy that carried it is deleted. The rules can't control this; to check in the Milestone 1 sync test (tasks.md 1.12). Doesn't block.
- [ ] **Are restaurants with an empty place ID duplicates of each other?** The app requires a place ID, so there should be none. For now the cleanup never merges them. Doesn't block.

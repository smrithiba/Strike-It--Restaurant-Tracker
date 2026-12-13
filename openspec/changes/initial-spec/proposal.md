# Proposal

## Why

Foodies eat out several times a week and lose track of where they went and whether they'd go back; today's tools ask too much (reviews, photos, rankings) or capture too little (a plain saved list). Strike It replaces ratings with one private question per place, "would I go back?", and makes logging take under a minute (see docs/PRD.md, Problem statement and Objectives).

## What Changes

- New iOS 26+ app (greenfield; no existing code or specs).
- Restaurants are added only by searching Apple MapKit; the app stores each restaurant's Apple place ID plus its own fields and looks place details up again from MapKit.
- Each restaurant has one of three statuses and sits in one category (bowl); each is shown as a matchbook whose match reflects its status.
- Filtering across all bowls or inside a bowl by location, status and type, with results in a plain list.
- A map of logged restaurants, with pins colored by status (moved into the MVP from Post-MVP, Nov 21, 2026).
- Data lives on the phone and syncs through the user's private iCloud; no accounts, no paid hosting for user data.
- Anonymous in-app counting to measure the PRD's success metrics.

## Capabilities

### New Capabilities
- `restaurant-entries`: adding a restaurant via MapKit search, the stored data model, statuses as data, notes, editing, deleting, moving between bowls, duplicate checks and added/edited timestamps.
- `bowls`: starting categories, adding, renaming and deleting categories (with the warning), fill levels and per-category vessels.
- `matchbook-display`: how each status looks, the status-change crossfade, and the tap view (the app's info on top, Apple's place card below).
- `filtering-results`: the Find tab's list of all the user's restaurants, with location, status and type filters and a search of the user's places, and location and status filters inside a bowl ("type" means bowl, so a bowl has no type filter); the list's fixed sort and the empty state.
- `map-view`: a map of the user's logged restaurants with a pin per restaurant colored by its status, and tapping a pin to open the place.
- `storage-sync`: on-device storage with iCloud sync, behavior when iCloud is unavailable, and the iCloud notice when places become phone-only.
- `place-lookup`: looking place details up again from MapKit after launch, keeping them for the session, and no-connection and failed-lookup behavior.
- `analytics`: anonymous in-app counting for the success metrics, the anonymous per-phone ID, and the App Store privacy label.

### Modified Capabilities
- None (greenfield).

## Impact

- Platform: iPhone only, iOS 26+, SwiftUI, App Store distribution (Apple Developer Program).
- External dependencies: Apple MapKit (place search, place lookup, place card); the user's private iCloud for sync; TelemetryDeck for anonymous counts (design.md D7).
- No server, no in-app accounts, no paid hosting for user data.

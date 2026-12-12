# Spec Delta

## Purpose

Measures the PRD's success metrics with anonymous counts from the app, at no cost at launch size, without weakening the promise that every entry stays private.

## ADDED Requirements

### Requirement: Anonymous counting through TelemetryDeck
The app SHALL send anonymous counts to TelemetryDeck. Counts SHALL NOT be linked to the user or used to track them, and SHALL be declared in the App Store privacy label. (PRD Success metrics, Objective 4; design.md D7)

#### Scenario: Privacy label
- **WHEN** the app is submitted to the App Store
- **THEN** its privacy label declares the counted usage data as not linked to the user and not used for tracking

### Requirement: Counts for the PRD's success metrics
The app SHALL count what the PRD's success metrics need: time from tapping add to saving a place, adds started but not saved, filter use, Want to go places later marked Would go back or Wouldn't go back, and places marked Would go back or Wouldn't go back. (PRD Success metrics)

#### Scenario: Add abandoned
- **WHEN** the user taps add, searches, and leaves without saving
- **THEN** an add started but not saved is counted

#### Scenario: Want to go becomes visited
- **WHEN** the user changes a Want to go place to Would go back
- **THEN** a Want to go place becoming visited is counted

### Requirement: Anonymous per-phone ID
Counts SHALL carry an anonymous ID created on each phone, so per-user metrics (such as month-2 activity) can be counted once per user. A reinstall or a second device SHALL count as a new user. (PRD Success metrics, Retention)

#### Scenario: Reinstall
- **WHEN** the user deletes and reinstalls the app
- **THEN** the app creates a new anonymous ID, and later counts are treated as a new user

### Requirement: Counts for tuning lookups
The app SHALL count throttling errors and the time until launch lookups finish, so the lookup pacing can be retuned after launch. (design.md D6)

#### Scenario: Throttled at launch
- **WHEN** Apple Maps throttles lookups during launch
- **THEN** the throttling errors and the time until all launch lookups finished are counted

### Requirement: What a count may carry
Each count SHALL carry only its event name, a number where needed (such as seconds or a count), the anonymous per-phone ID, and, for counts about a restaurant, which starting bowl it's in, or "user-created" for any other bowl. Counts SHALL NOT carry restaurant names, place IDs, notes, names of user-created bowls, or any location. (PRD Objective 4; decided by Smrithi, Dec 8, 2026)

#### Scenario: Save in a starting bowl
- **WHEN** the user saves a place to the café bowl after 40 seconds
- **THEN** the count carries "place saved", 40 seconds, the anonymous ID and "café", and nothing about the place

#### Scenario: Save in a user-created bowl
- **WHEN** the user saves a place to a bowl they created called "brunch"
- **THEN** the count carries "user-created", not "brunch"

#### Scenario: Renamed starting bowl
- **WHEN** the user saves a place to the dessert bowl after renaming it "sweets"
- **THEN** the count carries "dessert", from the bowl's fixed key (`storage-sync`)

## Open questions

- [ ] **Which counts measure hidden restaurants, so hiding until loaded can be revisited?** Candidates: how many restaurants are hidden while collecting "not found" days, and for how many days; how many come back after a successful lookup (hidden, then found again, which is the case most likely to look like data loss); how many are removed after 3 days; how long restaurants stay hidden after launch before their lookup returns. Doesn't block. (Moved from matchbook-display.)
- [ ] **What result would make hiding until loaded worth revisiting?** For example, a share of users who had a restaurant hidden and then found again in a month. Options considered in `matchbook-display` were a full matchbook with a placeholder name, a neutral matchbook, and hidden until loaded (chosen). Doesn't block. (Moved from matchbook-display.)
- [ ] **What target does each metric need to hit?** For example, typical logging time or filter use. Doesn't block. (From the PRD.)
- [ ] **What does the Objective 4 guardrail check, and when?** For example, before each release, confirming counts carry nothing from the user's entries. Doesn't block. (From the PRD.)
- [ ] **Is "filter use" one count per filter applied, or per user per month?** The PRD metric is active users who use filters each month. Doesn't block.

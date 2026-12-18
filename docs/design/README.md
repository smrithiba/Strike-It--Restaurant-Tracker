# Design references

Copies of the design work, so builders and the testing agent can read it. Smrithi keeps the originals in two private design artifacts: the design canvas "Matchbook starting vessels" and the design system "Strike It". Copied on Dec 17, 2026. If the canvas changes, export again and replace these files; don't edit them by hand.

## How the art gets into the app

Decided by Smrithi, Dec 17, 2026 (Hybrid):

- **Fixed art comes from exported files.** That's the six starting vessels and the plain bowl for bowls people make. They never change, so the canvas drawings are used as they are. Add the PDFs in `vessels-pdf/` to the asset catalog with Preserve Vector Data on.
- **Anything that changes color or moves is drawn in SwiftUI.** That's matchbooks, fill levels and matches. Matchbook covers come from palette entry numbers (`matchbook-display`), and status changes crossfade, so these can't be fixed images. Use the colors in `tokens.json`.

Not drawn yet: the no-bowls screen (bowls "No bowls on this device"). Build it from existing pieces only once it's drawn; until then, the logic underneath can be built and tested.

## Files

| Path | What it is |
| --- | --- |
| `vessels/*.svg` | Vector source of each vessel, a 200 × 200 drawing, in two layers (below) |
| `vessels-pdf/*.pdf` | The same drawings as PDFs, ready for the asset catalog |
| `vessels-preview.png` | Every vessel, and a test with stand-in matchbooks between its layers |
| `tokens.json` | The design system's colors, type, spacing, radius, borders and shadows |
| `design-system/README.md`, `DECISIONS.md` | The design system's guide and its decision log |
| `canvas/*.dc.html` | Canvas source for the screens and parts task 3.1 uses (below). HTML and CSS with `{{ }}` values filled in by each file's script. Read them for sizes, spacing, wording and logic |

Canvas files: `Vessel.dc.html` (the vessel component: layers, matchbook placement, fill counts), `Home.dc.html` (home page), `FirstHome.dc.html` (first launch: six empty bowls), `NewDevice1.dc.html` (new device waiting for iCloud), `Levels.dc.html` (fill levels), `NewBowls.dc.html`, `BowlEmpty.dc.html`, `Main.dc.html`, `TabBar.dc.html`.

## Drawing a bowl

From `canvas/Vessel.dc.html`. Every layer uses the same square box:

1. The vessel's **back** layer, which includes its hard ink shadow. Don't add another shadow.
2. The **matchbooks inside**, drawn in code. For drinks, clip them to `polygon(0 0, 100% 0, 100% 29%, 83% 29%, 50% 64%, 17% 29%, 0 29%)`, so they sit inside the glass.
3. The vessel's **front** layer.
4. When overflowing, three more matchbooks lie on the table in front, drawn over the front layer.

Shift every layer down by the vessel's shift (a percentage of the box), so all vessels stand on the same line, 92% of the way down.

| Vessel | Files | Rim, left to right (% of box) | Rim height (%) | Shift (%) |
| --- | --- | --- | --- | --- |
| café | `cafe-back`, `cafe-front` | 30–70 | 42 | 0.6 |
| dinner | `dinner-back`, `dinner-front` | 25–75 | 46 | 6.1 |
| fast casual | `fastcasual-back`, `fastcasual-front` | 31–69 | 30 | 4.1 |
| bakery | `bakery-back`, `bakery-front` | 28–72 | 52 | 5.1 |
| dessert | `dessert-back`, `dessert-front` | 28–71 | 48 | 3.1 |
| drinks | `drinks-back`, `drinks-front` | 33–67 | 29 | 0.6 |
| plain bowl | `plain-<n>-<color>-back`, `-front` | 28–72 | 52 | 3 |

**Plain bowl:** one pair of files per color. The number matches the bowl's stored vessel color number: 1 terracotta, 2 sage, 3 lavender, 4 cobalt, 5 teal, 6 rose. Its foot is the color mixed 22% toward ink (`#2A1530`), and its inside is mixed 40%.

**Matchbooks in a bowl are decoration** (bowls "Drawn matchbooks are decoration"). How many the canvas draws for each fill level: empty 0, one 1, two 2, growing 4, half full 7, overflowing 10, plus the 3 lying in front. Placement is pseudo-random but fixed for each vessel and level (seeded by `kind:level`; see the script), so a bowl looks the same every time. Decorative covers come from six cover and mark pairs in the script, skipping the vessel's own color. These are not the 10-entry palette that a restaurant's own matchbook uses. Each cover gets one of four marks: a dot, a ring, a band or a name plate. Its tuck flap is the cover color tinted 30% toward card (`#FFF8E8`).

## Fonts

Display: Shrikhand. Text: Literata. Both come from Google Fonts and need to be bundled with the app, along with their license files.

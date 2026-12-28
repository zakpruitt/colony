# 415 — Outfits for the eight

- **Status:** provisional
- **Milestone:** The whole cast
- **Depends on:** 404, 405, 406, 407, 408, 409, 410, 411, 412, 413
- **Pull request:** —

## Intent

Every hero of today has two colourways and an effect for its first ability to buy. The eight have none, so late in the
game there is nothing to spend on them. They get the same.

## Requirements

- **R1. Two colourways each,** the first for 230,000 gold, the second for 1,000,000, and **an effect for the first
  ability** each, for 1,100,000, as today's heroes have:

  | Hero | Colourway | Colourway | Effect for its first ability |
  |---|---|---|---|
  | Shellback | Sea Snail `35d6c8` | Cherry Snail `ff4f9a` | Duck In: Pearl `d8e4ff` |
  | Charmer | Coral Snake `ff5a5a` | Sea Snake `45b4ff` | Shed Skin: Moonsnake `a0a8ff` |
  | Reaper | Harvest `ffb23c` | Grave Moss `6fe08c` | Out of the Mist: Red Mist `ff5a6a` |
  | Enforcer | Home Jersey `ff4a4a` | Away Jersey `ffc52e` | Slap Shot: Hot Puck `ff8a30` |
  | Lamplighter | Candlelight `ffb84a` | Foxfire `9dff5e` | Lit Ground: Stained Glass `e07bff` |
  | Clockmaker | Brass `e8b444` | Moon Phase `8fb4ff` | Wind Up: Quicksilver `a8f0e0` |
  | Druid | Autumn `ff8f3a` | Frostbark `7fd8ff` | Seedling: Cherry Blossom `ff9ad2` |
  | Shepherd | Spring Meadow `96f0a4` | Rose Garden `ff8fb0` | Fleece: Golden Fleece `ffd24a` |

  Each has a line of its own in the shop, in the way of today's ("Turns the bard's glow the pale green of sea foam.").
- **R2. A colourway reaches everything of its hero:** its figure, its ribbon, its material, its idle life, its
  companion, its poses, its strike, its portrait and its frame. An effect reaches everything its ability draws and
  nothing else.
- **R3. The shop holds them all.** Each hero's page in the Looks lists them in the order of today's, with room in both
  sizes of the window; hats and the two hero-wide effects fit the eight.

## Acceptance

In `tests/acceptance/test_415_outfits_for_the_eight.gd`, and the tests over every outfit (231, 233, 235), which take the
new ones from the data.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | in 231 and 235 | three tones for each, an effect's hue at least 60 degrees from its class's |
| R2 | `test_r2_nothing_of_the_old_colour_is_left` | for each of the eight in each colourway: no pixel of the class's own three tones on anything it wears, holds, leads or throws, one put on or taken off while a pose (404) is held as well |
| R3 | `test_r3_the_page_holds_them` | both rooms, nothing cut |

**Shots:** the eight in both colourways, at 3x, with their companions; each effect at its ability's peak.

## Out of scope

Skins (a figure drawn anew), new hats, prices of today's outfits.

## Notes for the lane

- The Reaper's mist (405, `flash.gdshader`) lets a pixel through when its brightest channel is over 0.7
  (`MIST_SPARES`), which is how its eyes and its blade stay seen. Both colourways above pass; one made darker would
  lose them.
- Three of the eight cost a frame as much as the Tinker did (Reaper, Shellback, Lamplighter): a colourway dyes what is
  there and adds nothing that is worked out per frame.

## Paths

- `data/cosmetics/` (24 new files), `assets/style/deepglow.txt`
- `game/entities/`, `game/effects/classes/`, `game/art/hero_looks.gd`, `game/ui/windows/` (only where a colour of the
  class is asked for in place of what the hero wears)
- `tests/`, `docs/style-bible.md`, `docs/wiki/index.html` (the count of looks; what they are is 418's)

## Open questions

None.

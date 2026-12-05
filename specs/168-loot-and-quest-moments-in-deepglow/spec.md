# 168 — Loot and quest moments in Deepglow

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 152, 164
- **Pull request:** —

## Intent

A kill already bursts in the monster's own light (spec 152), and its gold spills out as coins that
bounce, rest and fly to the gold count; a resource it drops rises as its icon. But the coin and the
four resource icons are master-palette sprites, and the moments of a quest (dust when a door gives,
the flare when runes are read, the sparks of an opened cache, the puffs of a mended wanderer) are in
`Palette`'s yellows, cyans and sands. The world mock-up's rule is "anything you can gain from carries
gold", and its "Gold and resources" plate gives each resource the light of the area it comes from,
"so a price tells you where to go". This spec draws the coin, the resource icons and the quests'
moments that way. Words on screen (the quest's callout, the reward's line) keep their colours: their
colour carries meaning, as the damage numbers' do.

## Requirements

- **R1. The coin.** `assets/sprites/fx/coin.px` is a Deepglow sheet in `gold`, `gold_hot` and
  `gold_dim` (and `fill` if the edge wants it), its four spin parts (`face`, `turn`, `edge`, `turn`
  as `FxCoin.SPIN` reads them) kept, after the mock-up's gold icon
  (`specs/164-quest-props-in-deepglow/sheet/gold.px`, drawn at 8x8).
- **R2. The resource icons.** `assets/sprites/ui/resource_icons.px` is a Deepglow sheet, its four
  8x8 parts (`glowcaps`, `clay`, `old_bones`, `embers`) redrawn after the mock-up's 16x16 icons in
  the same folder: glowcaps in Mossy Hollow's light, clay in the Claypits', old bones in the Old
  Crypt's, embers in `ember` on a dark coal. Each reads at 8x8 on the dark HUD and in the world.
- **R3. The quests' moments.** Every particle `QuestEffects` makes (the dust and splinters of a
  forced door, the flare and sparks of runes read or a trap disarmed, the cache's sparks, the
  puffs, the flash) takes a Deepglow colour: the area's light names for dust, flares and sparks of
  the work, `gold` and `gold_hot` (and `white` for a single bright point) for anything that pays
  (the cache's sparks, a chest's coins). Text colours (`CALLOUT_COLOUR`, `MISS_COLOUR`,
  `SPRUNG_COLOUR`, `LEARNED_COLOUR`, `REWARD_COLOURS`) do not change.
- **R4. Coins rise in the light they come from.** Coins that spill from a kill flash once in the
  monster's area light as they leave its burst (their first 0.1 s drawn in the area's `_light_hot`),
  then are gold. A cache's and a chest's coins are gold from the start.
- **R5. Nothing else about loot changes.** How many coins, their arcs, bounces, rests and flight, the
  gold count arriving, a resource's rise, and the tests that count them (010, 024, 052, 056, 061,
  076, 094, 107, 108) are as on `dev` but for an assert on a colour, each listed in the pull request.
- **R6. It looks right.** The lane shoots a kill paying gold and a resource in each of the four areas,
  an opened cache, a chest opened and runes read, at both rooms, crops 3x, and shoots the HUD's gold
  count and resource row (where the icons also show) at both rooms. It keeps them under
  `.shots/168/` and says what it saw.
- **R7.** `docs/wiki/loop.html` (or wherever loot is described) and `docs/wiki/gallery.html` show
  the new coin and icons, their copies in `docs/wiki/sprites/`.

## Interfaces

None new.

## Acceptance

In `tests/acceptance/test_168_loot_and_quest_moments_in_deepglow.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_gold_coin` | The coin sheet parses as Deepglow with its spin parts, only gold names (and fill) |
| R2 | `test_r2_resource_icons_in_their_areas_light` | Each icon parses as Deepglow, 8x8, and holds its area's light names (embers: `ember`) and no other area's |
| R3 | `test_r3_quest_moments_in_deepglow` | Each quest done and a cache opened, in a real stepped run: every particle `QuestEffects` made is a Deepglow colour; the cache's sparks are gold names; the callout's text colour unchanged |
| R4 | `test_r4_coins_leave_in_the_monsters_light` | A kill's coins: their first frame the area's `_light_hot`, gold after 0.1 s; a cache's coins gold from their first frame |
| R5 | none new | The tests listed run, each changed assert listed |
| R6 | none | The shots, in the lane's report |
| R7 | none | Zak reads the pages |

## Out of scope

- The HUD itself (the gold count's look, a purse that blinks, the resource row's frame): the HUD and
  windows are a later round.
- Damage numbers and every text colour; the death burst (spec 152).
- Where coins fly, how many, their timing; anything in `sim/` or `data/`.

## Paths

- `assets/sprites/fx/coin.*`, `assets/sprites/ui/resource_icons.*`
- `game/effects/quest_effects.gd`, `game/effects/fx_coin.gd`, `game/effects/fx_resource.gd`,
  `game/effects/combat_effects.gd` (only where a coin is made)
- `tests/acceptance/test_168_loot_and_quest_moments_in_deepglow.gd`, and its `.uid`
- The tests listed in R5: only an assert on a colour, each listed in the pull request
- `docs/wiki/loop.html`, `docs/wiki/gallery.html`, `docs/wiki/sprites/`

## Open questions

None.

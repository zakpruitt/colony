# 152 — Hits in Deepglow

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 143, 144, 148
- **Pull request:** [#153](https://github.com/zakpruitt/colony/pull/153)

## Intent

Heroes, the first area's monsters, the caves and two classes' abilities are in Deepglow, and what a
hit does on top of them is still the old palette: amber and yellow sparks whoever struck, a white
square on every heavy blow that hides the ability's own look, green sparkles on every heal, silver
puffs when a monster bursts, and a status that washes a whole dark figure solid red or orange (the
Slime King under a burn is an orange blob). This spec puts those in the colours of who did them and
keeps a dark figure dark.

## Requirements

- **R1. A status keeps a figure dark.** On a Deepglow figure (a hero, or a monster with a Deepglow
  sheet) a status's tint colours only its lit pixels and its rim light; its `fill` and `mid` pixels
  move toward the tint by no more than 0.08. The tint's colour and its share on lit pixels are as
  today. A figure on an old sheet is washed as today.
- **R2. A hit's sparks are the striker's.** When a hero strikes, the sparks and the small flash at the
  impact are in that hero's class colours (its colour, its hot and its dim, from `Deepglow.of_class`);
  a critical hit's are its hot and white. When a monster strikes, they are its area's light and hot
  (`Deepglow.of_area` for the area the fight is in). Counts, sizes, speeds and lives are as today.
- **R3. A heavy blow does not hide its ability.** The heavy blow's white flash and shards are not made
  for an ability a class's drawer has taken (`ClassDrawers.takes`): the drawer's look is the blow. For
  any other ability the flash is the striker's class hot and the shards its class colours and white.
- **R4. A heal's sparkles are the healer's**: its class colour and white (the Cleric's gilt, the
  Bard's pink), and for a heal with no hero behind it (rest, a quest) the area's light and white.
- **R5. A Deepglow monster bursts in its own colours and the area's.** Its death burst is its sheet's
  colours as today (so mostly `fill`), at least a third of its pieces in the area's light or hot, its
  puff in the area's dim in place of silver, and one ring of the area's light opening from its middle
  to its own width in 0.25 s. A guardian's three waves follow the same rule, a ring a wave. A monster
  on an old sheet bursts as today.
- **R6.** Everything here is opaque, in whole pixels and on the glow layer as the effects it replaces
  are; nothing is added to `World.effects_layer` that stays, and the particle budgets are unchanged:
  a fight makes no more particles than on `dev`, a ring a death apart. That ring is in a budget of
  its own in the pool, not the one `AbilityEffects.rings()` reads, so a test that asks for an ability's
  rings never sees a death's.
- **R7.** No colour is looked up by name or built each hit: a class's and an area's colours are
  fetched once and kept (an area's when the area changes). A fight at depth with a party of four keeps
  the 95th percentile frame within 0.2 ms of `dev`.
- **R8.** `docs/style-bible.md` says in its effects part whose colours a hit, a heal, a burst and a
  status take, and `docs/wiki/combat.html` says the same in a sentence.

## Interfaces

None that other work depends on. How the shader tells a lit pixel from a dark one on a monster is the
lane's choice, with one rule: it is the same test the figure's material already uses for "lit"
(`flash.gdshader`'s `ACTOR_LIT`), not a second one.

## Acceptance

In `tests/acceptance/test_152_hits_in_deepglow.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_status_keeps_a_figure_dark` | A burning Knight and a burning Slime King, drawn: every pixel that was `fill` is within 0.08 of `fill`, and a lit pixel has moved toward the status colour by today's share; a burning skeleton (old sheet) is washed as on `dev` |
| R2 | `test_r2_sparks_are_the_strikers` | A Knight's hit throws only the Knight's three colours, a Rogue's only the Rogue's; a crit only hot and white; a slime's hit on a hero only Mossy Hollow's light and hot; the count is in today's range |
| R3 | `test_r3_no_white_square_on_a_drawn_ability` | Cinder Cleave's blow makes no `heavy` particle; a heavy ability no drawer takes (the Mage's) makes one in the Mage's hot, none white but its shards' share |
| R4 | `test_r4_a_heals_sparkles_are_the_healers` | A Cleric's heal sparkles in the Cleric's colour and white, no green; a rest's heal in the area's light and white |
| R5 | `test_r5_a_burst_in_the_areas_colours` | A slime's death: at least a third of the pieces are Mossy Hollow's light or hot, the rest its sheet's colours, a puff in the area's dim, one ring in the area's light that ends by 0.25 s; the Slime King's three waves each have a ring; a skeleton bursts as on `dev` |
| R6 | `test_r6_no_more_particles_and_nothing_left` | The same seeded fight makes no more combat and ability particles than a count captured on `dev`, deaths' rings apart; the effects layer is empty after a quiet 3 s |
| R7 | none | The lane's measurement, in its report |
| R8 | none | Zak reads the pages |

For Zak's playtest: the lane shoots a fight in Mossy Hollow with the starting four (hits, a crit, a
heal, a burn on a monster and on a hero, a monster dying) and the Slime King burning and dying, at
both rooms, crops each moment 3x beside the same moment on `dev`, keeps the pairs under `.shots/152/`
and says what it saw: can you tell who struck, does a burning figure still read as that figure, is
the ability's look clear at the blow now.

## Out of scope

- Damage and heal numbers: their colours, sizes and motion.
- The white flash of a figure when it is hit, a wind-up's glow, status marks over a head, shields'
  boxes.
- The shake of the screen and the hit-stop; coins, XP motes and resource drops; bolt trails.
- Abilities' looks (the class drawers), `SpellEffects` and the old class effect files.
- Monsters and props on old sheets; a monster's own light on the cave.
- Anything in `sim/` or `data/`.

## Paths

- `game/effects/combat_effects.gd` (capped at 750 lines: move a read-only part out if it must grow, to
  a new file under `game/effects/` with its `.uid`), `game/effects/ability_effects.gd`,
  `game/effects/status_marks.gd`, `game/effects/fx_guardian_wave.gd`, `game/effects/fx_ring.gd`
- `game/entities/flash.gdshader`, and `game/entities/character_sprite.gd` and
  `game/entities/monsters/monster_life.gd` only to hand the shader what R1 needs (`character_sprite.gd`
  is at 964 of 1000 lines)
- `tests/acceptance/test_152_hits_in_deepglow.gd`, and its `.uid`
- Tests that pin the colours this spec changes may follow, for those colours alone:
  `tests/acceptance/test_010_combat_effects.gd`, `test_020_guardians.gd`, `test_024_guardian_fights.gd`,
  `test_056_abilities_on_screen.gd`, `tests/unit/abilities_on_screen_test_base.gd`,
  `test_057_lively_moves.gd`, `test_130_the_eight_heroes_in_deepglow.gd`, `test_131_the_rim_light.gd`,
  `test_133_moving_materials.gd`, `test_139_the_starters_move_over.gd`,
  `tests/acceptance/starters_139_test_base.gd` (the lane lists each assert it changed and why in the
  pull request body; an assert that a thing is made, how many and where is kept; a failing test not on
  this list is a stop and a question)
- `docs/style-bible.md` (the effects part only), `docs/wiki/combat.html`

## Open questions

None.

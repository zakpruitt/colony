# 240 — A pet at the party's heels

- **Status:** landed on dev (2026-12-16)
- **Milestone:** Pets
- **Depends on:** 239
- **Pull request:** [#241](https://github.com/zakpruitt/colony/pull/241)

## Intent

The fielded pet is seen: a small bright thing trailing the last hero, with a life of its own, and
its help in a fight is a moment worth watching. The three figures are the lane's placeholders,
made so that Zak can redraw one as a single `.px` file.

## Requirements

- **R1. Three sheets.** `assets/sprites/pets/<id>.px`, baked and linted under a category of their
  own (`pet`, a canvas of 16x16 at most), in Deepglow: a black figure with one colour and its hot
  and dim (`gloop` a slime's green, `wick` a pale grave blue, `singe` ember orange; lines in
  `assets/style/deepglow.txt`), each readable at 1x beside a hero and unlike the monster that
  drops it. A pet in `data/pets/` with no sheet fails the `data` step.
- **R2. It follows.** The fielded pet stands about a tile behind the last hero, on the same floor,
  and catches up with a short lag when the party moves or turns. It takes ladders, doorways and
  changes of stage with the party, fading as the heroes do, and after a stall or an arrival it is
  simply in its place. Gloop hops, Wick floats a few pixels up, Singe scurries.
- **R3. It lives.** Standing still, each has one small habit at uneven times (Gloop settles and
  wobbles, Wick's flame leans and dims, Singe turns about and spits a spark), varied by the view's
  own seed. At camp it sits by the fire. While the party is down it waits by the fallen.
- **R4. Its help is seen.** On `PET_ACTED`, if `World.may_animate` allows: Gloop leaps and a glob
  arcs to the monster and bursts on it; Wick sends a mote of light that sinks into the hero; Singe
  darts and a spark streaks to the monster and catches. Each plays in under 0.6 s, in the pet's
  colours, within the effects' budget. The numbers that follow are drawn as any source's are.
  What a pet does is reported from source `PetDef.COMBATANT_ID` with the pet's id as `ability_id`,
  which is no fighter's and no ability's: every view that hears `HIT`, `HEALED` or a status from it
  shows what landed and neither fails nor credits a hero.
- **R5. It comes and goes.** Fielded, it fades in at its place; swapped or sent back, it fades
  out, as heroes do. With no pet fielded the world has no node, draw or per-frame work for one.
- **R6. It costs little.** With a pet fielded, `perf`'s average script time a frame is at most
  0.1 ms over none on the same run, and no pet's use makes a frame over 8 ms.
- **R7. Seen.** A showcase moment shows each pet at rest, following and helping. The lane shoots
  all three beside a hero, enlarged 4x, looks, and says what it saw; the gallery shows the sheets.

## Interfaces

```gdscript
# game/world/pet_view.gd: the fielded pet, held by the World
class_name PetView
var shown: StringName          # the pet on show, or &""
func figure() -> Node2D        # the pet's figure, or null
```

The figure is added, hidden and taken away by `World.cast`. `World`, `WorldCast` and
`CharacterSprite` gain no public method. The view asks `Simulation.pets.fielded` and the events,
never works the rules out again.

## Acceptance

`tests/acceptance/test_240_a_pet_at_the_partys_heels.gd`, one test for each of R1 to R5
(`test_r1_three_sheets`, `test_r2_it_follows`, `test_r3_it_lives`, `test_r4_its_help_is_seen`,
`test_r5_it_comes_and_goes`): R2 through a walk, a turn, a ladder, a change of stage and a stall;
R4 with a stale event, which starts nothing, and a whole
fight played with each pet, in which nothing is logged as an error and the tally gives no hero the
pet's healing or damage; R5 counts nodes with none fielded. The lint's
refusals are tried in `tools/tests/`. R6 is measured in the pull request.

For Zak's playtest: whether they are charming, and whether their help reads in a busy fight.

## Out of scope

- The find's banner, choosing a pet, the journal (241). Sounds. Cosmetics for pets. A pet's
  speech. A pet's health or frame in the HUD.

## Paths

- `assets/sprites/pets/`, `assets/style/deepglow.txt`, `data/pets/`, `sim/defs/pet_def.gd`
  (validation), `tools/art.py`, `tools/tests/`, `game/art/deepglow.gd`, `game/art/gallery.gd`
- `game/world/pet_view.gd`, `game/world/world.gd`, `game/world/world_cast.gd`,
  `game/world/camp_view.gd`, `game/entities/pets/`, `game/effects/pet_effects.gd`,
  `game/effects/hit_colours.gd`
- `game/dev/`, `tools/godot/perf_steps.gd`, `tools/godot/wiki_scene.gd`, `tools/wiki_media.py`
- `tests/acceptance/test_240_a_pet_at_the_partys_heels.gd`, `tests/support/`,
  `tests/acceptance/test_198_*.gd` (`ORDER`), `test_076_one_pool_for_effects.gd` (`CLEARING` and
  R4), `test_202_*.gd`, `test_018_*.gd`, and tests that count showcase moments, changed only that
  far and named in the pull request
- `docs/style-bible.md`, `docs/architecture.md`, `docs/standards.md`, `docs/wiki/`

## Open questions

None.

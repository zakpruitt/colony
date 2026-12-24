# 307 — A guardian's move, seen coming

- **Status:** landed, provisional
- **Milestone:** Combat feel
- **Depends on:** 298, 301, 304
- **Pull request:** [#310](https://github.com/zakpruitt/colony/pull/310)

## Intent

Each guardian now has a move of its own (spec 298): Royal Slam, Quake, Grave Chill, Ember Breath, each
with a wind-up of 1.5 to 2 seconds. On screen they are a name over the guardian and the floor ring any
ability gets, so the one thing that makes a guardian fight different looks like a plain blow. After
this a player sees the move coming, sees it land, and can tell the four apart at a glance. View only:
nothing in `sim/` or `data/` changes.

## Requirements

- **R1. The wind-up is seen on the guardian.** From a guardian's `ABILITY_STARTED` to the move's landing
  the guardian gathers: it swells and leans back by its sprite's own means, a rim of its area's light
  grows on it, and motes are drawn in toward it, stronger as the landing nears. A plain strike shows
  none of this.
- **R2. The floor says where it will land.** Through the wind-up a mark in the area's light grows on
  the floor under what the move will hit, full at the landing: under each hero the move will
  hit, as the move's data says (today: those in reach for Royal Slam, every hero for Quake and Grave
  Chill), and one band across all the heroes for Ember Breath.
  The mark follows a hero who moves.
- **R3. The boss bar counts it in.** While the wind-up runs, the boss bar shows the move's name and a
  thin strip that fills over the wind-up, in the plate's own height (the plate does not grow; the time
  line and its notch of spec 301 stay as they are and readable). At the landing the strip flashes and
  goes.
- **R4. Each landing has its own look**, drawn with what the effects layer already has (rings, motes,
  lines, a shake; no new sprite sheet):
  - Royal Slam: the guardian comes down, a hard ring bursts along the floor, every hero hit is knocked
    up a few pixels and lands, the camera shakes once.
  - Quake: a crack runs along the floor from the guardian through the heroes, dust rises along it, the
    camera shakes for the length of the stun.
  - Grave Chill: a pale shaft falls on each hero hit, and frost motes hang on each for as long as its
    weakening lasts.
  - Ember Breath: a sweep of embers from the guardian's mouth across the heroes, each one burning
    keeps small embers for as long as the burn lasts.
  The ring any ability gets is not drawn for these four.
- **R5. A move that is lost is seen to fail.** When the wind-up ends without a landing (the guardian
  stunned or dead, or the hero it was aimed at fallen), the rim and the floor mark fade in 0.2 s, the
  boss bar's strip empties, and nothing lands.
- **R6. It holds a frame.** Nothing here allocates per frame; the marks and motes come from the
  effects pool; a stalled frame (`World.catching_up()`) starts none. `test_193` and `test_198` hold
  with only their lists of listeners following, if a listener is new.
- **R7. The showcase and the wiki show them.** A moment for each of the four moves, in a new file
  beside `showcase_moments.gd` (which is at 993 of 1000 lines), and the wiki's monsters and combat
  pages with a picture of each.

## Interfaces

None that another spec depends on. A look per move lives in its own small file under
`game/effects/monsters/`, keyed by the ability's id, so a later monster's move adds a file.

## Acceptance

`tests/acceptance/test_307_a_guardians_move_seen_coming.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_wind_up_is_seen` | for each guardian: rim and motes between start and landing, growing; none for a plain strike |
| R2 | `test_r2_the_floor_says_where` | the marks' places against the heroes the simulation then hits, for each move; a mark following a hero that moved |
| R3 | `test_r3_the_boss_bar_counts_it_in` | name and strip while it runs, its fill at a quarter, half and the end; the plate's height and the time line's place as spec 301's test has them |
| R4 | `test_r4_each_landing_has_its_own_look` | each move's parts on its landing and for how long; no plain ring for the four; with one look swapped for another the test fails (say so in the pull request) |
| R5 | `test_r5_a_lost_move_is_seen_to_fail` | a stun and a death in the wind-up, and the aimed-at hero fallen: faded in 0.2 s, nothing landed |
| R6 | `test_r6_it_holds_a_frame` | nothing made per frame through a wind-up and a landing beyond the pool's; none started in a stall |
| R7 | reviewer | the moments play and the pages read true |

For Zak's playtest: whether each move reads as its own at a glance, and whether the shakes are too much.

## Out of scope

- The moves' numbers, timing or targets, and any new move.
- New sprite sheets or poses drawn for the guardians (a later art pass may).
- Sound.
- Ordinary monsters and champions.

## Paths

- `game/effects/monsters/` (new), `game/effects/ability_effects.gd` (only to leave the four to their
  looks), `game/effects/status_marks.gd` only if the frost and embers must sit with a status's mark,
  `game/world/fight_moves.gd` and `game/entities/` for the guardian's swell and the heroes' hop,
  `game/world/world.gd` and `world_listeners.gd` only to wire a new listener
- `game/ui/frame/boss_bar_view.gd`, `game/ui/frame/fight_pace.gd`, a new small class beside them
- `game/dev/showcase.gd`, a new `game/dev/showcase_guardians.gd`
- `tests/acceptance/test_307_a_guardians_move_seen_coming.gd` (new), `tests/support/`;
  `test_198_a_kills_frame_fits.gd` and `test_076_one_pool_for_effects.gd` for their lists;
  `test_301*` and `test_061*` only where one pins the boss bar's children by count; `test_298*` only
  where R6 of that spec pins the plain ring
- `tools/godot/perf_steps.gd` if a `World` change breaks its copies
- `docs/wiki/monsters.html`, `combat.html` and their media (`tools/wiki_media.py`,
  `tools/godot/wiki_scene.gd` for the new pictures), `docs/architecture.md`, `docs/guides/world.md`,
  `docs/style-bible.md` (the boss bar's plate)

Not `data/`, and in `sim/` one thing only: `sim/combat/battle_abilities.gd` gains a public question that
allocates nothing (would this effect of this fighter land on that one now?), which its own `_receivers`
and the floor marks both ask, so the view copies no rule. No run's state hash moves.

## Open questions

None.

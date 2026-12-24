# 308 — A trick in every area

- **Status:** landed ([#309](https://github.com/zakpruitt/colony/pull/309)), provisional
- **Milestone:** Combat feel
- **Depends on:** 298
- **Pull request:** —

## Intent

Guardians have a move of their own (spec 298); the thirteen ordinary monsters still only walk up and
strike, so one area's fights differ from another's in numbers alone. After this one monster in each
area has a small trick that uses a status the game already has, so an area is remembered for what
its monsters do. Four tricks, data only on top of spec 298's code; nothing else new.

## Requirements

- **R1. Four monsters have a trick**, each an `AbilityDef` in `data/monster_abilities/`, named in the
  monster's `abilities`, built only from effects and statuses that exist. Wind-ups, cooldowns, lengths
  and damage are tunable data the lane sets inside R3's bands; none is ready as a fight starts.

  | Area | Monster | Trick | What it does |
  |---|---|---|---|
  | Mossy Hollow | Spider | Web | Its target is SLOWED for some seconds |
  | The Claypits | Ogre | Club Sweep | After a wind-up of about 1 s, hits every hero within its reach |
  | The Old Crypt | Wraith | Wither | Its target is WEAKENED for some seconds |
  | Ember Deep | Fire imp | Ember Spit | Its target is left BURNING for some seconds |

- **R2. A trick is told as a guardian's move is**: the events, the name over the monster, the status on
  the hero's frame, the tally. A champion of one of the four uses its trick too.
- **R3. The game is as long as it was.** The four monsters' own strikes are made lighter (data) so
  that, over seeds 1 to 3 of `python tools/dev.py sim --minutes=1200 --winding --travel --buy-upgrades
  --spend-talents`, the hour each `guardian_beaten`, each area's opening and each other entry of the
  summary's `milestones` is reached moves by at most 5 % on the mean from the unchanged code, no one
  seed by more than 12 %, and wipes per hour in each area by no more than a fifth. Each trick is at
  least a tenth of the damage (or, for Web and Wither, is on a hero for at least a tenth of the time)
  in fights with that monster. What the Camp works build stays inside its bands in `docs/balance.md`.
- **R4. Nothing else changes.** A run with none of the four monsters in it has the state hash it had.
- **R5. The wiki and the balance page say so**: `docs/wiki/monsters.html` (each trick, and that the
  other nine monsters have none), `index.html`'s "not built yet", `docs/balance.md` with R3's table.

## Interfaces

None new: `MonsterDef.abilities` and `Content.monster_ability_ids()` are spec 298's.

## Acceptance

`tests/acceptance/test_308_a_trick_in_every_area.gd`, and for R3
`tools/tests/godot/test_308_the_game_is_as_long.py`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_four_monsters_have_a_trick` | each of the four uses its trick in a fight: whom it lands on, the status and its length from the data; not in the first seconds; the other nine have none |
| R2 | `test_r2_a_trick_is_told` | the events for each; in a `Main`, the name over a Spider and the slowed mark on its target's frame; a champion Ogre sweeps |
| R3 | the tool test | the bands, on the mean of three seeds |
| R4 | `test_r4_nothing_else_changes` | a run with none of the four against hashes recorded on the unchanged code |
| R5 | reviewer | the pages read true |

For Zak's playtest: whether each area now feels its own, and whether Web in the first area is too
much for a new player.

## Out of scope

- A trick for the other nine monsters, a second trick, or any new effect kind or status.
- How a trick looks beyond what any ability gets today (spec 307 draws the guardians' moves; a later
  spec may draw these).
- Guardians, champions' own rules, heroes.

## Paths

- `data/monster_abilities/` (four new), `data/monsters/spider.tres`, `ogre.tres`, `wraith.tres`,
  `fire_imp.tres`
- `sim/` only for a fault found in spec 298's code, said in the pull request
- `tests/acceptance/test_308_a_trick_in_every_area.gd` and
  `tools/tests/godot/test_308_the_game_is_as_long.py` (new); the tests that record a run's hashes or
  pin these four monsters' strikes or the count of monster abilities (as spec 298 retook `test_016`,
  `035`, `039`, `052`, `093`, `239`, `259`, `298`, `303` and the tool tests `260`, `274`): each named in
  the pull request with why
- `docs/wiki/monsters.html`, `index.html`, `combat.html`, `docs/balance.md`, `docs/guides/simulation.md`
- `tools/godot/run_sim.gd`, only so its `--gather` player does not book a trip to an area the party has
  never stood in (it took the walk on to a newly opened area for a trip and went home for good, so a
  seed's Camp works could not be measured); said in the pull request, with tool tests `260` and `274`
  shown not to move because of it

Not `game/`.

## Open questions

None.

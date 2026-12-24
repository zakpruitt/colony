# 310 — A skill each, chosen

- **Status:** landed, provisional
- **Milestone:** Quests and skills
- **Depends on:** 025, 093, 104, 112
- **Pull request:** [#311](https://github.com/zakpruitt/colony/pull/311)

## Intent

A hero's microskill is fixed by its class, so the player has nothing to say about which quests the
party can do: a quest nobody can do is passed, and the only answer is a different hero. After this every
hero holds one skill, any of the five, chosen by the player and changed at will; a class has a natural
skill it starts with and works quicker in. Which four skills the party carries, and which it goes
without, is then the player's mix. This spec is the rule, the command and the save; the window that
chooses is the next spec's.

## Requirements

- **R1. One skill a hero.** Every hero, in the party or on the bench, holds exactly one microskill. A
  new hero holds its class's natural skill. `Hero.microskills()` is that one skill from the level the
  class learns at, and empty before it, so everything that asks who can do a quest or open a gate, and
  `MICROSKILL_LEARNED` at that level (now naming the held skill), goes on working.
- **R2. A class has one natural skill.** Each `HeroClassDef` names exactly one microskill and one level
  (its `microskills` and `microskill_levels` hold one entry each, and `validate()` refuses any other
  count). The eight classes keep the first they have today, at its level: the Rogue is a Lockpicker at
  2 and no longer learns Trapspotter at 6.
- **R3. The player chooses.** `Simulation.set_skill(hero_id, skill_id)` gives that hero that skill and
  answers true; it answers false and changes nothing for a hero or a skill that does not exist. It
  works at any time, for any hero of the roster, at any level (before the learning level it is what
  the hero will learn). Work under way keeps the workers it began with; the next quest or gate asks
  anew. Choosing tells `SKILL_CHOSEN`. A hero past its learning level has the new skill at once, with
  no `MICROSKILL_LEARNED`.
- **R4. A natural works quicker.** A hero working a quest in its class's natural skill adds
  `QuestWork.NATURAL_SHARE` (0.25, tunable) to the pace of the work: one natural alone finishes in
  `work_seconds / 1.25`, a natural with one other helper in `work_seconds / 1.6`. A gate opened by a
  natural takes its seconds divided by 1.25. A hero working in a skill that is not its class's works
  at today's pace.
- **R5. Saved.** A hero's skill is saved with the hero and comes back, for the bench too. A save
  without it (every save made before this) loads with each hero holding its natural skill, and a skill
  id the game no longer has loads as the natural one; neither is a save problem.
- **R6. In the hash only when chosen.** A hero's skill is in the state hash only when it is not the
  natural one.
- **R7. The game about as long as it was.** Over seeds 1 to 3 of `python tools/dev.py sim
  --minutes=1200 --winding --travel --buy-upgrades --spend-talents`, on the mean of the three seeds,
  no area's opening, guardian's fall or level milestone moves by more than 4 % from the unchanged
  code, and no other milestone (an upgrade maxed) by more than 10 %. The default party of four now
  carries no Trapspotter, so its tripwires spring and its hidden cracks stay shut: that is the mix the
  player is given to change, and the caches a headless run opens fall with it. The pull request gives
  each seed's numbers, before and after, and the caches opened; `docs/balance.md` gets the run.
  **The Camp stays inside its bands.** A party of four always goes without one skill now, so fewer
  caches are opened and the gold held at the looks falls a little. What a cache pays is left as it
  is (seven values of it were tried and none brought the Camp's works sooner in any steady way). With
  `--works` over seeds 1 to 3, the kiln's first level and the Beacon's footing stay, on the mean,
  inside the bands `docs/balance.md` already holds for them (7 to 12 and 12 to 25 real hours); the
  page records how much later each now comes. Specs 311 and 312 make quests pay more, and the last of
  them measures the Camp again. Bounds other tests hold on these runs may follow only this far:
  `test_229`'s Old Crypt bound may rise to 2.6 hours, and `test_298`'s fifth of the damage is judged
  for each guardian over the three seeds together.
- **R8. The game plays it.** With no new window, the running game shows a hero whose skill was changed
  by the command truly wherever a skill is shown or asked today: the Hero page's Skills column (one
  card, the held skill), the frame's tag, the goal for the next skill to be learned, "Learned <skill>",
  the journal, the away report. Nothing names a skill the hero does not hold.
- **R9. Written down.** `docs/wiki/heroes.html` (each class's natural skill and level, the one skill a
  hero holds, the natural's pace), `docs/architecture.md` ("Quests and microskills") and
  `docs/guides/simulation.md`.

## Interfaces

```gdscript
# sim/party/hero.gd
## The microskill this hero holds: its class's natural one until the player chooses another.
var skill: StringName
## True if the held skill is its class's natural one.
func is_natural() -> bool

# sim/defs/hero_class_def.gd
## The class's natural microskill, and the level a hero of it learns its skill at.
func natural_skill() -> StringName
func skill_level() -> int

# sim/simulation.gd
func set_skill(hero_id: int, skill_id: StringName) -> bool

# sim/sim_event.gd: a new kind, added after the last one so no existing number moves
SKILL_CHOSEN
## For SKILL_CHOSEN: 0, with source_id the hero and target_id the skill's position in
## Content.microskill_ids().

# sim/expedition/quest_work.gd
const NATURAL_SHARE: float = 0.25
## The pace workers work a job of skill at: 1 for one, HELPER_SHARE more for each further one, and
## NATURAL_SHARE more for each whose class's natural skill it is.
static func pace(workers: Array[Hero], skill_id: StringName) -> float
## The ticks a job takes at that pace (at least 1).
static func work_ticks(def: JobDef, at_pace: float) -> int
```

`pace` is the one place a later spec (skills that grow with use) makes work quicker: keep every rule
about how fast a job goes inside it. The saved key is `"skill"` on each saved hero.

## Acceptance

`tests/acceptance/test_310_a_skill_each_chosen.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_hero_holds_one_skill` | Each class's new hero holds its natural skill; `microskills()` empty below the learning level and that one skill from it; `MICROSKILL_LEARNED` names the held skill |
| R2 | `test_r2_a_class_names_one_natural_skill` | All eight classes validate with one each; a class given two, or none, fails `validate()`; the Rogue at level 6 has only Lockpicker |
| R3 | `test_r3_the_player_chooses` | `set_skill` on a fielded and on a benched hero, the event, the next quest done by the new holder and passed by the old; false for unknown ids; work under way keeps its worker |
| R4 | `test_r4_a_natural_works_quicker` | The ticks of a quest worked by a natural, by one who is not, by a natural with a helper; a gate opened by each |
| R5 | `test_r5_the_skill_is_saved` | A round trip with chosen skills on the party and the bench; a save without the key and one with an unknown id load as natural with no problem |
| R6 | `test_r6_the_hash_holds_only_a_choice` | The hash unchanged by a hero given its natural skill by the command, changed by another skill |
| R7 | reviewer | The pull request's two tables of milestones |
| R8 | `test_r8_the_game_shows_the_held_skill` | A `Main` with a Knight made a Lockpicker: the Skills column's card, the goal, "Learned", the journal's line all say Lockpicker |
| R9 | reviewer | The pages read true |

For Zak's playtest: nothing yet to click; the next spec's window.

## Out of scope

- Any window, button or key that chooses a skill; any new picture.
- Ranks, practice or anything that makes a skill better with use; what a quest pays; a quest's size.
- New skills, new quests, new gates.
- When and where a quest begins (spec 309 is changing `QuestWork.meet` and the walk to it now).

## Paths

- `sim/party/hero.gd`, `sim/party/party.gd`, `sim/party/roster.gd`, `sim/defs/hero_class_def.gd`,
  `sim/simulation.gd`, `sim/roster_save.gd`, `sim/sim_event.gd`
- `sim/expedition/bench_work.gd` (the lines that tell `MICROSKILL_LEARNED`, to name the held skill at
  the class's learning level), `game/world/gate_tip.gd` (who could open a gate, read from the held skill)
- `sim/expedition/quest_work.gd` (`pace`, `work_ticks` and the one call of each; not `meet`'s order of
  events, not `step`'s reward), `sim/expedition/side_path_walk.gd` (the gate's ticks only)
- `data/heroes/`
- `game/` only where R8 needs it: `game/ui/windows/hero_skills_tab.gd`, `hero_actions.gd`,
  `hero_readout.gd`, `game/ui/frame/hero_frame_view.gd`, `game/hud/goals.gd`, `game/hud/journal.gd`,
  `game/save/away_replay.gd`, `game/dev/showcase_moments.gd`; never a new control
- `game/world/quest_props.gd`: one guard in `_on_sim_event`, so a `QUEST_DONE` for a room that already
  holds another quest does not mark the new prop done (a fault on `dev` this spec's run now meets)
- `tests/acceptance/test_310_a_skill_each_chosen.gd` (new), `tests/unit/test_save_progress.gd`,
  `tests/support/`
- Any existing test that fails only because a class has one skill, the Rogue no longer learns
  Trapspotter, a natural works quicker, or the save has a new key may follow it, keeping what it
  proves; the pull request lists each and why (`grep -rln "microskill" tests tools` and the lists of
  saved keys in `test_014` and `test_093` are where to look)
- `tools/godot/` only if the headless player must follow
- `docs/wiki/heroes.html`, `docs/architecture.md`, `docs/guides/simulation.md`, `docs/balance.md`

Specs 309 (`QuestWork.meet`, the walk to a quest, a new kind on `SimEvent`) and 311 (`ChamberRules`,
`QuestWork.step`'s reward, a new field on `SimEvent`) run beside this one: expect to rebase.

## Open questions

None.

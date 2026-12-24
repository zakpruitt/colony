# 309 — The party gathers at a quest

- **Status:** landed, provisional
- **Milestone:** Quests and skills
- **Depends on:** 025, 091, 103, 104, 106, 107
- **Pull request:** —

## Intent

Today a quest begins the tick the party's first hero steps through the doorway: "QUEST!" pops, or "Needs
Lockpicker" is said, while the other three are still on the ladder outside. After this the party is told
it has found a quest as it enters, walks in to the quest's place, and the quest begins only once every
living hero stands in the room. The walk in is the time the next spec (a quest's reveal) plays in. This
spec is the rule and the events; it gives the walk no new look.

## Requirements

- **R1. A quest has a place.** A waiting quest's place is a point on its room's part of the stage's
  course, and the prop stands within one tile of it along the floor, in every room that holds a quest.
  Where the point of the course nearest to today's prop spot (`QuestProps.spot_in`) is within a tile of
  it, that point is the place and the prop stays where it is: every flat room, and most winding ones.
  In the other winding rooms (about one in eight, where the course leaves by a ladder short of the
  prop) the place is two thirds of the way along the room's part of the course and the prop stands
  there instead: `spot_in` answers the new spot, so the dressing and `AmbienceClearings` follow it.
- **R2. Found on the way in.** The tick the party's anchor enters a room holding a waiting quest, the
  simulation tells `QUEST_FOUND`, once for each visit of that quest (a quest passed and met again on
  the way back is not found twice). It says which quest, which microskill it needs and whether a
  living hero has it. Nothing else happens on that tick: no work starts, no hazard springs, nothing is
  missed.
- **R3. The party walks to it.** From the find the party walks along the course to the quest's place
  and, if a living hero is still outside the room when the anchor stands there, on past it until every
  living hero's feet (`PartyPlaces.of`) are inside the room's rectangle, never leaving the room. In a
  room whose part of the course is too short to hold the line at its usual spacing, the anchor stops on
  the last tile of it and the followers close up behind it, evenly, as far as they must to stand inside
  (the one case in which heroes in line stand nearer than `PartyPlaces.HERO_SPACING`; they open out
  again as the party walks on). This walk is `TRAVELLING` at the party's usual stride; it holds
  whatever the target depth or the orders say, as a fight does, and a destination asked for meanwhile
  waits as it does for a quest being worked. A quest passed earlier in the visit and met again is
  walked to in the same way, with no second `QUEST_FOUND`.
- **R4. It begins when all are in.** Only when the walk of R3 ends does what `QuestWork.meet` does
  today happen: with a hero able, `QUEST_STARTED` and `WORKING` (workers, lead and ticks as today);
  with nobody able, `QUEST_MISSED` there (and the party travels on without a pause), or the hazard
  springing there with its hits. On the tick of `QUEST_STARTED` every living hero is inside the room,
  on every stage shape and coming from either end of the room.
- **R5. Heroes who fall or rise on the way.** Who can do the quest is asked when the walk ends, not at
  the find. A party that is wiped, or leaves the stage, before the walk ends has started nothing, and
  finds the quest again when it next enters.
- **R6. A gate is as it was.** Side paths, their gates and caches are untouched: no `QUEST_FOUND` for
  a gate, and a room a side path leaves still comes first as it does today.
- **R7. Nothing else moves.** A run that meets no quest has the state hash it has on `dev`. The walk
  to the place costs the party a little time at each quest; the five quests' `work_seconds` (data) are
  shortened to give it back, so that over seeds 1 to 12 of `python tools/dev.py sim --minutes=1200
  --winding --travel --buy-upgrades --spend-talents` each area's opening and each guardian's fall is,
  on the mean, within 1.5 % of the unchanged code's (the pull request gives the means, before and
  after, and the seconds chosen). A bound another test holds on one seed of such a run
  (`test_229_fitted.py`, `test_298_guardians_fall_when_they_did.py`) that still fails with the means
  inside that may move by the least that passes, each named in the pull request with its old and new
  value. `test_308_the_game_is_as_long.py` holds three seeds' mean within 5 %: where the twelve-seed
  mean is inside 1.5 % and its three-seed mean is not, a row's band there may widen to 6 %, through
  its `LATER_BANDS`, with a comment naming this spec. Work under way and the walk to it are not
  saved, as work is not today.
- **R8. The game plays it.** The running game plays a found quest through with no error and nothing
  said twice: the callout, the story's lines, the workers' spots, the sitting heroes, the bar, "Needs
  <skill>" and "Sprung!" all happen at the quest's start (or miss) as they do today, now with the
  party in the room. A hero who watches sits clear of the prop and of the workers' spots, not on them. The journal, the tally, the away report and the showcase's quest moments tell what
  they told. Nothing new is drawn for `QUEST_FOUND`.
- **R9. Written down.** `docs/architecture.md` ("Quests and microskills", "The quest's stage") and
  `docs/wiki/loop.html` or `levels.html`, wherever a quest's start is described, say the new order.

## Interfaces

```gdscript
# sim/sim_event.gd: a new kind, added after the last one so no existing number moves
QUEST_FOUND
## For QUEST_FOUND: the needed microskill's position in Content.microskill_ids(), with target_id the
## quest's position in Content.quest_ids(), source_id -1, and flag true when a living hero has it.

# sim/expedition/chambers.gd (or ChamberRules, with Chambers passing it on)
## Where the quest of that chamber stands, as a distance along the stage's course.
func quest_place(level_depth: int, chamber_index: int) -> float

# sim/expedition/quest_work.gd
## The chamber of the quest the party is walking to, as Vector2i(depth, index); (0, -1) when none.
func found() -> Vector2i
```

The next spec (a quest's reveal) hears `QUEST_FOUND` and reads `found()` and `quest_place`: these three
are fixed. How the walk is kept (a field on `QuestWork`, a goal in `PartyPlaces.walk_goal`) is the
lane's; it is in the state hash only while a quest is found and not begun.

## Acceptance

`tests/acceptance/test_309_the_party_gathers_at_a_quest.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_place_is_where_the_prop_stands` | For every quest room of several stages of each shape, the place and the prop's spot within a tile |
| R2 | `test_r2_a_quest_is_found_once_a_visit` | `QUEST_FOUND` on the tick the anchor enters, with quest, skill and flag; no other quest event that tick; a missed quest met again gives none |
| R3 | `test_r3_the_party_walks_to_the_place` | Between find and start the state is `TRAVELLING` and the anchor only nears the place; a new target depth meanwhile does not turn it |
| R4 | `test_r4_all_are_in_when_it_begins` | Over many found quests, flat and winding, from both ends, rooms with two tiles of course among them: at `QUEST_STARTED` every living hero's place is inside the room's rectangle; a miss and a sprung hazard are told at the place, not at the door |
| R5 | `test_r5_who_is_able_is_asked_at_the_place` | The only able hero made unable after the find: a miss, not a start. A stage left before the start: nothing started, found again on return |
| R6 | `test_r6_gates_are_untouched` | A side path walked: no `QUEST_FOUND`, the gate's events as before |
| R7 | `test_r7_a_run_without_quests_is_unchanged` | The state hash of a run that meets no quest equals a number taken from `dev`; the milestones are the pull request's table |
| R8 | `test_r8_the_game_plays_it` | A `Main` stepped through a found, worked and done quest and through a missed one: no error, one callout a worker, the first line said after the start |
| R9 | reviewer | The pages read true |

For Zak's playtest: whether the walk in reads as the party gathering, and whether a quest on the way
back (where the prop is nearer the door it comes in by) looks right.

## Out of scope

- Any look, sound or word for `QUEST_FOUND` or the walk: the next spec's.
- Who may do a quest, what it pays, how long it takes: specs 310 and 311 are changing those now.
- Fights: a fight still begins as the anchor enters.
- Gates, caches and side paths.

## Paths

- `sim/expedition/` (not `side_path_*.gd`), `sim/sim_event.gd`
- `data/quests/` (`work_seconds` only), `sim/defs/quest_def.gd` (the range `work_seconds` may lie in, if
  the shorter work falls under it), `docs/balance.md`
- `game/ambience/ambience_clearings.gd` and `tests/acceptance/test_106_the_quest_stage.gd`, where the
  prop's new spot in those rooms asks it
- `game/world/quest_props.gd`, `quest_prop.gd`, `quest_stage.gd`, `quest_story.gd`, `quest_work_bar.gd`,
  `game/effects/quest_effects.gd`, `game/dev/showcase_moments.gd`, `game/save/away_replay.gd`,
  `game/hud/journal.gd`: only what R1 and R8 need, never a new look
- `tests/acceptance/test_309_the_party_gathers_at_a_quest.gd` (new), `tests/support/`
- Any existing test that fails only because a quest now begins at its place and not at the door, or
  because of the new event, may follow it, keeping what it proves; the pull request lists each and why
  (`grep -rln "QUEST_STARTED\|QUEST_MISSED\|QuestWork\|quest_in" tests` is where to look)
- `tools/godot/perf_steps.gd` if it copies what changed
- `docs/architecture.md`, `docs/guides/simulation.md`, `docs/guides/world.md`, `docs/wiki/`

Specs 310 (`sim/party/`, `sim/defs/`, the save, `Party`'s questions about skills) and 311
(`ChamberRules`' roll of a quest's size, `QuestWork.step`'s reward, a new field on `SimEvent`) run
beside this one. Keep out of `QuestWork.step` and `work_ticks`, and expect to rebase.

## Open questions

None.

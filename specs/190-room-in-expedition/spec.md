# 190 — Room in `Expedition`: the chambers and the work are their own

- **Status:** landed (provisional)
- **Milestone:** M11
- **Depends on:** 078, 104, 189
- **Pull request:** [#192](https://github.com/zakpruitt/colony/pull/192)

## Intent

`Expedition` is the game loop, and it is full: 19 public methods of gdlint's 20 and 882 lines of
the 900 the `harness` step allows. Whatever the loop gains next (a new thing a room can hold, a
new state for the party) has to push something else out first. Two whole jobs sit in it that are
not the loop: remembering what each chamber holds (its record, its visits, its monsters rolled
ahead, the questions about them), and the quest or gate being worked on (who, since when, how far).
After this spec each is a class the expedition holds, and the expedition is the party's state
machine with room for six more methods and 150 more lines. Nothing the game does changes.

## What stands today

Counted on `dev` at `9c7531f`.

| Job | In `Expedition` today | Asked from outside it |
|---|---|---|
| The chambers | `_chambers`, `_rolled`; `is_populated`, `monsters_in`, `quest_in`, `guardian_of`; `_exists`, `_guardian_alive`, `_rolled_for`, `_fill`, `_record`, `_quest_on_visit`; their part of `hash_parts` | `is_populated` 8 lines in `game/` and `tools/`, 55 in `tests/`; `monsters_in` 2 and 45; `quest_in` 4 and 38; `guardian_of` 8 and 21. `_chambers` by 3 lines elsewhere in `sim/`, 1 in `game/`, 12 in `tests/`; `_record` by 1 in `sim/` and 2 in `tests/`; `_fill` by 1 in `game/` and 1 in `tests/`; `_rolled` and `_guardian_alive` by 1 each in `sim/` |
| The work | `_work_key`, `_work_quest`, `_worker`, `_workers`, `_work_start`, `_work_ticks`; `working_quest`, `worker_id`, `work_progress` | `working_quest` 5 and 7; `worker_id` 6 and 17; `work_progress` 5 and 16. The six members by 32 lines elsewhere in `sim/` (`QuestWork`, `SidePathWalk` and others), `_work_start` and `_work_ticks` by 1 line each in `game/` |

`QuestWork` is static functions that read and write those six members on the expedition handed
to them. `monster_id` (static) and `VISIT_SPAN` stay where they are.

## Requirements

- **R1. Nothing the game does changes.** Written first and seen to pass on the unchanged code: a
  winding simulation of seed 7 stepped 30 game minutes, with a wipe, a quest worked, a quest
  missed, a gate opened and a chamber refilled among what happens (the test asserts each was
  seen), has the same `state_hash()` every 600 ticks and the same kinds and ticks of events as
  recorded on `dev`; and reading every chamber's `is_populated`, `monsters_in` and `quest_in`
  each tick of a second run leaves its hashes equal to the first's. It passes at the end with
  only its receivers moved. Every other test passes with edits only where it names something
  that moved, never in what it asserts; no state hash, save field or `SAVE_VERSION` changes.
- **R2. The chambers are a class.** `Expedition.chambers` (a `Chambers`,
  `sim/expedition/chambers.gd`) keeps the records and the monsters rolled ahead and answers
  `is_populated`, `monsters_in`, `quest_in` and `guardian_of` with today's parameters and
  results; what makes or changes a record (`_fill`, `_record` today) is its too, under public
  names, called only by stepping. A read still changes nothing and builds what it builds today.
- **R3. The work is a class.** `Expedition.work` (the lane names the class; `QuestWork` made an
  object is the plain choice) keeps what is being worked on and answers `quest()`, `worker_id()`
  and `progress()` as `working_quest`, `worker_id` and `work_progress` do today. Nothing outside
  it writes its members.
- **R4. Room.** `Expedition` has at most 13 public methods and `expedition.gd` at most 750
  lines, and the `harness` step no longer lists it as near a cap. Its rows in `CAPS` become 16
  public methods and 800 lines: under what it could hold before, with room over what it holds. Neither new class has more than 12 public methods.
- **R5. No new cost a tick.** A tick makes no call it does not today but the one hop to
  `chambers` or `work`, and allocates nothing more. Shown by the time of
  `python tools/dev.py sim --seed=7 --minutes=120 --winding --buy-upgrades --spend-talents`
  before and after, three runs each, in the pull request: the median no more than 3% slower.
- **R6. The docs follow.** `docs/architecture.md` (where it lists the expedition's reads and
  says what a chamber's record is) and `docs/standards.md`'s row "Read-only question about the
  expedition" say where such a question goes now; `CLAUDE.md`'s line on `expedition.gd`'s cap
  gives the new numbers.

## Interfaces

```gdscript
# sim/expedition/expedition.gd
var chambers: Chambers
var work: QuestWork  # or the class the lane names

# sim/expedition/chambers.gd
class_name Chambers
extends RefCounted
func is_populated(level_depth: int, chamber_index: int) -> bool
func monsters_in(level_depth: int, chamber_index: int) -> Array[Combatant]
func quest_in(level_depth: int, chamber_index: int) -> StringName
func guardian_of(level_depth: int) -> StringName
```

What `Chambers` is handed to answer (the expedition itself, as the other classes under
`sim/expedition/` are, or the few values it needs) is the lane's.

## Acceptance

In `tests/acceptance/test_190_room_in_expedition.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_run_is_as_recorded` | The hashes and events of the run above, equal to those recorded on unchanged code, each of the five things seen |
| R1 | `test_r1_watching_changes_nothing` | The second run, read every tick, hash-equal to the first |
| R2 | `test_r2_the_chambers_answer` | A waiting chamber, one being fought in, one cleared and not yet refilled, one refilled, one holding a quest, a guardian's, and a chamber that is not on the map |
| R3 | `test_r3_the_work_answers` | Nothing while travelling; the quest, the lead worker and a share from 0 to 1 while working; nothing after |
| R4 | the `harness` step, and a made-up tree in `tools/tests/` beside the caps' other tests | |
| R5 | the timings in the pull request | |
| R6 | read by the reviewer | |

## Out of scope

- The state machine itself (`_travel`, `_climb`, `_fight`, `_rest`, `_revive`), rewards, orders.
- `monster_id`, `ChamberRules`, `ChamberState`, `EncounterRoll`: as they are, but for a line
  that reads a moved member.
- Any new rule or number.

## Paths

- `sim/expedition/`, `sim/simulation.gd`, `sim/party/roster.gd` (only lines that read a moved
  member)
- `game/`, `tools/godot/`: only lines that call a moved name
- `tests/`: the new test, and in any other file only lines that name something that moved. An
  edit adds no line to a test file; where a longer receiver would make the formatter wrap a
  line, shorten it with a local taken once in that test.
- `tools/dev.py` and the caps' tool test
- `docs/architecture.md`, `docs/standards.md`, `CLAUDE.md`

## Open questions

None.

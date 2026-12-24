# 311 — Quests of three sizes

- **Status:** landed, provisional
- **Milestone:** Quests and skills
- **Depends on:** 025, 052, 103, 221
- **Pull request:** —

## Intent

Every quest pays the same two or three kills' worth, so none is worth looking up for. After this a quest
is plain, fine or grand: most are plain, about one in eight is fine and pays three times as much, about
one in forty is grand and pays ten times as much. A grand chest nobody can open is then something the
player feels, and a reason to change who carries which skill. This spec is the rule and the events; how
a fine or grand quest looks, and how its payout looks, are later specs'.

## Requirements

- **R1. A quest has a size.** Each quest a room holds on a visit is `PLAIN`, `FINE` or `GRAND`, rolled
  from the seed, the area, the stage, the room and the visit as the quest itself is, from a stream of
  its own: which rooms hold which quest on which visit is exactly what it is on `dev`. The chances are
  `ChamberRules.FINE_SHARE` (0.12) and `ChamberRules.GRAND_SHARE` (0.025), tunable; the rest are plain.
  The size is known while the quest waits (the view will dress the prop by it) and does not change
  during a visit.
- **R2. A bigger quest pays more.** A quest's gold or XP is today's times `QuestDef.SIZE_PAY` (1, 3,
  10), and its payment of the area's resource is today's times `QuestDef.SIZE_HAUL` (1, 2, 4). Both
  are tunable.
- **R3. And takes a little longer.** Its work takes `QuestDef.SIZE_WORK` (1, 1.25, 1.5) times as long,
  so a grand one is a scene. A hazard's hurt (`miss_damage`) does not grow with size.
- **R4. It is told.** `QUEST_STARTED`, `QUEST_DONE` and `QUEST_MISSED` (and `QUEST_FOUND`, once spec
  309's kind is on `dev`: whichever of the two lands second adds it) carry the size in a new field of
  `SimEvent`, `grade`: 0 plain, 1 fine, 2 grand, and 0 on every other kind. While the party works,
  `Expedition.work.grade()` answers it.
- **R5. The game a little richer, no longer.** The quests' `reward_factor`s (data) are set so that,
  over seeds 1 to 3 of `python tools/dev.py sim --minutes=1200 --winding --travel --buy-upgrades
  --spend-talents`, the gold and the XP that quests pay in the whole run are each 15 to 30 % above the
  unchanged code's, and no milestone of the summary moves by more than 5 % (the mean of the three
  seeds; the pull request gives each seed's numbers and `docs/balance.md` gets the run). If the summary
  cannot say what quests paid, it gains the keys that do.
- **R6. The game plays it.** With no new look, the running game plays a fine and a grand quest with no
  error; the journal's line for a quest done or passed names its size when it is not plain (the line it has today with "grand" or "fine" before the
  quest's name: "Passed a fine Rune Stone: needs Runereader"), and so does the
  expedition line on the plate while it is worked ("Working: grand Locked Chest"). The tally and the
  away report count it as a quest, as before.
- **R7. Written down.** `docs/wiki/levels.html` or `loop.html`, wherever quests are described (the three
  sizes, their chances and what each pays), `docs/architecture.md` ("Quests and microskills"),
  `docs/guides/simulation.md`, `docs/balance.md`.

## Interfaces

```gdscript
# sim/defs/quest_def.gd
enum Size { PLAIN, FINE, GRAND }
const SIZE_PAY: Array[float] = [1.0, 3.0, 10.0]
const SIZE_HAUL: Array[int] = [1, 2, 4]
const SIZE_WORK: Array[float] = [1.0, 1.25, 1.5]
## The gold or XP the quest gives at level_depth, of that size.
func reward_at(level_depth: int, size: Size = Size.PLAIN) -> int

# sim/expedition/chamber_rules.gd
const FINE_SHARE: float = 0.12
const GRAND_SHARE: float = 0.025

# sim/expedition/chambers.gd
## The size of the quest that chamber holds on its current visit; PLAIN when it holds none.
func quest_size(level_depth: int, chamber_index: int) -> QuestDef.Size

# sim/expedition/quest_work.gd
## While WORKING on a quest: its size, as an int (QuestDef.Size). Otherwise 0.
func grade() -> int

# sim/sim_event.gd
## The quest's size (QuestDef.Size) for the quest kinds; 0 otherwise.
var grade: int = 0
```

These are fixed: later specs dress the prop from `quest_size`, and pay out and word a quest from
`grade`. Spec 310, running beside this one, replaces `QuestWork.work_ticks(def, worker_count)` with
`work_ticks(def, at_pace)`; `SIZE_WORK` multiplies the seconds whichever is there when this lands.

## Acceptance

`tests/acceptance/test_311_quests_of_three_sizes.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_quest_has_a_size` | Over many seeds and rooms: the quest ids on each visit equal those of a list taken from `dev`; the shares of fine and grand near 12 % and 2.5 %; the same size asked twice in a visit |
| R2 | `test_r2_a_bigger_quest_pays_more` | The gold of a gold quest, the XP of the rune stone and the resource of each, at the three sizes, in the ratios of the tables |
| R3 | `test_r3_a_bigger_quest_takes_longer` | The work's ticks at the three sizes; a sprung grand tripwire hurts as a plain one does |
| R4 | `test_r4_the_size_is_told` | `grade` on the started, done and missed events of a fine and a grand quest, 0 on a hit and a kill; `work.grade()` while working and 0 after |
| R5 | `tools/tests/godot/test_311_quests_pay_a_little_more.py` | What quests paid and the milestones against numbers written in the test from the unchanged code, inside the bands |
| R6 | `test_r6_the_game_plays_it` | A `Main` stepped through a grand quest done and a fine one passed: no error, the journal's two lines and the plate's line name the size |
| R7 | reviewer | The pages read true |

For Zak's playtest: whether a grand quest comes often enough to be met in an evening and seldom enough
to matter.

## Out of scope

- Any look for a size: the prop, its light, a callout, coins, big words, a sound. Later specs'.
- Who may do a quest and how fast a hero works (spec 310 is changing those now); when and where a
  quest begins (spec 309).
- Sizes for gates and caches; new quests; a quest's lines.
- A goal, a marker on the stage list or anything that points the player at a grand quest.

## Paths

- `sim/defs/quest_def.gd`, `sim/expedition/chamber_rules.gd`, `chambers.gd`, `chamber_state.gd`,
  `resource_drops.gd`, `sim/expedition/quest_work.gd` (`step`'s reward, `grade`, the size in the work's
  ticks and in the events; not who works, not where a quest begins), `sim/sim_event.gd`
- `data/quests/` (the `reward_factor`s only)
- `game/hud/journal.gd`, `game/hud/hud.gd`,
  `game/ui/ui_text.gd`, `game/save/away_replay.gd`: only what R6 needs
- `tools/godot/run_sim.gd`, `tools/dev.py` and the test of the summary's keys, only for R5
- `tests/acceptance/test_311_quests_of_three_sizes.gd`,
  `tools/tests/godot/test_311_quests_pay_a_little_more.py` (new)
- Any existing test that fails only because a quest may now be fine or grand, or pays by its size, may
  follow it, keeping what it proves; the pull request lists each and why. Tests that pin the milestones
  or a run's gold are among them.
- `docs/wiki/`, `docs/architecture.md`, `docs/guides/simulation.md`, `docs/balance.md`

Specs 309 (`QuestWork.meet`, the walk to a quest, `QUEST_FOUND`) and 310 (`sim/party/`, the save,
`QuestWork.pace` and `work_ticks`) run beside this one: expect to rebase.

## Open questions

None.

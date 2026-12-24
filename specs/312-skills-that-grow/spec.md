# 312 — Skills that grow

- **Status:** landed, provisional
- **Milestone:** Quests and skills
- **Depends on:** 310, 311
- **Pull request:** —

## Intent

A skill is something a hero has or has not: the hundredth chest is opened exactly as the first was. After
this each of the five skills has a rank, from 1 to 5, that the whole party shares and that rises as the
skill is used: every quest done and gate opened with it is practice. A higher rank works quicker and
finds more. The rank belongs to the skill, not to the hero, so moving a skill to another hero (spec 310)
loses nothing. This spec is the rule, the event and the save; where a rank is shown is a later spec's.

## Requirements

- **R1. Practice.** A quest done adds practice to its skill: 1 for a plain one, 2 for a fine one, 4 for
  a grand one (`SkillRanks.SIZE_PRACTICE`). A gate opened adds 1 to its skill. A quest passed, a hazard
  sprung and a gate sealed add none. Practice is the party's, whoever worked.
- **R2. Ranks.** A skill's rank is 1 until its practice reaches `SkillRanks.RANK_AT` (tunable; the
  lane sets it by R6), then 2, and so on to 5, where it stays. Reaching a rank tells `SKILL_RANKED`
  once, on the tick of the quest or gate that did it, after that job's own done or opened event.
- **R3. A higher rank works quicker.** Each rank past the first adds `SkillRanks.RANK_PACE` (0.15) to
  the pace of a quest's work in that skill (`QuestWork.pace`), and a gate's seconds are divided by
  `1 + RANK_PACE * (rank - 1)` on top of what a natural gives.
- **R4. And finds more.** Each rank past the first adds `SkillRanks.RANK_PAY` (0.15) to what a quest of
  that skill pays in gold or XP (rank 5: 1.6 times), applied with the quest's size; a cache's pay is
  untouched. The job that raises the rank is paid and paced at the rank it began with.
- **R5. Saved.** Each skill's practice is saved and comes back; a save without it loads with none, and
  an id the game no longer has is dropped. Neither is a save problem.
- **R6. The pace of it, and the game about as long.** `RANK_AT` is set so that, over seeds 1 to 3 of
  `python tools/dev.py sim --minutes=1200 --winding --travel --buy-upgrades --spend-talents`, the
  skill a default party uses most reaches rank 2 inside its first 40 real minutes and rank 5 between 8
  and 14 real hours (the mean of the seeds; if 1200 minutes does not reach it, the run is made longer).
  The summary gains what says so (`skill_ranks`: for each skill, the real hours each rank was reached
  at). No milestone moves by more than 6 % from `dev` as it stands when the lane starts (after 310 and
  311); `RANK_PAY` is the lever. `docs/balance.md` gets the run. With `--works` on the same seeds, the kiln's first
  level and the Beacon's footing are measured too and set beside what they were before spec 310 (9.3
  and 16.7 real hours on the mean): the page says where the three specs together have left them.
  The kiln built stood at 13.3 real hours on the mean when 311 landed, outside `docs/balance.md`'s band
  of 7 to 12: this lane brings it back inside that band, with `RANK_PAY` first and the price of the
  kiln's first level (`data/workshops/kiln.tres`) if that is not enough, and the test holds it there.
- **R7. The game plays it.** With no new look, the journal says a rank reached ("Lockpicker is now rank
  3") and the running game plays it with no error.
- **R8. Written down.** `docs/wiki/heroes.html` (ranks, what practice is, what a rank gives, the
  practice each rank needs), `docs/architecture.md`, `docs/guides/simulation.md`, `docs/balance.md`.

## Interfaces

```gdscript
# sim/party/skill_ranks.gd (new), held as Party.skills
class_name SkillRanks
const TOP: int = 5
const RANK_AT: Array[int]  # the practice ranks 2, 3, 4 and 5 are reached at
const SIZE_PRACTICE: Array[int] = [1, 2, 4]
const RANK_PACE: float = 0.15
const RANK_PAY: float = 0.15
func practice(skill_id: StringName) -> int
func rank(skill_id: StringName) -> int  # 1 to TOP
## The practice the next rank is reached at, or -1 at TOP.
func next_at(skill_id: StringName) -> int
## What a quest of that skill pays, as a multiple of its plain pay: 1 at rank 1.
func pay(skill_id: StringName) -> float

# sim/sim_event.gd: a new kind, added after the last one so no existing number moves
SKILL_RANKED
## For SKILL_RANKED: the new rank, with source_id the hero who led the work and target_id the
## skill's position in Content.microskill_ids().
```

The saved key is `"skills"`: a dictionary of skill id to practice. These names are fixed: the next spec
draws ranks from them.

## Acceptance

`tests/acceptance/test_312_skills_that_grow.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_use_is_practice` | Practice after a plain, a fine and a grand quest and after a gate; none after a pass, a sprung wire or a sealed gate; the same whoever of two holders led |
| R2 | `test_r2_practice_makes_ranks` | The rank at each threshold and one short of it; one `SKILL_RANKED` per rank, after the done event; none past rank 5 |
| R3 | `test_r3_a_higher_rank_works_quicker` | A quest's and a gate's ticks at ranks 1, 3 and 5, alone and with a natural |
| R4 | `test_r4_a_higher_rank_finds_more` | A gold quest's and the rune stone's pay at ranks 1, 3 and 5 and with a grand size; a cache's pay the same at every rank; the ranking job paid at the old rank |
| R5 | `test_r5_practice_is_saved` | A round trip; a save without the key, and one with an unknown id, load with no problem |
| R6 | `tools/tests/godot/test_312_skills_rank_in_good_time.py` | The hours of rank 2 and rank 5 and the milestones, against the bands |
| R7 | `test_r7_the_journal_says_a_rank` | A `Main` stepped through a ranking quest: the journal's line, no error |
| R8 | reviewer | The pages read true |

For Zak's playtest: whether a rank comes often enough to notice in a sitting.

## Out of scope

- Any window, bar, picture, callout, sound or goal for a rank or for practice: the next spec's.
- A rank that changes a quest's size or chance, opens new quests, or does anything but pace and pay.
- Ranks a hero owns; spending gold or resources on a rank; a rank past 5.

## Paths

- `sim/party/skill_ranks.gd` (new), `sim/party/party.gd`, `sim/skill_save.gd` (new), `sim/simulation.gd`
  (the save's two calls, the hash), `sim/sim_event.gd`
- `sim/expedition/quest_work.gd`, `sim/expedition/side_path_walk.gd`
- `game/hud/journal.gd`, `game/save/away_replay.gd`: only what R7 needs
- `data/workshops/kiln.tres`: the first level's price only, and only if R6 needs it
- `tools/godot/run_sim.gd`, `tools/dev.py` and the test of the summary's keys
- `tests/acceptance/test_312_skills_that_grow.gd`,
  `tools/tests/godot/test_312_skills_rank_in_good_time.py` (new), `tests/unit/test_save_progress.gd`
- Any existing test that fails only because practice is saved or in the hash, or a ranked skill works
  quicker and pays more, may follow it, keeping what it proves; the pull request lists each and why
- `docs/wiki/heroes.html`, `docs/architecture.md`, `docs/guides/simulation.md`, `docs/balance.md`

## Open questions

None.

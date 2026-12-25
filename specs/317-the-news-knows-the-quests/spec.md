# 317 — The news knows the quests

- **Status:** landed, provisional
- **Milestone:** Quests and skills
- **Depends on:** 037, 042, 293, 310, 311, 312, 313
- **Pull request:** —

## Intent

The goals, the away report and the tally were written for skills a class learns and quests that all pay
alike. After this they speak of the game as it now is: a goal points at the skill the party keeps
passing quests for and opens the window that fixes it, the next rank is a goal, and the report after
time away counts the fine and grand finds and the ranks reached. View only.

## Requirements

- **R1. A goal for what the party goes without.** When the party has passed three quests for want of
  one skill since that skill was last carried (counted from the events; a grand one counts as three),
  a goal says so (`Nobody is a Lockpicker: 3 quests passed`) and a click opens the Hero page of the
  hero in the party whose class's natural skill it is, or the first hero's when none is. It goes when a
  hero going down holds the skill.
- **R2. A goal for the next rank.** The skill nearest its next rank, among those a hero going down
  holds, is a goal (`Lockpicker: 3 more to Adept`) in the place today's goal for the next skill to be
  learned has, which stays first while any hero going down is below its learning level. A click opens
  the Hero page of a hero who holds it. Reached, it flashes as an achieved goal does.
- **R3. The away report counts them.** The report after time away says how many of the quests done
  were fine and how many grand, names the best single find (`Best find: a grand Locked Chest, 4,120
  gold`), and lists each rank reached (`Lockpicker reached Adept`), with the rows it has today.
- **R4. The tally counts them.** The tally's quests row splits what it shows into plain, fine and
  grand, and gains a row for each skill's rank.
- **R5. It fits and holds.** The goals list keeps its length and its order's rules, the report and the
  tally fit their windows at 1280x720 and in the 960x540 room, and what R1 counts is kept across a save
  and load only if the goals keep their other counts so.
- **R6. Written down.** `docs/wiki/loop.html` or `index.html` where goals and the report are described,
  and `docs/architecture.md`.

## Interfaces

None that other work relies on. `goals.gd` is past 800 lines: new goals are a small class of their own
that `Goals` asks (`docs/guides/caps.md`).

## Acceptance

`tests/acceptance/test_317_the_news_knows_the_quests.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_goal_for_what_the_party_goes_without` | No goal at two passes, the goal at three and after one grand pass; the click's window; gone after `set_skill` covers it |
| R2 | `test_r2_a_goal_for_the_next_rank` | The goal's words and count; the learning goal first while a hero is below its level; the flash on `SKILL_RANKED` |
| R3 | `test_r3_the_away_report_counts_them` | A replay holding plain, fine and grand quests and a rank: the rows' words |
| R4 | `test_r4_the_tally_counts_them` | The tally's rows after the same events |
| R5 | `test_r5_it_fits` | The three at both sizes with every new row present |
| R6 | reviewer | The pages read true |

For Zak's playtest: whether the goal for a missing skill is the nudge that makes him open the window.

## Out of scope

- Any change to the simulation. A mark on the stage list or the map. Sounds.

## Paths

- `game/hud/goals.gd`, a new file beside it, `game/hud/away_story.gd`, `game/save/away_replay.gd`,
  `away_report.gd`, `game/hud/tally.gd`, `game/ui/windows/tally_text.gd`, `tally_window.gd`
- `tests/acceptance/test_317_the_news_knows_the_quests.gd` (new), `tests/support/`,
  `tests/unit/test_away_replay.gd`, `tests/unit/test_hud_tally.gd`
- Any existing test that fails only because of a new goal, row or count may follow it, keeping what it
  proves; the pull request lists each and why (`test_031`, `test_037`, `test_042`, `test_045`,
  `test_282`, `test_293` are where to look)
- `docs/wiki/`, `docs/architecture.md`, `docs/guides/ui.md`

## Open questions

None.

# 197 — Room in the two fullest windows

- **Status:** landed (provisional)
- **Milestone:** M11
- **Depends on:** 062, 068, 196
- **Pull request:** [#197](https://github.com/zakpruitt/colony/pull/197)

## Intent

The hero window (`hero_window.gd`, 733 lines) and the Tally (`tally_window.gd`, 779 lines) each
have 19 public methods of gdlint's 20. They are the windows most often added to (a page, a
measure, a row), and each addition now has to push something out. Each holds two jobs that are
not "being the window": which page or measure is chosen, and the words and numbers it shows.
After this spec each of those is a small class the window holds, the choosing is written once
for both (stepping through a list with a wrap is the same code in each), and each window has
room for at least six more methods. Nothing the game shows changes.

## What stands today

Counted on `dev` at `75f465b`.

| Window | Choosing | The words and numbers |
|---|---|---|
| `HeroWindow` | `page`, `open_page`, `next_page`, `previous_page`, `page_marked` | `line(key)`, `bar_fraction(key)`, `line_colour(key)`, `is_low`, `health_colour`, `portrait_edge`; statics `unspent`, `tiles` |
| `TallyWindow` | `measure`, `set_measure`, `next_measure`, `previous_measure`, `span`, `set_span` | `rows`, `side_path_rows`, `breakdown`, `status_line(id)`, `monsters_text(room)`, `bar_goal(id)`, `bar_fraction(id)`, `ability_name_width` |

Tests ask most of these (`open_page` 23 times, `page_marked` 18, `set_span` 16); the game asks
`open_page`, `next_measure` and `train_row` once each.

## Requirements

- **R1. Nothing the game shows changes.** Written first and seen to pass on the unchanged code:
  for each window at 960x540 and 1280x720, a fingerprint taken through every page (the hero
  window, for a hero with points unspent, one low on health and one benched) and every measure
  and span (the Tally, mid-fight, after a wipe, with a hero opened and with a side path worked):
  every answer in the table, every label's text and colour name, every control's rectangle and
  visibility, and the keys that move the choice pressed through a whole turn and back. It passes
  at the end with only its receivers moved. Every other test passes with edits only where it
  names a method that moved, never in what it asserts.
- **R2. The choice is one class.** `UiChoice` (the lane places it under `game/ui/`) holds a list
  of options and the one chosen and answers `chosen()`, `choose(option)`, `next()`,
  `previous()` (wrapping as each window does today) and a `changed` signal. `HeroWindow.pages`
  is one, `TallyWindow.measures` and `TallyWindow.spans` are two; whether a page is marked stays
  the hero window's own (`pages_marked` or as the lane names it, one method). A window that
  must refuse a choice today (a page a benched hero does not have) still does.
- **R3. The words are their own class.** `HeroWindow.readout` answers `line`, `bar_fraction`,
  `line_colour`, `is_low`, `health_colour` and `portrait_edge`; `TallyWindow.text` answers
  `rows`, `side_path_rows`, `breakdown`, `status_line` and `monsters_text`. Each reads the
  simulation and the window's choice and builds no node; the window lays out what it answers.
  `bar_goal`, `bar_fraction(hero_id)` and `ability_name_width` go where the lane finds they
  belong (they measure the layout) and the pull request says why.
- **R4. Room.** Each window has at most 13 public methods, rows in `CAPS` hold each at 17, each
  file is at most 650 lines, and the `harness` step lists neither as near a cap. No new class
  has more than 12 public methods.
- **R5. No new cost a frame.** `advance` in each window does no wording, lookup or allocation
  it does not today: a window that is closed or unchanged asks its readout nothing more than
  it asked itself. Shown by `python tools/dev.py perf --seconds=60` with each window open (a
  throwaway scene under `.shots/` if the command cannot open one), before and after side by
  side: the window's `advance` no more than 5% dearer.
- **R6. The docs follow.** `docs/standards.md` gains a row "A window with a choice of pages or
  measures" (a `UiChoice`) and one for a window's words; `docs/architecture.md` and
  `CLAUDE.md`'s cap paragraph name the new homes and numbers.

## Acceptance

In `tests/acceptance/test_197_room_in_the_two_fullest_windows.gd` and `tools/tests/`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_hero_window_shows_what_it_did`, `test_r1_the_tally_shows_what_it_did` | The fingerprints, recorded on the unchanged scripts, both rooms |
| R2 | `test_r2_a_choice_steps_and_wraps` | A `UiChoice` of three: next and previous round the ends, `choose` of an option it does not hold changes nothing, `changed` heard once a change and never for the same option |
| R2 | `test_r2_each_window_is_moved_by_its_choice` | Choosing on `pages`, `measures` and `spans` shows what the keys and buttons show |
| R3 | `test_r3_the_readout_builds_no_node` | The readout and the text asked a thousand times: the tree's node count is where it was |
| R4 | `tools/tests/` beside the caps' other tests | 18 public methods fails the step, 17 passes, for each window |
| R5 | the `perf` tables in the pull request | |

For the lead to look at: each page of the hero window and each measure of the Tally, shot at
both rooms, before and after.

## Out of scope

- What either window shows, its layout, its keys.
- `HeroFrameView` and `StageList` (spec 194 is in them; a later spec).

## Paths

- `game/ui/windows/hero_window.gd`, `game/ui/windows/tally_window.gd`, new scripts beside them
  and `UiChoice` under `game/ui/`
- any script under `game/` or `tools/godot/`, and any test, only on a line that calls a moved name
- `tests/acceptance/test_197_room_in_the_two_fullest_windows.gd`, `tools/tests/`, `tools/dev.py` (`CAPS`)
- `docs/standards.md`, `docs/architecture.md`, `CLAUDE.md`

## Open questions

None.

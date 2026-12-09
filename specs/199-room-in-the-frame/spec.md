# 199 — Room in the frame

- **Status:** landed (provisional)
- **Milestone:** M11
- **Depends on:** 194, 197
- **Pull request:** [#199](https://github.com/zakpruitt/colony/pull/199)

## Intent

Two pieces of the frame are at gdlint's 20 public methods: the hero's frame at the foot of the
screen (`hero_frame_view.gd`, 518 lines) and the list of stages down the right (`stage_list.gd`,
869 lines). Neither can take one more method, and both are where a new thing about a hero or a
stage would be shown. Each holds a job that is not "being the piece": the hero frame answers
eleven questions about what it is showing now (mostly for tests and for its own drawing), and
the stage list holds its own scrolling and its own geometry. After this spec each of those is a
small class the piece holds, as the hero window's readout and choice became in spec 197, and
each piece has room for at least six more methods. Nothing the game shows changes.

## What stands today

Counted on `dev` at `1d83210`: calls from `game/` outside the script, and from tests.

| Piece | What it is showing | The rest |
|---|---|---|
| `HeroFrameView` | `shown_health` (0, 11), `is_low` (3, 5), `health_color` (0, 10), `shown_xp` (0, 9), `flash` (1, 21), `is_dimmed` (0, 7), `level_pulse` (0, 5), `edge_colour` (5, 9), `fill_colour` (8, 12), `box_colour` (4, 12), `icon_part` (4, 3) | `show_hero`, `refresh`, `snap`, `tip`, `tip_title`, `hit`, `level_up`, `step_level`, `pulse_tag` |

| Piece | Scrolling | Where things are | The rest |
|---|---|---|---|
| `StageList` | `first_depth` (0, 20), `scroll_by` (0, 12), `is_following` (0, 21), `follow` (0, 7), `arrow_points_up` (0, 5) | `rung_rect` (0, 33), `mark_rect` (4, 11), `arrow_rect` (1, 16), `depth_at` (2, 4) | `setup`, `advance`, `is_shown`, `risk`, `marks`, `hover_text`, `shown_target`, `click_depth`, `flash`, `is_flashing`, `hint_text` |

## Requirements

- **R1. Nothing the game shows changes.** Written first, committed alone and seen to pass on
  the unchanged code, at 960x540 and 1280x720: a fingerprint of each piece through a played
  stretch that holds a hero hit, low, fallen, benched and levelling (the hero frame: every
  answer of the table and everything its `_draw` paints, at both halves of the blink) and a
  party on stage 1, at depth past the list's length, scrolled by hand, following again, a
  stage flashing, a guardian's and a quest's mark, the pointer on a rung and on a mark (the
  stage list: every answer, every rectangle, everything drawn). It passes at the head with
  only its receivers moved, on CI too. As the lane's last commit the recorded numbers are
  taken out and the walk's plain asserts kept (`implement-spec`, "Tests first"). Every other
  test passes with edits only where it names a method that moved, never in what it asserts.
- **R2. What a hero's frame shows is its own class.** `HeroFrameView.shown` (the lane names
  the class) answers the eleven questions of the table. It builds no node and keeps no copy
  of what the view eases: the view owns the eased values and the class reads them, or the
  class owns them and the view asks, one home either way, said in the pull request. The
  moments (`hit`, `level_up`, `step_level`, `pulse_tag`) stay the view's.
- **R3. The stage list's scrolling and its geometry are their own classes.**
  `StageList.scroll` answers `first()`, `by(rungs)`, `is_following()`, `follow()` and
  `points_up()`; `StageList.layout` (or as the lane names it) answers `rung_rect`,
  `mark_rect`, `arrow_rect` and `depth_at`. Neither builds a node. Where a rectangle depends
  on the scroll the layout asks the scroll, never the other way.
- **R4. Room.** Each piece has at most 13 public methods; rows in `CAPS` hold each at 17;
  `stage_list.gd` is at most 780 lines; the `harness` step lists neither as near a cap. No
  new class has more than 12 public methods. Nothing private becomes public only so a moved
  class can read it, on the piece or on the new class.
- **R5. No new cost a frame.** A still frame draws and words nothing it does not today (spec
  194's bars: `test_075`'s R4 and `test_194` pass unedited); in side-by-side pairs of
  `python tools/dev.py perf --seconds=60`, `Hud.advance` and each piece's `_draw` are no more
  than 3% dearer.
- **R6. The docs follow.** `docs/standards.md` (a row for a question about what a frame piece
  shows and one for where a thing is on the stage list), `docs/architecture.md`, and
  `CLAUDE.md`'s cap paragraph, which no longer lists either as at the cap.

## Acceptance

In `tests/acceptance/test_199_room_in_the_frame.gd` and `tools/tests/`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_heros_frame_shows_what_it_did`, `test_r1_the_stage_list_shows_what_it_did` | The fingerprints while they are kept; after the last commit, each state the walk reaches and a plain assert of what is shown in it |
| R2 | `test_r2_what_is_shown_builds_no_node` | Asked a thousand times, the tree's node and orphan counts are where they were |
| R3 | `test_r3_the_scroll_steps_and_follows` | Scrolled by hand the list stops following and its arrow points to the party; `follow()` brings it back; at stage 1 and at the list's end it does not scroll past |
| R3 | `test_r3_the_layout_finds_what_it_places` | For every rung showing, `depth_at` the middle of `rung_rect(depth)` is that depth, scrolled and not |
| R4 | `tools/tests/` beside the caps' other tests | 18 public methods fails the step, 17 passes, for each piece |
| R5 | the `perf` tables in the pull request | |

For the lead to look at: the frame and the stage list at both rooms, before and after, in a
fight at depth with the list scrolled.

## Out of scope

- What either piece shows, its layout, its keys and clicks.
- `CharacterSprite` (20 public methods; its own spec).

## Paths

- `game/ui/frame/hero_frame_view.gd`, `game/ui/frame/stage_list.gd`, new scripts beside them
- any script under `game/` or `tools/godot/`, and any test, only on a line that calls a moved name
- `tests/acceptance/test_199_room_in_the_frame.gd`, `tools/tests/`, `tools/dev.py` (`CAPS`)
- `docs/standards.md`, `docs/architecture.md`, `CLAUDE.md`

## Open questions

None.

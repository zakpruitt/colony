# 373 — Small truths outside the Camp

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 364, 365
- **Pull request:** [#373](https://github.com/zakpruitt/colony/pull/373)

## Intent

A close read of the screen outside the Camp, and the lanes of specs 364 and 365, left six small
things that say or do something other than what is so.

After a guardian beats the party the place panel still counts `Further in 1:49` while the goal
beside it says `Slime King: next try in 6:38`: the count runs to the moment the target rises, and
the party then holds where it is. The panel cuts a status line that does not fit (`Heading on to
stage...` for stage 35 with a draught running, `Working: grand Lock...`), and its tooltip says only
what the line is for. A `Reach …` goal says `Click to see it on the ladder` and closes the Camp
alone, so with the Map open the click seems to do nothing. Ctrl+S opens Settings, as any key does
with Ctrl or Alt held. The Journal's line for a second guardian beaten reads as the first's did.
And the replay of time away still works out and saves the skill most missed, which nothing shows
since spec 364.

## Requirements

- **R1. No countdown to a stage the party will not go to.** While the party stands on its target
  stage with auto-push counting and keeps from that stage's guardian (the Hold order, or wary
  after a loss), the place panel's note reads `Holding` and what comes next `Orders (O) to go in`,
  as both read once the target has risen. With no guardian kept from, `Further in m:ss` is
  today's.
- **R2. A cut status line can be read.** While the place panel shows its status line cut short,
  the line's tooltip begins with the whole line and then says today's sentence. Uncut, the
  tooltip is today's.
- **R3. A `Reach` goal's click shows the stage list.** The click closes every open window that
  covers any part of the stage list, not the Camp alone, and then the rung flashes. A window that
  covers none of it stays open.
- **R4. A key with Ctrl, Alt or Meta held is not the game's.** Ctrl+S, Alt+J and the like do
  nothing. Shift is today's (Shift+Tab, Shift+1 to 3). The rule is `KeyBook.fresh_key`'s, and a
  key the game hears some other way is brought to it and named in the pull request.
- **R5. The Journal says which guardian.** The line for a guardian's goal reached reads `Goal:
  beat the Slime King on stage 10` when the guardian is not its area's first, as the goal did.
- **R6. Nothing is worked out for nobody.** `AwayReport.most_needed_microskill` and what fills it
  go. A report saved with the field still loads.
- **R7. The wiki agrees** where it describes the place panel's note and the keys.
- **R8. Nothing else moves.** The older tests of the place panel, the goals, the keys and the
  away report pass, changed only where they pin what this spec changes; the pull request lists
  each.

## Interfaces

`AwayReport.most_needed_microskill` is removed. `UiWindows` may gain one small public method that
closes the open windows over a rectangle, if the lane finds none that does.

## Acceptance

`tests/acceptance/test_373_small_truths_outside_the_camp.gd`, each seen to fail first: R1 the note
with the party wary of its stage's guardian and counting, under the Hold order, and with no
guardian on the stage; R2 the tooltip with the line cut at 960x540 and with it whole; R3 the click
with the Map open over the stage list, with the Camp open, and with a window placed clear of it;
R4 Ctrl+S, Alt+J, a plain S, Shift+Tab; R5 the line for an area's first guardian and its second;
R6 a report saved by today's code loads. A screenshot of the place panel after a first defeat, at
960x540, goes in the worktree's `.shots/` and the pull request names it (saves of a first hour are
in `C:/Users/pruit/Desktop/dev/colony/.shots/review_first_hour/`).

## Out of scope

How long the party keeps from a guardian. Which goals show. The words `Safe` and `Stable`. Which
tab a `Buy an upgrade` goal opens: the Camp window's own spec is in review.

## Paths

`game/hud/hud.gd` (the road to stable's words only), `game/ui/frame/place_panel.gd`,
`game/hud/goals.gd`, `game/ui/key_book.gd`, `game/ui/ui_windows.gd`, `game/save/away_report.gd`,
`game/save/away_replay.gd`, `tests/`, `docs/`, `specs/373-small-truths-outside-the-camp/`

## Open questions

None.

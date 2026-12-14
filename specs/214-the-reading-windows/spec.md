# 214 — The reading windows: journal, orders, help and the away report

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 204
- **Pull request:** [#214](https://github.com/zakpruitt/colony/pull/214)

## Intent

Four windows are mostly words: the journal, the party's orders, help and the report after time
away. They read as walls of one weight of text, the empty journal is a large blank pane, and
help's list of keys is two dense columns. After this spec each uses the three voices (bold
`bone` for what a line is about, plain `bone` for what it says, `soft` for the rest), sizes
itself to what it holds, and the report after time away counts its gains up. The direction is
`specs/203-the-pieces-made-calm/direction.md`.

## Requirements

Measures are UI pixels; colours are `UiColours` names.

- **R1. The journal.** An entry is a row of one sentence, as the journal keeps it: a 3x3
  marker at its left (the class's colour when the entry names a class, `Journal.name_of`;
  otherwise the entry's own tone, `Journal.tone_of`), the sentence plain (`bone`, or `soft`
  when that is its tone; a `gold` tone colours the marker only), and when it happened in
  `faint` at the right; a hairline between entries; newest first as now. With no entries the
  window is as tall as its one line, `Nothing yet: the party's deeds will be written here` in
  `soft`, and no taller; it grows to its greatest height as entries arrive and scrolls after.
- **R2. The orders.** Each order is a row: its name bold `bone` in a column, its choices as
  buttons (the chosen `lit`), and what the chosen one means in `soft` after them; the meaning
  changes with a hover to that of the choice pointed at, and back. A hairline between rows. A
  change presses the button and nothing else moves.
- **R3. Help.** `The idea` and `Keys` are headings in bold `soft` with a hairline after. The
  idea's lines are plain `bone`. Each key is a key cap (`UiButton.paint_cap`) followed by what
  it does in plain `bone`, two columns, each row `UiTheme.BUTTON_HEIGHT` - 2 tall; the list is
  `KeyBook.entries()` as now. The closing line is `soft`.
- **R4. The away report.** Its headline (how long away) bold `bone`; what happened as rows,
  label `soft` and value `bone`, as `AwayStory` words them today; what was gained as one line
  of icon and count for gold and for each resource gathered (`AwayStory.gains`, numbers, in
  the purse's order; those are no longer among the rows), the counts rolling up from zero over
  0.6 s as the window opens (at once when eases are off); its button `offers` (gains are being
  taken). It closes itself as now.
- **R5. Sized to what they hold.** None of the four shows empty space taller than one line
  under its last row at 1280x720, and none is cut at 960x540 without a scroll bar.
- **R6. Costs nothing at rest.** Each open with nothing changing draws nothing over 60 frames.

## Acceptance

| Requirement | Test | Passes when |
|---|---|---|
| R1 | `test_214_the_reading_windows.gd::test_r1_the_journal` | an empty journal is one line tall plus the window's chrome; entries carry the marker colours and voices named; newest first |
| R2 | `…::test_r2_the_orders` | the chosen choice `lit`; the meaning follows a hover and returns |
| R3 | `…::test_r3_help` | every `KeyBook.entries()` row draws a cap with its key and its words in `bone`; headings bold `soft` |
| R4 | `…::test_r4_the_away_report_counts_up` | a count shows a middle value at 0.3 s and its full value at 0.6 s; at once with eases off; the button `offers` |
| R5 | `…::test_r5_sized_to_what_they_hold` | both rooms, each window: the gap under the last row and the scroll bar rule |
| R6 | `…::test_r6_still_windows_draw_nothing` | 60 quiet frames add no draws |

Existing asserts that pin the old look (`test_019`, `test_030`, `test_035`, `test_062`,
`test_177`, `test_179`, and whatever else `test --only=` shows) are changed to the new look,
each only where it pins it; none is deleted. Spec 030's R3 (every key listed, each pressed)
still passes untouched.

## Out of scope

- What the journal records, the orders themselves, the keys, what the report counts.
- Where the windows open (spec 210).

## Paths

- `game/ui/windows/journal_view.gd`, `orders_panel.gd`, `help_panel.gd`, `away_window.gd`,
  `game/hud/away_story.gd` (gains handed over apart, as numbers; no words change),
  `window_content.gd` (only a size-to-content helper, if one is needed)
- `tests/acceptance/test_214_the_reading_windows.gd`; other tests only where an assert pins the
  old look, and only that assert
- `docs/style-bible.md` ("The UI in Deepglow"), `docs/wiki/index.html`, `docs/wiki/loop.html`

## Open questions

None.

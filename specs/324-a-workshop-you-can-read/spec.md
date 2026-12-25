# 324 — A workshop you can read

- **Status:** landed, provisional
- **Milestone:** The Camp, plain to read
- **Depends on:** 256, 266, 276, 286, 318
- **Pull request:** [#330](https://github.com/zakpruitt/colony/pull/330)

## Intent

Zak, on the Camp: "much more intuitive with progress bars, icons, etc." and "very clear sections". The
kiln's and the apothecary's panel says everything as loose lines: a recipe sentence with the batch's length
alone at the far right, a sentence for the batch over a bar, four boxes nothing names, and a thin bar
between two counts that only a tooltip explains. This spec makes the left of the panel a few named rows, so
a look says what goes in, what comes out, how far along it is, how much is queued and what is in store.

## Requirements

- **R1. Named rows.** The left of a built workshop's panel is rows that each begin with their name in
  `faint` at one left edge, their content beginning at one second edge shared by all of them, top to
  bottom: `Makes`, the batch's row, `Queue`, `In store`, `Marks`. The heading over them (the workshop's
  name, `level 3 of 4`) and the levels at the right stand as they do today. A workshop not yet built, and
  one whose area is closed, show what they show today.
- **R2. Makes: the recipe in pictures.** Each input is its resource's icon and its amount, a `+` between
  them, then an arrow, then the material's icon and how many a batch makes, then `every` and the batch's
  real length now. An amount the party is short of is in the colour today's panel uses for it, with what
  is held after it. The words `clay`, `embers` and `firebrick` are not written in this row: the icons say
  them, and each icon's tooltip names it and says where it comes from.
- **R3. The batch's row carries its own time.** The row is named for what the workshop does now: its
  `working` word (`Firing`, `Brewing`) while a batch is in hand, `Idle` otherwise. Its content is the bar,
  with the countdown at the bar's right end on the same row. Idle,
  the bar is empty and the place of the countdown says why in a few words: what is missing (`needs 40 more
  clay`) or `nothing queued`; these are the reasons today's panel gives beside the button, said once.
  While a batch is in hand and another cannot be queued for want of an input, the row keeps its
  countdown, the Makes row shows the short amount as R2 has it, and the `Queue a batch` button, off,
  says what is needed in its tooltip, in the idle row's words.
- **R4. Queue: slots you can count.** The row is the slots, then how many are held of how many the level
  holds (`2 of 2`), then the `Queue a batch` button and the fill button at the row's right end. A slot a
  later level brings keeps its lock, and its tooltip names the level that opens it. No sentence stands
  between the button and the slots.
- **R5. In store: the thing itself.** The row is the material's icon, how many are held, and its name
  (`30 firebrick`). It flashes when a batch is made, as today's line does.
- **R6. Marks: a bar that says what it counts.** The row is the thin bar toward the next mark of use, then
  `60 of 100 batches`; with every mark earned, a tick and the batches made. Its tooltip is today's. The
  bar's fill is what its words say, the batches made of the next mark's count (60 of 100 is six tenths),
  not the way from the last mark to the next, wherever that bar is drawn.
- **R7. It fits, and a still frame costs nothing.** At 1280x720 and at 960x540 the panel shows whole under
  the Works tab's row of tiles without scrolling, for both workshops at every level, with an input short
  and with none. A frame in which nothing changed words nothing and lays nothing out.
- **R8. A time is worded where the tiles word theirs.** The batch's length and its countdown come from
  the one function the row of tiles uses for a countdown, so the tile and the panel under it never show
  two times for one batch, and a later change of that wording reaches both. The panel formats no time
  itself, and this spec's tests ask that function for the words they expect: they pin no digits.

## Interfaces

`WorkshopPanel`'s public members that tests and the Works tab read keep their names where the thing they
name still exists (`queue_button`, `fill_button`, `slots`, `bar`, `mark_bar`, `level_rows`); a label that
is replaced may go, and the pull request lists each test changed for it.

## Acceptance

`tests/acceptance/test_324_a_workshop_you_can_read.gd`, one test for each requirement, R1 and R7 at both
sizes. R2 has an input short and none short. R3 has a batch in hand, an empty queue, and a queue that
cannot be paid for. R3 has also a batch in hand with the next one short: the countdown, the short amount and the button's
tooltip. Tests of 256, 266, 272, 276, 277, 285 and 286 that pin the old lines move with this. For Zak's
playtest: whether the kiln reads at a look.

## Out of scope

The levels at the right. The draughts' panel and the great works' panels. The row of tiles and the tabs.
Any number of the game, any price, any word of a tooltip not named here. How long a batch takes.

## Paths

`game/ui/windows/works/workshop_panel.gd`, `game/ui/windows/works/queue_slots.gd`, new files under
`game/ui/windows/works/`, `game/ui/windows/camp/camp_progress.gd` (only how a mark's bar fills), `game/dev/camp_preview.gd`, `tests/`, `docs/`,
`specs/324-a-workshop-you-can-read/`

## Open questions

None.

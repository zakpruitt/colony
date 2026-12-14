# 215 — The moments: a gain marked, a banner, a coin landing

- **Status:** landed
- **Milestone:** UI pass
- **Depends on:** 203, 207, 208
- **Pull request:** [#216](https://github.com/zakpruitt/colony/pull/216)

## Intent

The marks of a gain were made for the first UI: a control flashes in a white box, swells to 1.3
times its size and throws a ring of twelve boxed sparks, and a banner unrolls like a scroll with
its picture in a heavy frame. On the calm pieces they are the loudest things on screen, and on a
hero's frame the burst covers the frame's own quiet flash for a level. After this spec a gain is
marked by light on the piece itself and a few sparks that rise and go, a banner is a plate of the
frame that arrives as a window does, and gold arriving is felt at the purse. Every one is short,
and none is drawn once it has ended. The direction is
`specs/203-the-pieces-made-calm/direction.md`.

## Requirements

Measures are UI pixels; colours are `UiColours` names. Every moment here keeps today's rule: none
starts for an event that is not recent or while the world catches up, and a catch-up drops what
is running.

- **R1. A burst is light and a few sparks.** `UiMoment.burst` on a control draws, for
  `BURST_SECONDS` (0.4): a 1-pixel outline on the control's rectangle, `gold_hot` for the first
  third, `gold` for the second, `gold_dim` for the last (no white box, no 2-pixel line); and
  `SPARKS` (6) sparks of 2x2 with no dark surround, which start on the control's top edge, evenly
  spaced, rise `SPARK_RISE` (10) with an ease out and take the outline's colour of the moment.
  The control swells to `POP` (1.08) at `POP_PEAK_SECONDS` (0.08) and is back at its size by
  0.2 s. `is_flashing` is true while the outline shows.
- **R2. A level on a hero's frame is the frame's own.** For a level gained the frame shows its
  flash (spec 208's) and `step_level`, and the moment adds its sparks only: no outline over the
  frame's border and no swell (`burst` takes `sparks_only`). Two heroes who gain a level in one
  frame each show theirs.
- **R3. A banner is a plate of the frame.** It is a `UiTheme.FRAME` plate with a 2-pixel `gold`
  line down its left edge inside the border; the picture stands in a 1-pixel `edge` box on
  `mid`, 2 pixels larger than the picture each way; the headline is bold `bone`, the line plain
  `soft`. Sizes, wrapping, shortening, the room it keeps and its place are as now.
- **R4. A banner arrives and leaves as a window does.** It does not unroll: it is drawn
  `UiWindow.RISE` above its place at 0 alpha and reaches its place at full alpha over
  `UiWindow.OPEN_SECONDS`, eased out; after `BANNER_SECONDS`, or a click, it fades over
  `UiWindow.CLOSE_SECONDS` and the next waiting one arrives after it. Its layout does not change
  while it moves (drawn by a canvas transform, as `BossBarView` is). With `UiWindow.eases` off
  it shows and goes at once.
- **R5. Gold arriving is felt at the purse.** When a coin lands (`Hud._on_coin_collected`) the
  purse's coin icon is drawn 1 pixel up and its count in `gold_hot` for `Purse.LAND_SECONDS`
  (0.12), then both are back; a coin landing while that runs starts it again and nothing more. A
  resource's icon does the same for its own count, in `bone` (its count's colour at rest when it
  is `faint`). Nothing for a coin of a stale event, nor in a catch-up.
- **R6. Nothing is drawn after a moment ends.** With no burst running and no banner showing,
  `UiMoment` and the purse draw 0 times in 60 frames; a running burst redraws `UiMoment` only,
  and only on frames where its outline's colour, a spark's whole-pixel place or the swell
  changes. No text is measured and no string built while a burst or a landing runs.
- **R7. Both rooms.** At 960x540 and 1280x720 a banner stands clear of the place plate, the
  goals, the stage list and the boss bar as now, and a burst on the rightmost hero frame keeps
  its sparks inside the room.

## Interfaces

- `UiMoment`: `BURST_SECONDS` 0.4, `POP` 1.08, `POP_PEAK_SECONDS` 0.08, `SPARKS` 6,
  `SPARK_RISE` 10.0 (replacing `SPARK_SPREAD`, `SPARK_SIZE` 2.0), `FLASH_SECONDS` equal to
  `BURST_SECONDS`; `burst(control, event = null, quiet = false, sparks_only = false)`;
  `spark_reach()` answers the rise; `UNROLL_SECONDS` is gone.
- `Purse.LAND_SECONDS` 0.12; `Purse.landed(id: StringName = &"")` (the empty id is gold), called
  where a coin or an icon lands; `Purse.is_landing(id) -> bool`.

## Acceptance

| Requirement | Test |
|---|---|
| R1 | `test_215_the_moments.gd::test_r1_a_burst_is_light_and_sparks` |
| R2 | `test_215_the_moments.gd::test_r2_a_level_is_the_frames_own` |
| R3 | `test_215_the_moments.gd::test_r3_a_banner_is_a_plate` |
| R4 | `test_215_the_moments.gd::test_r4_a_banner_arrives_and_leaves` |
| R5 | `test_215_the_moments.gd::test_r5_gold_is_felt_at_the_purse` |
| R6 | `test_215_the_moments.gd::test_r6_nothing_drawn_after` and a `perf` pair on the save copy, by the lead |
| R7 | `test_215_the_moments.gd::test_r7_both_rooms` |

Each test reads what is drawn (strokes recorded while `UiBar.recording` is on, a label's colour,
the transform last set), is written before its code and seen to fail on its asserts. Older tests
that pin the old burst or the unrolling banner (`test_057`, `test_063`, `test_066`, `test_080`,
`test_178`, `test_207`, `test_208` and any other that reads `UiMoment`'s old constants) change
only in those asserts; none is deleted.

## Out of scope

- Which gains are marked and which are announced, their words and their sounds.
- Speech bubbles, the ticker, numbers and words in the world.
- The buy flash in a hero's window (spec 211) and a shop row's.

## Paths

- `game/ui/ui_moment.gd`, `game/ui/frame/milestones.gd`, `game/ui/frame/purse.gd`,
  `game/hud/hud.gd` (the call where a coin lands, and the count's own bump and its colour going,
  which the purse's landing replaces; nothing else), `game/effects/resource_effects.gd`
  only if a landing's call must move, `game/ui/picture_specimen.gd`
- `tests/acceptance/test_215_the_moments.gd`, and the asserts named under Acceptance
- `docs/style-bible.md` ("The UI in Deepglow"), `docs/wiki/`

## Open questions

None.

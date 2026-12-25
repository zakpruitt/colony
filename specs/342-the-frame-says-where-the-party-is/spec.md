# 342 — The frame says where the party is

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 037, 039, 049, 206
- **Pull request:** [#344](https://github.com/zakpruitt/colony/pull/344)

## Intent

A read of the frame (the parts of the screen always there around the labyrinth) found four places
where it words, or acts on, a state the simulation is not in. A stage clicked during a journey becomes
the target in the area the party is going to, though the list still shows the one it is leaving. The
`Holding` note blames the Hold order when the party is only wary after a defeat. A tooltip says a
wipe comes back "here" on a stage it would not come back to. And the `Reach …` goal shows a full bar
and `in 0:00` for a whole journey. The simulation is right in each; this spec makes the frame say
what it does.

## Requirements

- **R1. A target is not chosen for the wrong area.** While the party is on a journey between areas, a
  click on the stage list and the target's `-` and `+` change nothing, and no row's tooltip says
  `Click to send the party here`. Arriving, the party has the target the journey gave it. They work
  again as it arrives.
- **R2. Holding names its reason.** Under `Holding` the countdown's tooltip speaks of the Hold order
  only when the order is Hold. When the party keeps away because it was beaten, it says what the goal
  row says of that (`Goals.wary_hint()`). In neither does one sentence repeat the one before it
  (`Orders (O) sends it in. Orders (O) to go in.`).
- **R3. "Here" is said where it is true.** `This stage is safe: a wipe comes back here.` shows only on
  the stage a wipe would come back to. On another it says `A wipe comes back to stage N.`, with the
  stage the simulation would return the party to. While the party is reviving the note is empty, as
  on a journey, and not `Stable`. With Auto off the note keeps its own sentence (`Safe, and Auto is off…`),
  which names no stage and says no "here".
- **R4. A goal does not count down a push that is not coming.** While the party is on a journey or
  reviving, the `Reach …` goal shows neither `in 0:00` nor a full bar: it reads as it does when
  nothing is counting.
- **R5. The place's words are made when they change.** `Hud._place_changed` does not watch the tick
  (`docs/guides/performance.md` forbids it): it watches what the words use, and the line's fill moves
  apart from them. In 18,000 frames of play the words were remade 6,749 times; the pull request gives
  the count after. Nothing on screen changes by this.
- **R6. Nothing nothing reads, and comments that are so.** `HeroFrameView.gold`, written for every
  hero every frame and never read, goes with its write. `HeroWindows.frame_tip` loses the hero it takes
  and ignores, with its caller in `hero_frame_view.gd` and the tests that call it (129, 136 to 139). The comments that say the shop hides the stage
  list (it is drawn over it) in `hud.gd`, `stage_list.gd` and `goals.gd`, and the skull's size in
  `stage_list.gd`, are corrected.

## Interfaces

Nothing in `sim/` changes: a target set during a journey still applies at the destination (spec 049),
for whoever sets one.

## Acceptance

`tests/acceptance/test_342_the_frame_says_where_the_party_is.gd`, each on a real `Hud`. R1 sends the
party from one area's stage 7 to another's stage 1, clicks row 9 and presses `+` on the way, and
asserts the target on arrival is 1 and that both work after. R2 loses to a guardian on Challenge, sets
the target past it and reads the tooltip; then the same under a real Hold order. R3 reads the tooltip
on the safe stage and three below it and compares the stage named with where a wipe puts the party,
and reads the note while reviving. R4 reads the goal's words and bar through a journey and a revival.
R5 counts rewordings over a fixed run of frames against a bound. The tests of 037, 039, 049 and 206
change only where they pin words this spec corrects; the pull request lists each.

## Out of scope

Showing the destination's stages during a journey. Two Journal lines for one event (`Goal: reached …`
beside `Reached …, the furthest yet`): spec 037 asks for the line, so it is Zak's. Looking at the
goals only when the game has stepped.

## Paths

`game/hud/hud.gd`, `game/hud/hud_frame.gd`, `game/hud/goals.gd`, `game/hud/depth_ladder.gd`,
`game/ui/frame/stage_list.gd`, `game/ui/frame/countdown.gd`, `game/ui/frame/hero_frame_view.gd`,
`game/ui/windows/hero_windows.gd` (only `frame_tip`),
`tests/`, `docs/`, `specs/342-the-frame-says-where-the-party-is/`

## Open questions

None.

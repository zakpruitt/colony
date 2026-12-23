# 301 — The boss bar tells the fight

- **Status:** landed, provisional
- **Milestone:** Combat feel
- **Depends on:** 024, 061, 209, 215
- **Pull request:** [#299](https://github.com/zakpruitt/colony/pull/299)

## Intent

The expedition ends a fight after `Expedition.BATTLE_LIMIT_SECONDS` (90 seconds of game time, 900 ticks,
60 real seconds) with the party chased home, and against
a guardian that is the rule that decides most fights: the party lives, and runs out of time. Nothing on
screen says so. A player watches the Slime King's bar go down, the fight stop, and "Chased home". After
this the boss bar shows the time the fight has left and, on the health bar itself, where the guardian's
health has to be by now for it to fall in time, so one look says whether the party is ahead or behind. It
changes only what is drawn.

## Requirements

Seconds shown to the player are real seconds (`GamePace.real`), as the goals' countdowns are. **The limit**
below is `Combatant.seconds_to_ticks(Expedition.BATTLE_LIMIT_SECONDS)` ticks into the fight, not
`Battle.MAX_TICKS`, which no fight reaches.

- **R1. The time left is on the plate.** Under the health bar a line 2 UI pixels tall, as wide as the
  bar, is full as the fight begins and empties to nothing at the limit, from right to left, moving a
  whole UI pixel at a time. It is `faint` while more than a quarter of the time is left, `gold` for the
  last quarter, and in the last tenth it blinks as a hero's low health does. The plate grows by no more
  than 4 UI pixels for it and keeps its place.
- **R2. The pace is on the bar.** A notch one UI pixel wide stands across the health bar where the
  guardian's health would be if it fell evenly from full at the start to nothing at the limit. It moves
  left as the time goes. Health left of the notch means ahead; the notch is `faint` then. While the
  guardian's health is right of the notch (behind), the notch is `gold` and the part of the bar between
  the notch and the health's end is drawn in the light's dim colour, so the shortfall is seen as a length.
  For the first tenth of the fight no notch shows: the party is still walking in.
- **R3. The number says it too.** The plate's tooltip, under the line it has, says the time left in
  seconds and one of two plain lines, e.g. "On pace to win with 12 s to spare" or "Too slow: at this
  rate it lives with 23% left", worked out from the health lost so far over the time gone. In the first
  tenth of the fight it says only the time.
- **R4. The end is marked.** When the fight ends because the time ran out (the finished fight reached the
  limit with the guardian alive), the time line flashes white once (`BossBarView.FLASH_SECONDS`) before
  the plate fades. When the guardian dies, or the party is wiped sooner, the line simply stops where it
  is and fades with the plate. After a fight the party did not win, the bar, its number, the notch and
  the stretch stay at the last health seen in the fight while the plate fades: the guardian healing to
  full is not shown, so the shortfall is what the player sees last. This is the one change to what the
  plate showed before.
- **R5. Still cheap, still exact.** The plate is drawn again only when a pixel of what it paints
  changes (the line moves about once every quarter second at its widest); it moves only in `advance`;
  after a stall it shows the present at once; everything it showed before this spec (name, numbers, bar,
  trail, flash, glint, arrival and leaving) is unchanged.
- **R6. The wiki says so.** `docs/wiki/combat.html` and `docs/wiki/monsters.html` ("Guardians in a
  fight") say what the line and the notch mean, with a retaken picture where one shows the boss bar.

## Interfaces

```gdscript
# game/ui/frame/boss_bar_view.gd
## The share of the fight's time left, 1 at its start and 0 at the limit; 0 with no fight.
func time_left_share() -> float
## The share of its health the guardian would have now on an even pace; 1 with no fight.
func pace_share() -> float
```

The next spec draws a guardian's wind-up on this plate and reads these. The colours are `UiColours`
names; a new one is added there only if none fits.

## Acceptance

`tests/acceptance/test_301_the_boss_bar_tells_the_fight.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_time_left_is_on_the_plate` | the line's width at the start, half way and the end; its colour past three quarters; the blink in the last tenth; the plate's height |
| R2 | `test_r2_the_pace_is_on_the_bar` | the notch's place at three times; a guardian ahead: faint, no dim stretch; behind: gold and the stretch's ends; none in the first tenth |
| R3 | `test_r3_the_number_says_it_too` | the tooltip's lines for a fight ahead, one behind and one just begun, with the numbers worked out in the test |
| R4 | `test_r4_the_end_is_marked` | a fight run to the limit: the flash, and the bar held at the last health; a guardian killed and an earlier wipe: no flash |
| R5 | `test_r5_still_cheap_still_exact` | draws counted over a still second of a fight; a stall then one advance shows the present; the older tests of the bar pass unedited but for the plate's height, the tooltip's first line and R4's last health |
| R6 | reviewer | The pages read true |

For Zak's playtest: whether the notch is understood without being told, and whether the dim stretch
beside a gold notch reads as "behind" or as damage just taken. The trail of lost health is the same dim:
the lane may give the stretch another `UiColours` name if shots show the two confused, and says so.

## Out of scope

- Any rule: the time limit, who wins when it runs out, what a defeat costs.
- The time left in an ordinary fight, on the place plate or anywhere but the boss bar.
- What the defeat note, the journal or the goals say after a fight that ran out of time.
- A guardian's abilities or wind-ups on the plate: the next spec's.

## Paths

- `game/ui/frame/boss_bar_view.gd`, and a new small class beside it if it nears its cap
- `game/ui/ui_colours.gd` only for a name R1 or R2 needs and nothing has
- `tests/acceptance/test_301_the_boss_bar_tells_the_fight.gd` (new); `test_024_guardian_fights.gd`,
  `test_061_the_frame_of_the_screen.gd`, `frame_061_test_base.gd`, `test_080_frame_pieces.gd`,
  `test_178_the_frame_of_the_screen_in_deepglow.gd`, `test_209_the_frames_middle.gd` and
  `test_215_the_moments.gd` where one pins the plate's height, its draw calls or what stands under it
  (`test_061` may check the tooltip's first line in place of the whole of it)
- `docs/wiki/combat.html`, `docs/wiki/monsters.html` and their media, `docs/architecture.md`,
  `docs/guides/ui.md`, `docs/style-bible.md` (the boss bar's lines)

Not `game/hud/hud.gd` or `game/hud/hud_frame.gd`: spec 263 is changing them. If the plate's new height
cannot be placed without them, stop and say so.

## Open questions

None.

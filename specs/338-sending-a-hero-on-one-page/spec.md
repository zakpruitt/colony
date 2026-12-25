# 338 — Sending a hero, on one page

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 254, 267, 329
- **Pull request:** [#342](https://github.com/zakpruitt/colony/pull/342)

## Intent

Pressing `Send` on a hero at Camp opens a panel under the Heroes tab's list. In the small room the
party scrolls away above it and the bench is cut. A sentence under the area buttons says what a star
on one of them already marks. A day trip and a long trip both read `finds 1 in 2`, where the data says
50% and 65%. And now that a time is written with its units, the camp's scene writes `10 h 59 min`
under each pennant, one staggered over the next, belonging to nobody. This spec makes sending a hero
one page that fits, and takes the loose times off the scene.

## Requirements

- **R1. The bench and the panel fit the page.** While the sending panel is open, the Heroes tab shows
  the `At Camp` group and the panel, and not the `Going down` group; the group is back when the panel
  closes, however it closes, and the panel closes when its hero is sent by any way (the round's
  `Send again` too). With four heroes at Camp, at 1280x720 and at 960x540, no card and no row
  of the panel is cut and the page does not scroll. A lane that cannot make it fit at 960x540 stops
  and reports the pixels it is short by.
- **R2. The knack is its star.** The line `The Witch Doctor has a knack for the Old Crypt: a quarter
  more.` leaves the panel. The star on that area's button stays, and the button's tooltip says the
  sentence. The panel opens on the hero's knack area when the hero can be sent there, and as today
  otherwise.
- **R3. A chance says its number.** A trip's chance of a find is written as the whole percent the rule
  holds: `a find: 33%`. Two trips with different chances never read the same.
- **R4. No loose times under the fire.** The scene writes no time under a pennant. The pennant keeps
  its bar; its tooltip and the hero's card say the time left. A figure's name and a sack's haul under
  them stay as they are.
- **R5. Nothing else moves.** The tests of 254 and 267, and any other that pins a word this spec
  removes, change only there; the pull request lists each.

## Interfaces

Nothing in `sim/` changes. `TripTale.chance_text(chance: float) -> String` keeps its shape and returns
the percent's words; `TripTale.knack_text` stays for the tooltip.

## Acceptance

`tests/acceptance/test_338_sending_a_hero_on_one_page.gd`. R1 opens the panel with four heroes at Camp
in both rooms and asserts the `Going down` group is not shown, the page has nothing to scroll and every
card and panel row lies inside it; then closes the panel each way it can close and asserts the group is
back. R2 asserts the panel holds no knack line, the starred button's tooltip holds the sentence, and
the panel opens on the knack's area (and not on a closed one). R3 reads every trip in `data/` and
asserts its row holds its percent and that no two different chances share words. R4 asserts no label
under a pennant holds a time and the pennant's tooltip does. The pull request shows the page at both
sizes, panel open and closed.

## Out of scope

A trip's length, haul or chance (rules). Trips drawn as cards. The party's own rows.

## Paths

`game/ui/windows/roster_tab.gd`, `game/ui/windows/camp/trip_panel.gd`,
`game/ui/windows/camp/trip_tale.gd`, `game/ui/windows/camp/camp_scene.gd`,
`game/ui/windows/camp/camp_mark.gd`, `game/ui/windows/camp/camp_bars.gd` (its class comment, which
names the time a seat no longer says), `tests/`, `docs/`, `specs/338-sending-a-hero-on-one-page/`

## Open questions

None.

# 232 — A Looks page: try it on, buy it, wear it

- **Status:** landed
- **Milestone:** Economy pass (cosmetics)
- **Depends on:** 230, 231, 219, 220
- **Pull request:** [#227](https://github.com/zakpruitt/colony/pull/227)

## Intent

The colony can own and wear cosmetics (230) and a colourway shows on its hero (231), but nothing
on screen sells one. This spec gives each hero's window a third page, Looks: the hero standing
large, the cosmetics that fit it listed by kind with their prices, a look tried on before it is
bought, and one deliberate step to spend what is the game's largest price. It is where gold goes
when nothing else is left to buy, so it must make a look worth wanting: seen on the hero, in
motion, before the gold is gone.

## Requirements

- **R1. A third page.** A hero's window has three tabs, `Hero`, `Talents`, `Looks`
  (`HeroWindow.Page.LOOKS`), chosen and cycled as the two are; the window opens on the page it
  last showed, as now. The Looks tab's tip says what the page is for. It is never marked (no
  point waits there).
- **R2. The hero, large.** The page's left side shows the window's hero as it stands in the world
  (figure, ribbon, idle extras, its moving material laid on the figure's own pixels), at three UI
  pixels to a pixel of its sheet, facing right, breathing, in what it wears. It is drawn while the page is seen
  and costs nothing while it is not.
- **R3. The cosmetics that fit.** The right side lists every cosmetic that fits the hero's class
  (`Wardrobe.fits`), under a small heading for each kind that has any (`Colourways` today; a kind
  with none shows no heading), in `Content.cosmetic_ids()` order. A row shows a swatch (for a
  colourway, its three colours), the name, and its state: its price (gold when the party holds it,
  dim when not) for one not owned; `Owned` for one owned and not worn; `Worn` for the one worn.
  The row's tip is the cosmetic's description and what a click does. The list scrolls when it is
  taller than the page, as the Talents page does.
- **R4. Trying on.** Pointing at a row shows that cosmetic on the
  large figure, owned or not, and the page says `Trying on: <name>` under the figure; leaving it
  shows what is worn. Trying on changes nothing in the simulation and nothing in the world.
- **R5. Wearing and taking off.** A click on an owned row wears it (`wardrobe.wear`); a click on
  the worn row takes it off (`wardrobe.take_off`). The hero in the world and its portraits change
  as 231 has them.
- **R6. Buying takes two steps.** A click on a row not owned that the party can pay for arms it:
  the row reads `Buy for 300,000?` in gold for 3 seconds, and a second click in that time buys it
  and wears it at once (`wardrobe.buy`, then `wear`); anything else (the time, a click elsewhere,
  another row, the page or window closing) disarms it. A row the party cannot pay for does nothing
  but say what is missing (`Needs 120,000 more gold`). A buy is felt as any gain is (the moment's
  outline and sparks on the row, the gold leaving the purse), only for a buy this window made.
- **R7. Still when still.** The page words and lays out on a change (a buy, a wear, the gold
  crossing a price, another hero shown), never by the frame; closed or on another page it does
  nothing in `advance`. The page open costs one breathing figure and no more: the lane
  gives the figure's own milliseconds a frame from `python tools/dev.py perf
  --save=.shots/zak13.save` (its `_process` and its cloth's, 0.1 ms at most), and with the window
  on another page or closed the run is as `dev`'s.
- **R8. Seen.** The showcase gains a moment, `looks`, that opens a hero's Looks page, tries a
  colourway on, buys it and wears it. The lane shoots the page at 1280x720 and
  `--ui-room=960x540`, at rest, trying on, armed and worn, looks at each (nothing cut off or
  overlapping at the small room, with three hero windows open too) and says what it saw. The wiki's
  heroes page describes the page with one picture; the help's text for the hero window names it.

## Interfaces

```gdscript
# game/ui/windows/hero_window.gd
enum Page { HERO, TALENTS, LOOKS }
# game/ui/windows/hero_looks_page.gd: the page, a Control the window lays out as it does the others
class_name HeroLooksPage
# its words in a class of its own that builds no node, as HeroReadout is
```

`hero_window.gd` is held to 650 lines and 13 public methods (`tools/tests/test_197_…py`): the page
and its words are classes of their own. The large figure is a `CharacterSprite` the page owns,
given its colourway through `CharacterSprite.look.colourway` and scaled with
`HeroMaterial.scale_to`; it is not one of the world's and `World.cast` does not know it.

## Acceptance

`tests/acceptance/test_232_a_looks_page.gd`, a test a requirement (`test_r1_…` to `test_r7_…`),
each seen to fail first, driven by real clicks, keys and pointer moves on a `MainFixture`: R3 with
each state's words and colour and a class with no hero yet recruited left out; R4 by the figure's
`look.colourway` while pointed and after, with the world's sprite and `Wardrobe` unchanged; R6 by
the armed words, a buy on the second click (gold down by the price, worn), and each way of
disarming, and the poor row's words; R7 by counting the page's layouts and wordings over 120 still
frames (none) and with the page closed. R8 is the lane's shots, opened by the lead.

## Out of scope

- Prices (237), hats, effects, skins and ability skins (their specs add their kinds' rows and
  swatches; this page lists whatever `data/cosmetics/` holds).
- A shop for all heroes at once, a wishlist, sorting or search.
- Any change to the Hero and Talents pages.

## Paths

- `sim/party/wardrobe.gd` (`can_buy(id) -> bool` and `short_by(id) -> int`, which the page asks
  in place of comparing gold with a price itself) and its unit test
- `game/ui/windows/hero_window.gd`, `hero_windows.gd`, `hero_looks_page.gd` and its words class
- `game/ui/key_book.gd` and `tests/acceptance/test_030_help_and_hints.gd` only if a key is added
  (none is asked for), `game/ui/windows/help_panel.gd` (the hero window's line)
- `game/dev/showcase.gd`, `game/dev/showcase_moments.gd`
- `tests/acceptance/test_232_a_looks_page.gd`, `tests/support/`
- Existing tests that count or name the hero window's tabs or pages (seventeen files name
  `TAB_NAMES`, `tab_buttons` or `Page.size()`; `hero_windows_test_base.gd`, `test_034`, `test_060`,
  `test_211`, `test_219` among them) and `tools/tests/test_197_room_in_the_two_fullest_windows.py`,
  changed only to hold the third page and named in the pull request
- `tools/godot/wiki_scene.gd`, `tools/wiki_media.py` (the page's picture), `tools/godot/perf_steps.gd`
  if a copy breaks
- `docs/style-bible.md` ("The windows"), `docs/architecture.md`, `docs/wiki/`

## Open questions

None.

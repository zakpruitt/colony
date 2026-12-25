# 318 — One row to find your way

- **Status:** landed, provisional
- **Milestone:** The Camp, plain to read
- **Depends on:** 276, 278, 283, 284, 285, 286, 287
- **Pull request:** [#325](https://github.com/zakpruitt/colony/pull/325)

## Intent

Zak, on the Camp: "we can make it much more intuitive with progress bars, icons, etc. and make the camp less
packed up top or have very clear sections". Between the scene and a tab's rows there are two rows of boxes
today: the strip of tiles and the tabs. They name the same places twice, and the tiles that choose a work
stand over the tabs rather than in the Works tab. This spec leaves one row to find your way by (the tabs,
each with a picture), and puts the works' tiles where they belong, as the Works tab's own row.

## Requirements

- **R1. Tabs with pictures.** Each of the six tabs shows a 16x16 picture before its name, one picture a tab,
  drawn in Deepglow as the button bar's window icons are. The tab showing is lit and the tags stand as they
  do today. At 1280x720 and at 960x540 the six tabs and the round's button share one row, no word clipped and
  nothing overlapping.
- **R2. Nothing between the scene and the tabs.** No strip stands under the scene. The round's button
  (`Collect all`, `Send again`) stands at the right end of the tab row on every tab, coming with the first
  thing it could collect and worded, lit and tipped as it is today. Every tab but Works gains the strip's
  height for its rows.
- **R3. The works' tiles are the Works tab's own row.** Over the chosen work's panel the Works tab has one
  row of tiles: one for each workshop (a closed one too, faint, its value `Closed`), one for the draughts
  once they can be poured or seen today, and one for each great work the tab can show today, each great work
  its own tile. Nothing is revealed earlier than today. A tile shows its work's 16x16 picture, its name, its
  value and its bar; it is gold while its work waits and lit while its panel shows. A click shows that
  work's panel and brings the work into view in the scene. No panel's heading names another work: the row
  does, in a new game and a late one alike.
- **R4. Gathering and the board are told by their tabs.** The window has no Gathering tile and no Board
  tile. The frame's watch keeps both, and a click on any tile of the watch opens what it opens today.
- **R5. One count of what waits.** A work's tile is gold exactly when the Works tab's tag counts that work,
  for every work and every state (a workshop that can be built for what is held, a batch to collect, a
  draught that can be poured, a stage that can be built). The Camp button's tag is the sum of the six tabs'
  tags. The wiki's Camp page says where a tag shows: on every tab but the one showing.
- **R6. A tile's words never meet.** A countdown on a tile is hours and minutes (`0:49`), rounded up to the
  minute, so a last minute reads `0:01` and never words. For every tile of the Works row and of the frame's
  watch, in every state including the last minute, the name and the value share no pixel.
- **R7. Still frames cost nothing.** With the Camp open and nothing changing, a frame words no tile and no
  tab and lays nothing out, on the Works tab and off it.

## Interfaces

- `ShopWindow.strip` stays a `CampStrip` with its `picked(tile_id: StringName)` signal: `game/hud/` emits it
  for the frame's watch. Emitting it with a workshop's id, `CampStrip.DRAUGHT`, a great work's id,
  `CampStrip.GATHERING` or `CampStrip.BOARD` opens what it opens today. Those constants keep their names and
  values (`game/hud/away_story.gd` and `CampWatch` read them).
- `ShopWindow.show_work(work_id)`, `set_page(page)` and `enum Page` are unchanged.
- `game/ui/windows/shop_window.gd` is 958 lines of a 1000-line cap. It ends shorter than it began: what
  counts what waits (R5) moves to a class of its own (`docs/guides/caps.md`).
- The pictures are one new sheet, `assets/sprites/ui/camp_icons.px`: six tabs and one for each work
  (kiln, apothecary, draughts, beacon, elder tree), named in the Deepglow list.

## Acceptance

`tests/acceptance/test_318_one_row_to_find_your_way.gd`, one test for each requirement, each at 1280x720 and
at 960x540 where it speaks of fitting. R6 walks every tile through every state of its reading. Tests of 270,
272, 276, 278, 280 to 284, 286 and 287 that pin the strip under the scene, the shared great-work tile or a
panel's heading of names move with this; each keeps what it proved wherever that still holds, and the pull
request lists what was removed and why. For Zak's playtest: whether the pictures read, and whether the top
of the Camp feels lighter.

## Out of scope

The inside of any work's panel. The rows of the other five tabs. The scene. The frame's watch, its tiles
and their order. `game/hud/`. Fewer or renamed tabs. Any number of the game.

## Paths

`game/ui/windows/shop_window.gd`, `game/ui/windows/works_tab.gd`, `game/ui/windows/works/`,
`game/ui/windows/camp/camp_tabs.gd`, `game/ui/windows/camp/camp_strip.gd`,
`game/ui/windows/camp/camp_tile.gd`, `game/ui/windows/camp/camp_readings.gd`,
`game/ui/windows/camp/camp_round.gd`, new files under `game/ui/windows/camp/`,
`game/ui/frame/camp_watch.gd`, `game/ui/ui_format.gd`, `game/dev/camp_preview.gd`,
`assets/sprites/ui/camp_icons.*`, `assets/style/deepglow.txt`, `tools/tests/test_121_deepglow_sheets.py`,
`game/art/`, `docs/wiki/sprites/`, `tests/`, `docs/`, `specs/318-one-row-to-find-your-way/`

## Open questions

None.

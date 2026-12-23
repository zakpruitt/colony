# 286 — One way to each work

- **Status:** landed, provisional
- **Milestone:** Camp, third round
- **Depends on:** 256, 266, 276, 283, 284, 285
- **Pull request:** [#287](https://github.com/zakpruitt/colony/pull/287)

## Intent

Zak, on the Camp: "keep refining make it clean and intuitive to use", and yes to trying the Works tab without
its second row of buttons. That row names the works a second time, right under tiles that name them already,
lit and gold in the same places. The tiles should be the way to a work, and the room goes to the work itself.

## Requirements

- **R1. No second row.** The Works tab is the chosen work's panel and nothing over it. A tile of the strip opens
  its work and brings it into view, as it did. The tab still opens on the first work that waits, else the one
  it last showed, else the first open workshop.
- **R2. A heading names what has no tile of its own.** The great works share a tile: with both seen, the
  heading of either's panel names both, the one showing underlined, and a click on the other shows it and brings
  it into view. A closed workshop has no tile: while any is closed, a workshop's heading names every workshop,
  a closed one faint. Otherwise a heading is one name, as before. The one not showing carries a gold tag with 1
  while it waits.
- **R3. The strip says where you are.** The great works' tile is lit on the panel of any great work,
  whichever it speaks of.
- **R4. The room is used.** At the smallest room no panel scrolls, and the pictures of a work show from the
  first height that holds them.
- **R5. Still frames cost nothing.** A still frame words and lays out nothing of this.

## Out of scope

Fewer tabs. The strip's own tiles and order. Any number of the game.

## Acceptance

`tests/acceptance/test_286_one_way_to_each_work.gd`, one test for each requirement. Tests of 266, 270, 272, 281 and 284 that
pin the row are moved with it.

## Paths

`game/ui/windows/works_tab.gd`, `game/ui/windows/works/`, `game/ui/windows/shop_window.gd`,
`game/ui/windows/camp/camp_strip.gd`, `tests/`, `docs/`, `specs/286-one-way-to-each-work/`, `specs/README.md`

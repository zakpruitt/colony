# 277 — The Camp's panels, a polish pass

- **Status:** landed, provisional
- **Milestone:** Camp, second round
- **Depends on:** 251, 254, 256, 258, 266, 270, 273, 276
- **Pull request:** [#277](https://github.com/zakpruitt/colony/pull/277)

## Intent

Spec 276 made what runs readable at a glance. What stands under the tabs is still mostly rows of text, and in
the large room some tabs leave a third of the window empty. This pass makes each panel worth opening: what it
is, how far it is and what to press next are seen before they are read. View only.

## Requirements

- **R1. The Beacon is a climb.** Its stages read as one track of four, the built ones lit, the next one filling
  with the firebrick held, the later ones dim; what each gives stays in words.
- **R2. A queue that reads.** The workshop's slots (`QueueSlots`) are large enough to tell in hand, waiting,
  empty and still to come apart without a tooltip, in both rooms.
- **R3. The large room is used.** At 1280x720 the Works panels spread over the height they have, with larger
  pictures or bars and not larger text; at 960x540 every panel still fits whole with no new scroll bar.
- **R4. Gold is a gain.** On every tab a button is gold only where pressing it buys, claims or makes something now
  (a price that can be paid, Collect, Hand in, Queue); a choice that is always there (Swap, Send, Take along, Take
  down) is plain; what is short of something is quiet, and what is finished has a tick.
- **R5. Cards with a face.** Heroes', Pets' and Board cards share spacing, bar height and the place of their
  button.
- **R6. Still.** A frame in which nothing changed words nothing and redraws nothing on these panels.

## Interfaces

None new for the simulation. A new job goes in a small class of its own under `game/ui/windows/`.

## Acceptance

`tests/acceptance/test_277_the_camps_panels.gd`, one test a requirement (`test_r1_…` to `test_r6_…`), at both
rooms where the requirement names them.

## Out of scope

The scene, the strip and the rank (`game/ui/windows/camp/`), `shop_window.gd`, `game/hud/`, `sim/`, `data/`,
the save, new sprites, any price or number.

## Paths

- `game/ui/windows/works/`, `game/ui/windows/board/`, `game/ui/windows/works_tab.gd`,
  `game/ui/windows/board_tab.gd`, `game/ui/windows/roster_tab.gd`, `game/ui/windows/roster_card.gd`,
  `game/ui/windows/pets_tab.gd`, `game/ui/windows/pet_row.gd`, `game/ui/windows/shop_row.gd`
- `tests/acceptance/test_277_the_camps_panels.gd`, and an older test that pins a layout this spec replaces
- `game/ui/windows/camp/camp_progress.gd` (a bar filled before it is laid out)
- `docs/wiki/camp.html`, `docs/guides/ui.md`

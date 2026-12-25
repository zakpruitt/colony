# 347 — A great work priced as a price

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 324, 339, 340
- **Pull request:** [#348](https://github.com/zakpruitt/colony/pull/348)

## Intent

One tile away from the draughts, whose buttons show a tonic's picture and `12`, the Beacon and the
Elder Tree still write `300 firebrick` and `12 tonics`. The Beacon then says how short the store is
four times: the tile's `30 / 300`, the track's bar, the button, and `Have 30 of 300 firebrick. 27 more
batches.` The kiln's recipe says a shortage a third way, `150 (have 3)`, where a price says `3/150`.
And a workshop not yet built asks 25,000 gold to make a thing the player has never seen, with nothing
on the page saying what firebrick is for.

## Requirements

- **R1. A stage's price is drawn as a draught's.** A great work's stage button shows its material's
  picture and the number, short of it as a price's part is short (`30/300`), by the code the
  draughts' button draws its price with: one button class for a price in a material, used by both.
  A later stage shows the same picture and number, faint, with no button. The picture is drawn at
  the size a workshop's `Makes` row draws it, as a request's pay is, on the draughts' buttons too: a
  firebrick at half that size is an orange dash. A stage's button has a tooltip that names what it
  asks in words (`300 firebrick, from the kiln`), as a draught's button names its price.
- **R2. The line under the stages says only what nothing else does.** While the store is short it
  reads `27 more batches.` (`1 more batch.`); `Have 30 of 300 firebrick.` is gone. Once the stage can
  be paid for it is empty, as today.
- **R3. A recipe short of an ingredient says so as a price does.** In a workshop's `Makes` row an
  ingredient the party is short of reads `3/150`; `(have 3)` is gone.
- **R4. A workshop not yet built says what its product is for.** Under its `Makes` row an unbuilt
  workshop's panel has one more named row, `For`: the kiln's reads `the Beacon`, the apothecary's
  `draughts and the Elder Tree`. The words are put together from content (each great work that asks
  for the material, by its name, and `draughts` when draughts are poured from it); no sentence is
  typed per workshop. A built workshop's panel does not gain the row.
- **R5. Nothing else moves.** The track, the stage pictures, the tile and what a press does are as
  they are, and nothing is cut at 1280x720 or 960x540. Older tests change only where they pin a word
  this spec removes or list every word of an unbuilt workshop's panel (339's, which gains `For`); the
  pull request lists each.

## Interfaces

Nothing in `sim/` changes. `GreatWorkPanel.stage_price` and `line_text` change their words or go with
their last caller.

## Acceptance

`tests/acceptance/test_347_a_great_work_priced_as_a_price.gd`. R1 builds the Beacon's panel with the
store short and then full: the open stage's button is the draughts' button class, shows the firebrick
picture with `30/300` and then `300`, off then on, and a later stage shows picture and number with no
button. R2 reads the line short by many batches, by one, and not at all. R3 reads the kiln's `Makes`
row with too few embers. R4 reads the `For` row of each unbuilt workshop against the content, and
asserts a built one has none. R5 is the older tests (256, 266, 270, 277, 324, 339, 340 among them).
Screenshots of the Beacon short and payable, the Elder Tree, an unbuilt kiln and a kiln short of an
ingredient, at both sizes, go in the worktree's `.shots/` and the pull request names them.

## Out of scope

The `Marks` row (marks count toward the camp's rank; what they are for is Zak's to decide). The order
of the Works tab's tiles. What any stage or level costs.

## Paths

`game/ui/windows/works/`, `game/ui/windows/works_tab.gd` (`add_tips` handing the tips to a great
work's panel, nothing else), `game/ui/windows/price_part.gd` (only if a material's part needs something
it cannot yet draw), `tests/`, `docs/`, `specs/347-a-great-work-priced-as-a-price/`

## Open questions

None.

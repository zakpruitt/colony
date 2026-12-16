# 247 — Charms worn and seen

- **Status:** landed on dev (2026-12-16)
- **Milestone:** Finds
- **Depends on:** 246
- **Pull request:** [#246](https://github.com/zakpruitt/colony/pull/246)

## Intent

The Hero page's lower half is empty, and it is where a player asks what makes this hero different. The
charms go there: what it wears, and the whole collection, with the ones still to hunt.

## Requirements

- **R1. Thirteen pictures.** One small picture a charm in the Deepglow style, black with one or two
  bright accents in its monster's area's light, each told from the others at 16 pixels.
- **R2. On the Hero page,** under the stats and skills and across the page's whole width, with no
  heading line of its own (the page is full):
  - the one worn: its picture, the word `Charm` in the headings' colour before its name, its name, rank as five pips, and what it does in one line with this rank's
    numbers read from its data; with none worn, `Charm` and `No charm worn`;
  - the collection: a cell for each charm in order. One found shows its picture and rank; the one this
    hero wears is lit; one another hero wears carries that class's colour. One not found is a silhouette.
    The cells stand in a row of their own under the one worn, 24 UI pixels square, in the room the
    page has left there.
  - what it does is a plain sentence a player would say, never a note: `When struck, 20% chance to slow
    the striker by 40% for 3 s`, `Every 5th strike hits 50% harder`.
- **R3. A click wears it.** A found cell clicked has this hero wear it, taking it from whoever did; the
  one it wears clicked takes it off. Both pages of open hero windows follow the frame it changes. A
  benched hero's page works the same.
- **R4. A cell's tooltip** gives the name, rank, what it does now and at the next rank, the finds still
  needed (`2 more to rank 3`) and who wears it. Not found: the area to look in, and once that area is
  open the monster and its odds (`Wraith: 1 in 500`), as a pet's hint does.
- **R5. A find is an event.** A first find heard fresh shows the grand banner with the picture
  (`Ghoul Tooth found!`, `It dropped from a Ghoul. Wear it on the Hero page.`). A new rank shows the
  small banner an upgrade bought does (`Ghoul Tooth, rank 2`). Any other find writes only a journal
  line; each of the three writes its line. Stale finds write the line alone.
  Every line gives a name its right article (`An Ogre dropped an Ogre Knuckle!`), a pet's lines too.
- **R6. Away.** The away report has a gold line for each charm first found or ranked up while closed.
- **R7. Seen at work.** When a worn charm acts in a fight its picture pops over the wearer's head for
  half a second, under the budget and the rules a fight's callouts have, at most once a second for each
  hero. The body makes no move for it and no name is written.
- **R8. It fits and rests.** In both rooms (960x540, 1280x720), with none found and with all at rank 5,
  the page fits its window as `test_211` holds it, and an open, resting page draws nothing.
- **R10. The Tally's name column** is as wide as the widest name it can show, a charm's too.
- **R9. The wiki says it.** A section on charms: the table, pictures, odds, ranks, and how to wear one.

## Interfaces

```gdscript
# game/ui/windows/hero_charms.gd, held by HeroPage as `charms`
class_name HeroCharms
func cell_of(id: StringName) -> CharmCell
static func does_text(def: CharmDef, rank: int) -> String
```

## Acceptance

`tests/acceptance/test_247_charms_worn_and_seen.gd`, one test for each of R1 to R8 and R10, named for it. R3 is a
real click through `ColonyTest`, on a hero going down and a benched one. R5 and R6 have their stale or
empty case, and R6's finds are made by a real `AwayReplay` (a charm's `one_in` set to 1 for the test). R8 reads both rooms.

For Zak's playtest: whether the pop over a head is welcome or noise; whether the pictures read.

## Out of scope

Dragging, sorting, filters, a window or key of its own, a sound of its own, changing 246's numbers.

## Paths

- `game/ui/`, `game/hud/`, `game/save/away_replay.gd`, `game/save/away_report.gd`, `game/effects/`,
  `game/world/`, `game/dev/`
- `assets/sprites/ui/`, `assets/style/deepglow.txt`, `tools/tests/test_121_deepglow_sheets.py`
- `tests/acceptance/test_247_charms_worn_and_seen.gd`, `tests/support/`, and existing tests that pin the
  Hero page's height, the journal's order, the banner's kinds or the showcase's moments, changed only
  that far and named in the pull request
- `tests/acceptance/test_246_charms_in_the_simulation.gd`: only the comment over `RECORDED_HASHES`, which
  says no run finds a charm; some do, and their charms are set aside
- `docs/architecture.md`, `docs/wiki/`, `docs/guides/`

## Open questions

None.

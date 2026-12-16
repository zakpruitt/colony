# 235 — Ability skins

- **Status:** landed
- **Milestone:** Economy pass (cosmetics)
- **Depends on:** 230 to 234
- **Pull request:** [#233](https://github.com/zakpruitt/colony/pull/233)

## Intent

Zak asked for ability skins as Path of Exile has them: the same ability, looking different. In
Deepglow an ability is drawn by its look in its class's one colour, so the first and cheapest
real skin is that ability alone in another colour: a Knight in orange whose Cinder Cleave burns
blue. This spec makes the `ABILITY_SKIN` kind real that way (the wardrobe has kept its slot since
230), with one skin for each class's first ability, and makes the Looks list scroll, since a
fourth kind no longer fits the page.

## Requirements

- **R1. An ability skin is a tone for one ability.** A `CosmeticDef` of kind `ABILITY_SKIN` names
  its `hero_class` and its `ability`; its colours are three lines in the Deepglow list named for
  its id (`<id>`, `<id>_hot`, `<id>_dim`, made as a colourway's are). `validate()` refuses one
  whose ability its class does not have; a test fails one in `data/` whose three lines are
  missing.
- **R2. Eight skins.** One for each class's first ability (the first in its class's order), each
  a colour far from the class's own and from both its colourways (the lane picks and looks),
  400,000 gold each, ordered after the effects. Their ids and names are the lane's, checked
  against the banned old ids (`OLD_IDS` in test_129, 136 to 139, 140) before anything is built.
- **R3. The ability wears it.** With a skin worn on an ability, everything that ability's look
  draws (its shapes, sparks, floor marks, bolts it throws, the kit of its hits and their numbers,
  its callout's name) takes the skin's tone in place of the hero's, and nothing else of the hero
  does: its other abilities, its plain attacks and its figure keep the colourway's or the class's.
  Put on and taken off at once, mid-fight too (a shape already showing may finish in the colour
  it began in).
- **R4. Kept, not looked up.** A look's tone is kept and replaced only when `HeroLooks.changed`
  names its class (as `DrawerCanvas.tone()` is since 231): no lookup, string or allocation per
  draw call, per event or per frame for a skin. `python tools/dev.py perf
  --save=.shots/zak13.save` with skins worn on the party's first abilities is within noise of a
  run without, in the effects and each class drawer's `_draw`; both runs' numbers in the pull
  request.
- **R5. The Looks page lists them, and scrolls.** An `Abilities` heading after `Effects`; a row
  names the skin and its ability (`Frostfire: Cinder Cleave`), its swatch the three colours.
  Pointing at a row tries it on: the large figure plays that ability's cast pose once and the
  page shows the ability's icon in the skin's colours beside the words `Trying on: …`; nothing in
  the world changes. The list of rows scrolls inside the page when taller than it (wheel, and a
  slim bar as the Talents page has), the figure staying put; the rows go back to 22 px with 6 px
  under a heading; the hero window is no taller than it is today, at both rooms.
- **R6. Old saves load.** Nothing in the save changes.
- **R7. Seen and written down.** The showcase gains a moment, `ability_skins` (code in a class of
  its own), with two heroes casting skinned first abilities beside their unskinned others. The
  lane shoots each of the eight skinned abilities at its height beside the same ability unskinned
  (enlarged), and the Looks page scrolled to its top and bottom at both rooms; looks; says what it
  saw. The wiki's heroes page lists the skins with one picture; the style bible says what an
  ability skin may change.

## Interfaces

```gdscript
# game/art/hero_looks.gd
func ability_tone(class_id: StringName, ability_id: StringName) -> DeepglowTone  # the skin's, else tone_of
# game/effects/classes/ability_look.gd: a look asks its own tone(), which keeps ability_tone
```

`ClassDrawer` and each class's drawer are at their caps (17 and 12 public methods): the keeping
goes on `AbilityLook` or `DrawerCanvas`.

## Acceptance

`tests/acceptance/test_235_ability_skins.gd`, a test a requirement (`test_r1_…` to `test_r5_…`),
each written first and seen to fail: R3 for every one of the eight by what its look paints (every
colour it records is one of the skin's three or white or black, where unskinned they are the
hero's), with another ability of the same hero and its plain attack unchanged, its bolt, hit kit
and callout checked where it has them, and through wearing, a colourway change under it and
taking off; R4 by counting tones made and lookups over a fight of 300 frames after the first
(none); R5 by the rows, the try-on (the figure's pose played, the world unchanged), the scroll by
real wheel events with the figure's place fixed, and the window's height at both rooms.

## Out of scope

- A skin that changes an ability's shapes, sound or motion; skins for abilities past each class's
  first; effects (Prism, Neon) reaching abilities; prices (237).

## Paths

- `assets/style/deepglow.txt`, `tools/tests/test_121_deepglow_sheets.py` (it pins the list's lines)
- `sim/defs/cosmetic_def.gd` (validation), `data/cosmetics/`
- `game/art/hero_looks.gd`, `game/effects/classes/` (`ability_look.gd`, `drawer_canvas.gd`,
  `class_drawer.gd`, `drawer_effects.gd` and a look only where it paints with a colour it did not
  ask its own tone for), `game/effects/hit_colours.gd`, `game/world/bolts.gd`, the callout's file
- `game/ui/windows/hero_looks_page.gd`, `hero_looks_words.gd`, `hero_window.gd` only for the
  page's room
- `game/dev/showcase.gd` and a class of its own for the moment, `tools/godot/wiki_scene.gd`,
  `tools/wiki_media.py`
- `tests/acceptance/test_235_ability_skins.gd`, `tests/support/`, and existing tests that count
  the cosmetics, the Looks page's rows, row height or headings, or the showcase's moments
  (`test_018` after a new moment), changed only that far and named in the pull request
- `docs/style-bible.md`, `docs/architecture.md`, `docs/wiki/`

## Open questions

None.

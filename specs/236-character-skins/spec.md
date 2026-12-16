# 236 — Character skins

- **Status:** landed
- **Milestone:** Economy pass (cosmetics)
- **Depends on:** 230 to 235
- **Pull request:** [#235](https://github.com/zakpruitt/colony/pull/235)

## Intent

The last kind in the wardrobe: a skin is another figure for a class, the same hero drawn anew.
Zak draws the characters, so this spec builds the system and proves it with two placeholder
skins made by reworking the head and weapon of two existing sheets, not new designs: when Zak
draws a real skin it is one `.px` file and one row of data. A skin keeps the class's rig (parts,
pivots, crown, eyes), so every pose, hat, colourway, effect and ability look works on it
unchanged.

## Requirements

- **R1. A skin is a sheet with the class's rig.** `assets/sprites/cosmetics/skins/<id>.px`, baked
  like a hero's. The art lint holds a skin sheet to its class's sheet: the same canvas, parts in
  the same order, the same pivot, part pivots and crown, eyes listed where the class lists them,
  the class's Deepglow tone and no other. A `CosmeticDef` of kind `SKIN` names its `hero_class`,
  finds its sheet by its id, and `validate()` refuses one whose sheet is missing.
- **R2. Two skins.** One for the Knight and one for the Mage (ids and names the lane's, checked
  against the banned old ids first), each the class's own sheet with its head and weapon parts
  redrawn so the outline differs at the world's size (a different helm and blade; a different
  hat and staff), the body kept. 1,000,000 gold each, ordered after the ability skins.
- **R3. Worn everywhere the hero is.** A hero wearing a skin is drawn from the skin's sheet in
  the world (figure, rim, glow, fall and rise), on the Looks figure, and in every portrait (cut
  by the same rule from the skin's sheet); its reach, hulls and body box are the skin's
  (`SpriteBounds`, `SheetHulls`, measured ahead as a new sheet is, never in a fight's first
  frame); its colourway, hat, effect and ability skins apply to it as to the class's own sheet.
  Put on and taken off at once with no node rebuilt but what a sheet change needs; the moves,
  ribbon, idle extras and ability looks are the class's, unchanged.
- **R4. One answer for "which sheet".** Whoever draws or measures a hero asks one place for its
  sheet (`HeroLooks.sheet_of(class_id)`, the skin's or the class's), kept and replaced on
  `HeroLooks.changed`; the `harness` step fails a hero sheet's path built anywhere else under
  `game/` (the rule tried on a made-up tree in `tools/tests/`).
- **R5. The Looks page lists them.** A `Skins` heading first, above `Colourways`; a row's swatch
  is the skin's head part, small, in the hero's colours. Trying on shows the skin on the large
  figure with whatever else is worn. Buying, wearing and taking off are 232's.
- **R6. Costs nothing still.** A still frame does no more with a skin worn than without (no
  image made, no parameter set, counted over 60 frames); the first time a skin is put on its
  sheet's reach is measured over the following frames as any new sheet's is (`measure_ahead`),
  and no frame of putting it on is over 8 ms in a `perf` run the lane describes.
- **R7. Old saves load.** Nothing in the save changes.
- **R8. Seen and written down.** The showcase's `looks` moment or a new one shows a skin worn in
  a fight. The lane shoots each skin beside its class's own figure (enlarged 4x) at rest, in a
  swing, fallen, with a colourway and with each hat, and its portrait; looks; says what it saw.
  The gallery shows the skins; the wiki's heroes page names them with a picture; the style bible
  says what a skin must keep (the rig) and may change; `docs/standards.md` says how to add one.

## Interfaces

```gdscript
# game/art/hero_looks.gd
func sheet_of(class_id: StringName) -> StringName   # a res:// path to the baked sheet
func skin_of(class_id: StringName) -> StringName
# CharacterSprite.look.skin: StringName, beside colourway, hat and effect
```

`World`, `CharacterSprite`, `HeroWindow` and `ClassDrawer` are at their caps: the work goes in
`SpriteLook`, `HeroLooks` and the Looks page's own classes.

## Acceptance

`tests/acceptance/test_236_character_skins.gd`, a test a requirement (`test_r1_…` to
`test_r6_…`), each written first and seen to fail: R1's lint rules in `tools/tests/` (each refusal
on a made-up sheet); R3 by the textures of the figure's parts, the reach and hull of the skin's
sheet, a portrait's pixels, a hat at the crown and a colourway's colours on the skin, a fall, and
through wearing and taking off mid-fight with the moves still playing; R4's rule on a made-up
tree; R5 by the rows and the try-on; R6 by the counts.

## Out of scope

- Prices (237). A skin with other parts, pivots, moves, ribbon, sounds or ability looks. Skins
  for the other six classes and for monsters. New designs: these two are reworkings.

## Paths

- `assets/sprites/cosmetics/skins/`, `tools/art.py`, `tools/tests/`, `tools/dev.py` (the harness
  rule)
- `sim/defs/cosmetic_def.gd` (validation), `data/cosmetics/`
- `game/art/hero_looks.gd`, `game/entities/sprite_look.gd`, `hero_hat.gd`, `sheet_hulls.gd`,
  `character_sprite.gd` (no new public method), `game/world/sprite_bounds.gd`,
  `game/world/world_cast.gd`, `game/ui/hero_portrait.gd`, `game/art/gallery.gd`, and any file
  under `game/` that today builds a hero sheet's path itself (changed to ask `sheet_of`)
- `game/ui/windows/hero_looks_page.gd`, `hero_looks_words.gd`
- `game/dev/showcase.gd` and a class of its own for a moment, `tools/godot/wiki_scene.gd`,
  `tools/wiki_media.py`
- `tests/acceptance/test_236_character_skins.gd`, `tests/support/`, and existing tests that count
  the cosmetics or the Looks page's rows or headings, or the showcase's moments, changed only that
  far and named in the pull request
- `docs/style-bible.md`, `docs/architecture.md`, `docs/standards.md`, `docs/wiki/`

## Open questions

None.

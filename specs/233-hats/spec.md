# 233 — Hats

- **Status:** landed
- **Milestone:** Economy pass (cosmetics)
- **Depends on:** 230, 231, 232
- **Pull request:** [#229](https://github.com/zakpruitt/colony/pull/229)

## Intent

A colourway changes a hero's colour; a hat changes its outline, which in Deepglow (black figures,
one colour each) is the stronger mark. This spec makes the `HAT` kind real: a hat is a small
sheet pinned to the crown of a hero's head, moving with it, lit in the wearer's own colour, and
any class may wear any hat. Four first hats, placeholders in the heroes' manner, and their rows
on the Looks page.

## Requirements

- **R1. A crown on every head.** Each hero sheet's `.json` gains `"crown": [x, y]`, the pixel of
  its head part a hat's base sits on, written in the `.px` source and baked; the art lint fails a
  hero sheet without one or with one outside its head part's pixels' columns. The eight classes'
  crowns are chosen by eye and seen in the shots.
- **R2. A hat is a sheet.** `assets/sprites/cosmetics/hats/<id>.px`, one part, at most 16x12, its
  `pivot` the middle of its base, drawn in black and in the three lines of a tone named `hat` in
  the Deepglow list (a stand-in the wearer's colours replace); the lint holds a hat sheet to those
  colours and that size. A `CosmeticDef` of kind `HAT` names its sheet by its id, has no
  `hero_class` (any class) and `validate()` refuses one whose sheet is missing.
- **R3. Four hats.** `wide_brim` (Wide Brim), `crown` (Little Crown), `horned_helm` (Horned Helm),
  `mushroom_cap` (Mushroom Cap), 150,000 gold each, ordered after the colourways. Each reads as
  what it is at the world's size on every class (the lane looks, and moves a crown or redraws a
  hat until it does).
- **R4. Worn on the head.** A hero wearing a hat shows it on its crown, under the head part's
  node so that every pose, nod, sway, fall and rise carries it, mirrored with the figure, rimmed
  and glowing as the figure is, in the wearer's colours: its colourway's if it wears one, and
  changing with it. Put on and taken off at once, with no node rebuilt but the hat's own; a
  fallen hero keeps its hat. The hat counts in the sprite's reach (`SpriteBounds`), so numbers
  and marks over a head clear it.
- **R5. One hat a hero, with a colourway.** A hero wears at most one hat and one colourway at a
  time (`Wardrobe` slots by kind, as 230 has them); a hat owned is the colony's and each hero may
  wear it, each at once.
- **R6. Everywhere the figure is.** The hat shows on the Looks page's large figure (tried on by
  pointing, as a colourway is, and together with the colourway worn or tried), and on the
  portraits (frame, window, tally, Camp card) whole: a hero wearing a
  hat has its portrait cut to hold the hat's top row and the head down to two rows under its
  eyes (a tall head loses its chin; if both cannot fit, the eyes win and the hat's top is cut),
  and a hero wearing none has the cut it had before this spec, pixel for pixel. The portrait is
  cut again as a hat goes on or comes off, as it is for a colourway.
- **R7. The Looks page lists them.** A `Hats` heading and rows after `Colourways`; a hat's swatch
  is its sheet, small, in the hero's colours. Buying, wearing and taking off are 232's.
- **R8. Still costs nothing.** Wearing does its work once; a still frame sets no shader parameter
  and builds no image for a hat. The lane gives one `perf --save=.shots/zak13.save` run with four
  hats worn beside one without, with the figure and cloth parts' milliseconds, and says plainly if
  the machine was too loud to tell.
- **R9. Old saves load.** Nothing in the save changes: the wardrobe already holds any cosmetic's id.
- **R10. Seen and written down.** The showcase's `looks` moment or a new `hats` one shows a hat
  worn in a fight. The lane shoots all eight classes in each hat (a throwaway scene, enlarged 3x),
  a hat with a colourway, the Looks page with the Hats rows at both rooms, and the hero frames
  with hats, looks at each and says what it saw. The gallery shows the hats; the wiki's heroes
  page names them with a picture (sprites copied to `docs/wiki/sprites/`); the style bible says
  how a hat is drawn.

## Interfaces

```gdscript
# game/entities/character_sprite.gd (through SpriteLook, not a new public method on the sprite)
CharacterSprite.look.hat: StringName   # &"" for none; set by WorldCast and the Looks page
# game/art/hero_looks.gd
func hat_of(hero_id: int) -> StringName   # or by whatever key the wardrobe's hat slot has
```

`HeroLooks.changed` tells of a hat as it does of a colourway; who listens asks again. `World` and
`CharacterSprite` are at their caps: the hat's node and its dyeing live in `SpriteLook` or a class
it holds.

## Acceptance

`tests/acceptance/test_233_hats.gd`, a test a requirement (`test_r1_…` to `test_r8_…`), each seen
to fail first: R1 on the eight sheets; R2 with a copy's refusals; R3 by the data; R4 by the hat's
node under the head part, its place at the crown in three poses and both facings, its colours with
and without a colourway (every lit pixel one of the wearer's three), put on, taken off and through
a fall, with no other node made; R5 through real commands; R6 on the Looks figure and a
portrait's pixels; R7 by the rows; R8 by counting parameters set and images made over 60 still
frames. The lint's new rules are tried in `tools/tests/`.

## Out of scope

- Prices (237). Hats for monsters. Hats that animate, shed particles or change with the area.
- Effects (234), ability skins (235), skins (236).

## Paths

- `assets/sprites/heroes/*.px` (the crown only) and their baked `.png`/`.json`,
  `assets/sprites/cosmetics/`, `assets/style/deepglow.txt`, `tools/art.py`, `tools/tests/` (the
  lint's rules, and `test_121_deepglow_sheets.py`, which pins the list's lines)
- `sim/defs/cosmetic_def.gd`, `sim/content.gd` (validation), `sim/party/wardrobe.gd` only if a
  slot's rule is missing, `data/cosmetics/`
- `game/entities/sprite_look.gd` and a new class beside it, `game/entities/character_sprite.gd`,
  `game/art/hero_looks.gd`, `game/ui/hero_portrait.gd`, `game/world/sprite_bounds.gd`,
  `game/world/world_cast.gd`, `game/art/gallery.gd`
- `game/ui/windows/hero_looks_page.gd`, `hero_looks_words.gd`, `roster_card.gd` (its portrait asks `HeroPortrait.worn_by`)
- `game/dev/showcase.gd`, `game/dev/showcase_moments.gd` (at 976 lines of 1000: a new moment's
  code goes in a class of its own), `tools/godot/wiki_scene.gd`
- `tests/acceptance/test_233_hats.gd`, `tests/support/`, and existing tests that pin a hero
  sheet's json keys, a portrait's cut or the cosmetics' count, changed only that far and named in
  the pull request
- `docs/style-bible.md`, `docs/architecture.md`, `docs/standards.md`, `docs/wiki/`

## Open questions

None.

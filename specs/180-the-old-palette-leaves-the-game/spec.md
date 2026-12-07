# 180 — The old palette leaves the game

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 152, 168, 177, 178, 179
- **Pull request:** —

## Intent

The figures, the caves, the effects and now the whole UI are in Deepglow, but some words and
bits in the world still ask the master palette for a colour: the numbers over a hit, the banners,
a quest's callout, an ability's name over a hero, a few sparks and outlines. They are the last
red, green, cyan and orange on the screen. This spec gives each of them a Deepglow colour by the
rule the UI already follows, and then removes what kept the old names alive: `Palette` in the
game, `UiColours.OLD` and the tally's old colour table.

Zak asked for a first pass he will iterate on: where this spec is silent, choose by R1, and say
what you chose.

## Requirements

- **R1. One rule for a colour in the world's words and bits.** A class's colour
  (`Deepglow.of_class` or `UiColours.of_class`) is a thing of that hero; an area's light is a
  thing of its cave, its monsters and its guardian; `gold` is something gained; `white` and `bone`
  are plain; `soft` is a miss or nothing; `fill` is every outline and shadow. Nothing is red for
  harm, green for healing or cyan for experience.
- **R2. Numbers.** A hit on a monster is `white`; a critical one `gold` (it is already larger).
  A hit on a hero is that hero's class colour. A heal's `+N` is `bone`. A number that a status
  gave its own colour (`AbilityEffects.number_color`) is the colour of the class of the hero who
  put the status there, or stays as above when no hero did. An outline is `fill`.
- **R3. Banners and the guardian's words.** `WIPED` is `bone`. The words of a stage made safe and
  `GUARDIAN SLAIN` are `gold`. A guardian's name as it arrives is `white`, and the line under it
  is the area's light. The bits that rise with a gain are `gold` and `white`; a revival's light
  and sparks are `white` and the revived hero's class colour; the sleeping `z` is `bone`.
- **R4. Quests.** A callout of gold, of a resource, or of something learned is `gold`; of
  experience `bone`; a miss `soft`; a trap sprung `bone`. The working bar over a quest is `gold`
  on `fill` with a `fill` outline. Other bits of a quest that asked the palette take the area's
  light or `gold` by R1.
- **R5. Abilities.** An ability's name over a hero is that hero's class colour, from Deepglow;
  `TallyWindow.CLASS_BARS` and `OTHER_BAR` are deleted. The word of a stun or ward that was `cyan`
  or `silver` is `bone`. The dust puffs that were `tan` and `silver` are the area's cave colours
  (`Deepglow.ramp`) or `soft`. A bolt is its caster's class colour with a `white` head, heal or not.
- **R6. The rest.** Every other `Palette` read under `game/` (the target marker, the gate's tip,
  the crossing's veil, a side prop's pale mark, the recruit's puff, the text shadow of
  `PixelText`, `HitColours`' fallbacks, the gallery and the character demo) takes a UI colour, a
  class's colour or the area's light by R1. The gate's tip is a panel as the UI's tip is: `mid`
  inside, `edge` border, `bone` and `soft` words.
- **R7. The old names go.** `game/art/palette.gd` is deleted, and nothing under `game/` names
  `Palette`. `UiColours.OLD` is deleted: `UiText.label`, `WindowText.set_colour`, `UiBar` and
  `UiTheme.box` take a UI colour name, a class's or an area's light only, and an unknown name is an
  error. Every caller that still passed an old name passes the UI colour `OLD` gave it.
  `assets/style/palette.txt` stays: `tools/art.py` bakes the pictures and icons from it.
- **R8. The harness holds it.** The `harness` step fails on `Palette.` anywhere under `game/`
  (one rule, in place of `UI_SHARED`'s and the frame's and windows' lists), tried on a made-up
  tree in `tools/tests/`.
- **R9. Nothing else changes.** No effect's shape, size, timing, count or budget changes; only
  colours. A test that asserted an old colour asserts the new one; no other assert changes.
- **R10. Seen.** Shots of: a fight with numbers on monsters and on a hero, a critical hit, a
  heal, a guardian arriving and slain, a wipe, a stage made safe, a quest's callout and working
  bar, an ability's name, the gate's tip. Say in the report what reads well and what does not.
- **R11. Docs.** `docs/style-bible.md` says R1 to R6 where it speaks of the world's words;
  `CLAUDE.md`'s rule on UI colours loses what it says of `UiColours.OLD` and old names; the wiki's
  `combat.html` and `loop.html` name the new colours where they named old ones.

## Interfaces

- `UiColours.colour(name)` takes a UI colour or any name of the Deepglow list (a class's, an
  area's light, their `_hot` and `_dim`, a cave's); a master palette name is an error.
- `AbilityEffects.number_color` returns a colour name R2 allows.

## Acceptance

In `tests/acceptance/test_180_the_old_palette_leaves_the_game.gd`: one test per R2 to R7, each
reading the colour of what a real event makes (`FxText.color`, a particle's colour) and comparing
it with the Deepglow or UI colour; R7 also reads `game/` for `Palette` and loads every scene of
the main game with no error. R8 in `tools/tests/`.

## Out of scope

- Pictures and icons drawn in the master palette (`pictures_*`, `hud_icons`, `resource_icons`),
  `tools/art.py` and `assets/style/palette.txt`.
- The class drawers, the monsters and the caves: they are in Deepglow already.
- Impact particles and critical sparks beyond their colours; stun stars' shape.
- `sim/`, `data/`.

## Paths

- `game/` (colours only, as R2 to R7 say), `game/art/palette.gd` and its `.uid` (deleted)
- `tests/acceptance/test_180_the_old_palette_leaves_the_game.gd`, and its `.uid`
- Any test that names `Palette` or asserts an old colour: that assert only; a test of `Palette`
  itself (in `test_002`) is deleted
- `tests/support/`, `tests/colony_test.gd` (a helper a second test already has)
- `tools/dev.py`, `tools/tests/`
- `docs/style-bible.md`, `docs/architecture.md`, `docs/standards.md`, `CLAUDE.md` (R11 only),
  the wiki

## Open questions

None.

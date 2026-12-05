# 169 — Statuses in Deepglow, and a shield that follows its wearer

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 152, 155, 159, 161
- **Pull request:** [#165](https://github.com/zakpruitt/colony/pull/165)

## Intent

Three leftovers of the fight rounds, all in `StatusMarks`, seen in every fight:

- A burning, bleeding or chilled fighter is washed toward `Palette`'s orange, red or cyan, and the
  motes that cross it (burning, bleeding, chilled, mending) are master-palette colours. On a Deepglow
  figure the wash lightens its black body, the fault spec 155 fixed for hits and wind-ups.
- `StatusMarks` makes its own `HitColours` when it is not handed one, although `CombatEffects` has
  one and hands it to `AbilityEffects`: two objects answer "whose light is this" for one fight.
- The shield's dome (spec 159) is drawn at the sprite's place, so it stays put while its wearer
  lunges out from under it, is knocked back or hops. The lead ruled it should stay put to keep spec
  159 small; it reads as a mistake in a fight.

## Requirements

- **R1. One `HitColours`.** `CombatEffects` hands its `HitColours` to `StatusMarks` (through
  `AbilityEffects`, which holds the marks), so the marks, the hits and the abilities answer from one
  object; `StatusMarks` makes its own only when it is used alone (a test).
- **R2. Statuses in Deepglow colours.** The wash and the motes take Deepglow colours: burning `ember`
  (motes `ember`, `ember_hot`, `white`), bleeding `rogue` (motes `rogue`, `rogue_dim`, `rogue`),
  chilled `mage_hot` (motes `mage`, `white`, `mage_hot`), mending `ranger` (motes `ranger`,
  `white`, `ranger`). These replace `AbilityEffects.STATUS_COLORS` and `StatusMarks.MOTE_COLORS`'
  names; a heavy blow's colour that reads `STATUS_COLORS` takes the same.
- **R3. A dark figure stays dark.** On a Deepglow figure the wash tints only its lit pixels, as a hit's
  flash does since spec 155: its `fill` and `mid` pixels keep their colour. A master-palette figure
  (none is left in a fight, but the code allows one) is washed as before.
- **R4. The dome follows its wearer.** The shield's dome is drawn where the wearer's body is drawn:
  the sprite's place plus its rig's shift (lunge, knockback, hop, sit), read through a new read-only
  `CharacterSprite.rig_shift() -> Vector2`. A wearer standing still is drawn exactly as on `dev`.
- **R5. Nothing else changes.** Which statuses show, their timing, the ward's steps, its breaking
  motes, the stars of a stun, the marks over heads and their sheet are as on `dev`; tests 159, 155,
  152, 133 and 130 pass but for an assert on a status colour (each listed in the pull request).
- **R6. It looks right.** The lane shoots a fight with a burning, a bleeding, a chilled and a mending
  fighter, and a shielded Knight lunging and knocked back, at both rooms, crops 3x, and keeps them
  under `.shots/169/`.

## Interfaces

```gdscript
# CharacterSprite
## How far the rig moves the body from the sprite's place this frame (lunge, knockback, hop, sit).
func rig_shift() -> Vector2
```

## Acceptance

In `tests/acceptance/test_169_statuses_in_deepglow.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_one_hit_colours` | In a built `Main`, the marks' `hit_colours` is the same object as `CombatEffects`'; a lone `StatusMarks` makes its own |
| R2 | `test_r2_deepglow_status_colours` | A fighter burning, bleeding, chilled and mending in a real fight: every mote painted is one of R2's names for its status |
| R3 | `test_r3_a_dark_figure_stays_dark` | A burning Deepglow monster and hero: a `fill` pixel of the sprite's drawn image unchanged, a lit pixel moved toward `ember` (read the way spec 155's test reads the flash) |
| R4 | `test_r4_the_dome_follows_its_wearer` | A shielded Knight: standing, the dome's recorded pixels are those of `dev`'s place; lunging, every recorded pixel moves by `rig_shift()`; knocked back, the same |
| R5 | none new | The tests listed pass |
| R6 | none | The shots, in the lane's report |

## Out of scope

- The status icons' sheet (`assets/sprites/ui/status_icons.px`) and the marks over heads: with the HUD.
- The stun freezing a monster's scripted pieces in mid-air; abilities moving a body.
- Damage numbers and every text colour; anything in `sim/` or `data/`.

## Paths

- `game/effects/status_marks.gd`, `game/effects/ability_effects.gd` (the colour table, handing on
  `hit_colours`), `game/effects/combat_effects.gd` (only handing on `hit_colours`)
- `game/entities/character_sprite.gd` (`rig_shift()` and the wash on lit pixels only), and its shader
  if the wash needs one (`game/entities/flash.gdshader`)
- `tests/acceptance/test_169_statuses_in_deepglow.gd`, and its `.uid`
- `tests/acceptance/test_159_a_shield_in_deepglow.gd`, `test_155_*.gd`, `test_152_*.gd`,
  `test_133_*.gd`, `test_130_*.gd`, `test_056_*.gd`, `tests/unit/abilities_on_screen_test_base.gd`:
  only an assert on a status colour, each listed in the pull request
- `docs/wiki/combat.html` (what a status looks like)
- `CharacterSprite` is at gdlint's 20 public methods: `shown_fade()` goes to make room for `rig_shift()`,
  and its one caller, `tests/acceptance/test_056_abilities_on_screen.gd` (one line), reads the
  opacity through its test base instead

## Open questions

None.

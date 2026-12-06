# 171 — Follow-ups from the reviews of 164 to 168

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 164, 165, 166, 167, 168
- **Pull request:** —

## Intent

The reviews of the props, side paths, cave things, camp and loot lanes each left a small thing behind.
None was worth holding a merge for; together they are one short lane. After it a gate's opener stands
beside the gate and not over its bars, a mended wanderer's sparkles are Deepglow, two small costs and
one small leak are gone, and the tests of 168 prove what its requirement says.

## Requirements

- **R1. The opener stands clear of the gate.** A hero opening a side path's gate stands beside it on
  the side the party came from, as on `dev`, but far enough that its body does not cover the gate:
  the hero's place is half the gate's sheet width plus `QuestProps.GATE_CLEAR` (8 pixels, tunable)
  from the gate's middle. The gate's sheets are 34, 34 and 30 pixels wide (locked gate, rubble, rune
  seal), so 25, 25 and 23 pixels, where `dev` has `WORK_GAP` (11) for all three. A quest's workers
  keep `WORK_GAP`. If the room's floor ends before that place, the hero stands at the floor's end.
- **R2. The wanderer's sparkles are Deepglow.** The heal sparkles over a tended wanderer
  (`QuestStory._sparkle`, `SPARKLE_COLOURS`: `sand`, `white`, `yellow` of `Palette` on `dev`) are the
  mending colours spec 169 chose (the Ranger's green: `Deepglow.of_class(&"ranger")`'s colour and
  hot shade), with `white` kept for one in three.
- **R3. Glint tones do not pile up.** A glint's tone (`PropGlints.set_tone`, kept in `_tones` and
  never removed on `dev`) is forgotten when its owner (`QuestProps`, `SideProps`) removes the prop:
  once a stage is left, no tone is kept for a prop that no longer exists. A prop that still stands,
  seen or not, keeps its tone.
- **R4. A rest builds no colour each frame.** `Ambience.set_camp_light` works out the camp light's
  colour when the light is lit or the area's band changes, not on every call: called 600 times in
  one rest in one area it makes the colour once. What the light looks like does not change.
- **R5. Spec 168's tests prove its words.** `test_168`'s R3 test also runs one quest in an area
  other than Mossy Hollow and asserts the dust and flare are that area's light, and its burst holds
  none of Mossy Hollow's light; its R2 test also forbids `ember` names in the glowcaps, clay and old
  bones icons. In `CombatEffects._gold` the coin's flash colour is worked out once, before the loop;
  `combat_effects.gd` gains no line.
- **R6. The shorter gates still close a ladder.** The lane shoots a locked gate, a rubble and a rune
  seal standing over a ladder's top and at a tunnel's mouth, each closed and with its opener at
  work, in two areas at both rooms, crops them 3x and keeps them under `.shots/171/`. It says in
  its report whether the rubble (34x20) and the seal (30x32) read as closing the way; it changes no
  sheet. A sheet that does not read is the lead's next spec.
- **R7. The style bible describes the doorway that exists.** `docs/style-bible.md`'s "The doorway"
  entry (master-palette `steel` blocks outlined in `ink` on `dev`) describes spec 165's Deepglow
  doorway, read from `assets/sprites/props/doorway.px`.
- **R8. Nothing else changes.** Every other test passes unedited but for the gate opener's place
  (an assert on `QuestProps.WORK_GAP` at a gate in `test_094`, and any other the lane finds, each
  listed in the pull request).

## Interfaces

```gdscript
# QuestProps
## Pixels between a gate's edge and the middle of the hero opening it.
const GATE_CLEAR: float = 8.0
```

`side_props.gd` has 19 public methods of gdlint's 20 and `combat_effects.gd` 749 lines of its 750:
add no public method to the first and no line to the second.

## Acceptance

In `tests/acceptance/test_171_review_follow_ups.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_opener_stands_clear_of_the_gate` | For each kind of gate, in a real stepped run: the opener's place is half the sheet's width plus `GATE_CLEAR` from the gate, on the side the party came from, on the floor; a quest's lead is still `WORK_GAP` from its prop |
| R2 | `test_r2_the_wanderers_sparkles_are_deepglow` | A wanderer tended in a stepped run: every `heal_sparkle` is the Ranger's colour, its hot shade or white |
| R3 | `test_r3_glint_tones_do_not_pile_up` | Glinting props seen on two stages in turn: after the first is left, no tone is kept for its props |
| R4 | `test_r4_a_rest_builds_no_colour_each_frame` | 600 calls in one rest: the colour is made once (a counter the test reads); made again after the area's band changes |
| R5 | in `test_168` | The second area's light on dust and flare, none of Mossy Hollow's in its burst; `ember` forbidden in three icons |
| R6 | none | The shots and the lane's verdict |
| R7 | none | Zak reads the page |
| R8 | none new | The suite, with each changed assert listed |

## Out of scope

- Any sheet; the gates' sizes; where a quest's workers stand.
- The cyan XP motes and twinkles beside loot (XP's colour is a meaning, as the bar's is): Zak's call.
- The drawers' repeated helpers and `last_landing`: a spec of their own.
- Anything in `sim/` or `data/`.

## Paths

- `game/world/quest_props.gd`, `game/world/quest_looks.gd` and `game/world/quest_stage.gd` (the
  comments that name `WORK_GAP` only), `game/world/quest_story.gd`, `game/world/prop_glints.gd`,
  `game/world/side_props.gd` (forgetting a tone only; no new public method)
- `game/ambience/ambience.gd`
- `game/effects/combat_effects.gd` (`_gold` only)
- `tests/acceptance/test_171_review_follow_ups.gd`, and its `.uid`
- `tests/acceptance/test_168_loot_and_quest_moments_in_deepglow.gd`
- `tests/acceptance/test_094_gates_and_caches_in_the_world.gd`, and any other test that asserts the
  gate opener's place: that assert only
- `tests/support/` (a helper a second test already has, moved to its fixture)
- `docs/style-bible.md` (the doorway entry), `docs/wiki/loop.html`

## Open questions

None.

# 144 — Monsters that move by their own script

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 121, 123, 130, 131, 134
- **Pull request:** [#145](https://github.com/zakpruitt/colony/pull/145)

## Intent

The seventeen monsters Zak approved on the world sheet (pass eight) are black figures lit in their
area's light, and each moves in a way written for it: the slime hops and drips, the bat beats drawn
wings and swoops. Today's rig moves every monster by its body plan and cannot show a drawn frame. This
spec lets a monster be moved by a small script of its own, and brings in the first two, the slime and
the cave bat, exactly as drawn. After it the other fifteen are a lane an area, each adding files of its
own and touching no shared one.

The sheets (already turned to face right, as the game's do), the notes on every move with the
mock-up's line numbers (`NOTES.md`) and the mock-up's source (`mock/`) are in this spec's folder for
all seventeen.

## Requirements

- **R1.** `assets/sprites/monsters/slime.px` and `cave_bat.px` are, byte for byte,
  `specs/144-monsters-that-move-by-their-own-script/sheets/<id>.px`, baked. Not a pixel is redrawn. The
  art lint passes.
- **R2.** A monster whose id has a script (`game/entities/monsters/<id>_moves.gd`) is posed by it and by
  nothing else of the rig's body plans (no breath, wing beat, arm swing or lunge of `CharacterSprite`'s
  own). A monster without one is drawn and moved exactly as today.
- **R3.** A sheet may hold drawn frames: a part named `<part>_f<k>` is shown in place of `<part>` while
  the script asks for frame `k`, and hidden otherwise; a part with no such twin shows in every frame.
  Wherever a monster is drawn at rest (the area map's thumbnail, a milestone's picture, the gallery,
  its bounds) it is frame 0.
- **R4.** A script works on the mock-up's clock so its formulas go in as written: `u` is 2.0 at the
  moment the blow lands; through the wind-up it runs from `2.0 - lead()` up to 2.0 over the monster's
  wind-up, however long that is; after the blow it runs on in seconds at the game's speed until the
  move's `tail()` has passed or the next wind-up begins; with no attack it is 0. `t` is the monster's
  own seconds, at the game's speed, started at a different point for each monster so two never move as
  one.
- **R5.** A script sets, each frame: a shift, a lean in degrees and a squash, all about the feet; a
  frame; and for any part by name a turn in degrees about its pivot and a nudge. Shown positions are
  whole pixels. It says how high the monster floats (`hover()`): the figure, its bounds, and what is
  over its head (bar, marks, numbers, bubble, the target marker) are that many pixels up, and so is whatever an effect puts on its body (an impact, a
  burst, a sparkle): by the whole hover, not a share of it; its feet's place for the simulation and
  the formation is unchanged.
- **R6.** A script may shed **bits** and draw **pieces**. Bits are single pixels (goo that falls,
  sticks to the floor and cools; a mote that rises; a spark; a shard that bounces), at most 32 a
  monster. Pieces are whatever the sheet cannot hold (a strand, a bubble, a thread, a wave on the
  floor), drawn by the script each frame in whole pixels. Both are in the area's light colours
  (`Deepglow.of_area`), the area's cave colours, and `fill`; both glow; neither is faded but by going.
- **R7.** The slime, as `NOTES.md` has it: it breathes; three dim bubbles rise inside it; two beads
  slide down its skin; a drop of goo falls from it about 0.8 times a second. Its attack is a crouch, a
  hop 11 pixels up and 8 forward, and a squashed landing; as it lands a small wave runs along the floor
  and 7 drops are thrown up. `lead()` 0.65, `tail()` 0.8.
- **R8.** The cave bat: it floats 22 pixels up, bobbing and drifting; its wings are the three drawn
  frames (up, level, down, level), faster in the swoop and held up at its top; a strand hangs from one
  fang while it is not attacking. Its attack pulls up and back, then swoops 15 down and 16 forward,
  leaning in; as it lands three screech arcs fly forward and a dim streak is left behind it. `lead()`
  0.8, `tail()` 0.7.
- **R9.** A scripted monster is hit, dies, is stunned, takes a status's tint and travels as today's rig
  does it: the white flash, the knock back and squash, the death pop, the fade; while it travels a
  monster on the floor keeps the rig's step hop over its idle, a floating one only its idle. A dead or
  stunned monster's script is not asked. A wind-up cancelled before its blow lands nothing (no
  `landed`, no bit) and the monster eases back to its idle over the rig's settle time (0.22 s); it
  does not snap.
- **R10.** A Deepglow monster has the rim light: on the figure composed in the frame shown, a dark
  pixel with an empty neighbour is at least its area's light times 0.15, and with the pixel above it
  empty at least the area's fifth cave colour times 0.8. The area is the one it stands in. It is made
  once for each monster, frame and area, not each frame.
- **R11.** Its `e` pixels are eyes: they turn `fill` for 0.11 s every 3.1 s (a monster's own start in
  that cycle), and are open while the world catches up.
- **R12.** A Deepglow monster is in the glow and drawn over the darkness like a hero, so its lit pixels
  show at their true colour outside the party's light. Where the stage is still black (a room the
  party has not seen) nothing of it shows: no figure, no glow, no bit or piece, and its script is not
  run; the eyes in the black are `UnseenEyes`' as today.
- **R13.** A script starts nothing while the world catches up and its bits are cleared then; a monster
  off screen or hidden sheds none. With nothing moving but the idle, a monster costs no node beyond
  its parts and one canvas for its bits and pieces.
- **R14.** `docs/style-bible.md` (a "Monsters in Deepglow" part under Deepglow sheets: frames, the
  script, the clock, bits and pieces, the rim), `docs/wiki/monsters.html`, `gallery.html` and the two
  sheets in `docs/wiki/sprites/monsters/` follow.

## Interfaces

```gdscript
# game/entities/monsters/monster_moves.gd
class_name MonsterMoves
extends RefCounted
const DIR: String = "res://game/entities/monsters/"
const MOST_BITS: int = 32
enum Bit { GOO, MOTE, SPARK, SHARD }

## <id>_moves.gd's script, made new for one monster; null when the monster has none.
static func of(monster_id: StringName) -> MonsterMoves
## 0 before a, eased out to 1 at b, eased in back to 0 at c (the mock-up's bump).
static func bump(u: float, a: float, b: float, c: float) -> float

## Overridden by each monster.
func hover() -> float
func lead() -> float
func tail() -> float
func pose(body: MonsterBody) -> void          # every frame it is seen, alive and not stunned
func landed(body: MonsterBody) -> void        # once, as its blow lands
func draw(body: MonsterBody, canvas: CanvasItem) -> void

# game/entities/monsters/monster_body.gd
class_name MonsterBody
extends RefCounted
## Read by a script.
var u: float
var t: float
var delta: float
var attacking: bool
var area: StringName
var light: DeepglowTone
## Written by a script; reset before each pose.
var shift: Vector2
var lean: float
var squash: Vector2
var frame: int
func part(part_name: StringName, turn: float, nudge: Vector2 = Vector2.ZERO) -> void
func shed(bit: MonsterMoves.Bit, at: Vector2, velocity: Vector2, life: float) -> void
## A sheet pixel of a part, as it stands now (turned, nudged, leaned, mirrored), from the feet.
func at_pixel(part_name: StringName, pixel: Vector2i) -> Vector2
func bits() -> int
```

`CharacterSprite.for_monster` gives a monster its script. `character_sprite.gd` is 939 lines of a
1000-line cap: the frame switch, the script's posing, the rim for monsters, the blink and the canvas
for bits and pieces live in files under `game/entities/monsters/`, and `CharacterSprite` gains only
the calls. The sprite's function that clears a monster's bits in a stall is one of those that may ask
`World.catching_up()` (`test_076`'s `CLEARING`), if it asks at all.

## Acceptance

In `tests/acceptance/test_144_monsters_that_move_by_their_own_script.gd`. A made-up script and sheet
in the test stand in where the two real monsters would not do.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_sheets_are_the_approved_ones` | Each of the two `.px` equals its copy in the spec folder; each `.json` names the Deepglow palette |
| R2 | `test_r2_a_script_moves_its_monster_and_no_other` | The slime's sprite has a script and the rig's breath leaves its parts alone; the goblin has none and, through an idle, a walk and an attack, its parts are where they are on `dev` |
| R3 | `test_r3_drawn_frames` | The bat asked for frame 2 shows `wing_f2` and `wing_back_f2`, hides `wing`, `wing_f1` and their twins, and shows `body`; its thumbnail and its bounds are frame 0's |
| R4 | `test_r4_the_mock_ups_clock` | For a wind-up of 0.15 s and one of 1.2 s: `u` is `2.0 - lead()` as it begins, 2.0 at the blow, 2.5 half a second after at speed 1 and a sixth of a second after at speed 3, 0 once the tail has passed; two slimes made together differ in `t` |
| R5 | `test_r5_a_pose_and_a_hover` | A made-up script's shift, lean, squash, a part's turn and nudge are on the sprite, at whole pixels; the bat's figure and bounds are 22 pixels above its feet's row, its bar and a number over that; its place in the simulation's formation is as on `dev` |
| R6 | `test_r6_bits_and_pieces` | A 33rd bit ends the first; goo sticks at the room's floor and is gone when its life is; every colour a script drew is one of the area's light or cave colours or `fill`, opaque; the canvas is on the glow layer |
| R7 | `test_r7_the_slime` | Idle: its squash moves with `5t`, three bubbles and two beads are drawn, goo falls within 3 s. An attack: it is 11 up at the top of the hop, 8 forward at the blow, flatter than at rest just after, and 7 goo and a floor wave begin at the blow, not before |
| R8 | `test_r8_the_cave_bat` | Idle: frames go 0, 1, 2, 1; a strand hangs at its fang. An attack: it is higher and further back at the end of the wind-up, 15 down and 16 forward at the blow with frame 0 held at the top, three arcs begin at the blow, and no strand shows meanwhile |
| R9 | `test_r9_hit_dead_stunned_travelling` | A cancelled wind-up gives no `struck`, no `landed` and no bit, and the pose is back at idle within 0.25 s without a jump of more than 3 pixels a frame. A hit flashes it and knocks it back; a death plays and frees it; stunned or dead its script is not asked; travelling, the slime's feet leave the floor by the rig's hop and the bat's do not change |
| R10 | `test_r10_the_rim` | The slime in Mossy Hollow: a `fill` pixel at its top edge is at least `mossy_hollow_4` times 0.8, one at its side at least the light times 0.15, one inside as drawn, a lit one as drawn; asked twice, the same texture |
| R11 | `test_r11_it_blinks` | Its eye pixels are `fill` for 0.11 s in each 3.1 s and lit otherwise |
| R12 | `test_r12_seen_it_glows_unseen_it_is_nothing` | In a `Main`: a slime in the party's room is on the glow layer at `World.DEEPGLOW_Z`; one in a room not yet seen draws nothing, sheds nothing and its script's `pose` is not called; `UnseenEyes` still shows its eyes |
| R13 | `test_r13_still_in_a_stall` | Catching up: no bit begins and those there go; an idle slime has its parts and one canvas, no more |
| R14 | none | Zak reads the pages |

For Zak's playtest: the lane shoots a fight with slimes and bats on stage 1 of Mossy Hollow (a sequence
through a hop and a swoop), and the two at rest enlarged 3x beside the world sheet's cards, at both
rooms. It says what it saw: do they read against the cave as it is that day; do the old monsters beside
them jar; is anything of a bat lost at the top of a low room. It measures a room of eight slimes and
bats, frame times before and after.

## Out of scope

- The other fifteen monsters and their scripts; the old rig's body plans (`Style`), which they still
  use until their lanes.
- A monster's own pool of light on the cave, the shake of the screen, and a flash of light at a
  landing: later, with the props' lights.
- A hurt or death move of a monster's own, the burst of goo and the halo when one dies, and what a
  kill pays out (the world sheet's loot scene): the loot and hit effects lane.
- Redrawing anything. The Slime King's crown and the Deep Maw's throat are questions for their lanes.
- `UnseenEyes`' own picture, `MonsterDef`, anything in `sim/` or `data/`.

## Paths

- `assets/sprites/monsters/slime.*`, `cave_bat.*`
- `game/entities/monsters/` (new: `monster_moves.gd`, `monster_body.gd`, `slime_moves.gd`,
  `cave_bat_moves.gd`, and what the rig's new parts need, with their `.uid` files)
- `game/entities/character_sprite.gd`, `game/world/sprite_bounds.gd`, `game/art/deepglow_rim.gd`
- `game/world/world.gd` (only where a monster's sprite is made, hidden or told its area; spec 143's lane
  is adding a few lines by the effects layer in the same file)
- `game/world/unseen_eyes.gd`, `game/hud/monster_thumb.gd`, `game/ui/frame/milestones.gd`,
  `game/art/gallery.gd`, `game/entities/character_demo.gd`, `game/ambience/ambience_demo.gd` (only where
  one composes a monster's parts or reads its style)
- `tests/acceptance/test_144_monsters_that_move_by_their_own_script.gd`, and its `.uid`
- Files under `game/effects/` only where one asks how high a sprite's body is to place an effect on
  it, and only to ask one new function of `SpriteBounds` for it (`combat_effects.gd` is capped at 750
  lines)
- `tests/acceptance/test_076_one_pool_for_effects.gd` (its `CLEARING` list)
- `tests/acceptance/test_038_rough_edges.gd` (only the samples of `MONSTER_REFERENCE` in which a slime
  or a cave bat is being toppled: the approved sheets have another outline, so a toppled body is
  lifted by another amount; every other sample stays as it is)
- Tests that pin the slime's or the bat's parts, pixels, colours, body plan or bounds, or that use one
  of them as "a character that does not glow", may follow (that last kind moves to the goblin):
  `test_004`, `test_007`, `test_013`, `test_015`, `test_020`, `test_024`, `test_049`, `test_052`,
  `test_057`, `test_066`, `test_100`, `test_123`, `test_130`, `test_131`, `test_132`, `test_133`,
  `test_135`, `tests/unit/test_world_fallen.gd`, `tests/unit/lively_moves_test_base.gd`,
  `tests/colony_test.gd`, `tools/tests/test_art.py`, `tools/tests/test_007_part_pivots.py` (the lane lists
  each assert it changed and why; an assert about how a fight reads is kept and re-pinned, not dropped)
- `docs/style-bible.md` (the new part only), `docs/wiki/monsters.html`, `docs/wiki/gallery.html`,
  `docs/wiki/sprites/monsters/`
- `specs/144-monsters-that-move-by-their-own-script/sheets/`, `mock/` and `NOTES.md` are the reference
  and are not edited

## Open questions

None.

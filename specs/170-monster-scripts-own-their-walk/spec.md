# 170 — Monster scripts own their walk, share their helpers, and show in portraits

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 144, 157, 161
- **Pull request:** —

## Intent

Spec 161 removed the old monster rig but left three things behind:

- **The hop.** `CharacterSprite` still picks a walking monster's hop height by whether its sheet has a
  part named `head` (`STEP_HOP` 1.5 px, else `HEADLESS_HOP` 3 px). Renaming a part changes how a
  monster walks, and the ogre (parts `head_r`, `head_l`) bounces like a slime by accident of naming.
  A monster's script already says how it hovers (`MonsterMoves.hover()`); it should say how it hops.
- **Copied helpers.** Several monster scripts carry the same private helpers word for word:
  `_rect` (paint a rectangle and record it; bone lord, ghoul, skeleton, wraith) and `_on_body`
  (a sheet pixel to a point on the posed body; those four and the clay colossus, crystal beetle,
  deep horror and deep maw, two with a `Vector2i` pixel). The next monster would copy them again.
- **Portraits.** The area map's thumbs (`MonsterThumb`), the milestones' pictures
  (`game/ui/frame/milestones.gd`) and the gallery (`game/art/gallery.gd`) draw a monster from its
  sheet alone, so a monster whose script draws a piece (the Bone Lord's hands, the wraith's lamp)
  shows without it.

## Requirements

- **R1. The script says its hop.** `MonsterMoves` gains `hop() -> float`, the pixels a walking
  monster's body rises each step, 1.5 by default; each monster whose walk hops 3 on `dev` overrides it
  to return 3.0. `CharacterSprite` asks the monster's script (once, when the sprite is made) and no
  longer reads a part's name for it; `HEADLESS_HOP` and the name read go. A hero's step is unchanged.
- **R2. Nothing moves differently.** Every monster's walk, pose and pieces are exactly as on `dev`:
  spec 161's fingerprint test (`test_161`'s R1) passes unedited.
- **R3. One copy of each helper.** `MonsterMoves` gains `rect(canvas, at, size, colour)` (paints and
  records, as the scripts' `_rect` does) and `static func on_body(form: Transform2D, pixel: Vector2,
  pivot: Vector2) -> Vector2` (as `_on_body`, the pivot handed in); the scripts that had their own
  call these and declare no `_rect` or `_on_body`. The `harness` step fails on a file under
  `game/entities/monsters/` other than `monster_moves.gd` that declares `func _rect(` or
  `func _on_body(`, naming the file and line. The trails (`_draw_trail`, `_work_out_trail(s)` in the
  ghoul, ogre and skeleton) are left where they are unless the three are the same code, in which case
  they move too and the pull request says so.
- **R4. Portraits show the monster as the world does.** Each of the three portrait places draws a
  monster the way the world draws it standing still: its sheet's parts as its script's `pose` leaves
  them at rest (the frame it asks for, its shifts and turns; a body at `u = 0`, not attacking, no
  time passed) and then the script's pieces from `draw`, painted once into the picture when it is
  made, not each frame. The picture keeps the size it has on `dev` (the sheet's box): whatever falls
  outside it is cut (the spider's thread above its sheet, the wraith's lowest pixels). Every script
  paints something at rest (the slime's bubbles, 7 pixels), so every portrait may differ a little
  from `dev`'s; the Bone Lord's shows its hands and the wraith's its lamp.
- **R5. Docs.** `docs/standards.md`, `docs/architecture.md` and `docs/style-bible.md` stop saying the
  hop is read from a `head` part (spec 161's note) and say a script gives its hop; `docs/standards.md`
  lists `rect` and `on_body` under what a new monster script extends from.

## Interfaces

```gdscript
# MonsterMoves
## Pixels the body rises on each step of a walk on the floor.
func hop() -> float
## Paints a rectangle on [param canvas] (if any) and records its pixels when recording.
func rect(canvas: CanvasItem, at: Vector2, size: Vector2, colour: Color) -> void
## A sheet pixel's middle on the body posed by [param form], about [param pivot].
static func on_body(form: Transform2D, pixel: Vector2, pivot: Vector2) -> Vector2
```

How the portraits get a script's pieces at rest is the lane's (a small helper class beside
`MonsterThumb`, used by all three, is expected), said in the pull request.

## Acceptance

In `tests/acceptance/test_170_monster_scripts_own_their_walk.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_script_says_its_hop` | Each monster's `hop()` is 3 for those that hopped 3 on `dev` (listed in the test) and 1.5 for the rest; `character_sprite.gd`'s source reads no part named `head` for a monster's hop and has no `HEADLESS_HOP` |
| R2 | none new | `test_161` passes unedited |
| R3 | `test_r3_one_copy_of_each_helper` | No monster script declares `_rect` or `_on_body` (the source is read); `rect` records what it paints; the harness rule in `tools/tests/` on a made-up tree |
| R4 | `test_r4_portraits_show_what_the_script_draws` | For every monster the portrait's pixels are the ones its posed parts and its script's pieces at rest cover, inside the sheet's box and nowhere outside it; the Bone Lord's and the wraith's thumbs hold pixels where their script draws its hands and lamp, which their sheet alone does not; the slime's holds its bubbles; the spider's is no taller than its sheet; the same picture for a milestone and the gallery |
| R5 | none | Zak reads the pages |

The lane shoots the area map (each area's row) and the gallery's monster page at both rooms, crops the
Bone Lord's and the wraith's thumbs 3x, and keeps them under `.shots/170/`. Run test_161, test_053,
test_066 and test_144 to test_157's monster tests one at a time.

## Out of scope

- Any monster's moves or looks; the trails beyond R3's case; heroes' rigs.
- The thumbs' tick, dim and sizes; the HUD around them.
- Anything in `sim/` or `data/`.

## Paths

- `game/entities/monsters/*.gd`, `game/entities/character_sprite.gd` (the hop only)
- `game/hud/monster_thumb.gd`, `game/ui/frame/milestones.gd`, `game/art/gallery.gd`, and a new
  helper class beside `monster_thumb.gd` with its `.uid`
- `tools/dev.py` (the rule), `tools/tests/` (its test)
- `tests/acceptance/test_170_monster_scripts_own_their_walk.gd`, and its `.uid`
- `tests/acceptance/test_066_milestones_announced.gd` (`_assert_whole_sprite` only: it rebuilt the
  banner's picture from the sheet's first frame, which R4 makes untrue)
- `docs/wiki/roadmap.html`
- `docs/standards.md`, `docs/architecture.md`, `docs/style-bible.md` (the monster lines only)

## Open questions

None.

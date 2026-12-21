# 269 — The camp talks

- **Status:** provisional
- **Milestone:** Camp, second round
- **Depends on:** 241, 251, 265, 267
- **Pull request:** —

Status is one of `draft`, `approved (YYYY-MM-DD)`, `provisional`, `in-progress`, `landed`.

## Intent

The camp is a picture: its heroes breathe and blink and say nothing, and nothing in it knows what the
party is doing. After this the camp is company. The heroes at the fire talk now and then, about
themselves and about what is happening down below; the pets the colony has found and left behind laze
by the fire; and each guardian the party has beaten leaves a trophy standing at the camp's edge. View
only: nothing the game counts changes.

## Requirements

- **R1. Lines, as data.** `data/camp_talk/` holds the camp's lines, one resource a line, a `CampTalkDef`
  (`sim/defs/camp_talk_def.gd`, a `ContentDef`) with its row in `Content.KINDS`, as tales are; no rule of
  the simulation reads them and no hash or save holds them. A line has its words (60 characters at
  most), a `class_id` (`&""` for any class), a `when`, and optionally a `reply`: a second line another
  hero at the fire answers with. `when` is one of:

  | `when` | It fits while |
  |---|---|
  | `ANY` | always |
  | `GUARDIAN` | the party is in a guardian's chamber, fighting |
  | `WIPED` | the party was beaten in the last 60 seconds of play |
  | `RESTING` | the party is resting |
  | `DEEPEST` | the party is on the deepest stage it has reached in its area |
  | `SOMEONE_OUT` | a hero is out gathering |
  | `WORKING` | a workshop holds a batch |
  | `PET_AT_CAMP` | a found pet is at camp (R3) |

  There are at least 24 `ANY` lines (one that names its class for each of the eight classes among
  them), 4 for each other `when`, and 8 with a reply. Each validates; one with empty words, words too
  long, or an unknown class does not. The voice is the journal's and the tales': plain, dry, small.
  `They are at the guardian. I can feel it in my teeth.` `Back at the mouth again. Somebody fetch the
  bandages.` `The kiln is drawing well tonight.` / `You say that every night.`
- **R2. Talking.** While the Camp is open and two or more heroes stand at the fire, one of them speaks
  every 14 to 22 seconds (the gap and the choices drawn from the view's own seeded stream, never the
  simulation's): a line that fits the speaker's class and what is true now, one of a `when` other than
  `ANY` chosen two times in three when any fits, and never the line said last. It shows in a speech
  bubble over the speaker for the bubble's usual hold; a reply follows 1 second after it clears, over
  another hero at the fire. With one hero at the fire only lines with no reply are said; with none,
  nothing. A tale's bubble (spec 267) comes first: talk waits until 6 seconds after it. A hero out
  gathering never speaks. Bubbles move with the pan and are clipped with the scene. Nothing is said while
  the Camp is closed, and opening it says nothing for the first 4 seconds.
- **R3. Pets at camp.** Each pet the colony has found that is not going down with the party sits by the
  fire at its own spot (`pet_0` to `pet_2`, in the pets' order, just past the right tent at 84, 94
  and 104, on the ground in front of what stands there, clear of every seat and tent), as its own figure at the scene's scale, idling at the
  camp's calm pace. The pet going down is not there; choosing another on the Pets tab swaps them at
  once. Pointing at one tips its name and `At Camp`; clicking it shows the Pets tab.
- **R4. Trophies.** Right of the Trade Post, in the room the camp has (`CampSpots.REACH` stays 350), a
  trophy stands for each area whose guardian has been beaten, in the areas' order at `trophy_0` to
  `trophy_3` (210, 226, 242, 258): a post with something of the guardian on it, lit in its area's
  light, drawn by the lane in Deepglow (a crown of slime, a clay fist, a jawbone and tooth of the Maw, the
  Bone Lord's skull; a first pass). A trophy tips `The Slime King, beaten` and under it the area's name.
  One raised while the Camp is open swells as a thing does. With none beaten nothing stands there, and
  the camp still pans to the empty ground.
- **R5. Cost.** A closed Camp costs nothing. Open and still between lines, a frame makes no node and
  words nothing; the pets' figures cost what a seated hero's does.

## Interfaces

```gdscript
# game/ui/windows/camp/camp_talk.gd
class_name CampTalk
## Says [param text] over seat [param seat] now, as the scene's own talk would. For tests.
func say(seat: int, text: String) -> void
## The line showing and the seat it stands over; "" and -1 with none.
func line_showing() -> String
func speaker() -> int
```

The talk, the pets and the trophies are each a class of their own beside `CampScene`, which only makes,
refreshes and advances them.

## Acceptance

`tests/acceptance/test_269_the_camp_talks.gd`, one test a requirement:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_lines_as_data` | The counts; every line's length; each validates; the three refusals |
| R2 | `test_r2_talking` | With a fixed seed: nothing for 4 s, then a line within 22 s over a seated hero that fits its class; with the party in a guardian's chamber over many lines about two in three are `GUARDIAN` lines; a reply follows over another seat; one hero says no line with a reply; a hero out never speaks; no line twice running; nothing while closed |
| R3 | `test_r3_pets_at_camp` | Two found and one going down: one figure at `pet_0`; change the one going down and the figures swap on the next refresh; the tip; the click shows the Pets tab |
| R4 | `test_r4_trophies` | None beaten: none; two beaten: two at their spots with their tips; a guardian beaten while open adds its trophy swelling |
| R5 | `test_r5_cost` | 120 still frames between lines: no node made, nothing worded |

For Zak's playtest: whether the camp's voice is right and how often it should speak; the trophies' look.

## Out of scope

Heroes walking about or sitting down (a drawn sit is later), heroes turning to the speaker, sound,
lines in the labyrinth, a log of what was said, keepers talking, anything the simulation counts.

## Paths

- `game/ui/windows/camp/` (new classes; `camp_scene.gd` and `camp_spots.gd` for the spots, the reach and
  the three calls), `game/ui/windows/shop_window.gd` only for the pet's click
- `data/camp_talk/` (new), `sim/defs/camp_talk_def.gd` (new), `sim/defs/content.gd` (the row and
  `camp_talk(id)`, `camp_talk_ids()`), `docs/standards.md`, and tests that count `Content.KINDS`' rows,
  only that count
- `assets/sprites/props/` (the trophies' sheet), `assets/style/deepglow.txt`,
  `tools/tests/test_121_deepglow_sheets.py`, `docs/wiki/sprites/`
- `tests/acceptance/test_269_the_camp_talks.gd`, `tests/support/camp_fixture.gd`; `test_265_a_camp_with_room.gd` where it pins `REACH`
- `tools/dev.py` and `tools/tests/` only if the `data` step must learn the new folder
- `game/dev/showcase*.gd`, `docs/architecture.md`, `docs/guides/ui.md`, `docs/wiki/`

## Open questions

None.

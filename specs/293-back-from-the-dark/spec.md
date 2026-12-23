# 293 — Back from the dark

- **Status:** landed, provisional
- **Milestone:** M3
- **Depends on:** 031, 062, 214, 260, 289
- **Pull request:** [#292](https://github.com/zakpruitt/colony/pull/292)

## Intent

The report after time away is the first thing a returning player sees, and it is a grey list: the haul is its smallest line, the
heroes are four words among the counts, and what waits at the Camp is read and then looked for by hand. It says the same things,
laid out so the eye finds them, and what waits is one click away.

## Requirements

- **R1.** The report opens on a picture: the four going down stand on a cave floor in the light of the area they are in, wearing
  what they wear, with how long they were away and where they went written over it.
- **R2.** Under it, what was gained: a plate for the gold and one for each resource, icon and count, counting up as before.
- **R3.** Then the counts at the left and the heroes at the right, each hero with its portrait beside the levels it gained; under the
  heroes, what happened that is a sentence; a pet found is told over them.
- **R4.** Last, under *At the Camp*, each thing that waits there, in gold, with a *Show* button. It closes the report and opens the
  Camp at that thing. With nothing waiting there is no such heading.
- **R5.** It says everything it said, in the same words, and fits the smallest room: counts and sentences too long for it scroll,
  while the haul, what waits at the Camp and the closing button are always seen.

## Interfaces

```gdscript
# AwayStory.Row
enum Part { WHERE, COUNT, HERO, NEWS, WAITS }
var part: Part
var hero_id: int       # a hero's row, else -1
var thing: StringName  # what a row that waits is about: a tile of CampStrip, a work, or the trader

# AwayWindow
signal asked(thing: StringName)
func _init(report: AwayReport, party: Party, looks: HeroLooks = null)

# UiRoot
func show_away(report: AwayReport, party: Party, looks: HeroLooks = null) -> AwayWindow
```

## Acceptance

`tests/acceptance/test_293_back_from_the_dark.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_party_in_its_areas_light` | four figures inside the picture, its light the area's, the time and place over it |
| R2 | `test_r2_the_haul_on_plates` | a plate for each gain, in a row, holding its icon and count |
| R3 | `test_r3_counts_beside_heroes` | counts left, heroes right with their portraits, sentences under the heroes |
| R4 | `test_r4_what_waits_is_a_click_away` | *Show* closes the report and opens the Camp at the thing; no heading with nothing waiting |
| R5 | `test_r5_a_long_story_scrolls` | the fullest report in the smallest room: inside it, haul, what waits and button in view |

For Zak's playtest: whether it feels like a welcome back, and whether twelve seconds is long enough before it goes by itself.

## Out of scope

New things to count, what the replay plays, how long the report stays.

## Paths

- `game/hud/away_story.gd`, `game/ui/windows/away_window.gd`, `game/ui/windows/away_banner.gd`, `game/ui/ui_root.gd`, `game/main.gd`
- `game/dev/showcase_moments.gd`
- `tests/acceptance/`, `docs/`, `specs/`

## Open questions

None.

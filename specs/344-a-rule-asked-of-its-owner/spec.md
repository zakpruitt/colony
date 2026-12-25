# 344 — A rule asked of its owner

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 325, 337
- **Pull request:** [#345](https://github.com/zakpruitt/colony/pull/345)

## Intent

Three leftovers from the read of the windows outside the Camp. The map works out how far an area's
mastery has come with the formula the simulation's `AreaMastery` already holds (`KILLS * rank * rank`),
so the two can drift. The talent rules take a hero's class and ignore it, and the hero window's
helpers pass it along. And the Tally searches each ability line for its labels and its bar every time
it refreshes. A player sees no difference.

## Requirements

- **R1. The mastery's share is the mastery's to say.** `AreaMastery` answers how far an area has come
  toward its next rank, from 0 to 1 (1 at the top rank). The map's bar asks it; `KILLS * rank * rank`
  is written in `AreaMastery` alone.
- **R2. A talent rule takes what it uses.** `TalentRules.points_at` loses the class it ignores, and
  with it `TalentPoints.last_paying_level`, `next_paying_level` and `most_points` take only what they
  use. If that leaves `TalentRules` a function that only forwards, its callers ask `AbilityTree`
  and the pull request says so. `TalentRules.level_pays` loses the class it ignores the same way
  (its caller is `sim/expedition/bench_work.gd`).
- **R3. The Tally keeps what it made.** An ability line's two labels and its bar are kept when the line
  is made; a refresh and `TallyText` read them, and neither searches the line with `find_children`.
- **R4. The area at an index is asked, too.** `tally_window.gd` (on `AREA_CHANGED`) writes out "the id
  of the area at this index"; it asks `AreaNews.area_at`, as the frame does. So does
  `game/save/away_replay.gd` on `MASTERY_GAINED`, which already asks it on `AREA_CHANGED`.
- **R5. Nothing the game does changes.** Every recorded state hash stands unedited, and the tests of
  the map, the talents and the Tally pass, changed only where they call a name whose arguments this
  spec changes; the pull request lists each.

## Interfaces

```gdscript
# sim/expedition/area_mastery.gd
func share(area: StringName) -> float  # 0 to 1 toward the next rank; 1 at the top rank
# sim/party/talent_rules.gd
static func points_at(level_number: int) -> int
```

## Acceptance

`tests/acceptance/test_344_a_rule_asked_of_its_owner.gd`. R1 compares `share` with the bar's fill at no
kills, part way through a rank, on a rank's first kill and at the top rank, and is seen to pass on the
unchanged code through the map's own sum first (the fills must not move). R2 and R3 are read from the
code by the reviewer; R3 also asserts a refresh of the Tally leaves the same words and bars as before.
This spec changes nothing the game does: the older tests named in R5 are run on the unchanged code
first and seen to pass.

## Out of scope

`HeroWindows.frame_tip` (spec 342 holds it). What mastery gives, or when a talent point comes.

## Paths

`sim/expedition/area_mastery.gd`, `sim/party/talent_rules.gd`, `sim/party/hero.gd`,
`sim/talent_save.gd`, `sim/expedition/bench_work.gd` (the one call), `game/save/away_replay.gd` (the
one lookup), `game/ui/windows/area_map_window.gd`, `game/ui/windows/talent_points.gd`,
`game/ui/windows/hero_abilities_tab.gd`, `game/ui/windows/tally_window.gd`,
`game/ui/windows/tally_text.gd`, `tests/`, `docs/`, `specs/344-a-rule-asked-of-its-owner/`

## Open questions

None.

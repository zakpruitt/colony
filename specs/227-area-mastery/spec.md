# 227 — Area mastery

- **Status:** landed
- **Milestone:** Economy pass
- **Depends on:** 224, 225, 226
- **Pull request:** [#236](https://github.com/zakpruitt/colony/pull/236)

## Intent

Once an area's guardian falls the party leaves it for good: after twelve hours it farms Ember
Deep alone, embers pile up by the hundred thousand and the first three areas are dead ground,
though the Colony's upgrades ask for their resources at every rank. This spec gives every area a
mastery that grows with the monsters killed there and pays in that area's gold and resources: a
long, overarching goal (four areas to master) with a knee in it, and a reason to go back.

## Requirements

- **R1. Kills are counted by area.** The simulation keeps, for each area, the monsters the party
  has killed there (guardians count ten). Saved as an optional `mastery` (area id to kills, known
  ids only, no negative; refused by name otherwise); in the state hash only when any is above 0.
- **R2. Mastery has twenty ranks with a knee.** An area's rank is the highest `n` (to 20) with
  kills at or above `AreaMastery.KILLS * n * n` (`KILLS` 60 to begin: rank 1 at 60 kills, rank 5
  at 1,500, rank 20 at 24,000). `AreaMastery.rank(area)`, `kills(area)`, `next_at(area)`.
- **R3. What a rank pays.** Each rank of an area's mastery adds 4% to the gold and 4% to the
  resources the party is given in that area (kills, quests, caches), multiplied with the Camp's
  and Colony's shares, the resources' fraction kept as Foragers' is (226). XP is not touched.
- **R4. Told as it happens.** A rank gained sends `MASTERY_GAINED` (the area, the rank), written
  once in the journal (`Mossy Hollow mastered to rank 3: +12% gold and resources there`) and
  shown as a passing line as other gains are; only for a rank gained while watched or in the
  away report's summary (`World.may_animate`).
- **R5. Seen on the Map.** Each area's card on the Map window shows its mastery: rank, a thin bar
  to the next rank, and `+12% here`; its tip gives kills and the kills to the next rank. An area
  not yet opened shows nothing of it. The card rewords on a rank or, while the window is open, on
  the bar's pixel moving; never by the frame otherwise.
- **R6. Old saves load.** A save without `mastery` starts every area at 0 kills; version 13;
  hash unchanged at 0.
- **R7. Measured and fitted.** `sim` gains `--farm=<area id>` (after the Deep Maw falls, or from
  the start if given with `--area`, the party stays in that area at its deepest safe stage) and
  the series a `mastery` column (the four ranks). On seeds 1 to 3 the lane measures kills an hour
  in each area for a party that has beaten the Deep Maw, and fits `KILLS` in at most three rounds
  so that an area farmed alone by such a party reaches rank 20 in 25 to 40 hours; and runs the 226
  command for 45 hours to show what the travelling player's ranks are at 15, 30 and 45 hours and
  what moved against 226's rows. All of it in `docs/balance.md`; a tool test holds the shape
  (seed 1, 600 game minutes, Mossy Hollow's rank between 2 and 12).
- **R8. The wiki is true.** The levels page (or where areas are told) explains mastery with its
  numbers.

## Interfaces

```gdscript
# sim/expedition/area_mastery.gd
class_name AreaMastery
const KILLS: int = 60
const RANKS: int = 20
const SHARE: float = 0.04
func rank(area: StringName) -> int
func kills(area: StringName) -> int
func next_at(area: StringName) -> int          # kills for the next rank; 0 at the last
func bonus(area: StringName) -> float          # 1.0 + SHARE * rank
```

`expedition.gd` is at its cap (750 lines, 13 public methods): the counting and the bonus live in
`AreaMastery`, held by the expedition (a class that holds the expedition back keeps a `WeakRef`).

## Acceptance

`tests/acceptance/test_227_area_mastery.gd`, a test a requirement (`test_r1_…` to `test_r6_…`),
each written first and seen to fail: R1 with kills in two areas, a guardian's ten, the save's
refusals and the hash; R2 at the edges of ranks 1, 2 and 20; R3 with a kill's gold and 50
resource drops at ranks 0, 5 and 20 in the area and unchanged in another, with Foragers and Fat
Purse bought too (the product exact); R4 by the event, the journal's line once and nothing for a
stale one; R5 by the card's words, bar and tip, an unopened area's silence and the rewording
counted over 120 still frames (none); R6 with an old save and a hash pinned from `dev` before the
change. R7's shape is `tools/tests/godot/test_227_mastery_grows.py`. The lane shoots the Map with
ranks on its cards at both rooms.

## Out of scope

- Fitting the whole to the target hours (229), a mastery for stages, heroes or classes, new
  areas, any change to guardians or to what opens an area.

## Paths

- `sim/expedition/area_mastery.gd`, `sim/expedition/expedition.gd`, `resource_drops.gd`,
  `bench_work.gd` (the kept fractions, if shared), `quest_work.gd`, `side_path_walk.gd`,
  `sim/sim_event.gd`, `sim/simulation.gd`, `sim/area_save.gd` or `sim/resource_save.gd`
- `game/hud/journal.gd` and the class that words its rows, the Map window's files under
  `game/ui/windows/`, `game/save/away_replay.gd` and `away_report.gd`, the file that shows
  passing gains
- `tools/dev.py`, `tools/godot/run_sim.gd`, `tools/godot/sim_series.gd`, `tools/tests/`
- `tests/acceptance/test_227_area_mastery.gd`, `tests/support/`, and existing tests that list a
  save's keys (`test_014`, `test_093`, `tests/unit/test_save_progress.gd`), every event kind, the
  series' columns or the Map card's lines, or pin a run's gold or resources that mastery now
  raises (state hashes of long runs), changed only that far and named in the pull request;
  `test_198` and `test_076` if a listener is added
- `docs/balance.md`, `docs/architecture.md`, `docs/standards.md`, `docs/wiki/`

## Open questions

None.

# 224 — Guardians that hold the way

- **Status:** landed
- **Milestone:** Economy pass
- **Depends on:** 221, 222, 223
- **Pull request:** [#228](https://github.com/zakpruitt/colony/pull/228)

## Intent

Today no guardian stops anyone: all four areas are open in half an hour (`docs/balance.md`). With
222's slower levels and 223's longer Camp, a guardian can be what an area is for: a wall the party
meets early, cannot pass, and comes back to stronger. This spec makes the four guardians that
strong, so the areas open near 20 minutes, 2 hours and 6 hours and the Deep Maw falls near 15, and
it stops a beaten party from throwing itself at the wall every two minutes: it holds, farms, and
tries again when it has grown or ten minutes have passed.

## Requirements

- **R1. The guardians are walls.** Their `max_health` and `damage` in `data/monsters/` become:
  Slime King 21,000 and 50; Clay Colossus 95,000 and 200; Bone Lord 190,000 and 120; Deep Maw
  480,000 and 260 (today 4,500 and 30; 3,500 and 90; 4,000 and 40; 6,500 and 80). A fight still
  ends at 90 seconds, so a guardian's health is first a test of the party's damage. Nothing else
  of a guardian changes, and no other monster does.
- **R2. A beaten party is wary.** When the party loses a fight that held a guardian (wiped or
  overwhelmed), it becomes wary of that guardian: until the wariness ends it keeps from that
  guardian exactly as the Hold order keeps it (`Expedition.is_holding()` is true, it hunts on the
  stage, it does not climb to it), whatever the order is. A party that was sent up to the
  guardian's stage and fell back below it stays below.
- **R3. Wariness ends** at the first of: the lowest level among the four going down is higher than
  it was at the loss; `Expedition.WARY_SECONDS` (600 game seconds) have passed since the loss; the
  player gives a guardian order (either one, the same one too); the party leaves for another
  area; the guardian is dead. Then the order alone decides again. It is not saved: a loaded game
  is not wary. It is part of the state hash only while it holds.
- **R4. The party says so.** `WARY_BEGAN` and `WARY_ENDED` are events (source: none; amount: the
  guardian's stage). While wary the frame's goal for the guardian reads as its Hold goal does but
  says why and until when: `Beaten by the Slime King. Trying again in 6:40, or a level sooner`
  (the time by the wall clock, through `GamePace`), and the journal notes the loss once.
- **R4b. The level a guardian is said to want is true.** The goal's "level N of about M" and the
  defeat note's "balanced for about M" take M from data, not from the stage plus four: each area
  names the level its first guardian is met at (`AreaDef.guardian_level`, from this spec's
  balance runs: the party's lowest level as that guardian first fell, averaged over seeds 1 to 3
  and rounded; `validate()` wants it above 0), and a later guardian of the area adds the stages
  between, as `Goals.guardian_level` did. Tested for the four areas' first guardians and one later.
- **R5. Old saves load,** unchanged and unversioned: nothing saved changes. A save standing past a
  guardian keeps the areas it has open.
- **R6. Measured, and fitted once.** With the 221 command on seeds 1, 2 and 3 (`--buy-upgrades
  --spend-talents --winding --travel --series=180 --minutes=1800`), `docs/balance.md` gains the
  rows and milestones. The aim, on the average of the three seeds: The Claypits open between 0.25
  and 0.45 hours, the Old Crypt between 1.5 and 2.6, Ember Deep between 4.5 and 7.5, the Deep Maw
  beaten between 11 and 19; wipes in any three hours under 40 (the lead's trial without R2 had
  85 to 105). If the first measure misses a window, the lane may move that guardian's
  `max_health` (only) by up to 40% either way from R1's number, at most three rounds, and says
  in the pull request what it moved and why; if a window still cannot be met it stops and reports.
  A tool test holds the shape: seed 1, 180 game minutes, `ember_deep` is not open and
  `mossy_hollow`'s guardian is beaten. `test_036`'s R6 gets back the assert 222 took from it,
  now true again: on at least 3 of its 5 seeds the party loses to the first guardian before it
  beats it (its two times, met by minute 25 and beaten within the hour, move only if R1 makes
  them false, to the nearest five minutes that hold on all five seeds).
- **R7. The wiki is true.** The monsters' page gives the guardians' new numbers; the loop's page
  says what a party does after a guardian beats it.

## Interfaces

```gdscript
# sim/expedition/expedition.gd
const WARY_SECONDS: float = 600.0
# sim/expedition/guardian_wariness.gd (new): what is kept and every question about it
class_name GuardianWariness
func is_wary() -> bool
func seconds_left(tick: int) -> float
# SimEvent.Kind gains WARY_BEGAN, WARY_ENDED (at the end of the enum)
```

`expedition.gd` is held to 800 lines and 16 public methods: the wariness is a class of its own that
the expedition holds (`Expedition.wariness`), asked by `is_holding()`.

## Acceptance

`tests/acceptance/test_224_guardians_that_hold_the_way.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_guardians_numbers` | the eight numbers; a level-8 party loses to the Slime King by the limit, a level-30 one wins |
| R2 | `test_r2_a_beaten_party_is_wary` | after the loss, under Challenge, `is_holding()` is true and in ten game minutes of steps no fight holds the guardian |
| R3 | `test_r3_wariness_ends` | one case each: a level gained, 600 seconds, an order given, another area, the guardian dead; a loaded save is not wary; the hash differs only while wary |
| R4 | `test_r4_the_party_says_so` | both events with the stage; the goal's sentence with its time; one journal line |
| R5 | `test_r5_old_saves_load` | a save with all four areas open loads with them open |
| R6 | `tools/tests/godot/test_224_areas_take_time.py` | the shape above |

## Out of scope

- Area base levels, other monsters, the stage a guardian stands on, the 90-second limit.
- Any new order or button; a setting for the wariness.
- The Colony's upgrades (225), which will move these hours again; 229 fits them last.

## Paths

- `game/hud/defeat_note.gd`, `sim/defs/area_def.gd`, `data/areas/` (R4b), `tests/support/`, `tests/colony_test.gd` (a helper that lowers guardians for a test)
- `data/monsters/slime_king.tres`, `clay_colossus.tres`, `bone_lord.tres`, `deep_maw.tres`
- `sim/expedition/expedition.gd`, `sim/expedition/guardian_wariness.gd`,
  `sim/expedition/party_places.gd`, `sim/expedition/party_orders.gd`,
  `sim/expedition/pending_orders.gd`, `sim/expedition/area_travel.gd`, `sim/sim_event.gd`
- `game/hud/goals.gd`, `game/hud/hud.gd`, `game/hud/journal.gd` and the class that words its rows
- `tests/acceptance/test_224_guardians_that_hold_the_way.gd`,
  `tools/tests/godot/test_224_areas_take_time.py`
- Existing tests that beat a guardian, pin its numbers or a run's result made false by R1 to R3
  (26 files under `tests/` and `tools/tests/` name a guardian), changed only that far and named in
  the pull request: a test that only needs a guardian dead may raise its party or lower the
  guardian for itself; `tools/godot/sim_series.gd`, `game/dev/showcase_moments.gd`,
  `tools/godot/wiki_scene.gd`, `tools/godot/perf.gd` on the same terms
- `docs/balance.md`, `docs/architecture.md`, `docs/wiki/`

## Open questions

None.

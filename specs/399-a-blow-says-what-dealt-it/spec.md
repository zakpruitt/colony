# 399 — A blow says what dealt it

- **Status:** landed, provisional
- **Milestone:** Four roles, one hero each
- **Depends on:** 393
- **Pull request:** [#395](https://github.com/zakpruitt/colony/pull/395)

## Intent

The party tally is where a player sees what each hero's abilities are worth. The events do not say what dealt a blow, so
`AbilityCredit` (288 lines) works it out from the wind-ups, shots and uses around it, and it is wrong for every blow that
lands some time after its ability was used: the tally files those under `Strikes`. In one guardian's fight that was 185
of the Bard's 222 blows, and its opened line named none of its songs. Of the heroes' 28 abilities 27 have such a landing,
of their own or by an augment. The battle knows what dealt each blow. With this spec it says so, and the guesswork goes.

## Requirements

- **R1. A blow, a heal and a miss say what dealt them.** HIT, HEALED and MISSED carry:
  - for what an ability does, at once, later or as a passive, its id; for the life steal of its blow the same;
  - for what a status does each second, the status, and the ability by which that fighter put it there last;
  - for a strike that a passive multiplied, and what that strike healed, the passive's id;
  - for an ordinary strike or heal, landed, dodged or missed, neither.

  A blow that a shield absorbs a part of names the same in both its events. One that a later landing dealt says that it
  was later.
- **R2. The tally names every blow and heal by it.** The later landings of an ability are under its name, with what it
  did at once; `Strikes` and `Heals` hold ordinary strikes and heals and nothing else. A status keeps its line.
  The window has a line for each of the seven a hero can have (four abilities, strikes, a status, buffs; six before).
- **R3. Who has a blow stays.** Every hero's total and the party's are what they were, to the point, but for haste, which
  now counts on every ordinary strike (393 misses about one in a hundred) and on nothing else.
- **R4. The screen draws what it drew.** Same drawers, sparks, dust and colours of numbers for the same fight.
- **R5. The simulation plays as before:** every state of every recorded game is the same. What the games tell is recorded
  again, as three kinds of event say more.
- **R6. The guesswork goes:** the wind-ups, shots, uses and landings `AbilityCredit` keeps. What is left of the class
  reads one event and is under 100 lines.

## Interfaces

```gdscript
# sim/sim_event.gd, for HIT, HEALED and MISSED as well
var ability_id: StringName  # what dealt it, "" for an ordinary strike or heal
var status: int             # the status that worked, else -1
## For HIT, HEALED and MISSED: true when a later landing (EFFECT_LANDED) of the ability dealt it.
var later: bool = false
```

`AbilityCredit.key`, `name_of`, `ability_of`, `STRIKES`, `HEALS` and `BUFFS` stay; whether a blow is an ordinary strike is
asked of the event. How the battle hands the three to its events is the lane's business.

## Acceptance

In `tests/acceptance/test_399_a_blow_says_what_dealt_it.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_every_ability_names_itself` | each hero's four abilities with every augment, and each monster's and guardian's move, used in a staged fight: every blow, heal and absorbed blow it makes names it, a status it left names the status and it, and a strike beside it names nothing |
| R1 | `test_r1_the_odd_ones` | a passive that multiplies a strike, life steal, a dodge, a blow a shield absorbs part of, two fighters' bleeds on one monster |
| R2 | `test_r2_the_tally_names_it` | for each class the lines of a fight: each of its abilities used is there by name, and `Strikes` is the sum of its ordinary strikes |
| R3 | `test_r3_the_same_totals` | each hero's damage and healing in a guardian's fight against the plain sum of its events, split by buffs as 393 says |
| R4 | the drawers' tests and recorded figures | unedited |
| R5 | `test_380_recorded_games` | the states as they were |

Seen in a shot: the Bard's opened line in the tally, before and after.

## Notes for the lane

- Three places in the battle deal or heal: an ordinary strike (`Battle._apply`), an ability's effect
  (`BattleAbilities._apply`) and a status's second (`BattleStatuses._work`). `BattleEchoes` lands the later ones.
- The battle keeps the ability of the strongest part of a status only; the one a fighter put there last is what
  `ShownStatus.ability_from` keeps today.
- The drawers take a blow from an ability's use at once (`ClassDrawer._struck`, `CastSparks.contact`), and a later
  landing's from `LandingBook`. Today they tell the two apart because the later one is credited to nothing.
- Also readers of the guesswork: `tools/godot/guardian_book.gd`, the watcher in `tools/tests/runs/test_sim_hours.py`,
  `tests/support/still_fight_fixture.gd`. `tools/godot/counted_battle.gd` overrides `Battle.record`.
- Tests that make a HIT by hand give it its ability where the tally's lines are asked for.
- 389 and 394 are built beside this one and touch `battle.gd` and `combatant.gd` in a few lines each. Whoever lands
  second rebases and records the games again.

## Out of scope

What counts for whom (393), new lines or tabs in the tally, any number of the game.

## Paths

- `sim/sim_event.gd`, `sim/combat/`
- `game/effects/`, `game/hud/tally.gd`, `game/ui/windows/tally_text.gd`
- `tools/godot/`, `tools/tests/runs/`
- `tests/`
- `docs/architecture.md`, `docs/guides/`, `docs/wiki/`
- `specs/399-a-blow-says-what-dealt-it/`

## Open questions

None.

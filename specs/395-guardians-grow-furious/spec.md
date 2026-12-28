# 395 — Guardians grow furious, and the clock goes

- **Status:** landed, provisional
- **Milestone:** Four roles, one hero each
- **Depends on:** 392, 394
- **Pull request:** [#398](https://github.com/zakpruitt/colony/pull/398)

## Intent

A guardian fight is lost today when 90 seconds of the game run out, so it asks one thing of a party: damage. A tank and
a healer earn nothing in it. This spec takes the clock away and makes the guardian itself the threat: its ordinary hits
are too heavy for anyone but a tank, its big move hits the whole party, which is the healer's to mend, and it hits
harder the longer the fight lasts, so damage and a support still matter and no fight drags on.

## Requirements

- **R1. A guardian's fury.** Every 10 seconds of the game into a guardian fight, the guardian's damage rises by 30% of
  what it began with: 30% harder after 10 seconds, 60% after 20, and so on. Everything it does by its damage rises with
  it: strikes, moves, and the burning put on from then on. How much is a number of the monster's data, `fury`; a
  guardian has one above 0 and no other monster may. An ordinary fight has none.
- **R2. The time limit goes.** No fight is lost at 90 seconds. A fight of any kind that nobody has won after 300 seconds
  of the game (`Battle.MAX_TICKS`, there today) is lost, and the heroes still standing fall as they do at the limit now.
  A fight whose last monster falls on the same tick as the last hero is won: the party rests where it fell and gets up.
  Today it is told as both (`GUARDIAN SLAIN`, the next area opens, `WIPED`) and the guardian stands whole again.
- **R3. The guardians, at their first stage** (health / damage / what their big move does; today's in brackets):

  | Guardian | Health | Damage | Big move |
  |---|---|---|---|
  | Slime King | 14,300 (16,500) | 75 (42) | Royal Slam 0.8 (1.6) |
  | Clay Colossus | 78,000 (82,000) | 410 (160) | Quake 0.45 (0.8) |
  | Bone Lord | 162,000 (165,000) | 210 (90) | Grave Chill 1.2 (0.8) |
  | Deep Maw | 480,000 (400,000) | 1,090 (210) | Ember Breath burns 0.13 a second (0.25) |

  Nothing else of theirs changes. Losing costs what it does today.
- **R4. Ordinary rooms are as they are:** no ordinary monster's number changes.
- **R5. The level a guardian asks for** (`AreaDef.guardian_level`, which the goals and the defeat note tell) is 9, 22, 31
  and 52 in the areas' order: about where the starting party beats it by 391's command (within three levels), and near
  where the measured player first does.
- **R6. The boss bar shows the fury in place of the time.** The time line, the notch across the bar, the shortfall
  behind it and every word about time go. Where the time line was stands a row of twelve pips, as wide as the bar: one
  lights in gold each time the fury rises, white for the moment it does; the unlit are `mid`; past twelve the row stays
  full. The bar's tip says, under what a guardian is: `The longer the fight, the harder it hits.` and once the fury has
  risen `The longer the fight, the harder it hits: 90% harder now.`
- **R7. The guardian shows it too:** each time its fury rises it flares for a moment in its area's light, with what the
  game can already draw. The sim says so with an event of its own; the view works nothing out.
- **R8. Every defeat is told the same way, and how close it was.** `OUT OF TIME`, `Out of time! Regrouping`, `Ran out of
  time against` and `(2 out of time)` go: the banner says `WIPED`, the place panel `Chased home! Regrouping`, the defeat
  note and the journal `Beaten by the Slime King on Mossy Hollow 5`, the away report `Wipes 3`. After a defeat by a
  guardian the note's second line is, in this order: the level it asks for, as today; the talent points not spent, as
  today; else `It had 23% of its health left`, from what it had as the last hero fell.
- **R9. The hours.** The measured player beats the last guardian at hour 15 (its window becomes 13.5 to 16.5) and the
  other three inside theirs, the Bone Lord's beginning at 5.0 again; all recorded again
  (`tools/tests/runs/test_sim_hours.py`). In the lead's trial games, with 394's heroes, they fell at hours 0.36, 2.3,
  5.7 and 15.4. The Deep Maw was fitted again on the lane's games of seeds 1 to 12, as the test's three are slow ones:
  at 460,000 and 1,040 she fell at a mean of 13.6 hours, and at the numbers above at 14.8.
- **R10. Nobody lies where they should not.** A hero who has fallen lies still where it fell: a guardian that walks over
  it moves it by no pixel (today it jumps aside for a frame or three, by 10 to 47 pixels, in the freeze of a critical
  hit). A monster slain in a fight that a rest follows at once goes as it does after any other won fight (today it lies
  on its side by the campfire until the rest is over, a guardian with its crown and all). During a fight the slain lie
  as they do.

## Interfaces

```gdscript
# sim/defs/monster_def.gd
## The share of its first damage a guardian's hits gain every [constant Battle.FURY_SECONDS] of a fight; 0 for the rest.
@export var fury: float = 0.0

# sim/combat/battle.gd
const FURY_SECONDS: float = 10.0

# sim/sim_event.gd, last of Kind
FURY_ROSE,  # source_id: the guardian; amount: how many times it has risen in this fight

# sim/expedition/last_wipe.gd
var left: int  # what the monsters had left as the last hero fell, in thousandths of all they came with; 0 before any wipe
```

`Expedition.BATTLE_LIMIT_SECONDS`, `FightPace`, `LastWipe.is_out_of_time` and `AwayReport.wipes_out_of_time` go.

## Acceptance

In `tests/acceptance/test_395_guardians_grow_furious.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_fury_rises` | the damage of a strike, a move and a burn before and after each rise, at the first stage and at a deeper one; every guardian's data; an ordinary monster given a `fury` does not validate |
| R2 | `test_r2_no_clock` | a guardian fight passes 90 seconds; one that nobody can win ends lost at 300, every hero fallen, with its events |
| R2 | `test_r2_falling_together_is_won` | the last hero and a guardian fall on one tick: the fight is won, its room empty, nothing says a wipe (event, banner, note, journal, report), the party rests and all four get up |
| R3, R4 | `test_r3_the_numbers` | the table; every ordinary monster's numbers as they were |
| R3 | `test_r3_every_role_counts` | the starting party against the Clay Colossus at the level it asks for: whole it wins two fights of three; without its tank, its damage hero, its support or its healer it loses them (in the trial that costs 11, 13, 5 and 7 levels) |
| R5 | `test_r5_the_level_it_asks_for` | as said, over 391's fights |
| R6 | `test_r6_the_boss_bar` | the pips through a fight of thirteen rises, each drawn by the bar of itself (`draws`), the tip's words, and that no time is drawn or told |
| R7 | `test_r7_it_flares` | one event a rise, one flare, none in a stall |
| R8 | `test_r8_every_defeat` | the banner, the panel, the note, the journal and the report after a guardian and after ordinary monsters; the share against the battle's own |
| R9 | the hours' test | hour 15, and the rest |
| R10 | `test_r10_the_fallen_lie_still` | a guardian walks over a fallen hero, with a critical hit's freeze on the way: the hero's place never changes |
| R10 | `test_r10_the_slain_are_gone_by_the_rest` | a guardian, and a room's last monster and one slain before it, in a fight won by a hurt party: gone after the time a death takes; a hero who fell in it lies on till it gets up |

For Zak's playtest: whether a guardian feels dangerous rather than timed, and whether the fury is read without the tip.

## Notes for the lane

- The clock is known to `sim/expedition/expedition.gd` (`_fight`, `_overwhelm`, `_wipe`), `last_wipe.gd`,
  `guardian_wariness.gd` (`left`), `game/ui/frame/fight_pace.gd`, `boss_bar_view.gd`, `game/hud/defeat_note.gd`,
  `place_words.gd`, `journal.gd`, `away_story.gd`, `game/effects/loop_beats.gd`, `game/save/away_replay.gd`,
  `away_report.gd`; tests 015, 020, 024, 041, 224, 229, 301, 303, 320, 365 and `tests/unit/test_expedition_rules.gd`.
- 391's tool knows it too: `GuardianFights.play` stops at it (`tools/godot/guardian_fights.gd`) and its test asks that it
  does; from here on they stop where the battle does. `docs/guides/ui.md` ("How long a fight has left") and the
  architecture page tell of it as well.
- `parties --heroes` watches a minute of a guardian that cannot fall, which is longer than most won fights last. With the
  fury in, a party at the level the guardian asks for falls before the minute is over and every number shrinks: read it
  some levels higher, where nobody falls, and say so in `docs/guides/simulation.md` where the tool is told.
- `Battle.MAX_TICKS` ends a fight as the monsters' win and leaves the standing heroes on their feet: only
  `Expedition._overwhelm` makes them fall today.
- `PARTY_WIPED` says in `flag` whether the time ran out: the flag goes, `amount` keeps the share left, now of every lost
  fight.
- `FURY_ROSE` is heard by a listener the world already has: a new one would have to join `test_198`'s and `test_076`'s
  lists.
- After the numbers are in, read the fights before recording: `python tools/dev.py parties` (391).
- The hours' test plays its long games to hour 15 (`LONG_MINUTES`), where the Deep Maw now falls: they go on to hour 18
  or so. Keep the module's time down as it is the slowest there is (fewer hours on the short seeds, or fewer of them).
- `PartyStand.CAMP` (391) holds the Camp's ranks as each guardian first falls: take them again as its comment says, and
  read `parties` once more after it.
- No old save has to load.
- R10: `GuardianSpacing.space` may pass over whoever lies there. `FallenParty.animate` counts RESTING as down so that a
  fallen hero lies on; only a hero has a rest to get up in.

## Out of scope

The heroes' numbers (394); what stages pay (396); the areas past the last guardian; a new sound.

## Paths

- `sim/combat/`, `sim/expedition/`, `sim/defs/monster_def.gd`, `sim/sim_event.gd`
- `data/monsters/`, `data/monster_abilities/`, `data/areas/`
- `game/ui/frame/`, `game/hud/`, `game/effects/`, `game/save/`, `game/dev/`, `game/world/`
- `tests/`, `tools/tests/`, `tools/godot/`
- `docs/`
- `specs/395-guardians-grow-furious/`

## Open questions

None.

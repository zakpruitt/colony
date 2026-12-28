# 403 — New words for what a move does

- **Status:** landed, provisional
- **Milestone:** The whole cast
- **Depends on:** 397, 399
- **Pull request:** [#402](https://github.com/zakpruitt/colony/pull/402)

## Intent

The eight new heroes do a few things no ability can say yet: turn an ally's hits into critical ones, blind an enemy, stop
the clock so that every blow lands at once when it starts again, make a blow happen twice or not at all, and keep the
damage a shell takes to pay it back. With this spec an ability's data can say each of them, as it says a stun or a shield
today. Nobody uses them yet, so no fight changes. One status that no ability has ever used goes in exchange.

## Requirements

Statuses (`AbilityEffect.Status`; "ordinary strike", "action" and "passive" as in `AbilityDef`):

- **R1. KEEN, 0 to 1:** the chance that a blow of its bearer's own that is not a critical hit becomes one: an ordinary
  strike, or a blow of an action or a passive, at once or later. A critical hit is twice as hard, before armour, and told
  as one, as a strike's is today. It helps.
- **R2. BLINDED, 0 to 1:** the chance that its bearer's ordinary strike at an enemy misses, told as a dodged one is
  (MISSED). A blinded fighter striking a nimble one has to pass both. It hurts.
- **R3. STOPPED, 1 or more:** its bearer does nothing and loses its wind-up, as if stunned, and a blow on it waits. A
  blow that would land on it, a status's too, is told as BLOW_WAITS and does nothing else yet: no damage, no shield used,
  nobody's passive set off, no life stolen, now or later. As the status ends, STATUS_ENDED comes first and then, on that
  tick, every blow that waited lands in the order they came, as what it was (its source, its kind, whether it was
  critical, what dealt it), times the status's amount: against its shields, its health and its passives. The blow that
  kills it is the last. Put on again before it ends it lasts longer, and what waits goes on waiting. If the fight ends
  first, what waits is dropped.
- **R4. CHILLED goes:** from the enum, the marks, the pictures, the washes and motes, the showcase's sample, the wiki and
  the tests. Nothing else in the game changes for it.

Aims and landing places:

- **R5. `Aim.STRONGEST_ENEMY`:** the living enemy with the most health left, the first on a tie; an untouchable one only
  if all are. **`Aim.DAMAGE_ALLY`:** the ally of the damage role while it stands, then the living ally other than the
  fighter with the most damage, then the fighter.
- **R6. `Lands.STRONGEST_ENEMY`:** the enemy R5 names, the target or not. **`Lands.ANOTHER`:** one more of the target's
  side, never the target: of the fighter's enemies the living one nearest to the target, of its own side the living one
  with the least share of its health; nobody when there is no other. For an action aimed at SELF the target is the
  fighter. **`Lands.ITS_STRIKER`,** for an action aimed at an ally: the enemy whose strike or
  action last took health or shield from the target; the nearest enemy when that one has fallen or there was none.

What it does:

- **R7. `Does.REPEAT`,** on an ally: the last blow that ally dealt in this fight happens again: the same damage, times
  `multiplier`, on the same enemy, or on the one nearest the ally when that one has fallen. The fighter who uses it deals
  it, as the blow of its action; armour, might, marks and critical chances are in it already and do nothing to it again,
  shields and passives answer as to any blow, and it is told as critical if the first was. A blow is an ordinary strike,
  or one of an action or a passive; not a status's, and not one of REPEAT's or UNDO's own. With `best` set it is the
  hardest the ally has dealt in this fight. An ally with nothing to repeat is not one it lands on.
- **R8. `Does.UNDO`,** on an ally: the last strike or action's blow that took health from it, and that no UNDO has taken
  back, never happened: it is healed by what the blow took, and the enemy who dealt it, or the nearest one when it has
  fallen, takes that much, times `multiplier`, from the fighter who uses it. Three blows back are remembered. An ally with
  nothing to take back is not one it lands on.
- **R9. Kept damage.** A hero keeps count of the damage it takes, what a shield stopped as well, up to its maximum
  health. `Scale.KEPT` measures by it. As an ability with an effect of that scale lands, the count is taken for all its
  effects, the later ones too, and starts again from 0. A shield, a heal, a status in points and, by R10, a blow can be a
  multiple of it.
- **R10. A blow says what it is a multiple of:** `damage_from` (FIGHTER_DAMAGE, FIGHTER_HEALING or KEPT) replaces
  `damage_from_healing`, in the class and in the three abilities that set it.
- **R11. A blow can always be critical:** `critical` on a DAMAGE effect of an action.
- **R12. An augment can change its ability's own effects:** `strengthens` (0.5 is half as much again) multiplies what the
  ability's own DAMAGE, HEAL and REPEAT effects do; `crits` makes the last of its own DAMAGE effects to land critical.
  An effect another augment adds is left alone. An augment may do only this and add nothing.
- **R13. Once a fight.** REVIVE stands a fighter up at most once in a fight; one stood up before is not one it lands on.

And in the game:

- **R14. Each can be seen and is credited.** KEEN and BLINDED have a mark in the row over the head, a stopped fighter
  stands still, as a stunned one, under a clock's mark instead of the stars; each new status, REPEAT, UNDO, `strengthens`
  and `crits` has a picture for an augment that does it; the showcase's row of statuses shows the three. What KEEN adds
  to a blow counts for whoever gave it, as MIGHTY's part does (`BuffCredit`): of a critical blow that its chance made
  critical, the half it added, times how much of the whole chance it is. What REPEAT and UNDO deal and heal counts for
  the one who used them, under the ability's name. A blow that waited is shared out by the buffs that were on the two
  fighters as it was dealt, not by those there as it lands, and what the stop's own amount adds to it counts for whoever
  stopped the enemy. A landing whose blows wait is drawn as it lands, as any that reached someone (`LandingBook`), and a
  blow that lands late is no other landing's.
- **R15. No fight of today changes.** No new roll is drawn from the battle's dice unless one of these is in play, and
  `tests/recorded/` stays as it is.
- **R16. `validate()` holds each rule:** the ranges above; `best` only on REPEAT; `damage_from` never
  RECEIVER_MAX_HEALTH; REPEAT, UNDO and ITS_STRIKER only where the target or those it lands on are allies, as each says;
  `critical` only on DAMAGE; an augment that does nothing is a problem still, and so is one that strengthens or crits an
  ability with no effect it could change. An effect of scale KEPT may be a hero's alone.

## Interfaces

```gdscript
# sim/defs/ability_effect.gd. The numbers are in the .tres files: new members go at the end.
enum Lands { TARGET, AROUND_TARGET, SELF, ALLIES, ENEMIES, NEAREST_ENEMY, GROUND, STRONGEST_ENEMY, ANOTHER, ITS_STRIKER }
enum Does { DAMAGE, HEAL, PUSH, REVIVE, STATUS, REPEAT, UNDO }
enum Scale { FIGHTER_DAMAGE, FIGHTER_HEALING, RECEIVER_MAX_HEALTH, KEPT }
enum Status { …, UNTOUCHABLE, KEEN, BLINDED, STOPPED }  # KEEN takes CHILLED's place, 12
@export var damage_from: Scale = Scale.FIGHTER_DAMAGE
@export var critical: bool = false
@export var best: bool = false

# sim/defs/ability_def.gd
enum Aim { NEAREST_ENEMY, WEAKEST_ENEMY, FURTHEST_ENEMY, WEAKEST_ALLY, SELF, STRONGEST_ENEMY, DAMAGE_ALLY }

# sim/defs/augment_def.gd
@export var strengthens: float = 0.0
@export var crits: bool = false

# sim/sim_event.gd
## BLOW_WAITS: source and target as HIT, the damage waiting (before the status's amount), flagged
## if critical; what dealt it as HIT says it.
```

What a fighter remembers of the fight (its last and its hardest blow, the last three on it, who struck it last, what it
has kept) lives in a small class of its own, not on `Combatant` or `Battle`, both near their caps.
`tests/support/class_table.gd` gets a row helper for each, so that a hero's table can say all of it.

## Acceptance

In `tests/acceptance/test_403_new_words_for_what_a_move_does.gd`, on stand-in abilities
(`tests/support/stand_in_abilities.gd`).

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_keen_fighter_hits_critically` | at 1 every strike and every blow of an action, at once and later, is critical and twice as hard; at 0.5 about half of what was not |
| R2 | `test_r2_a_blinded_fighter_misses` | at 1 no strike lands; at 0.5 about half; actions land |
| R3 | `test_r3_blows_wait_for_the_clock` | nothing falls and no health goes while it is on; as it ends each lands in order, times the amount, with its source and what dealt it; a shield takes its part; the rest are dropped once it is dead; one put on again; a fight that ends |
| R5 | `test_r5_whom_it_aims_at` | the strongest left, a tie, an untouchable one; the damage hero, fallen, and alone |
| R6 | `test_r6_whom_it_lands_on` | the strongest; another beside the target, on both sides, and with nobody else; the striker, one that has fallen, none |
| R7 | `test_r7_a_blow_happens_again` | the same number on the same enemy, on the nearest once it fell, the best one, `ALLIES`, nothing to repeat, and never a repeated one |
| R8 | `test_r8_a_blow_never_happened` | health back, the striker hurt by as much, a second UNDO takes the one before, a shield's part is not given back |
| R9 | `test_r9_what_was_taken_is_kept` | the count with and without a shield, its most, taken once for effects now and later, and starting again |
| R10 | in `test_380_every_class`, unedited | the Cleric's three hit as they did |
| R11, R12 | `test_r12_an_augment_changes_the_abilitys_own` | half as much again, the last blow critical, added effects left alone |
| R13 | `test_r13_stood_up_once` | the second time does nothing |
| R14 | `test_r14_each_is_seen_and_credited` | marks, the clock in place of the stars, pictures, the parts of a keen blow, and a repeated blow under its ability; a blow that waited, dealt with a buff that ended meanwhile and struck after one began; what the stop added; a later landing on the stopped is drawn; every place where a stun ends what was begun, with a stop |
| R16 | `tests/unit/test_ability_validation.gd` | each rule said once |

R4 and R15 are shown by the diff and the suite. For Zak's playtest: nothing yet.

## Out of scope

Any hero, any ability of today, stuns on a guardian, thorns, blows that burn, and how a stopped clock looks beyond R14
(the Clockmaker's own spec draws that).

## Paths

- `sim/combat/`, `sim/defs/ability_effect.gd`, `sim/defs/ability_def.gd`, `sim/defs/augment_def.gd`,
  `sim/defs/def_checks.gd`, `sim/sim_event.gd`
- `data/abilities/consecrate.tres`, `judgment.tres`, `sunburst.tres`
- `assets/sprites/ui/status_icons.*`, `assets/sprites/ui/pictures_augments.*`
- `game/effects/status_marks.gd`, `game/effects/ability_effects.gd`, `game/effects/buff_credit.gd`,
  `game/effects/ability_credit.gd`, `game/hud/tally.gd` (R14's split alone), `game/effects/classes/landing_book.gd`,
  `game/effects/shown_status.gd`, `game/effects/status_book.gd`, `game/world/fight_moves.gd`,
  `game/effects/classes/class_drawers.gd` and `game/effects/monsters/` (where a stun ends what was begun, so does a stop),
  `game/entities/flash.gdshader` (CHILLED's mention), `game/ui/windows/augment_picture.gd`, `game/dev/showcase.gd`
- `tests/acceptance/test_403_new_words_for_what_a_move_does.gd`, `tests/support/`, `tests/unit/`, and the older tests
  that name `damage_from_healing` or CHILLED, or go through every status: 050, 056, 109, 169, 184, 216, 361, 362, 382,
  392, 393, 394; `tests/acceptance/test_380_recorded_games.gd` (a row of its `NOT_MET` for BLOW_WAITS, which no recorded
  game meets)
- `docs/architecture.md`, `docs/style-bible.md`, `docs/standards.md`, `docs/guides/simulation.md`, `docs/wiki/`

## Open questions

None.

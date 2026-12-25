# 348 — An action lands on someone

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 328, 344
- **Pull request:** [#353](https://github.com/zakpruitt/colony/pull/353)

## Intent

A close read of the fights found three places where the code does less than the game says. The
Knight's Whirl of Coals hits everyone within two tiles of it, but a free-standing Knight may begin it
with its target up to 3.3 tiles off; if nobody is within two tiles when it lands, nothing happens and
its nine seconds of cooldown are spent all the same. Over 400 game minutes that lost 29 of 581 Whirls
on seed 1 and 22 of 630 on seed 2 (the Ogre's Club Sweep 7 of 64 and 9 of 89), mostly after the
Knight's own Bash Back or Shockwave had thrown the enemy back. The Knight's Shared Wall, "every ally
gets a smaller shield too", lands a four-second shield on the Knight as well and cuts its own
five-second Ember Guard to four, on 351 of 582 Guards. And the Cleric's Mend lands on whoever was
weakest when its last swing began, up to 1.2 s earlier, not on whoever is weakest now.

## Requirements

- **R1. Withdrawn: an action that lands on nobody is spent, as today.** This spec first asked that
  such an action keep its cooldown. Built, it made things worse: the action stays the longest
  ready, so the Knight chooses it again first, and with an enemy standing 2 to 3.3 tiles off it
  alternates a lost Whirl and a plain strike and uses nothing else. Over 400 game minutes, beside
  the same code without it, the Whirls lost went from 39 to 75 on seed 1 (the most in a row from
  3 to 8) and from 18 to 24 on seed 2. The cure is where an action is begun from, which is a rule for Zak. The code and the
  test for it come out; nothing about a lost action changes.
- **R2. Shared Wall does not shorten the Knight's shield.** Its shield lasts as long as Ember Guard's
  own, 5 s (`data/abilities/ember_guard.tres`), so the Knight's shield ends when the wiki says and
  the allies' smaller one lasts 5 s where it lasted 4.
- **R3. An action that reaches anywhere is aimed when it starts.** A fighter keeps to a chosen target
  only for an action it has to walk to. Mend, Shadowstep and every other action that reaches anywhere
  take the target their aim names (the weakest ally, the furthest enemy) at the tick they begin.
- **R4. The words say what the numbers are.** In `docs/wiki/combat.html`, `docs/wiki/heroes.html` and
  the doc comments of `HeroClassDef.attack_interval` and `AbilityEffect.Status`:
  - `attack_interval` is the wait after a strike before the next wind-up, not the time from strike to
    strike (the Rogue strikes every 0.7 s, not "every 0.5 s"; the class table already says so);
  - haste and slow change that wait and not the wind-up, and a monster's line says so in a way that
    is true of what the player sees;
  - Mighty and Weakened do not change burning or bleeding (Marked does);
  - healing power does not grow with level, and the sentence that says such actions "matter more and
    more as health totals climb" says the opposite.
- **R5. The game's pace holds.** Every recorded state hash and digest these changes move is recorded
  again and listed in the pull request. The milestones of `tools/tests/godot/test_328_the_game_by_the_hour.py`
  stay inside their bands with the table unedited; if one leaves its band the lane stops and reports
  the milestone and its hours before and after.

## Interfaces

No public method changes. `Combatant.chasing` is set only for an action that is walked to.

## Acceptance

`tests/acceptance/test_348_an_action_lands_on_someone.gd`. R1 has no test: one that pins today's
loss (Whirl of Coals wound up, the only enemy moved out of its two tiles before it lands, the
cooldown spent) is welcome and is seen to pass on `dev`. R2 lands Ember Guard with and without Shared Wall and asserts the
Knight's shield ends 5 s after it began both times. R3 lets the weakest ally change between the
Cleric's swing and its Mend and asserts whom the Mend lands on. R4 is read by the reviewer. R5 is the
tool tests in CI and the pull request's list.

## Out of scope

Each is a rule for Zak to judge, recorded with its numbers on the board's notes: a shorter status
cutting a longer one of its kind; a melee fighter striking up to three tiles off with nobody between;
Mighty and Weakened not touching burning or bleeding; Second Swarm against a lone enemy; the passive
abilities no content uses; the Bard's healing power. Where an action is begun from, and with it what
a lost action costs (R1).

## Paths

`sim/combat/battle.gd`, `sim/combat/battle_abilities.gd`, `sim/combat/combatant.gd`,
`data/abilities/ember_guard.tres`, `sim/defs/hero_class_def.gd`, `sim/defs/ability_effect.gd` and
`sim/defs/monster_def.gd` (comments only), `tests/`, `tools/tests/`, `docs/`, `specs/348-an-action-lands-on-someone/`

## Open questions

None.

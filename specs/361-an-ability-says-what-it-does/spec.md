# 361 — An ability says what it does

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 335, 348
- **Pull request:** [#362](https://github.com/zakpruitt/colony/pull/362)

## Intent

Every ability and augment was cast with and without itself against one enemy and three (8
classes, 32 abilities, 160 augments) and its words read against what it did. Most hold. Seven
augments that say they hurt "those beside the target" also hurt the target again, for between 11
and 435 damage a cast, so a player skips them against a guardian, where they are good. `Action,
every 4 s` is the cooldown and not how often it comes: Star Lance says 4 and comes every 5.1 real
seconds alone and every 13.3 with all four abilities known. And the wiki gives a handful of
numbers the data does not.

## Requirements

- **R1. Seven augments name the target.** Their descriptions read:
  Piercing Light `The light bursts on the target and those beside it.`;
  Wider Light `The light strikes the target again and those beside it.`;
  Scatter `The darts hit the target again and those beside it.`;
  Singalong `The target and those near it hear the tune and are hurt.`;
  Pierce `The arrow bursts through, hurting the target again and those beside it.`;
  Resonance `The last wave also hurts the target and those near it.`;
  Shared Pain `The hard pin hurts the target again and enemies near it.`
  Each fits where the hero window shows it at 960x540; one that does not is shortened by the lane,
  keeping "the target", and the pull request says so. The wiki's rows for the seven say the same.
- **R2. A cooldown is called one.** The hero window's ability page reads `Action, 4 s cooldown`
  where it read `Action, every 4 s`, and the actions' row `4 s cooldown` where it read `Every 4
  s`. The wiki's When column reads `4 s cooldown` for `every 4 s`, and `combat.html` keeps its
  sentence that the cooldown counts from when the action lands.
- **R3. The wiki's numbers are the data's.** In `docs/wiki/heroes.html`: Fourth Comet, Briar
  Patch, Reverb and Aftershock give the radius they have with the widening augment each needs
  (3.5, 3.5, 3 and 3 tiles for 2.5, 2, 2 and 2); a time the simulation rounds to whole ticks is
  given as it is played, with the data's number in brackets (Flurry's cuts, Skyward Volley's
  landings, Pounce's second bite, Second Beast's); Slip Away says how long the dodging lasts once the Rogue can be
  hit again, and that it dodges ordinary strikes. In `docs/wiki/levels.html` the Witch Doctor's
  damage by level is what `Hero` gives (5, 14, 24, 34, 54 for 3, 12, 22, 32, 52). The lane checks
  each against `data/` and the code before writing it and lists old and new in the pull request;
  where the data disagrees with the numbers above, the data wins and the pull request says so.
- **R4. Slip Away's words hold in the game too.** Its description reads `Afterwards the Rogue
  dodges half of ordinary strikes for a while.`
- **R5. A card says what a double click adds.** A click on a talent the hero can take asks first
  and a double click learns it at once, yet its card reads `Click to learn` and under it
  `Double-click to learn`. The second line reads `Double-click to learn at once`.
- **R6. Nothing else moves.** No number in `data/` changes and no rule: only descriptions. No
  saved hash moves. The tests of 335 and the abilities' pages pass, changed only where they pin a
  word this spec changes; the pull request lists each.

## Interfaces

None.

## Acceptance

`tests/acceptance/test_361_an_ability_says_what_it_does.gd`, each seen to fail first: R1 each of
the seven descriptions, and for each a staged cast that shows the target takes the augment's
damage (so the words stay true); R2 the page's and the row's words for an action and `Passive`
unchanged; R4 the description; R5 the card's soft line, fitting at 960x540. R3 is read by the reviewer against the data. A screenshot of the
Mage's ability page with Piercing Light shown, at 960x540 and 1280x720, goes in the worktree's
`.shots/` and the pull request names it. The read's own tables are in
`C:/Users/pruit/Desktop/dev/colony/.shots/review_talents/` (`sweep.txt`, `abilities.txt`).

## Out of scope

Each is a rule for Zak, recorded with its numbers on the board's notes: one burn and one bleed to
a fighter, the stronger kept (Searing Edge, Throat Cut and Barbed Tips give 0 to 7% of their words
in a full kit; Longer Thread a third alone); an effect on "everyone it hits" lost when the target
dies of the blow (Smoke Bomb 73% of casts in pack fights, Flash 70%, The Drop 42%); haste, slow
and Quickness changing the wait and not the wind-up (`15% faster` is 8% for the Bard); Second
Swarm adding nothing. The order a push lands in (spec 362).

## Paths

`data/abilities/` (descriptions only), `game/ui/windows/hero_abilities_tab.gd`,
`game/ui/windows/hero_actions.gd`, `tests/`, `docs/`, `specs/361-an-ability-says-what-it-does/`

## Open questions

None.

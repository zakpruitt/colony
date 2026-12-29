# 409 — The Enforcer

- **Status:** in-progress, provisional
- **Milestone:** The whole cast
- **Depends on:** 402, 403, 404, 405, 419, 420, 411 (the small word)
- **Pull request:** —

## Intent

Low on its skates, with a visor, a number and a grin with a gap in it. The Rogue is quick and the Reaper waits. The
Enforcer goes straight through them, with a puck, a shoulder or its fists.

It stands in the game's data already, unfinished (402), with its figure (404). This spec makes it a whole hero: its
numbers, four abilities with five augments each, how every one of them looks, its words. It is not in play yet: no cache
brings it until all eight are done (414).

## Requirements

- **R1. Its data** is what "Its numbers" and "Its moves" say, word for word, but for what R5 moves:
  `data/heroes/enforcer.tres` lists `slap_shot`, `into_the_boards`, `drop_the_gloves`, `hat_trick` in that order, each
  with its five augments.
- **R2. A card is true.** What an ability and an augment say of themselves is what a player sees them do in a fight,
  whatever else of the tree is taken. If a line isn't true, change the effect so that it is, or stop and say so.
- **R3. Each move is drawn** as "Shows" says, by a look of its own in the Enforcer's drawer: the first shape leads the
  eye to where it will go, what lands is seen on the tick it lands, on whoever it lands on and nobody else, and each
  augment changes the picture. A status is worn by the one who has it, in the shared marks.
- **R4. It lets go.** Whatever holds its figure (a pose, its companion, the whole of it) ends at once with a stun, a
  fall, another of its abilities, the end of the fight, a stretch the game skips and the party's walk on, at any moment
  of any of the four: it has all its parts again, and its companion is back with it. In a fight a hero steps and strikes
  between its abilities, so most that last over a second meet a step or a strike: those end only a stance it would glide
  or swing in, and the rest goes along to where the fight takes it. What it has sent out and still lands is drawn as it
  lands, whatever has become of the Enforcer.
- **R5. An even choice.** With the Enforcer in the Rogue's place, a new game's four win at each guardian no more than 2
  levels later or sooner than with the Rogue (3 at one of the four), and without it the other three need at least 2
  levels more at the Clay Colossus and after (`python tools/dev.py parties --hero=enforcer --without --seeds=12`). The
  numbers below are a first guess: move amounts, seconds, cooldowns and its own numbers until that holds. What an effect
  is, on whom and when it lands, what needs what, and the words stay. At the Deep Maw both are taken at 48 seeds
  (`--guardian=ember_deep --seeds=48`): twelve are too few to tell there.
- **R6. What else a hero has:** four pictures (`assets/sprites/ui/pictures_enforcer.px`), a tale and a line at camp
  (below), its moment in the showcase, and `docs/combat/enforcer.md`, a line for each ability and augment as the other
  heroes' have.
- **R7. It costs what the others cost:** it has no more acts and sparks at once than the seven of today (`test_175`), and
  nothing is made or loaded in a fight. Where its moves last longer than theirs, more of its acts are on screen on
  average: the pull request says how many.
- **R8. Its poses do not make a crossing stutter.** As the party comes into another area each part of a hero is given
  that area's light; the Enforcer has its figure and four poses, and all in one frame they take up to 6.5 ms where the
  Knight takes 1.2. At most one of them is lit a frame, the one on show first; one held before its turn is lit then.
- **R9. Whoever is shoved to a wall stands beside the others there**, and not on them. A shove that brings somebody to
  the wall leaves it on the first free place from the wall forward (`MIN_SPACING` apart, less where the living do not
  fit), as one that backs away against a wall has it already (`Battle._station`), and never nearer to who shoves than it
  stood. Of several shoved at once the farthest goes first, so that they keep their order. It holds for every shove in
  the game; one that comes to no wall moves as it does today. Without it all five are on one spot after
  `Into the Boards`, and look like one: 95% of those who live still stood so two seconds later.

## Its numbers

At level 1, and the gain a level; move speed 2.5; skill, knack, artifact and price as 402 set them.

| Health | Damage | Healing | Armour | Interval, wind-up | Reach | Crit |
|---|---|---|---|---|---|---|
| 70 + 9 | 13 + 3 | 0 | 2 | 1.2, 0.3 | 5 | 0.15 |

> Tale: "{hero} asked an ogre to drop its gloves. It had none."
>
> At camp: "The ice down here is terrible. I like it."

## Its moves

Distances are in tiles, times in seconds after the ability lands. "×2 damage" is twice its damage; "healing as damage"
is measured by its healing power; a status's number is what `AbilityEffect.Status` says of it. `ANOTHER`, `KEPT`, REPEAT
and the rest are 403's. An augment that "strengthens" or "crits" does so to the ability's own effects.

### Slap Shot (`slap_shot`)

> The puck goes through all of them and back, then once more, harder.

Aims at the nearest enemy anywhere. Cooldown 7 s, wind-up 0.4 s, move `heavy_swing`.

- enemies: ×0.6 damage at 0.3 s
- enemies: ×0.6 damage at 0.7 s
- enemies: ×1.2 damage at 1.2 s

**Shows:** Ice runs along the floor and a pane of glass stands up at the far end. It winds up (pose `wind`) and shoots
(`up`): the puck goes through every enemy, off the glass (`BANG`), back through every enemy and under the stick. Then
the big one, with a flash.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **One-Timer** `one_timer` | It shoots again before the puck has stopped. | enemies: ×0.9 damage at 1.6 s | It doesn't wind up: the stick is down as the puck comes in, and off it goes. |
| **Frozen Puck** `frozen_puck` | Whoever it hits is slower for a while. | enemies: slowed 1.4, 4 s at 0.3 s | The puck smokes with cold, and ice sets round their feet. |
| **Top Corner** `top_corner` | The big one is always a critical hit. | crits | It rises on the way and goes in under the bar: a frame of light round the last enemy. |
| **Deflection** `deflection`<br>needs One-Timer | It flies off the first one into those beside it. | target and those within 2 of it: ×0.7 damage at 0.5 s | The streak breaks at the first enemy and goes on at an angle. |
| **Broken Stick** `broken_stick`<br>needs Top Corner | The stick breaks, and the splinters leave them bleeding. | enemies: bleeding ×0.25 of its damage a second, 4 s at 1.6 s | The blade of the stick flies off with the last shot (the One-Timer's, if it has that) and comes down on them in splinters. It has a new one by the next move. |

### Into the Boards (`into_the_boards`)

> Takes the whole line along, until the glass stops them.

Aims at the nearest enemy anywhere. Cooldown 11 s, wind-up 0.3 s, move `dash`.

- enemies: ×0.8 damage
- enemies: push 24, 4 times, 0.2 s apart (further than any room is wide: as far as the wall, and held there until the
  glass stops them at 0.6 s)
- enemies: ×1.5 damage at 0.6 s
- enemies: stunned, 1 s at 0.6 s

**Shows:** It skates into the first enemy, shoulder down, and pushes the whole line ahead of it over the ice until they
hit the glass, one on top of the other (`CRUNCH`). The glass shakes. It skates back.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Full Speed** `full_speed` | It comes in faster, and both hits are harder. | strengthens 0.5 | Lines of speed behind it, and snow off its skates as it stops. |
| **Pinned** `pinned` | It holds them there for a while. | enemies: stunned, 2 s at 0.6 s | They stay flat against the glass, and slide down it at the end. |
| **Broken Pane** `broken_pane` | The glass comes down on them as well. | enemies: ×0.5 damage at 1 s, 3 times, 0.3 s apart | The pane cracks across, and comes down in three lots. |
| **Finish Your Check** `finish_your_check`<br>needs Full Speed | It goes back for whoever is nearest. | nearest enemy: ×2 damage at 1.6 s | It skates past them, turns at the glass, and takes the nearest one with the other shoulder on its way home. |
| **Big Hit** `big_hit`<br>needs Pinned | The party likes that, and hits harder for a while. | allies: mighty 1.15, 5 s at 0.6 s | A stick is tapped on the ice at each ally's feet. |

### Drop the Gloves (`drop_the_gloves`)

> Punches one enemy five times. The sixth sends it up in the air.

Aims at the nearest enemy anywhere. Cooldown 8 s, wind-up 0.3 s, move `flourish`.

- target: ×0.6 damage at 0.2 s, 5 times, 0.2 s apart
- target: ×2 damage at 1.3 s

**Shows:** Its gloves and its stick go flying (pose `bare`). It skates up to one enemy, holds on to it and punches it
five times with the free hand. The sixth is an uppercut, and the enemy goes up. Its gloves are back on as it returns. An
enemy that is down before the sixth has lost the fight: it puts its arms up, and the gloves come back on.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Five for Fighting** `five_for_fighting` | Five more punches. | target: ×0.6 damage at 1.5 s, 5 times, 0.2 s apart | The other hand, faster. |
| **Over the Head** `over_the_head` | Pulls its shirt over its head: it can't strike for a moment. | target: stunned, 1.5 s | The enemy's top half is dark, and its arms wave. |
| **Helmet Off** `helmet_off` | The enemy takes more from everybody for a while. | target: marked 1.2, 5 s | Something of its own flies off its head and spins on the ice. |
| **Missing Tooth** `missing_tooth`<br>needs Five for Fighting | One more for the tooth, far harder below half health. | target: ×1.2 damage (×2 more below 50% health) at 2.6 s | A tooth flies out in an arc and blinks. |
| **Who's Next?** `whos_next`<br>needs Over the Head | The one beside it gets the rest. | another beside the target: ×0.6 damage at 1.6 s, 3 times, 0.2 s apart | It turns round and hits the next one three times. |

### Hat Trick (`hat_trick`)

> Three goals, each harder than the last. Then it rains hats on them all.

Aims at the nearest enemy anywhere. Cooldown 14 s, wind-up 0.4 s, move `throw`.

- target: ×0.8 damage at 0.3 s
- nearest enemy: ×1.1 damage at 0.8 s
- nearest enemy: ×1.6 damage at 1.3 s
- enemies: ×0.25 damage at 1.9 s, 4 times, 0.3 s apart

The nearest is the one it began with for as long as that stands. With every goal at that one alone the third came to
nothing in half of the uses, most often with other enemies still there.

**Shows:** A small goal stands up behind the enemies. Three shots, each through its target and into the net, a red lamp
lit for each (`GOAL`). At the third everyone throws their hats: they rain down on the enemies, the party's own among
them, and lie there until the move is over.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Overtime** `overtime` | It scores a fourth. | nearest enemy: ×2.2 damage at 1.8 s | All three lamps go out, and one big one comes on. |
| **More Hats** `more_hats` | It rains hats for twice as long. | enemies: ×0.25 damage at 3.1 s, 4 times, 0.3 s apart | Bigger hats. |
| **Spare Hat** `spare_hat` | Every ally gets one, and a small shield with it. | allies: shielded 8% of their health, 5 s at 1.9 s | A hat lands on each ally's head and stays as long as the shield does. |
| **Goal Horn** `goal_horn`<br>needs Overtime | The horn stuns every enemy. | enemies: stunned, 1 s at 1.8 s | Wide rings come out of the goal. |
| **Nice Assist** `nice_assist`<br>needs Spare Hat | The whole party shares the goal, and hits harder. | allies: mighty 1.2, 4 s at 1.3 s | A streak of light goes from the net to each ally's weapon. |

## Acceptance

In `tests/acceptance/test_409_the_enforcer.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_380_every_class`, with `tests/support/classes/enforcer.gd` | every number and need |
| R2 | `test_r2_each_card_is_true` | for each ability, bare and with all five: who is hurt, healed and changed, in a fight |
| R3 | `test_r3_each_move_is_seen_on_its_beat`, and `test_talent_pictures` | each landing drawn on its tick at the one it reached; every augment changes the drawing |
| R4 | `test_r4_it_lets_go` | each way to be cut short, at three moments of each ability; a step and a strike in the middle of each |
| R6, R7 | the tests over every hero (175, 184, 264, 269, 291 and the rest) | they take it in by itself |
| R9 | `test_r9_side_by_side_at_the_wall` | five shoved to a wall, and by less; one alone; one of them there already; a shove that comes to no wall |
| R8 | `test_r8_one_pose_is_lit_a_frame` | frames after a crossing, for each hero with poses; a pose held before its turn |

R5 is shown by the tables of `parties`, in the pull request: before the first change and after the last.

**Shots and clips to look at and to put in the pull request:** each ability bare and with all five augments, at 1x and
3x, in a full party on flat ground and at a ledge; one of the four areas for each; the twenty augments side by side; its
card, its tree and its pictures. Set them beside the page's own (below).

## Notes for the lane

- **Files to begin with:** `C:/Users/pruit/Desktop/dev/colony/.shots/cast/out/enforcer/` in the main checkout holds the
  tables above written out as the four `.tres` files and the class table. 403's lane ran them: they pass `validate()`,
  match the class table, and broke no rule in 560 fights. Of the class table there take the abilities and their
  augments, in the row helpers `ClassTable` has; its fields and what the class goes without stay as they are in
  `tests/support/classes/` (its outfits come with 415).
- **How it looked when Zak picked it:** `C:/Users/pruit/Desktop/dev/colony/.shots/roster_page/` (its README says how).
  `node look.js <out.png> <scale> <WxHxFLOOR> <times> ab_enf_<1 to 4> [columns]`, run in that folder, draws the four
  abilities at any moment, and `moves/enf.js` is their code. The augments were only ever words: they are yours to draw,
  in the same hand. `specs/405-how-the-eight-stand/page.js` explains the page's names.
- 404 has its poses: `swing`, `wind`, `up` and `bare`. The puck is 405's companion: take it for each shot, and give it
  back under the stick.
- `Into the Boards` pushes them as far as the wall, so that the heap at the glass is where they stand, with their stars,
  their numbers and the others' blows. The heap is a picture: with R9 the fight has them side by side from the wall on,
  where they stand when they have slid down. Pushed 2.5 tiles each, as this spec had it, the line stayed as wide as it was and
  the nearest was left three tiles from the glass. Ordinary fights go as fast either way; at a guardian it costs about a
  level, which the fit makes good.
  Pushed only once, at the use, they walked back until the stun at 0.6 s: a tenth of them stood 1 to 2 tiles out from
  the glass as it struck. Pushed four times they are where the picture has them.
- The ice, the glass and the goal are part of a move: they come up with it and are gone with it, at a ledge too (they
  stand on the floor under the last enemy, or in the air at its height when there is none).
- The Enforcer's colour is near white. Its flashes stay smaller than a class with a strong colour would have, so that
  the fight stays readable.
- Read each card against its whole tree before drawing anything: an augment that makes a move last longer can break
  another's "at the end" or "while", and whoever an effect looks up as it lands late is often somebody else in a crowd.
  `C:/Users/pruit/Desktop/dev/colony/.shots/cast/lab_back.gd` is the Clockmaker's lab for that, some 100 lines that play
  many fights in 25 seconds: copy it and ask it your own questions.
- `Five for Fighting` and `Who's Next?` fall together: one fist for each of the two enemies.
- What a look borrows, a pose (404) or the companion (405), it asks for again in every frame it needs it, in its `tick`:
  the frame nobody asks, it is back by itself. Give it back yourself only where the move ends on a beat of its own.
  `SpriteLoans` lends a whole figure in the same way, a monster's as well: not drawn, squeezed about its feet, or drawn
  some pixels from its place and turned over (406). That is how those who are knocked over, lifted or thrown are shown:
  a stunned monster plays no move of its own, and nobody but the world may place a sprite.
- What R2 and R4 ask is shown in a fight in which nobody does anything of itself, one ability at a time:
  `HeroCardsFixture` in the drawn world, told second by second (`tests/support/hero_cards_fixture.gd`, 406: one commit,
  to take from its branch if it hasn't landed), `QuietFightFixture` in the simulation alone.
- `docs/combat/README.md`, the style bible's "Ability drawers" and `docs/guides/world.md` are what a drawer has to hold
  to. The Bard's (`game/effects/classes/bard_*.gd`) is a good one to read first.
- Its data alone makes it a finished class, and every test over all of those asks for its drawer, its pictures and its
  extras at once: the branch is red until they are there. Run `test_380_every_class` and `test_380_recorded_games` right
  after the data.
- Other heroes are being built beside this one. Stay in your own files. The recorded games play all the new heroes on
  `dev` in parties together (`class_parties`), so take them again after your last number (`python tools/dev.py record
  --only=test_380_recorded_games`), and once more if another hero lands before yours: two that are right apart are wrong
  together. The lead adds the hero's row to `docs/combat/README.md`.

## Out of scope

Its figure, idle life and ordinary strike (404, 405, 419), outfits (415), being found, its price and the final fit
(417), the wiki (418), any other hero.

## Paths

- `data/heroes/enforcer.tres`, `data/abilities/` (its four), `data/tales/enforcer_*.tres`,
  `data/camp_talk/enforcer_*.tres`
- `game/effects/classes/enforcer_*.gd`
- `game/entities/companions/enforcer_companion.gd` (what a move needs of it, asked for a frame at a time)
- `assets/sprites/ui/pictures_enforcer.*`
- `tests/support/classes/enforcer.gd`, `tests/acceptance/test_409_the_enforcer.gd`, `tests/recorded/` (its own lines); where
  that script is full, a second, `test_409_the_enforcer_*.gd`, and `tests/support/enforcer_fixture.gd` for what both need
- `tests/support/drawn_abilities_fixture.gd`, `tests/unit/test_talent_pictures.gd` and any other shared test or fixture
  whose fight lacks what a move waits for or asks about (a hurt ally, a blow that has been, damage kept): bring that
  about there, loosen nothing it asserts, and name it in the pull request
- `tests/acceptance/test_349_effects_that_follow_the_look.gd` (only if it needs something of its looks: it plays every
  finished class in a tone nobody has, and what they mix from their tone stands in its class table)
- `game/dev/showcase_class_moments.gd` (what its moment has to bring about for each of its four to be seen: a hurt ally,
  damage kept)
- `docs/combat/enforcer.md`
- `game/entities/sprite_look.gd`, `game/entities/hero_poses.gd`, `game/entities/character_sprite.gd`,
  `game/world/journey_view.gd`, and what `docs/architecture.md` says under "Poses" of when each is lit (R8)
- `sim/combat/battle.gd`, `sim/combat/battle_abilities.gd`, and the parts of `docs/architecture.md` and
  `docs/guides/simulation.md` that say what a shove does (R9). It may move the recorded games of others: name which.
- `tests/acceptance/test_050_abilities_in_combat.gd` (where its Frost Nova leaves the two it shoves to a wall that a
  third stands at: beside that one, R9)

## Open questions

None.

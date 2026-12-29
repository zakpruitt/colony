# 407 — The Charmer

- **Status:** in-progress, provisional
- **Milestone:** The whole cast
- **Depends on:** 402, 403, 404, 405, 420, 411 (the small word)
- **Pull request:** —

## Intent

A small person in a very wide hood, with a flute and a live snake for a scarf. Everybody watches the snake and nobody
watches the party: it is the smallest of the tanks, and hardly ever where they strike.

It stands in the game's data already, unfinished (402), with its figure (404). This spec makes it a whole hero: its
numbers, four abilities with five augments each, how every one of them looks, its words. It is not in play yet: no cache
brings it until all eight are done (414).

## Requirements

- **R1. Its data** is what "Its numbers" and "Its moves" say, word for word, but for what R5 moves:
  `data/heroes/charmer.tres` lists `shed_skin`, `big_softy`, `snake_dance`, `swallowed_whole` in that order, each with
  its five augments.
- **R2. A card is true.** What an ability and an augment say of themselves is what a player sees them do in a fight,
  whatever else of the tree is taken. If a line isn't true, change the effect so that it is, or stop and say so.
- **R3. Each move is drawn** as "Shows" says, by a look of its own in the Charmer's drawer: the first shape leads the
  eye to where it will go, what lands is seen on the tick it lands, on whoever it lands on and nobody else, and each
  augment changes the picture. A status is worn by the one who has it, in the shared marks.
- **R4. It lets go.** Whatever holds its figure (a pose, its companion, the whole of it) ends at once with a stun, a
  fall, another of its abilities, the end of the fight, a stretch the game skips and the party's walk on, at any moment
  of any of the four: it has all its parts again, and its companion is back with it. In a fight a hero steps and strikes
  between its abilities, so most that last over a second meet a step or a strike: those end only a stance it would glide
  or swing in, and the rest goes along to where the fight takes it. What it has sent out and still lands is drawn as it
  lands, whatever has become of the Charmer.
- **R5. An even choice.** With the Charmer in the Knight's place, a new game's four win at each guardian no more than 2
  levels later or sooner than with the Knight (3 at one of the four), and without it the other three need at least 2
  levels more at the Clay Colossus and after (`python tools/dev.py parties --hero=charmer --without --seeds=12`). The
  numbers below are a first guess: move amounts, seconds, cooldowns and its own numbers until that holds. What an effect
  is, on whom and when it lands, what needs what, and the words stay. At the Deep Maw both are taken at 48 seeds
  (`--guardian=ember_deep --seeds=48`): twelve are too few to tell there.
- **R6. What else a hero has:** four pictures (`assets/sprites/ui/pictures_charmer.px`), a tale and a line at camp
  (below), its moment in the showcase, and `docs/combat/charmer.md`, a line for each ability and augment as the other
  heroes' have.
- **R7. It costs what the others cost:** it has no more acts and sparks at once than the seven of today (`test_175`), and
  nothing is made or loaded in a fight. Where its moves last longer than theirs, more of its acts are on screen on
  average: the pull request says how many.
- **R8. Nothing hangs over the place of somebody swallowed.** While a figure is inside the snake there is nobody where
  the fight has it: its stars and other marks, a champion's too, are gone or go with the lump, and what a blow draws on
  whom it hits (its flash, its sparks) is drawn at the lump, where a bolt or a pet's shot at it flies as well. Its number
  may rise from either. All of it is back in the frame the figure is. A figure that is hidden or thrown by another
  hero's move keeps its marks as today.

## Its numbers

At level 1, and the gain a level; move speed 2.5; skill, knack, artifact and price as 402 set them.

| Health | Damage | Healing | Armour | Interval, wind-up | Reach | Crit |
|---|---|---|---|---|---|---|
| 135 + 16 | 6 + 1 | 0 | 3 | 1.1, 0.4 | 3 | 0.1 |

> Tale: "{hero} played to an empty cave. It wasn't empty."
>
> At camp: "Don't mind it. It only wants to smell you."

## Its moves

Distances are in tiles, times in seconds after the ability lands. "×2 damage" is twice its damage; "healing as damage"
is measured by its healing power; a status's number is what `AbilityEffect.Status` says of it. `ANOTHER`, `KEPT`, REPEAT
and the rest are 403's. An augment that "strengthens" or "crits" does so to the ability's own effects.

### Shed Skin (`shed_skin`)

> Slips out of its skin. They hit that, and then the snake bites them.

Aims at itself. Cooldown 11 s, wind-up 0.3 s, move `flourish`. Used when an enemy is within 3.

- itself: untouchable, 2 s
- enemies within 3: ×3 damage at 2 s

**Shows:** It steps half a tile back out of its own skin, which goes on standing there: an outline with two holes for
eyes that shakes at every blow. After two seconds the skin falls in, a question mark stands over the nearest enemy, and
the snake shoots along the line and bites.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Spare Skin** `spare_skin` | There's another skin under it, and it takes a few blows. | itself: shielded 12% of their health, 5 s at 2 s | A second thin outline stays round it while the shield holds. |
| **Itchy** `itchy` | Whoever stands by the skin gets hurt. | enemies within 3: ×0.7 damage at 0.5 s, 3 times, 0.5 s apart | Flakes of skin fly off and sting. |
| **Good as New** `good_as_new` | It's mended as it slips out. | itself: heal 12% of their health | Its stripes shine one after another, from the head to the tail. |
| **Paper Thin** `paper_thin`<br>needs Itchy | The skin bursts in their eyes, and half their strikes miss. | enemies within 3: blinded 0.5, 3 s at 2 s | It bursts into scraps, and one sticks to each face. |
| **Loose Fit** `loose_fit`<br>needs Spare Skin | Enemies hit softer for a while. | enemies: weakened 0.8, 4 s | Loose folds of skin hang on their arms. |

### Big Softy (`big_softy`)

> The snake lies down round the whole party and takes the blows.

Aims at itself. Cooldown 13 s, wind-up 0.6 s, move `channel`. Used when an enemy is within 3.

- allies: shielded 15% of their health, 5 s

**Shows:** The snake grows and grows until it lies round the whole party in two loops, its head on top, and flicks its
tongue. Blows land on its scales, which ripple. As the shields end it shrinks back into a scarf.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Another Loop** `another_loop` | One more loop, and it takes far more. | allies: shielded 25% of their health, 6 s | A third loop, and the head looks over the top of it. |
| **Cold Blood** `cold_blood` | Enemies close by are slower for a while. | enemies within 3: slowed 1.4, 4 s | Its scales go pale, and cold air runs off them along the floor. |
| **Tight Squeeze** `tight_squeeze` | Enemies who come too close get squeezed. | enemies within 3: ×1 damage at 1 s, 3 times, 1 s apart | A loop closes round each of them, three times. |
| **Head on Your Lap** `head_on_your_lap`<br>needs Another Loop | The most hurt of the others mends. | another beside the target: mending 4% of their health a second, 5 s | The head comes down beside that ally and stays there. |
| **Tail End** `tail_end`<br>needs Tight Squeeze | Then its tail knocks them over. | enemies within 3: stunned, 1 s at 4 s | The tail sweeps along the floor under their feet. |

### Snake Dance (`snake_dance`)

> It plays, they sway along, and on the last note the snake bites all.

Aims at the nearest enemy anywhere. Cooldown 14 s, wind-up 0.5 s, move `channel`. Used when an enemy is within 3.

- enemies: stunned, 1.5 s
- enemies: ×3.5 damage at 1.6 s

**Shows:** It lifts the flute and plays (pose `play`). Notes float over to the enemies, who sway to and fro in time with
the snake. On the last note the snake shoots along the line and bites every one of them.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Second Verse** `second_verse` | They sway for longer, and the bite doesn't wake them. | enemies: stunned, 2.5 s | The notes go on after the bite, and so do they. |
| **Off Key** `off_key` | Every note hurts a little. | enemies: ×0.6 damage at 0.4 s, 3 times, 0.4 s apart | The notes are bent, and burst on their heads. |
| **Slow Number** `slow_number` | They're slower for a while afterwards. | enemies: slowed 1.4, 4 s at 1.6 s | Long low notes hang round their feet. |
| **Two Left Feet** `two_left_feet`<br>needs Off Key | They bump into each other. One alone trips. | enemies: ×1.8 damage at 0.9 s | On the beat they knock shoulders; one alone falls over its own feet. |
| **Fangs Out** `fangs_out`<br>needs Second Verse | The bite is always a critical hit. | crits | Two long fangs come down over each of them. |

### Swallowed Whole (`swallowed_whole`)

> Eats the strongest enemy, then spits it out at the others.

Aims at the strongest enemy anywhere. Cooldown 14 s, wind-up 0.5 s, move `heavy_swing`. Used when an enemy is within 3.

- target: stunned, 2.5 s
- target and those within 2 of it: ×4 damage at 2.5 s

**Shows:** The snake rears up, grows, and closes its jaws over the strongest enemy (`GULP`). You see where it is: a lump
that goes down the snake step by step. Then it comes up again and flies out at the others. A guardian is too big: the
snake winds round it and squeezes, and lets go with a slap. If the stun doesn't take hold of it (420), the snake bites
into it and shakes instead.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Chew First** `chew_first` | It hurts all the way down. | target: ×0.8 damage at 0.5 s, 4 times, 0.5 s apart | The lump is squeezed at every step. |
| **Big Mouth** `big_mouth` | It eats two at once. | another beside the target: stunned, 2.5 s | Two lumps. |
| **Full Up** `full_up` | It's filling: the Charmer mends for a while. | itself: mending 5% of their health a second, 4 s | The snake's stripes glow one by one towards the Charmer. |
| **Excuse Me** `excuse_me`<br>needs Big Mouth | A burp stuns everyone close by. | target and those within 2.5 of it: stunned, 1 s at 2.5 s | A ring of bubbles goes out with it. |
| **Aftertaste** `aftertaste`<br>needs Chew First | The strongest comes out bleeding, for a while. | target: bleeding ×0.4 of its damage a second, 4 s at 2.5 s | Two rows of tooth marks stay on it. |

## Acceptance

In `tests/acceptance/test_407_the_charmer.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_380_every_class`, with `tests/support/classes/charmer.gd` | every number and need |
| R2 | `test_r2_each_card_is_true` | for each ability, bare and with all five: who is hurt, healed and changed, in a fight |
| R3 | `test_r3_each_move_is_seen_on_its_beat`, and `test_talent_pictures` | each landing drawn on its tick at the one it reached; every augment changes the drawing |
| R4 | `test_r4_it_lets_go` | each way to be cut short, at three moments of each ability; a step and a strike in the middle of each |
| R6, R7 | the tests over every hero (175, 184, 264, 269, 291 and the rest) | they take it in by itself |
| R8 | `test_r8_nothing_over_an_empty_place` | a stunned one, a champion, and one hit while inside: nothing drawn at its place, all of it back as it comes out |

R5 is shown by the tables of `parties`, in the pull request: before the first change and after the last.

**Shots and clips to look at and to put in the pull request:** each ability bare and with all five augments, at 1x and
3x, in a full party on flat ground and at a ledge; one of the four areas for each; the twenty augments side by side; its
card, its tree and its pictures. Set them beside the page's own (below).

## Notes for the lane

- **Files to begin with:** `C:/Users/pruit/Desktop/dev/colony/.shots/cast/out/charmer/` in the main checkout holds the
  tables above written out as the four `.tres` files and the class table. 403's lane ran them: they pass `validate()`,
  match the class table, and broke no rule in 560 fights. Of the class table there take the abilities and their
  augments, in the row helpers `ClassTable` has; its fields and what the class goes without stay as they are in
  `tests/support/classes/` (its outfits come with 415).
- **How it looked when Zak picked it:** `C:/Users/pruit/Desktop/dev/colony/.shots/roster_page/` (its README says how).
  `node look.js <out.png> <scale> <WxHxFLOOR> <times> ab_charm_<1 to 4> [columns]`, run in that folder, draws the four
  abilities at any moment, and `moves/charm.js` is their code. The augments were only ever words: they are yours to
  draw, in the same hand. `specs/405-how-the-eight-stand/page.js` explains the page's names.
- The snake is 405's companion: take it, move it, give it back. Whatever ends a move early (a stun, a fall, the fight's
  end) leaves it round the Charmer's neck.
- An untouchable tank still draws the monsters (`BattleAim.nearest_enemy`), so their blows go at the skin: that is what
  `Shed Skin` shows. Where the simulation has the Charmer stays where it is; only its picture steps back.
- An enemy that was swallowed is a stunned one whose figure isn't drawn (a loan, 406 R8: one commit, to take from its
  branch if it hasn't landed): its bars and marks stay where the snake is. It is back the moment the stun ends, it dies,
  or the fight does.
- Read each card against its whole tree before drawing anything: an augment that makes a move last longer can break
  another's "at the end" or "while", and whoever an effect looks up as it lands late is often somebody else in a crowd.
  `C:/Users/pruit/Desktop/dev/colony/.shots/cast/lab_back.gd` is the Clockmaker's lab for that, some 100 lines that play
  many fights in 25 seconds: copy it and ask it your own questions.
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

- `data/heroes/charmer.tres`, `data/abilities/` (its four), `data/tales/charmer_*.tres`, `data/camp_talk/charmer_*.tres`
- `game/effects/classes/charmer_*.gd`
- `game/entities/companions/charmer_companion.gd` (what a move needs of it, asked for a frame at a time)
- `assets/sprites/ui/pictures_charmer.*`
- `tests/support/classes/charmer.gd`, `tests/acceptance/test_407_the_charmer.gd`, `tests/recorded/` (its own lines); where
  that script is full, a second, `test_407_the_charmer_*.gd`, and `tests/support/charmer_fixture.gd` for what both need
- `tests/support/drawn_abilities_fixture.gd`, `tests/unit/test_talent_pictures.gd` and any other shared test or fixture
  whose fight lacks what a move waits for or asks about (a hurt ally, a blow that has been, damage kept): bring that
  about there, loosen nothing it asserts, and name it in the pull request
- `tests/acceptance/test_349_effects_that_follow_the_look.gd` (only if it needs something of its looks: it plays every
  finished class in a tone nobody has, and what they mix from their tone stands in its class table)
- `game/dev/showcase_class_moments.gd` (what its moment has to bring about for each of its four to be seen: a hurt ally,
  damage kept)
- `docs/combat/charmer.md`
- `game/entities/sprite_loans.gd`, `game/entities/champion_mark.gd`, `game/effects/status_marks.gd`,
  `game/effects/ability_effects.gd`, `game/effects/combat_effects.gd`, `game/effects/classes/drawer_fighters.gd` (its
  `middle_of` answers the lump, so that what another hero draws on that one goes there too),
  `game/effects/fight_numbers.gd`, `game/world/bolts.gd`, `game/effects/pet_effects.gd`, and the parts of
  `docs/architecture.md` that say what stays over a hidden figure (R8)
- the looks of other heroes that take `middle_of` for a place on the floor (the Mage's rift, the Reaper's Last Straw and
  Harvest Moon): there they ask for the place instead (R8)

## Open questions

None.

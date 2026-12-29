# 408 — The Reaper

- **Status:** in-progress, provisional
- **Milestone:** The whole cast
- **Depends on:** 402, 403, 404, 405, 420
- **Pull request:** —

## Intent

A black hood with nothing in it but two eyes, and a robe that comes apart into mist. Every cut goes through the whole
line: the Rogue is for one enemy, the Reaper for a row of them.

It stands in the game's data already, unfinished (402), with its figure (404). This spec makes it a whole hero: its
numbers, four abilities with five augments each, how every one of them looks, its words. It is not in play yet: no cache
brings it until all eight are done (414).

## Requirements

- **R1. Its data** is what "Its numbers" and "Its moves" say, word for word, but for what R5 moves:
  `data/heroes/reaper.tres` lists `out_of_the_mist`, `sow_and_reap`, `last_straw`, `harvest_moon` in that order, each
  with its five augments.
- **R2. A card is true.** What an ability and an augment say of themselves is what a player sees them do in a fight,
  whatever else of the tree is taken. If a line isn't true, change the effect so that it is, or stop and say so.
- **R3. Each move is drawn** as "Shows" says, by a look of its own in the Reaper's drawer: the first shape leads the eye
  to where it will go, what lands is seen on the tick it lands, on whoever it lands on and nobody else, and each augment
  changes the picture. A status is worn by the one who has it, in the shared marks.
- **R4. It lets go.** Whatever holds its figure (a pose, the whole of it) ends at once with a stun, a fall, another of
  its abilities, the end of the fight, a stretch the game skips and the party's walk on, at any moment of any of the
  four: it has all its parts again. In a fight a hero steps and strikes between its abilities, so most that last over a
  second meet a step or a strike: those end only a stance it would glide or swing in, and the rest goes along to where
  the fight takes it. What it has sent out and still lands is drawn as it lands, whatever has become of the Reaper.
- **R5. An even choice.** With the Reaper in the Rogue's place, a new game's four win at each guardian no more than 2
  levels later or sooner than with the Rogue (3 at one of the four), and without it the other three need at least 2
  levels more at the Clay Colossus and after (`python tools/dev.py parties --hero=reaper --without --seeds=12`). The
  numbers below are a first guess: move amounts, seconds, cooldowns and its own numbers until that holds. What an effect
  is, on whom and when it lands, what needs what, and the words stay. At the Deep Maw both are taken at 48 seeds
  (`--guardian=ember_deep --seeds=48`): twelve are too few to tell there.
- **R6. What else a hero has:** four pictures (`assets/sprites/ui/pictures_reaper.px`), a tale and a line at camp
  (below), its moment in the showcase, and `docs/combat/reaper.md`, a line for each ability and augment as the other
  heroes' have.
- **R7. It costs what the others cost:** it has no more acts and sparks at once than the seven of today (`test_175`), and
  nothing is made or loaded in a fight. Where its moves last longer than theirs, more of its acts are on screen on
  average: the pull request says how many.
- **R8. Its mist stands where it stands,** in every frame. Its shader is told where the feet are only when the
  companion's beat is due, every third frame at camp, and as the Camp glides (416) the mist lies beside the Reaper for a
  frame or two, up to 67 pixels off. Tell it in every frame in which the figure is somewhere else (`_follow_pose` runs
  in each).
- **R9. The blow that wins the fight closes as any other,** for every hero whose cards `HeroCardsFixture` plays: what it
  draws plays out, and nothing that was only announced hangs in the air after the win. Two of the Reaper's own did (a cut
  gone in one frame, a line that stood for most of a second), and the Clockmaker has small ones.

## Its numbers

At level 1, and the gain a level; move speed 2.5; skill, knack, artifact and price as 402 set them.

| Health | Damage | Healing | Armour | Interval, wind-up | Reach | Crit |
|---|---|---|---|---|---|---|
| 62 + 9 | 14 + 4 | 0 | 1 | 1.4, 0.4 | 1.4 | 0.15 |

> Tale: "{hero} knocked first. Nobody opened, so it came in."
>
> At camp: "I'm only here for the soup."

## Its moves

Distances are in tiles, times in seconds after the ability lands. "×2 damage" is twice its damage; "healing as damage"
is measured by its healing power; a status's number is what `AbilityEffect.Status` says of it. `ANOTHER`, `KEPT`, REPEAT
and the rest are 403's. An augment that "strengthens" or "crits" does so to the ability's own effects.

### Out of the Mist (`out_of_the_mist`)

> Gone in the mist, it cuts them all three times. They bleed after.

Aims at the nearest enemy anywhere. Cooldown 10 s, wind-up 0.3 s, move `dash`.

- itself: untouchable, 2 s
- enemies: ×0.7 damage at 0.5 s, 3 times, 0.5 s apart
- enemies: bleeding ×0.2 of its damage a second, 4 s at 1.5 s

**Shows:** Mist rolls over the enemies and the Reaper isn't there any more. Two eyes open in the mist, then a cut, three
times over, each from another side. The mist rolls back, and the Reaper stands where it stood.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Thick as Soup** `thick_as_soup` | The mist stays for longer, and it cuts a fourth time. | itself: untouchable, 3 s; enemies: ×0.7 damage at 2 s | The mist stands twice as high. |
| **At the Ankles** `at_the_ankles` | Whoever it cuts is slower for a while. | enemies: slowed 1.4, 4 s at 0.5 s | The cuts run low along the floor, and cold hangs round their feet. |
| **Whetstone** `whetstone` | The blade is sharper, and the first three cuts bite harder. | strengthens 0.5 | A spark runs along the blade before each cut, and the cuts are longer. |
| **Lost in It** `lost_in_it`<br>needs Thick as Soup | They can't see a thing, and half their strikes miss. | enemies: blinded 0.5, 3 s | They turn this way and that. |
| **Old Wounds** `old_wounds`<br>needs Whetstone | They bleed harder, and for longer. | enemies: bleeding ×0.3 of its damage a second, 6 s at 1.5 s | The cuts stay on them as thin lines of light until it stops. |

### Sow and Reap (`sow_and_reap`)

> Corn grows on every enemy. Then it's all cut at once.

Aims at the nearest enemy anywhere. Cooldown 11 s, wind-up 0.4 s, move `heavy_swing`.

- enemies: ×2.8 damage at 2 s

**Shows:** It throws a handful of seeds made of light. Corn comes up on every enemy, stalk by stalk, for two seconds.
Then one wide swing: a line of light runs through all of it and the ears fly.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Good Year** `good_year` | The corn grows taller, and the cut hits harder. | strengthens 0.4 | It stands over their heads, with heavy ears. |
| **Crows** `crows` | Crows come for the corn, and peck at whoever it grows on. | enemies: ×0.3 damage at 0.5 s, 3 times, 0.5 s apart | One crow for each enemy drops out of the dark, a flap for every peck. |
| **Deep Roots** `deep_roots` | The corn holds them where they are for a moment. | enemies: stunned, 1 s | Roots run down their legs into the floor. |
| **Second Crop** `second_crop`<br>needs Good Year | It grows back once and is cut again. | enemies: ×1.8 damage at 3.6 s | Shorter corn, cut from the other side. |
| **Scarecrow** `scarecrow`<br>needs Crows | Half of their strikes go at the scarecrow. | enemies: blinded 0.5, 3 s | A scarecrow in a hood stands in the middle of the field and shakes at each strike that misses. |

### The Last Straw (`last_straw`)

> Cuts the weakest enemy, far harder near its end, then the nearest.

Aims at the weakest enemy anywhere. Cooldown 8 s, wind-up 0.3 s, move `heavy_swing`.

- target: ×2.2 damage (×2.5 more below 35% health)
- nearest enemy: ×2 damage at 0.8 s

**Shows:** The blade lights up. One thin cut finds the weakest enemy wherever it is, and its light runs back along the
floor into the blade. Then one huge pale cut comes down on the nearest.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Straw by Straw** `straw_by_straw` | The blade takes more light, and both cuts are bigger. | strengthens 0.4 | The light goes once round the blade, and the second cut stands twice as tall. |
| **Waste Nothing** `waste_nothing` | Some of the light heals the Reaper. | itself: heal 10% of their health | A thread of it goes into the hood, and the eyes flare. |
| **Pick of the Crop** `pick_of_the_crop` | It takes the one beside it as well. | another beside the target: ×1.8 damage (×2.5 more below 35% health) at 0.3 s | A second thin cut, a moment after the first. |
| **Passed Round** `passed_round`<br>needs Waste Nothing | The light goes round the party, and everyone hits harder. | allies: mighty 1.15, 4 s at 0.8 s | It jumps from the blade to each ally's weapon. |
| **Cold Feet** `cold_feet`<br>needs Pick of the Crop | Every enemy saw that, and none dares to strike for a moment. | enemies: stunned, 1 s at 0.4 s | They lean back, with frost round their feet. |

### Harvest Moon (`harvest_moon`)

> A full moon comes up, and it pulls the edge off for one huge swing.

Aims at the nearest enemy anywhere. Cooldown 14 s, wind-up 0.8 s, move `heavy_swing`.

- enemies: ×3.5 damage at 1.2 s

**Shows:** A full moon comes up over the fight. The Reaper reaches up and pulls its edge off: a thinner moon stays in
the sky, and the edge is the blade of one swing that goes through everyone.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **New Moon** `new_moon` | The moon grows back, and it swings again. | enemies: ×2.5 damage at 2.2 s | It fills up again, and a second edge comes off. |
| **Moonstruck** `moonstruck` | Enemies stare at the moon and forget to strike. | enemies: stunned, 1.2 s | They look up, a small moon in each eye. |
| **By Moonlight** `by_moonlight` | Allies hit harder for as long as it's up. | allies: mighty 1.15, 5 s | A pale light falls on each ally from above. |
| **Lone Wolf** `lone_wolf`<br>needs New Moon | A wolf made of light bites the strongest enemy. | strongest enemy: ×2.5 damage at 1.8 s | It drops off the moon's edge, runs along the floor and bites. |
| **Cold Light** `cold_light`<br>needs Moonstruck | Whoever it hits is slower for a while. | enemies: slowed 1.4, 4 s at 1.2 s | The cut leaves a cold shine on them. |

## Acceptance

In `tests/acceptance/test_408_the_reaper.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_380_every_class`, with `tests/support/classes/reaper.gd` | every number and need |
| R2 | `test_r2_each_card_is_true` | for each ability, bare and with all five: who is hurt, healed and changed, in a fight |
| R3 | `test_r3_each_move_is_seen_on_its_beat`, and `test_talent_pictures` | each landing drawn on its tick at the one it reached; every augment changes the drawing |
| R4 | `test_r4_it_lets_go` | each way to be cut short, at three moments of each ability; a step and a strike in the middle of each |
| R8 | `test_r8_the_mist_stays_with_it` | the figure moved 20 and 67 pixels between two beats: the mist told in that same frame |
| R9 | on `HeroCardsFixture`, in the scripts of 406, 408 and 411 | the fight won on each landing and in the tick before it: nothing gone in one frame, nothing left standing |
| R6, R7 | the tests over every hero (175, 184, 264, 269, 291 and the rest) | they take it in by itself |

R5 is shown by the tables of `parties`, in the pull request: before the first change and after the last.

**Shots and clips to look at and to put in the pull request:** each ability bare and with all five augments, at 1x and
3x, in a full party on flat ground and at a ledge; one of the four areas for each; the twenty augments side by side; its
card, its tree and its pictures. Set them beside the page's own (below).

## Notes for the lane

- **Files to begin with:** `C:/Users/pruit/Desktop/dev/colony/.shots/cast/out/reaper/` in the main checkout holds the
  tables above written out as the four `.tres` files and the class table. 403's lane ran them: they pass `validate()`,
  match the class table, and broke no rule in 560 fights. Of the class table there take the abilities and their
  augments, in the row helpers `ClassTable` has; its fields and what the class goes without stay as they are in
  `tests/support/classes/` (its outfits come with 415).
- **How it looked when Zak picked it:** `C:/Users/pruit/Desktop/dev/colony/.shots/roster_page/` (its README says how).
  `node look.js <out.png> <scale> <WxHxFLOOR> <times> ab_reap_<1 to 4> [columns]`, run in that folder, draws the four
  abilities at any moment, and `moves/reap.js` is their code. The augments were only ever words: they are yours to draw,
  in the same hand. `specs/405-how-the-eight-stand/page.js` explains the page's names.
- The Reaper's body stays where the simulation has it; only its picture goes into the mist: 405's way of coming apart,
  and then a figure not drawn (a loan, 406 R8: one commit, to take from its branch if it hasn't landed). Its bars and
  marks stay with its place.
- The face stays dark in every pose and every light, its own flashes too: two eyes and nothing else.
- Its cuts go through the whole line, so many numbers come at once: the number rules for a volley hold (the combat
  checklists' README).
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

- `data/heroes/reaper.tres`, `data/abilities/` (its four), `data/tales/reaper_*.tres`, `data/camp_talk/reaper_*.tres`
- `game/effects/classes/reaper_*.gd`
- `game/entities/companions/reaper_companion.gd` (what a move needs of it, asked for a frame at a time)
- `assets/sprites/ui/pictures_reaper.*`
- `tests/support/classes/reaper.gd`, `tests/acceptance/test_408_the_reaper.gd`, `tests/recorded/` (its own lines)
- `tests/support/drawn_abilities_fixture.gd`, `tests/unit/test_talent_pictures.gd` and any other shared test or fixture
  whose fight lacks what a move waits for or asks about (a hurt ally, a blow that has been, damage kept): bring that
  about there, loosen nothing it asserts, and name it in the pull request
- `tests/acceptance/test_349_effects_that_follow_the_look.gd` (only if it needs something of its looks: it plays every
  finished class in a tone nobody has, and what they mix from their tone stands in its class table)
- `game/dev/showcase_class_moments.gd` (what its moment has to bring about for each of its four to be seen: a hurt ally,
  damage kept)
- R9 only: `tests/support/hero_cards_fixture.gd`, `game/effects/classes/clockmaker_*.gd` and
  `game/effects/classes/shellback_*.gd` (what the check finds there), the scripts of 406 and 411
- `docs/combat/reaper.md`

## Open questions

None.

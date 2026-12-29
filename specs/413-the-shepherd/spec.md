# 413 — The Shepherd

- **Status:** in-progress, provisional
- **Milestone:** The whole cast
- **Depends on:** 402, 403, 404, 405, 419, 420
- **Pull request:** —

## Intent

A head cloth, a tall crook, and a lamb that goes everywhere with it. The Cleric heals wounds. The Shepherd sees to it
that there aren't many: wool takes the blows, and the sheep put the enemies to sleep.

It stands in the game's data already, unfinished (402), with its figure (404). This spec makes it a whole hero: its
numbers, four abilities with five augments each, how every one of them looks, its words. It is not in play yet: no cache
brings it until all eight are done (414).

## Requirements

- **R1. Its data** is what "Its numbers" and "Its moves" say, word for word, but for what R5 moves:
  `data/heroes/shepherd.tres` lists `fleece`, `warm_milk`, `counting_sheep`, `whole_flock` in that order, each with its
  five augments.
- **R2. A card is true.** What an ability and an augment say of themselves is what a player sees them do in a fight,
  whatever else of the tree is taken. If a line isn't true, change the effect so that it is, or stop and say so.
- **R3. Each move is drawn** as "Shows" says, by a look of its own in the Shepherd's drawer: the first shape leads the
  eye to where it will go, what lands is seen on the tick it lands, on whoever it lands on and nobody else, and each
  augment changes the picture. A status is worn by the one who has it, in the shared marks.
- **R4. It lets go.** Whatever holds its figure (a pose, its companion, the whole of it) ends at once with a stun, a
  fall, another of its abilities, the end of the fight, a stretch the game skips and the party's walk on, at any moment
  of any of the four: it has all its parts again, and its companion is back with it. In a fight a hero steps and strikes
  between its abilities, so most that last over a second meet a step or a strike: those end only a stance it would glide
  or swing in, and the rest goes along to where the fight takes it. What it has sent out and still lands is drawn as it
  lands, whatever has become of the Shepherd.
- **R5. An even choice.** With the Shepherd in the Cleric's place, a new game's four win at each guardian no more than 2
  levels later or sooner than with the Cleric (3 at one of the four), and without it the other three need at least 2
  levels more at the Clay Colossus and after (`python tools/dev.py parties --hero=shepherd --without --seeds=12`). The
  numbers below are a first guess: move amounts, seconds, cooldowns and its own numbers until that holds. What an effect
  is, on whom and when it lands, what needs what, and the words stay. At the Deep Maw both are taken at 48 seeds
  (`--guardian=ember_deep --seeds=48`): twelve are too few to tell there.
- **R6. What else a hero has:** four pictures (`assets/sprites/ui/pictures_shepherd.px`), a tale and a line at camp
  (below), its moment in the showcase, and `docs/combat/shepherd.md`, a line for each ability and augment as the other
  heroes' have.
- **R7. It costs what the others cost:** it has no more acts and sparks at once than the seven of today (`test_175`), and
  nothing is made or loaded in a fight. Where its moves last longer than theirs, more of its acts are on screen on
  average: the pull request says how many.

## Its numbers

At level 1, and the gain a level; move speed 2.5; skill, knack, artifact and price as 402 set them.

| Health | Damage | Healing | Armour | Interval, wind-up | Reach | Crit |
|---|---|---|---|---|---|---|
| 72 + 10 | 4 + 1 | 18 + 1 | 1 | 1.4, 0.4 | 4 | 0.05 |

> Tale: "{hero} lost the lamb, and found it asleep in a helmet."
>
> At camp: "One, two, three... no, that's a Knight."

## Its moves

Distances are in tiles, times in seconds after the ability lands. "×2 damage" is twice its damage; "healing as damage"
is measured by its healing power; a status's number is what `AbilityEffect.Status` says of it. `ANOTHER`, `KEPT`, REPEAT
and the rest are 403's. An augment that "strengthens" or "crits" does so to the ability's own effects.

### Fleece (`fleece`)

> Thick wool grows on the weakest ally and takes the blows, then heals.

Aims at the weakest ally anywhere. Cooldown 7 s, wind-up 0.3 s, move `cast`.

- target: shielded ×1.4 of its healing, 4 s
- target: heal ×0.4 of its healing at 4 s

**Shows:** Wool puffs up round the ally until it is a ball with a head and feet. Each blow sinks in and knocks out a
tuft. At the end it bursts, tufts everywhere.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Winter Coat** `winter_coat` | The wool is far thicker. | target: shielded ×2.2 of its healing, 4 s | Twice as round, with only the eyes showing. |
| **Woolly Jumpers** `woolly_jumpers` | Everyone else gets a thin one. | allies: shielded ×0.5 of its healing, 4 s | A small jumper on each of them. |
| **Static** `static` | It crackles, and shocks the nearest enemy. | nearest enemy: ×0.4 healing as damage at 1 s, 4 times, 0.9 s apart | Small forked sparks jump off the wool. |
| **Warm in There** `warm_in_there`<br>needs Winter Coat | The ally mends for a while under the wool. | target: mending ×0.18 of its healing a second, 4 s | Little breaths of warm air come out at the top. |
| **Springy** `springy`<br>needs Static | It throws the nearest enemy back. | nearest enemy: push 1.5 at 1 s | The wool gives, and springs back out. |

### Warm Milk (`warm_milk`)

> The lamb brings the most hurt ally a bottle, and it heals.

Aims at the weakest ally anywhere. Cooldown 6 s, wind-up 0.3 s, move `cast`. Used when an ally is below 70% of its
health.

- target: heal ×1.6 of its healing at 0.8 s

**Shows:** The lamb trots over with a bottle in its mouth. The ally drinks it in three gulps and has a white moustache
for a while. The lamb trots back.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Honey in It** `honey_in_it` | It goes on healing for a while. | target: mending ×0.2 of its healing a second, 5 s at 0.8 s | A golden drop at each heal. |
| **Seconds** `seconds` | The lamb comes back with one for another ally. | another beside the target: heal ×0.9 of its healing at 1.6 s | It trots straight on to the next. |
| **Strong Bones** `strong_bones` | It's good for the bones, and takes a few blows too. | target: shielded ×0.6 of its healing, 5 s at 0.8 s | Small white bones light up in the ally's outline. |
| **Spilt Milk** `spilt_milk`<br>needs Honey in It | Enemies slip on what's left on the floor. | enemies: slowed 1.4, 4 s at 1.6 s | The bottle rolls over to them and leaves a white puddle. |
| **Full Cream** `full_cream`<br>needs Seconds | Whoever drinks it hits harder for a while. | target: mighty 1.2, 5 s at 0.8 s; another beside the target: mighty 1.2, 5 s as it drinks | The moustache is bigger, and so are the arms. |

### Counting Sheep (`counting_sheep`)

> Three sheep jump and heal the party. Enemies who count fall asleep.

Aims at itself. Cooldown 14 s, wind-up 0.6 s, move `channel`.

- allies: heal ×0.3 of its healing at 0.4 s, 3 times, 0.5 s apart
- enemies: stunned, 1.2 s at 1.6 s

**Shows:** A small fence comes up before the party, and one sheep after another jumps over all their heads and over it,
a number over the fence for each: 1, 2, 3. The enemies' heads go with them, up and down, and then they sink, with a
small z.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Four, Five** `four_five` | Two more sheep jump. | allies: heal ×0.3 of its healing at 1.9 s, 2 times, 0.5 s apart | 4, 5. |
| **Heavy Eyelids** `heavy_eyelids` | Sleepy enemies take more damage for a while. | enemies: marked 1.2, 4 s at 1.6 s | The z's are bigger, and their heads hang. |
| **Sweet Dreams** `sweet_dreams` | The party keeps healing for a while after. | allies: mending ×0.1 of its healing a second, 5 s at 1.6 s | A small cloud with a sheep in it over each ally. |
| **Black Sheep** `black_sheep`<br>needs Four, Five | The last one is black, and lands on an enemy. | nearest enemy: ×1.5 healing as damage at 2.9 s | It doesn't stop at the fence. |
| **Lost Count** `lost_count`<br>needs Heavy Eyelids | They wake up cross and hit each other. One alone hits itself. | enemies: ×0.5 healing as damage at 2.9 s | A number with a question mark, then a scuffle; one alone boxes its own ears. |

### The Whole Flock (`whole_flock`)

> The flock comes through: it heals the party and tramples the rest.

Aims at the nearest enemy anywhere. Cooldown 14 s, wind-up 0.6 s, move `channel`.

- allies: heal ×0.6 of its healing at 0.5 s
- enemies: ×0.4 healing as damage at 1 s, 3 times, 0.3 s apart

**Shows:** A dozen sheep run in from behind the party, bobbing up and down out of step, between the allies' feet and
over every enemy, and out at the far side. Tufts and dust hang after them.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **The Dog** `the_dog` | A sheepdog circles them, and they're slower. | enemies: slowed 1.5, 4 s at 1 s | It runs along behind, once round them, and lies down. |
| **The Ram** `the_ram` | A ram comes first, and it stuns. | enemies: stunned, 1 s at 0.8 s | Bigger, darker, with curled horns, head down. |
| **Wool Everywhere** `wool_everywhere` | Everyone gets a small shield from the wool left behind. | allies: shielded ×0.4 of its healing, 5 s at 1.2 s | Tufts settle on each ally. |
| **Stragglers** `stragglers`<br>needs The Dog | A few come late and run over them again. | enemies: ×0.5 healing as damage at 2.4 s, 2 times, 0.4 s apart | Three more, one of them going the wrong way first. |
| **Where's the Lamb?** `wheres_the_lamb`<br>needs The Ram | The lamb trips up the strongest enemy. | strongest enemy: ×1.2 healing as damage at 2 s; strongest enemy: stunned, 1 s at 2 s | It runs after the flock, between the feet of the strongest, and down that one goes. |

## Acceptance

In `tests/acceptance/test_413_the_shepherd.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_380_every_class`, with `tests/support/classes/shepherd.gd` | every number and need |
| R2 | `test_r2_each_card_is_true` | for each ability, bare and with all five: who is hurt, healed and changed, in a fight |
| R3 | `test_r3_each_move_is_seen_on_its_beat`, and `test_talent_pictures` | each landing drawn on its tick at the one it reached; every augment changes the drawing |
| R4 | `test_r4_it_lets_go` | each way to be cut short, at three moments of each ability; a step and a strike in the middle of each |
| R6, R7 | the tests over every hero (175, 184, 264, 269, 291 and the rest) | they take it in by itself |

R5 is shown by the tables of `parties`, in the pull request: before the first change and after the last.

**Shots and clips to look at and to put in the pull request:** each ability bare and with all five augments, at 1x and
3x, in a full party on flat ground and at a ledge; one of the four areas for each; the twenty augments side by side; its
card, its tree and its pictures. Set them beside the page's own (below).

## Notes for the lane

- **Files to begin with:** `C:/Users/pruit/Desktop/dev/colony/.shots/cast/out/shepherd/` in the main checkout holds the
  tables above written out as the four `.tres` files and the class table. 403's lane ran them: they pass `validate()`,
  match the class table, and broke no rule in 560 fights. Of the class table there take the abilities and their
  augments, in the row helpers `ClassTable` has; its fields and what the class goes without stay as they are in
  `tests/support/classes/` (its outfits come with 415).
- **How it looked when Zak picked it:** `C:/Users/pruit/Desktop/dev/colony/.shots/roster_page/` (its README says how).
  `node look.js <out.png> <scale> <WxHxFLOOR> <times> ab_shep_<1 to 4> [columns]`, run in that folder, draws the four
  abilities at any moment, and `moves/shep.js` is their code. The augments were only ever words: they are yours to draw,
  in the same hand. `specs/405-how-the-eight-stand/page.js` explains the page's names.
- The lamb is 405's companion: take it for `Warm Milk` and `Where's the Lamb?`, and give it back. The other sheep are
  drawn by the look and belong to it.
- No move of the Shepherd's takes hold of an ally (Zak: the cane that grabbed one had "rough gameplay mechanics").
- The sheep are many small moving things: the whole flock is one act that draws them all, not a node each.
- Read each card against its whole tree before drawing anything: an augment that makes a move last longer can break
  another's "at the end" or "while", and whoever an effect looks up as it lands late is often somebody else in a crowd.
  `C:/Users/pruit/Desktop/dev/colony/.shots/cast/lab_back.gd` is the Clockmaker's lab for that, some 100 lines that play
  many fights in 25 seconds: copy it and ask it your own questions.
- A shield can be used up before its time, and what the card says of the end still comes then: the last thin wool stays
  on the ally, takes no blows any more, and bursts on the beat.
- `Seconds` and `Full Cream` reach the second drinker at about one moment, and each looks its ally up as it lands: they
  have to find the same one. Strength changes nobody's health, so it may come a tick before the heal.
- `Winter Coat`'s wool ends as the plain one does, at 4 s and with the heal: one burst, only bigger. The wool was to last
  6 s, but in new games the fight was over before that in two uses of three; at 4 s it bursts and heals in 53% of them.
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

- `data/heroes/shepherd.tres`, `data/abilities/` (its four), `data/tales/shepherd_*.tres`,
  `data/camp_talk/shepherd_*.tres`
- `game/effects/classes/shepherd_*.gd`
- `game/entities/companions/shepherd_companion.gd` (what a move needs of it, asked for a frame at a time)
- `assets/sprites/ui/pictures_shepherd.*`
- `tests/support/classes/shepherd.gd`, `tests/acceptance/test_413_the_shepherd.gd`, `tests/recorded/` (its own lines); where
  that script is full, a second, `test_413_the_shepherd_*.gd`, and `tests/support/shepherd_fixture.gd` for what both need
- `tests/support/drawn_abilities_fixture.gd`, `tests/unit/test_talent_pictures.gd` and any other shared test or fixture
  whose fight lacks what a move waits for or asks about (a hurt ally, a blow that has been, damage kept): bring that
  about there, loosen nothing it asserts, and name it in the pull request
- `tests/acceptance/test_349_effects_that_follow_the_look.gd` (only if it needs something of its looks: it plays every
  finished class in a tone nobody has, and what they mix from their tone stands in its class table)
- `game/dev/showcase_class_moments.gd` (what its moment has to bring about for each of its four to be seen: a hurt ally,
  damage kept)
- `docs/combat/shepherd.md`

## Open questions

None.

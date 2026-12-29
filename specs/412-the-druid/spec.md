# 412 — The Druid

- **Status:** in-progress, provisional
- **Milestone:** The whole cast
- **Depends on:** 402, 403, 404, 405, 420
- **Pull request:** —

## Intent

Bark for skin, antlers, and a whole log for a club. The Cleric heals at once. The Druid plants something and lets it
grow, and the longer it grows, the more it heals.

It stands in the game's data already, unfinished (402), with its figure (404). This spec makes it a whole hero: its
numbers, four abilities with five augments each, how every one of them looks, its words. It is not in play yet: no cache
brings it until all eight are done (414).

## Requirements

- **R1. Its data** is what "Its numbers" and "Its moves" say, word for word, but for what R5 moves:
  `data/heroes/druid.tres` lists `seedling`, `barkskin`, `old_oak`, `great_stag` in that order, each with its five
  augments.
- **R2. A card is true.** What an ability and an augment say of themselves is what a player sees them do in a fight,
  whatever else of the tree is taken. If a line isn't true, change the effect so that it is, or stop and say so.
- **R3. Each move is drawn** as "Shows" says, by a look of its own in the Druid's drawer: the first shape leads the eye
  to where it will go, what lands is seen on the tick it lands, on whoever it lands on and nobody else, and each augment
  changes the picture. A status is worn by the one who has it, in the shared marks.
- **R4. It lets go.** Whatever holds its figure (a pose, the whole of it) ends at once with a stun, a fall, another of
  its abilities, the end of the fight, a stretch the game skips and the party's walk on, at any moment of any of the
  four: it has all its parts again. In a fight a hero steps and strikes between its abilities, so most that last over a
  second meet a step or a strike: those end only a stance it would glide or swing in, and the rest goes along to where
  the fight takes it. What it has sent out and still lands is drawn as it lands, whatever has become of the Druid.
- **R5. An even choice.** With the Druid in the Cleric's place, a new game's four win at each guardian no more than 2
  levels later or sooner than with the Cleric (3 at one of the four), and without it the other three need at least 2
  levels more at the Clay Colossus and after (`python tools/dev.py parties --hero=druid --without --seeds=12`). The
  numbers below are a first guess: move amounts, seconds, cooldowns and its own numbers until that holds. What an effect
  is, on whom and when it lands, what needs what, and the words stay. At the Deep Maw both are taken at 48 seeds
  (`--guardian=ember_deep --seeds=48`): twelve are too few to tell there.
- **R6. What else a hero has:** four pictures (`assets/sprites/ui/pictures_druid.px`), a tale and a line at camp
  (below), its moment in the showcase, and `docs/combat/druid.md`, a line for each ability and augment as the other
  heroes' have.
- **R7. It costs what the others cost:** it has no more acts and sparks at once than the seven of today (`test_175`), and
  nothing is made or loaded in a fight. Where its moves last longer than theirs, more of its acts are on screen on
  average: the pull request says how many.
- **R8. A monster pressed flat is flat whole.** What a monster's own script draws on it (a skeleton's rags) goes with its
  figure when a look has that squeezed: under Trample, and the Shellback's Flattened, the rags hang in the air.

## Its numbers

At level 1, and the gain a level; move speed 2.5; skill, knack, artifact and price as 402 set them.

| Health | Damage | Healing | Armour | Interval, wind-up | Reach | Crit |
|---|---|---|---|---|---|---|
| 75 + 10 | 4 + 1 | 18 + 1, its strikes mend | 2 | 1.4, 0.4 | 1.8 | 0.05 |

> Tale: "{hero} planted a nut, and a squirrel had words about it."
>
> At camp: "Careful. You're sitting on an oak."

## Its moves

Distances are in tiles, times in seconds after the ability lands. "×2 damage" is twice its damage; "healing as damage"
is measured by its healing power; a status's number is what `AbilityEffect.Status` says of it. `ANOTHER`, `KEPT`, REPEAT
and the rest are 403's. An augment that "strengthens" or "crits" does so to the ability's own effects.

### Seedling (`seedling`)

> Plants a seed on the weakest ally. It mends, and heals as it flowers.

Aims at the weakest ally anywhere. Cooldown 6 s, wind-up 0.3 s, move `cast`. Used when an ally is below 75% of its
health.

- target: mending ×0.12 of its healing a second, 3 s
- target: heal ×1.4 of its healing at 3 s

**Shows:** It flicks a seed onto the ally's head. A sprout comes up, two leaves, a bud, a step higher at each heal;
after three seconds it opens into a flower as big as the ally's head, and the petals fly.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Two Seeds** `two_seeds` | Another ally gets one too. | another beside the target: mending ×0.42 of its healing a second, 3 s | Two seeds, two sprouts. The last of its mending comes as the second one flowers. |
| **Dandelion** `dandelion` | As it opens its seeds drift to every ally and heal them. | allies: heal ×0.3 of its healing at 3.4 s | It is a dandelion clock, and its parachutes float to each ally. |
| **Pollen** `pollen` | Enemies sneeze, and miss some of their strikes. | enemies: blinded 0.35, 3 s at 3 s | A yellow-green cloud drifts over to them, and each of them sneezes. |
| **Blooms Twice** `blooms_twice`<br>needs Dandelion | It closes, and opens once more. | target: heal ×0.9 of its healing at 4.5 s | The petals fold and burst again. |
| **Snapdragon** `snapdragon`<br>needs Pollen | The flower bites the nearest enemy. | nearest enemy: ×0.5 healing as damage at 1 s, 3 times, 1 s apart | The bud has jaws. It stretches out on its stalk and snaps. |

### Barkskin (`barkskin`)

> Bark grows on the weakest ally and takes the blows, then heals.

Aims at the weakest ally anywhere. Cooldown 9 s, wind-up 0.3 s, move `prayer`.

- target: shielded ×1.2 of its healing, 5 s
- target: heal ×0.6 of its healing at 5 s

**Shows:** Plates of bark close round the ally, from the feet up. Each blow knocks off a chip. After five seconds it
bursts, and a green light runs over the ally.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Sap** `sap` | Sap runs under the bark, and the ally mends. | target: mending ×0.1 of its healing a second, 5 s | Bright drops run down between the plates. |
| **Splinters** `splinters` | It bursts outwards and hits every enemy. | enemies: ×0.8 healing as damage at 5 s | The plates fly at them. |
| **Shelter** `shelter` | The others get a thin layer of bark too. | allies: shielded ×0.4 of its healing, 5 s | One plate on each of them. |
| **Evergreen** `evergreen`<br>needs Shelter | New bark grows once after it bursts. | target: shielded ×0.9 of its healing, 5 s at 5.2 s | Thinner plates close again, with a small leaf on each. |
| **Heartwood** `heartwood`<br>needs Sap | The ally under it hits harder for a while. | target: mighty 1.2, 5 s | Rings of a tree glow through the plates. |

### Old Oak (`old_oak`)

> A tree made of light grows up behind the party and heals everyone.

Aims at itself. Cooldown 13 s, wind-up 0.6 s, move `channel`.

- allies: heal ×0.2 of its healing at 0.8 s, 4 times, 1 s apart

**Shows:** It plants the log, and an oak made of light grows out of the floor behind the party: trunk, boughs, then the
crown over all their heads. At each heal light falls from the leaves. Then it fades from the top down.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Squirrel** `squirrel` | A squirrel sits in it and throws nuts at the enemies. | nearest enemy: ×0.25 healing as damage at 1.2 s, 5 times, 0.7 s apart | It sits on a bough, winds up and throws. |
| **Falling Leaves** `falling_leaves` | Its leaves are small shields for whoever they land on. | allies: shielded ×0.35 of its healing, 5 s at 1.5 s | One big leaf sinks onto each ally. |
| **Another Ring** `another_ring` | It stands for longer, and the last heals are bigger. | allies: heal ×0.3 of its healing at 4.8 s, 2 times, 1 s apart | The trunk is one ring thicker at every heal. |
| **Cool Shade** `cool_shade`<br>needs Falling Leaves | Its shade makes enemies hit softer for a while. | enemies: weakened 0.8, 5 s at 0.8 s | The crown's shadow reaches out over them. |
| **Ripe Acorns** `ripe_acorns`<br>needs Another Ring | At the end an acorn drops for each ally and heals them. | allies: heal ×0.4 of its healing at 6.4 s | One lands on each head and bounces off. |

### Great Stag (`great_stag`)

> A stag made of light heals the party, then runs the enemies over.

Aims at the nearest enemy anywhere. Cooldown 14 s, wind-up 0.6 s, move `channel`.

- allies: heal ×0.5 of its healing at 0.4 s
- enemies: ×1 healing as damage at 1 s

**Shows:** A stag made of light comes out of a ring behind the Druid, runs through the party, each ally healed as it
passes, lowers its antlers and charges through every enemy. Grass and leaves fly in its track.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **The Herd** `the_herd` | Two smaller deer run behind it. | enemies: ×0.4 healing as damage at 1.3 s, 2 times, 0.3 s apart; allies: heal ×0.2 of its healing at 1 s | Two, half its size, in its track. |
| **Trample** `trample` | Everyone it hits is stunned for a moment. | enemies: stunned, 1 s at 1 s | They're pressed flat with hoof marks on them. |
| **Fresh Grass** `fresh_grass` | Grass comes up where it ran, and allies mend. | allies: mending ×0.1 of its healing a second, 5 s at 0.4 s | Grass grows along the floor from where it came and sways. |
| **Round Again** `round_again`<br>needs The Herd | It turns, and comes back. | enemies: ×0.7 healing as damage at 2 s; allies: heal ×0.3 of its healing at 2.6 s | The same way back, enemies first. |
| **On the Horns** `on_the_horns`<br>needs Trample | It lifts the strongest enemy and throws it. | strongest enemy: ×1.5 healing as damage at 1.1 s | It goes up on the antlers, turns over, and comes down. |

## Acceptance

In `tests/acceptance/test_412_the_druid.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_380_every_class`, with `tests/support/classes/druid.gd` | every number and need |
| R2 | `test_r2_each_card_is_true` | for each ability, bare and with all five: who is hurt, healed and changed, in a fight |
| R3 | `test_r3_each_move_is_seen_on_its_beat`, and `test_talent_pictures` | each landing drawn on its tick at the one it reached; every augment changes the drawing |
| R4 | `test_r4_it_lets_go` | each way to be cut short, at three moments of each ability; a step and a strike in the middle of each |
| R6, R7 | the tests over every hero (175, 184, 264, 269, 291 and the rest) | they take it in by itself |
| R8 | `test_r8_flat_whole` | a skeleton squeezed about its feet: nothing it draws is higher than its figure, and it is whole again after |

R5 is shown by the tables of `parties`, in the pull request: before the first change and after the last.

**Shots and clips to look at and to put in the pull request:** each ability bare and with all five augments, at 1x and
3x, in a full party on flat ground and at a ledge; one of the four areas for each; the twenty augments side by side; its
card, its tree and its pictures. Set them beside the page's own (below).

## Notes for the lane

- **Files to begin with:** `C:/Users/pruit/Desktop/dev/colony/.shots/cast/out/druid/` in the main checkout holds the
  tables above written out as the four `.tres` files and the class table. 403's lane ran them: they pass `validate()`,
  match the class table, and broke no rule in 560 fights. Of the class table there take the abilities and their
  augments, in the row helpers `ClassTable` has; its fields and what the class goes without stay as they are in
  `tests/support/classes/` (its outfits come with 415).
- **How it looked when Zak picked it:** `C:/Users/pruit/Desktop/dev/colony/.shots/roster_page/` (its README says how).
  `node look.js <out.png> <scale> <WxHxFLOOR> <times> ab_druid_<1 to 4> [columns]`, run in that folder, draws the four
  abilities at any moment, and `moves/druid.js` is their code. The augments were only ever words: they are yours to
  draw, in the same hand. `specs/405-how-the-eight-stand/page.js` explains the page's names.
- Its ordinary strike mends: it bonks a hurt ally on the head with the log (419). Until 419 is in, the strike of today
  stands in.
- The oak and the stag are made of light, not things that stand in the room: behind the figures, no shadow, gone with
  the fight.
- `Great Stag` is used on an enemy, not on a hurt ally, as the Cleric's `Sunburst` is on itself: with nobody hurt it
  still does its work.
- Read each card against its whole tree before drawing anything: an augment that makes a move last longer can break
  another's "at the end" or "while", and whoever an effect looks up as it lands late is often somebody else in a crowd.
  `C:/Users/pruit/Desktop/dev/colony/.shots/cast/lab_back.gd` is the Clockmaker's lab for that, some 100 lines that play
  many fights in 25 seconds: copy it and ask it your own questions.
- A shield can be used up before its time, and what the card says of the end still comes then: the last thin layer of
  bark stays on the ally, takes no blows any more, and bursts on the beat.
- The oak stands until the last of what it does: with `Cool Shade`, for as long as its shade lasts.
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

- `data/heroes/druid.tres`, `data/abilities/` (its four), `data/tales/druid_*.tres`, `data/camp_talk/druid_*.tres`
- `game/effects/classes/druid_*.gd`
- `assets/sprites/ui/pictures_druid.*`
- `tests/support/classes/druid.gd`, `tests/acceptance/test_412_the_druid.gd`, `tests/recorded/` (its own lines); where
  that script is full, a second, `test_412_the_druid_*.gd`, and `tests/support/druid_fixture.gd` for what both need
- `tests/support/drawn_abilities_fixture.gd`, `tests/unit/test_talent_pictures.gd` and any other shared test or fixture
  whose fight lacks what a move waits for or asks about (a hurt ally, a blow that has been, damage kept): bring that
  about there, loosen nothing it asserts, and name it in the pull request
- `tests/acceptance/test_349_effects_that_follow_the_look.gd` (only if it needs something of its looks: it plays every
  finished class in a tone nobody has, and what they mix from their tone stands in its class table)
- `game/dev/showcase_class_moments.gd` (what its moment has to bring about for each of its four to be seen: a hurt ally,
  damage kept)
- `docs/combat/druid.md`
- `game/entities/monsters/monster_life.gd` (R8 only)

## Open questions

None.

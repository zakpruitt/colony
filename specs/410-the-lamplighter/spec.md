# 410 — The Lamplighter

- **Status:** landed, provisional
- **Milestone:** The whole cast
- **Depends on:** 402, 403, 404, 405, 420
- **Pull request:** [#411](https://github.com/zakpruitt/colony/pull/411)

## Intent

A lantern on a long pole, lit with glowcaps, and moths that never leave it. It turns the others' hits into critical
ones, so its help can be read in the numbers.

It stands in the game's data already, unfinished (402), with its figure (404). This spec makes it a whole hero: its
numbers, four abilities with five augments each, how every one of them looks, its words. It is not in play yet: no cache
brings it until all eight are done (414).

## Requirements

- **R1. Its data** is what "Its numbers" and "Its moves" say, word for word, but for what R5 moves:
  `data/heroes/lamplighter.tres` lists `lit_ground`, `moths`, `dazzle`, `pass_the_flame` in that order, each with its
  five augments.
- **R2. A card is true.** What an ability and an augment say of themselves is what a player sees them do in a fight,
  whatever else of the tree is taken. If a line isn't true, change the effect so that it is, or stop and say so.
- **R3. Each move is drawn** as "Shows" says, by a look of its own in the Lamplighter's drawer: the first shape leads
  the eye to where it will go, what lands is seen on the tick it lands, on whoever it lands on and nobody else, and each
  augment changes the picture. A status is worn by the one who has it, in the shared marks.
- **R4. It lets go.** Whatever holds its figure (a pose, the whole of it) ends at once with a stun, a fall, another of
  its abilities, the end of the fight, a stretch the game skips and the party's walk on, at any moment of any of the
  four: it has all its parts again. In a fight a hero steps and strikes between its abilities, so most that last over a
  second meet a step or a strike: those end only a stance it would glide or swing in, and the rest goes along to where
  the fight takes it. What it has sent out and still lands is drawn as it lands, whatever has become of the Lamplighter.
- **R5. An even choice.** With the Lamplighter in the Bard's place, a new game's four win at each guardian no more than
  2 levels later or sooner than with the Bard (3 at one of the four), and without it the other three need at least 2
  levels more at the Clay Colossus and after (`python tools/dev.py parties --hero=lamplighter --without --seeds=12`).
  The numbers below are a first guess: move amounts, seconds, cooldowns and its own numbers until that holds. What an
  effect is, on whom and when it lands, what needs what, and the words stay. At the Deep Maw both are taken at 48 seeds
  (`--guardian=ember_deep --seeds=48`): twelve are too few to tell there.
- **R6. What else a hero has:** four pictures (`assets/sprites/ui/pictures_lamplighter.px`), a tale and a line at camp
  (below), its moment in the showcase, and `docs/combat/lamplighter.md`, a line for each ability and augment as the
  other heroes' have.
- **R7. It costs what the others cost:** it has no more acts and sparks at once than the seven of today (`test_175`), and
  nothing is made or loaded in a fight. Where its moves last longer than theirs, more of its acts are on screen on
  average: the pull request says how many.
- **R8. One large number at a time.** Half of all hits can be critical with the Lamplighter there, and a large number for
  each of them hides names and leaves other numbers no room (a name lay over a number in a third of all frames). Of the
  critical hits that show, only the biggest is written large. One that comes and is bigger takes the size over, and the
  number that had it goes on at the ordinary size, as any does after it has popped; one that is smaller is written at
  the ordinary size, gold and with its `!` as ever. Two on one enemy at once are one number, as they always were. A name
  gives way to a number once it has shown for 0.5 seconds (0.6 before), and goes in one blink of 0.1 seconds: the second
  blink of a name that ends by itself would lay it over the number once more. With that every party of one hero for each
  role can be read as spec 400 counts it, and no party is above 29%, as the mean of four counts of 13 fights.
- **R9. A wind-up is seen once, whoever's it is.** When the target of a wind-up falls, the fight drops the wind-up
  without an event, and its hero may begin the same ability again on that very tick: in new games that is one in seven
  uses of Dazzle and of Pass the Flame, and the light gathered twice. What the dropped one shows ends there, for every
  class's drawer; a look may hand on what it has up already to the one that begins next.

## Its numbers

At level 1, and the gain a level; move speed 2.5; skill, knack, artifact and price as 402 set them.

| Health | Damage | Healing | Armour | Interval, wind-up | Reach | Crit |
|---|---|---|---|---|---|---|
| 60 + 8 | 4 + 1 | 0 | 1 | 1.2, 0.4 | 5 | 0.1 |

> Tale: "{hero} lit every lamp on the way, and two that were not."
>
> At camp: "Somebody has to stay up with the moths."

## Its moves

Distances are in tiles, times in seconds after the ability lands. "×2 damage" is twice its damage; "healing as damage"
is measured by its healing power; a status's number is what `AbilityEffect.Status` says of it. `ANOTHER`, `KEPT`, REPEAT
and the rest are 403's. An augment that "strengthens" or "crits" does so to the ability's own effects.

### Lit Ground (`lit_ground`)

> Light falls on the damage hero, and each of its hits is critical.

Aims at the damage hero anywhere. Cooldown 10 s, wind-up 0.4 s, move `cast`.

- target: keen 1, 4 s

**Shows:** It lowers the lantern, and a pool of light spreads out under that ally: a flat bright ellipse on the floor
with small motes going up in it. The ally's weapon shines for as long as it lasts, and each critical hit throws a few
sparks in the Lamplighter's colour.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Room for Everyone** `room_for_everyone` | It reaches the others too: half their hits are critical. | allies: keen 0.5, 4 s | The pool runs out along the floor under the whole party. |
| **Come Along** `come_along` | The light goes along with them, and lasts longer. | target: keen 1, 6 s | The pool has the shape of a lantern's beam and moves with the ally's feet. |
| **Night Light** `night_light` | The damage hero mends a little as well. | target: mending 3% of their health a second, 4 s | The motes that go up are bigger and slower, for as long as it mends. |
| **Flying Sparks** `flying_sparks`<br>needs Come Along | Sparks fly from it at the nearest enemy. | nearest enemy: ×0.6 damage at 0.5 s, 4 times, 1 s apart | One spark at a time jumps out of the pool in an arc. |
| **Last Flare** `last_flare`<br>needs Room for Everyone | As it goes out it flares up and burns every enemy. | enemies: burning ×0.6 of its damage a second, 4 s at 4 s | The pool draws together, goes white and runs out along the floor. |

### Moths (`moths`)

> They settle on the strongest enemy, and every hit on it is harder.

Aims at the strongest enemy anywhere. Cooldown 11 s, wind-up 0.4 s, move `cast`.

- target: marked 1.3, 5 s

**Shows:** The moths leave the lantern, one after another, fly over in loops and settle on the strongest enemy, wings
opening and closing. At each hit on it they flutter up and settle again. At the end they fly home.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Second Cloud** `second_cloud` | More moths settle on another enemy. | another beside the target: marked 1.3, 5 s | A second lot comes out of the lantern. |
| **Wing Dust** `wing_dust` | Dust from their wings makes it miss some of its strikes. | target: blinded 0.4, 5 s | Fine dust falls round its eyes. |
| **The Big Moth** `the_big_moth` | One of them is huge, and strikes as well. | target: ×1.5 damage at 1 s, 3 times, 1.2 s apart | A moth as big as a hero's head circles it and swoops three times. |
| **Moth-Eaten** `moth_eaten`<br>needs Wing Dust | They eat holes in it, and it hits softer. | target: weakened 0.8, 5 s | Dark little holes in its outline, one more each second. |
| **To the Next Light** `to_the_next_light`<br>needs Second Cloud | Then they fly on to another enemy. | another beside the target: marked 1.3, 5 s at 5 s | They go to the next one in place of going home, and as soon as theirs has fallen. |

### Dazzle (`dazzle`)

> A flash blinds every enemy. For a moment all their strikes miss.

Aims at the nearest enemy anywhere. Cooldown 12 s, wind-up 0.5 s, move `cast`.

- enemies: blinded 1, 2.5 s

**Shows:** It opens the lantern's shutter: one hard white flash with long rays, the shadows of everyone thrown along the
floor. Then small stars turn before the enemies' eyes, and they strike at the wrong place.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Double Flash** `double_flash` | A second flash follows the first. | enemies: blinded 1, 2 s at 2.5 s | The shutter goes twice. |
| **Wrong One** `wrong_one` | Blinded enemies hit each other. One alone hits itself. | enemies: ×1.5 damage at 1.2 s | Each lunges at the one beside it; one alone swings round and catches itself. |
| **Behind the Light** `behind_the_light` | Every ally gets a small shield. | allies: shielded 8% of their health, 5 s | A thin bright rim stands before each ally. |
| **White Hot** `white_hot`<br>needs Wrong One | The flash burns everyone it blinds. | enemies: burning ×0.5 of its damage a second, 4 s | The rays leave glowing edges on them. |
| **Long Shadows** `long_shadows`<br>needs Double Flash | Their own shadows hold them still for a moment. | enemies: stunned, 1 s | Each one's shadow stands up behind it and takes it by the arms. |

### Pass the Flame (`pass_the_flame`)

> A flame goes from weapon to weapon: more critical hits, and a burn.

Aims at the nearest enemy anywhere. Cooldown 12 s, wind-up 0.5 s, move `cast`.

- allies: keen 0.25, 6 s
- target: burning ×0.8 of its damage a second, 4 s

**Shows:** A little flame hops out of the lantern onto the nearest ally's weapon, and from that one to the next, until
all four burn. It goes on burning on their weapons, and their blows leave sparks.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Hotter and Hotter** `hotter_and_hotter` | It burns hotter: still more critical hits. | allies: keen 0.4, 6 s | The flames are twice as tall. |
| **Keep It Going** `keep_it_going` | The flame stays on their weapons for longer. | allies: keen 0.25, 10 s | It goes round a second time as it begins to die down. |
| **Warm Hands** `warm_hands` | It warms their hands, and every ally mends a little. | allies: mending 1.5% of their health a second, 6 s | Warm motes go up from their hands. |
| **Jumping Flame** `jumping_flame`<br>needs Hotter and Hotter | The burn jumps to the enemies beside it. | target and those within 2 of it: burning ×0.6 of its damage a second, 4 s | The flame hops from one enemy to the next as it did along the party. |
| **Last Throw** `last_throw`<br>needs Keep It Going | As it dies down, each ally throws it at an enemy. | nearest enemy: ×0.8 damage at 6 s, 4 times, 0.1 s apart | Four small flames in four arcs. |

## Acceptance

In `tests/acceptance/test_410_the_lamplighter.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_380_every_class`, with `tests/support/classes/lamplighter.gd` | every number and need |
| R2 | `test_r2_each_card_is_true` | for each ability, bare and with all five: who is hurt, healed and changed, in a fight |
| R3 | `test_r3_each_move_is_seen_on_its_beat`, and `test_talent_pictures` | each landing drawn on its tick at the one it reached; every augment changes the drawing |
| R4 | `test_r4_it_lets_go` | each way to be cut short, at three moments of each ability; a step and a strike in the middle of each |
| R6, R7 | the tests over every hero (175, 184, 264, 269, 291 and the rest) | they take it in by itself |
| R8 | `test_r8_one_large_number_at_a_time` | two critical hits, the smaller first and last, over one target and over two: the biggest is large, and there is no other; and the count of `test_400` for each party |
| R9 | `test_r9_a_wind_up_is_seen_once`, over every class with abilities | the target falls in the wind-up and it begins again: what shows is what shows of one |

R5 is shown by the tables of `parties`, in the pull request: before the first change and after the last.

**Shots and clips to look at and to put in the pull request:** each ability bare and with all five augments, at 1x and
3x, in a full party on flat ground and at a ledge; one of the four areas for each; the twenty augments side by side; its
card, its tree and its pictures. Set them beside the page's own (below).

## Notes for the lane

- **Files to begin with:** `C:/Users/pruit/Desktop/dev/colony/.shots/cast/out/lamplighter/` in the main checkout holds
  the tables above written out as the four `.tres` files and the class table. 403's lane ran them: they pass
  `validate()`, match the class table, and broke no rule in 560 fights. Of the class table there take the abilities and
  their augments, in the row helpers `ClassTable` has; its fields and what the class goes without stay as they are in
  `tests/support/classes/` (its outfits come with 415).
- **How it looked when Zak picked it:** `C:/Users/pruit/Desktop/dev/colony/.shots/roster_page/` (its README says how).
  `node look.js <out.png> <scale> <WxHxFLOOR> <times> ab_lamp_<1 to 4> [columns]`, run in that folder, draws the four
  abilities at any moment, and `abilities.js` (from "the Lamplighter" on) is their code. The augments were only ever
  words: they are yours to draw, in the same hand. `specs/405-how-the-eight-stand/page.js` explains the page's names.
- Its help has to be readable: while an ally is keen (403) the light on its weapon says so, and the numbers of its
  critical hits do the rest. No second sign for the same thing.
- The moths of its idle life (404, 405) are the ones that go: while they are away the lantern has none.
- The flash of `Dazzle` keeps to the rule for bright flashes in the style bible: short, and never the whole window.
- Read each card against its whole tree before drawing anything: an augment that makes a move last longer can break
  another's "at the end" or "while", and whoever an effect looks up as it lands late is often somebody else in a crowd.
  `C:/Users/pruit/Desktop/dev/colony/.shots/cast/lab_back.gd` is the Clockmaker's lab for that, some 100 lines that play
  many fights in 25 seconds: copy it and ask it your own questions.
- Two pairs overlap in time, and this is how. The flame of `Pass the Flame` begins to die down at 6 s: each ally throws
  what is left of it then (`Last Throw`), and the second round (`Keep It Going`) lights the weapons anew, to 10 s. The
  pool of `Lit Ground` goes out, and flares, at 4 s (`Last Flare`), while the damage hero's own light goes along to 6 s
  (`Come Along`).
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

- `data/heroes/lamplighter.tres`, `data/abilities/` (its four), `data/tales/lamplighter_*.tres`,
  `data/camp_talk/lamplighter_*.tres`
- `game/effects/classes/lamplighter_*.gd`
- `game/entities/companions/lamplighter_companion.gd` (what a move needs of it, asked for a frame at a time)
- `assets/sprites/ui/pictures_lamplighter.*`
- `tests/support/classes/lamplighter.gd`, `tests/acceptance/test_410_the_lamplighter.gd`, `tests/recorded/` (its own
  lines)
- `tests/support/drawn_abilities_fixture.gd`, `tests/unit/test_talent_pictures.gd` and any other shared test or fixture
  whose fight lacks what a move waits for or asks about (a hurt ally, a blow that has been, damage kept): bring that
  about there, loosen nothing it asserts, and name it in the pull request
- `tests/acceptance/test_349_effects_that_follow_the_look.gd` (only if it needs something of its looks: it plays every
  finished class in a tone nobody has, and what they mix from their tone stands in its class table)
- `game/dev/showcase_class_moments.gd` (what its moment has to bring about for each of its four to be seen: a hurt ally,
  damage kept)
- `tests/acceptance/test_057_lively_moves.gd` (r9, the showcase's moment: as many kinds of gesture as the class has, up
  to two. This hero's four are one gesture, the lantern raised)
- `docs/combat/lamplighter.md`
- R9 only: `game/effects/classes/class_drawer.gd`, `game/effects/classes/ability_look.gd`,
  `tests/acceptance/test_380_every_drawer.gd`, `docs/architecture.md` ("Each class's abilities, drawn")
- R8 only: `game/effects/fight_numbers.gd`, `game/effects/combat_effects.gd`, `game/effects/fx_text.gd` and
  `game/effects/ability_effects.gd` (when a name gives way, and how it goes then); any older test that asks for a large
  number where two critical hits fall together, for where one starts or for the time a name has; `docs/style-bible.md`,
  `docs/architecture.md` and `docs/wiki/combat.html` (what they say of numbers and names)

## Open questions

None.

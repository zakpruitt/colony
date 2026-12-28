# 411 — The Clockmaker

- **Status:** landed, provisional
- **Milestone:** The whole cast
- **Depends on:** 402, 403, 404, 405, 420
- **Pull request:** [#408](https://github.com/zakpruitt/colony/pull/408)

## Intent

A top hat, an eyeglass, a tailcoat, and a pocket watch held out in front of it. The Bard makes blows harder. The
Clockmaker finds the time for more of them, and now and then it takes one back.

It stands in the game's data already, unfinished (402), with its figure (404). This spec makes it a whole hero: its
numbers, four abilities with five augments each, how every one of them looks, its words. It is not in play yet: no cache
brings it until all eight are done (414).

## Requirements

- **R1. Its data** is what "Its numbers" and "Its moves" say, word for word, but for what R5 moves:
  `data/heroes/clockmaker.tres` lists `wind_up`, `once_more`, `turn_it_back`, `stop_the_clock` in that order, each with
  its five augments.
- **R2. A card is true.** What an ability and an augment say of themselves is what a player sees them do in a fight,
  whatever else of the tree is taken. If a line isn't true, change the effect so that it is, or stop and say so.
- **R3. Each move is drawn** as "Shows" says, by a look of its own in the Clockmaker's drawer: the first shape leads the
  eye to where it will go, what lands is seen on the tick it lands, on whoever it lands on and nobody else, and each
  augment changes the picture. A status is worn by the one who has it, in the shared marks.
- **R4. It lets go.** Whatever holds its figure (a pose, the whole of it) ends at once with a stun, a fall, another of
  its abilities, the end of the fight, a stretch the game skips and the party's walk on, at any moment of any of the
  four: it has all its parts again. In a fight a hero steps and strikes between its abilities, so most that last over a
  second meet a step or a strike: those end only a stance it would glide or swing in, and the rest goes along to where
  the fight takes it. What it has sent out and still lands is drawn as it lands, whatever has become of the Clockmaker.
- **R5. An even choice.** With the Clockmaker in the Bard's place, a new game's four win at each guardian no more than 2
  levels later or sooner than with the Bard (3 at one of the four), and without it the other three need at least 2
  levels more at the Clay Colossus and after (`python tools/dev.py parties --hero=clockmaker --without --seeds=12`). The
  numbers below are a first guess: move amounts, seconds, cooldowns and its own numbers until that holds. What an effect
  is, on whom and when it lands, what needs what, and the words stay. At the Deep Maw both are taken at 48 seeds
  (`--guardian=ember_deep --seeds=48`): twelve are too few to tell there.
- **R6. What else a hero has:** four pictures (`assets/sprites/ui/pictures_clockmaker.px`), a tale and a line at camp
  (below), its moment in the showcase, and `docs/combat/clockmaker.md`, a line for each ability and augment as the other
  heroes' have.
- **R7. It costs what the others cost:** it has no more acts and sparks at once than the seven of today (`test_175`), and
  nothing is made or loaded in a fight. Where its moves last longer than theirs, more of its acts are on screen on
  average: the pull request says how many.
- **R8. A small word.** On the page a move sometimes says one short word where it happens (here `TICK` and `CLICK`; the
  Charmer's `GULP` and the Enforcer's `BANG` and `GOAL` come after). An ability's look or a class's strike can put one
  up: in the class's hot colour, in the font of the fight's numbers at its smallest size, rising a little and gone in
  0.7 seconds; one at a time for a hero, never over a number, none in a stall. It is one call for every class, with the
  word, the place and the hero's id. Build it first and push it early: two other heroes' lanes wait for it.
- **R9. It keeps to the enemy it turned back.** Whose blow was undone is the one who dealt it, though another's blow was
  swallowed by a shield since. What `Turn It Back` does later (`Haven't We Met`, `Old Scars`, `Further Back`) goes by
  the fight as it was when the ability landed: the striker and the blow before are settled then, not as each part lands.
  403 looks both up as each part lands, and against three monsters that found somebody else in up to 97% of its uses.
  Both are settled before anything of the ability lands: when its own blow, sent back, fells the striker, what is left of
  the ability lands on nobody.
- **R10. It waits for a blow.** An action that has a blow of its target happen again, or undoes one, isn't begun while
  that target has none (`BattleAbilities.ready_target`, asking `lands_on`). In six new games of an hour 4 of 10 uses of
  `Once More` came as a fight began, before the damage hero had struck anybody, and came to nothing; with the whole tree
  a fifth of its first two blows found none, and a tenth of `Turn It Back`'s uses weakened an enemy that had no blow to
  take back.
- **R11. Names part by the shorter way.** Of two names of moves that meet over a fight, the upper one is lifted, whichever
  is older. Today the younger is, from below through the older one too: with a third name under them two rose together
  for 0.42 seconds in a fight of the party that plays both this hero and the Shellback, and a third of a second is
  allowed (400, R2). Counted as 400's test counts, over 13 fights of every party, before and after: how long the longest
  crossing is and how many there are; numbers stay as readable as they are.

## Its numbers

At level 1, and the gain a level; move speed 2.5; skill, knack, artifact and price as 402 set them.

| Health | Damage | Healing | Armour | Interval, wind-up | Reach | Crit |
|---|---|---|---|---|---|---|
| 60 + 8 | 4 + 1 | 0 | 1 | 1.4, 0.4 | 4 | 0.05 |

> Tale: "{hero} came home before setting out, and had to wait."
>
> At camp: "We're ahead of time. Don't tell the others."

## Its moves

Distances are in tiles, times in seconds after the ability lands. "×2 damage" is twice its damage; "healing as damage"
is measured by its healing power; a status's number is what `AbilityEffect.Status` says of it. `ANOTHER`, `KEPT`, REPEAT
and the rest are 403's. An augment that "strengthens" or "crits" does so to the ability's own effects.

### Wind Up (`wind_up`)

> Turns a key in the damage hero's back: it strikes faster and faster.

Aims at the damage hero anywhere. Cooldown 10 s, wind-up 0.4 s, move `cast`.

- target: hasted 0.8, 6 s
- target: hasted 0.65, 4.5 s at 1.5 s
- target: hasted 0.5, 3 s at 3 s

**Shows:** A big key appears in that ally's back and turns (`TICK`), a notch at a time. As it strikes faster the key
spins back the other way, and small ghosts of its last pose hang behind it. At the end the key drops out and lands on
the floor.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Overwound** `overwound` | One more turn: it runs at full speed for longer. | target: hasted 0.5, 5 s at 3 s | The key shakes as it turns, and little springs stick out. |
| **Spare Spring** `spare_spring` | Another ally is wound up as well. | another beside the target: hasted 0.7, 6 s | A second, smaller key. |
| **Loose Cog** `loose_cog` | Now and then a cog flies off and hits an enemy. | nearest enemy: ×0.8 damage at 1 s, 4 times, 1.3 s apart | A cog wheel jumps out of the ally's back and spins over. |
| **Cuckoo** `cuckoo`<br>needs Loose Cog | At the end a cuckoo pops out and hits the nearest enemy. | nearest enemy: ×3 damage at 6 s | Two small doors open in the ally's back, and the bird shoots out on its spring and back in. |
| **Well Oiled** `well_oiled`<br>needs Overwound | The ally dodges more while it runs. | target: nimble 0.25, 6 s | It leaves drops of oil, and slides a little at each dodge. |

### Once More (`once_more`)

> The damage hero's last blow happens again, and then again.

Aims at the damage hero anywhere. Cooldown 8 s, wind-up 0.3 s, move `cast`.

- target: last blow again ×1 at 0.3 s, 2 times, 0.5 s apart

**Shows:** A clock face stands round that ally (`CLICK`), its hand jumps back, and a pale ghost of the ally does its
last blow again. It does that twice. Nobody has to lift a finger.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **And Again** `and_again` | It happens a third time. | target: last blow again ×1 at 1.3 s | One more ghost, a little paler. |
| **The Good One** `the_good_one` | Then its best blow of the fight happens again too. | target: best blow again ×0.6 at 1.7 s | The hand goes all the way round, and the ghost is twice as bright. |
| **Out of Step** `out_of_step` | The nearest enemy is busy with the last one, and misses. | nearest enemy: blinded 1, 2 s | It turns to where the blow came from, a moment too late. |
| **All of You** `all_of_you`<br>needs And Again | One blow of every ally happens again. | allies: last blow again ×1 at 0.8 s | A small clock face at each ally's feet, and four ghosts at once. |
| **Word for Word** `word_for_word`<br>needs The Good One | The first two are half as hard again. | strengthens 0.5 | The ghosts are drawn whole, not as outlines. |

### Turn It Back (`turn_it_back`)

> The last blow on an ally never happened. Its striker feels it instead.

Aims at the weakest ally anywhere. Cooldown 12 s, wind-up 0.3 s, move `cast`. Used when an ally is below 70% of its
health.

- target: last blow undone, back ×1

**Shows:** A clock behind the ally runs backwards. The enemy that struck is pulled back along the path it came, by rings
round its waist, and the blow lands on itself: the number goes from the ally to the enemy.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Further Back** `further_back` | The blow before it never happened either. | target: last blow undone, back ×1 at 0.4 s | The clock goes round a second time. |
| **Haven't We Met** `havent_we_met` | The enemy tries it again, and gets it again. | its striker: ×3 damage at 0.9 s | It steps forward, stops, and is pulled back a second time, with a question mark. |
| **Much Younger** `much_younger` | The enemy ends up a bit too young, and hits softer. | its striker: weakened 0.75, 5 s | It is a little smaller for a while. |
| **Good Morning** `good_morning`<br>needs Further Back | An ally who had fallen is back on its feet. | allies: stand up with 25% of their health | The fallen ally gets up the way it fell, backwards. |
| **Old Scars** `old_scars`<br>needs Haven't We Met | Its older wounds open again as well. | its striker: bleeding ×0.8 of its damage a second, 5 s | Thin lines open on it one after another. |

### Stop the Clock (`stop_the_clock`)

> Time stops for the enemies. Then every blow lands at once.

Aims at the nearest enemy anywhere. Cooldown 16 s, wind-up 0.6 s, move `channel`.

- enemies: stopped 1, 2 s

**Shows:** It presses the watch (`CLICK`). A huge clock face stands behind the enemies, its hands still; they hang where
they are, in the air if they were in the air, and lose their colour. Each blow leaves a small star where it would have
landed. As the hands start again all of it lands at once.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Five More Minutes** `five_more_minutes` | It stays stopped for longer. | enemies: stopped 1, 3.2 s | The hand twitches, and stays. |
| **Interest** `interest` | The blows grow while they wait. | enemies: stopped 1.25, 2 s | The stars swell. |
| **Tidy Up** `tidy_up` | The party heals while it's quiet. | allies: heal 6% of their health at 1 s | Each ally is dusted off by a small brush. |
| **Running Late** `running_late`<br>needs Five More Minutes | Enemies are slow for a while after. | enemies: slowed 1.4, 4 s at 3.2 s | Small clock hands drag behind them. |
| **Wrong Time** `wrong_time`<br>needs Interest | The strongest enemy stays frozen a little longer. | strongest enemy: stunned, 1.5 s at 2 s | The clock face shrinks and stays behind that one. |

## Acceptance

In `tests/acceptance/test_411_the_clockmaker.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_380_every_class`, with `tests/support/classes/clockmaker.gd` | every number and need |
| R2 | `test_r2_each_card_is_true` | for each ability, bare and with all five: who is hurt, healed and changed, in a fight |
| R3 | `test_r3_each_move_is_seen_on_its_beat`, and `test_talent_pictures` | each landing drawn on its tick at the one it reached; every augment changes the drawing |
| R4 | `test_r4_it_lets_go` | each way to be cut short, at three moments of each ability; a step and a strike in the middle of each |
| R6, R7 | the tests over every hero (175, 184, 264, 269, 291 and the rest) | they take it in by itself |
| R8 | `test_r8_a_small_word` | its colour, its place beside a number, gone in time, the second of a hero in place of the first, none in a stall |
| R9 | `test_r9_the_one_it_turned_back` | with three monsters striking the same ally, one of them into a shield: who is thrown back twice, who bleeds, which blow is undone second; and a striker that its own blow fells, with another enemy beside it that nothing lands on |
| R10 | `test_r10_it_waits_for_a_blow` | `Once More` isn't begun before the damage hero has struck, and is right after; `Turn It Back` not for a hurt ally with no blow to undo; both with the whole tree too |
| R11 | `test_r2_names_part` and `test_r2_every_partys_fight_can_be_read`, in `test_400` | a name laid half under and half over an older one, and a third under both: the upper one is lifted, and they part in time |

R5 is shown by the tables of `parties`, in the pull request: before the first change and after the last.

**Shots and clips to look at and to put in the pull request:** each ability bare and with all five augments, at 1x and
3x, in a full party on flat ground and at a ledge; one of the four areas for each; the twenty augments side by side; its
card, its tree and its pictures. Set them beside the page's own (below).

## Notes for the lane

- **Files to begin with:** `C:/Users/pruit/Desktop/dev/colony/.shots/cast/out/clockmaker/` in the main checkout holds
  the tables above written out as the four `.tres` files and the class table. 403's lane ran them: they pass
  `validate()`, match the class table, and broke no rule in 560 fights. Of the class table there take the abilities and
  their augments, in the row helpers `ClassTable` has; its fields and what the class goes without stay as they are in
  `tests/support/classes/` (its outfits come with 415).
- **How it looked when Zak picked it:** `C:/Users/pruit/Desktop/dev/colony/.shots/roster_page/` (its README says how).
  `node look.js <out.png> <scale> <WxHxFLOOR> <times> ab_clock_<1 to 4> [columns]`, run in that folder, draws the four
  abilities at any moment, and `moves/clock.js` is their code. The augments were only ever words: they are yours to
  draw, in the same hand. `specs/405-how-the-eight-stand/page.js` explains the page's names.
- 404's pose `bare` has no watch in its hand: for the moments the watch swings or hangs in the air.
- What waits on a stopped enemy is told by BLOW_WAITS (403): one star a blow, at most as many as the fight's numbers may
  have, and a bigger one for a critical one.
- A ghost is the ally's own figure in the pose of that blow, in the Clockmaker's colour: taken from the sprite, not
  drawn again. It belongs to the pool of effects.
- Which act has the hero's figure, until a stun, a fall, another ability or the fight's end takes it, is written here
  and in 406. Whichever of the two lands second moves it into `ClassDrawer`, has both stand on it, and says so in the
  guide: six heroes will want it.
- What a look borrows, a pose (404) or the companion (405), it asks for again in every frame it needs it, in its `tick`:
  the frame nobody asks, it is back by itself. Give it back yourself only where the move ends on a beat of its own.
- `QuietFightFixture` (`tests/support/quiet_fight_fixture.gd`) is a fight in which nobody does anything of itself: what
  R2 and R4 ask is shown there, one ability at a time.
- The recorded games play every finished class, in play or not (`class_parties`), so they meet `BLOW_WAITS` from here
  on: its row comes out of `NOT_MET` (`test_380_recorded_games`). `test_r3_every_repeat_lands` (`test_380_every_class`)
  hurts its front hero for one tick in 850, which whoever acts only on a hurt ally may miss: it keeps that hero hurt for
  3 seconds instead.
- `docs/combat/README.md`, the style bible's "Ability drawers" and `docs/guides/world.md` are what a drawer has to hold
  to. The Bard's (`game/effects/classes/bard_*.gd`) is a good one to read first.
- Other heroes are being built beside this one. Stay in your own files; if two of you meet in `tests/recorded/`, rebase
  and `record` again. The lead adds the hero's row to `docs/combat/README.md`.

## Out of scope

Its figure, idle life and ordinary strike (404, 405, 419), outfits (415), being found, its price and the final fit
(417), the wiki (418), any other hero.

## Paths

- `data/heroes/clockmaker.tres`, `data/abilities/` (its four), `data/tales/clockmaker_*.tres`,
  `data/camp_talk/clockmaker_*.tres`
- `game/effects/classes/clockmaker_*.gd`
- `game/effects/classes/class_drawer.gd`, `game/effects/classes/shellback_drawer.gd` (which act has the figure, if 406
  landed first)
- `game/entities/companions/clockmaker_companion.gd` (what a move needs of it, asked for a frame at a time)
- `assets/sprites/ui/pictures_clockmaker.*`
- `sim/combat/fight_memory.gd`, `sim/combat/battle_echoes.gd`, `sim/combat/battle_abilities.gd`,
  `sim/combat/battle_aim.gd`, `sim/defs/ability_effect.gd` (its words), `docs/architecture.md`,
  `tests/acceptance/test_403_new_words_for_what_a_move_does.gd`, `tests/unit/test_fight_memory.gd` (R9, R10)
- `game/effects/fx_text.gd`, `game/effects/fx_pool.gd`, `game/effects/later_layout.gd` or a small class of its own beside
  them, `docs/guides/world.md`, `docs/standards.md` (R8)
- `tests/support/classes/clockmaker.gd`, `tests/acceptance/test_411_the_clockmaker.gd`, `tests/recorded/` (its own
  lines)
- `tests/acceptance/test_380_recorded_games.gd` (`NOT_MET`), `tests/acceptance/test_380_every_class.gd` (how long the
  front hero is kept hurt)
- `tests/support/drawn_abilities_fixture.gd`, `tests/unit/test_talent_pictures.gd` and any other shared test or fixture
  whose fight lacks what a move waits for or asks about (a hurt ally, a blow that has been, damage kept): bring that
  about there, loosen nothing it asserts, and name it in the pull request
- `tests/acceptance/test_349_effects_that_follow_the_look.gd` (its name in `PLAYED`, whose classes are played four at a
  time), `tests/support/class_table.gd` (the colours a class's looks mix from their tone)
- `game/dev/showcase_class_moments.gd` (what its moment has to bring about for each of its four to be seen: a hurt ally,
  damage kept)
- `docs/combat/clockmaker.md`
- `game/effects/ability_effects.gd` (`_part_names`), `tests/acceptance/test_400_a_name_makes_room_for_a_number.gd` (R11)

## Open questions

None.

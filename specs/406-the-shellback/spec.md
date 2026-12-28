# 406 — The Shellback

- **Status:** landed, provisional
- **Milestone:** The whole cast
- **Depends on:** 402, 403, 404, 405, 420
- **Pull request:** [#409](https://github.com/zakpruitt/colony/pull/409)

## Intent

A slug with a spiral shell for a shield. Getting hit is what makes it good: the Knight stops blows, the Shellback keeps
them, and pays them all back at once.

It stands in the game's data already, unfinished (402), with its figure (404). This spec makes it a whole hero: its
numbers, four abilities with five augments each, how every one of them looks, its words. It is not in play yet: no cache
brings it until all eight are done (414).

## Requirements

- **R1. Its data** is what "Its numbers" and "Its moves" say, word for word, but for what R5 moves:
  `data/heroes/shellback.tres` lists `duck_in`, `rollout`, `slick`, `give_it_back` in that order, each with its five
  augments.
- **R2. A card is true.** What an ability and an augment say of themselves is what a player sees them do in a fight,
  whatever else of the tree is taken. If a line isn't true, change the effect so that it is, or stop and say so.
- **R3. Each move is drawn** as "Shows" says, by a look of its own in the Shellback's drawer: the first shape leads the
  eye to where it will go, what lands is seen on the tick it lands, on whoever it lands on and nobody else, and each
  augment changes the picture. A status is worn by the one who has it, in the shared marks.
- **R4. It lets go.** Whatever holds its figure (a pose, the whole of it) ends at once with a stun, a fall, another of
  its abilities, the end of the fight, a stretch the game skips and the party's walk on, at any moment of any of the
  four: it has all its parts again. In a fight a hero steps and strikes between its abilities, so most that last over a
  second meet a step or a strike: those end only a stance it would glide or swing in, and the rest goes along to where
  the fight takes it. What it has sent out and still lands is drawn as it lands, whatever has become of the Shellback.
- **R5. An even choice.** With the Shellback in the Knight's place, a new game's four win at each guardian no more than
  2 levels later or sooner than with the Knight (3 at one of the four), and without it the other three need at least 2
  levels more at the Clay Colossus and after (`python tools/dev.py parties --hero=shellback --without --seeds=12`). The
  numbers below are a first guess: move amounts, seconds, cooldowns and its own numbers until that holds. What an effect
  is, on whom and when it lands, what needs what, and the words stay. At the Deep Maw both are taken at 48 seeds
  (`--guardian=ember_deep --seeds=48`): twelve are too few to tell there.
- **R6. What else a hero has:** four pictures (`assets/sprites/ui/pictures_shellback.px`), a tale and a line at camp
  (below), its moment in the showcase, and `docs/combat/shellback.md`, a line for each ability and augment as the other
  heroes' have.
- **R7. It costs what the others cost:** it has no more acts and sparks at once than the seven of today (`test_175`), and
  nothing is made or loaded in a fight. Where its moves last longer than theirs, more of its acts are on screen on
  average: the pull request says how many.
- **R8. A figure is lent whole.** As a pose and a companion are (405, R10), a frame at a time: whoever draws a move may
  ask that a hero's or a monster's figure isn't drawn, with all that hangs on it, or that it is drawn squeezed about its
  feet. Its bars, its marks and its place stay. The Charmer's swallowed enemy and the Reaper in its mist need the same
  (407, 408): it is built first, as one commit of its own, and pushed as soon as it stands.
- **R9. It gives back only what it has.** An ability can wait until its hero has kept a share of its maximum health: a
  condition like those there are, its share data. `Give It Back` waits so, with the smallest share that makes a burst
  worth seeing (measured: 0.15).

## Its numbers

At level 1, and the gain a level; move speed 2.5; skill, knack, artifact and price as 402 set them.

| Health | Damage | Healing | Armour | Interval, wind-up | Reach | Crit |
|---|---|---|---|---|---|---|
| 140 + 17 | 6 + 1 | 0 | 5 | 1.4, 0.4 | 1.8 | 0.05 |

> Tale: "{hero} found a warm stone and was two hours late."
>
> At camp: "I'm not slow. I'm early for tomorrow."

## Its moves

Distances are in tiles, times in seconds after the ability lands. "×2 damage" is twice its damage; "healing as damage"
is measured by its healing power; a status's number is what `AbilityEffect.Status` says of it. `ANOTHER`, `KEPT`, REPEAT
and the rest are 403's. An augment that "strengthens" or "crits" does so to the ability's own effects.

### Duck In (`duck_in`)

> Hides in its shell, which takes the blows, then pops out with a shock.

Aims at itself. Cooldown 11 s, wind-up 0.3 s, move `brace`.

- itself: shielded 30% of their health, 3 s
- enemies within 2: ×2.5 damage at 3 s

**Shows:** Its eyes go in first, then the rest of it: the figure is squeezed into the shell, which swells to a hero's
size and rocks at every blow. Between blows two eyes come up over the rim and look. After three seconds, or once the
shield is gone and time is up, it pops out with a hop, and a ring and a wave along the floor go out from it.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Room for One More** `room_for_one_more` | The most hurt ally gets a shield as well. | another beside the target: shielded 20% of their health, 3 s | A small spiral shell closes over that ally too. |
| **Hard Edge** `hard_edge` | The edge of the shell cuts enemies close by, three times. | enemies within 2: ×0.6 damage at 0.5 s, 3 times, 1 s apart | The shell spins round once at each cut, its rim white. |
| **Sleep It Off** `sleep_it_off` | It has a nap inside, and mends. | itself: mending 4% of their health a second, 3 s | A small z rises out of the shell at each heal. |
| **Spring Back** `spring_back`<br>needs Hard Edge | The shock throws enemies back. | enemies within 2: push 1.5 at 3 s | The wave along the floor is twice as tall and carries drops of slime. |
| **Twice Shy** `twice_shy`<br>needs Sleep It Off | It looks round, and ducks in once more. | itself: shielded 20% of their health, 3 s at 3.2 s | Out come the eyes, they look left and right, and in it goes again. |

### Rollout (`rollout`)

> Rolls through the whole line in its shell, and back through it.

Aims at the nearest enemy anywhere. Cooldown 9 s, wind-up 0.4 s, move `dash`.

- enemies: ×1.5 damage at 0.4 s, 2 times, 0.7 s apart

**Shows:** It pours into the shell and rolls along the floor through every enemy to the end of the fight, then back the
same way, leaving a wet line that shines. Enemies hop as it goes through them. A guardian is too heavy for that: whatever
the move does to the others, it shudders and stays on its feet.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Slime Trail** `slime_trail` | The floor it rolled over is slimy and slows enemies. | enemies: slowed 1.4, 4 s at 0.4 s | The wet line stays, and strings of slime hold on to feet. |
| **Bowled Over** `bowled_over` | Everyone it hits is stunned for a moment. | enemies: stunned, 1 s at 0.4 s | They fall over like pins. |
| **Rolling Faster** `rolling_faster` | It spins faster, and hits harder both ways. | strengthens 0.4 | The spiral is a blur, with lines of speed behind it and sparks off the floor. |
| **Off the Wall** `off_the_wall`<br>needs Rolling Faster | It bounces off the wall and rolls through a third time. | enemies: ×2 damage at 1.8 s | It goes out once more, higher off the floor at each bounce. |
| **Flattened** `flattened`<br>needs Bowled Over | Whoever it rolled over takes more damage for a while. | enemies: marked 1.15, 4 s at 1.1 s | They're flat for a moment, and get up with a spiral printed on them. |

### Slick (`slick`)

> Slime runs under the enemies and slows them, then it shoves them all.

Aims at the nearest enemy anywhere. Cooldown 10 s, wind-up 0.4 s, move `cast`.

- enemies within 4: slowed 1.4, 4 s
- enemies within 4: ×2.5 damage at 1 s
- enemies within 4: push 1.5 at 1 s

**Shows:** Slime runs out along the floor under the whole line, a shining film with slow bubbles in it, and enemies lose
their footing. Then it slides in on it, shell first, and shoves them all.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **Stuck Fast** `stuck_fast` | The nearest enemy sticks to the floor and can't strike. | nearest enemy: stunned, 1.5 s | Thick strings of slime pull at its feet as it tries to lift them. |
| **Bubbles** `bubbles` | Bubbles rise from the slime and burst on enemies. | enemies within 4: ×0.8 damage at 1.5 s, 3 times, 0.8 s apart | Three waves of bubbles, each bubble bursting on an enemy. |
| **Slippery** `slippery` | Enemies slip on it, and some of their strikes miss. | enemies within 4: blinded 0.3, 4 s | Their feet slide to and fro under them. |
| **Second Coat** `second_coat`<br>needs Bubbles | When it dries up, a second one runs out. | enemies within 4: slowed 1.4, 4 s at 4 s; enemies within 4: ×1.5 damage at 4.5 s | A second film runs out over the first, brighter at its front, and ends in a splash. |
| **Cool Slime** `cool_slime`<br>needs Slippery | It runs to the party's side too, and everyone mends a little. | allies: mending 1.5% of their health a second, 5 s | The film runs back under the party's feet, and pale drops rise from it. |

### Give It Back (`give_it_back`)

> The shell keeps the damage it takes, then lets go of it all at once.

Aims at the nearest enemy anywhere. Cooldown 12 s, wind-up 0.5 s, move `channel`.

- enemies: ×0.8 kept as damage at 0.3 s

**Shows:** All through the fight each blow lights a little more of the spiral, from the rim inwards: the light is the
count. As it is used the spiral turns white, and a huge spiral of light unwinds out of the shell over every enemy.

| Augment | Says | Does | Shows |
|---|---|---|---|
| **For the Others** `for_the_others` | Part of what it kept heals every ally. | allies: heal ×0.08 of what it kept at 0.3 s | Threads of light run from the shell to each ally. |
| **Twice Round** `twice_round` | The burst goes round again, half as strong. | enemies: ×0.4 kept as damage at 0.9 s | A second spiral, smaller, turning the other way. |
| **Too Bright** `too_bright` | It blinds them, and half their strikes miss for a while. | enemies: blinded 0.5, 3 s at 0.3 s | The burst is white, and leaves spots in front of their eyes. |
| **Bill for the Boss** `bill_for_the_boss`<br>needs Twice Round | The strongest enemy takes the burst twice. | strongest enemy: ×0.8 kept as damage at 0.5 s | One arm of the spiral whips out at it like a tongue. |
| **Small Change** `small_change`<br>needs For the Others | What's left over is a small shield for every ally. | allies: shielded ×0.08 of what it kept, 5 s at 0.5 s | Drops of light fall on each ally and close round them. |

## Acceptance

In `tests/acceptance/test_406_the_shellback.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_380_every_class`, with `tests/support/classes/shellback.gd` | every number and need |
| R2 | `test_r2_each_card_is_true` | for each ability, bare and with all five: who is hurt, healed and changed, in a fight |
| R3 | `test_r3_each_move_is_seen_on_its_beat`, and `test_talent_pictures` | each landing drawn on its tick at the one it reached; every augment changes the drawing |
| R4 | `test_r4_it_lets_go` | each way to be cut short, at three moments of each ability; a step and a strike in the middle of each |
| R6, R7 | the tests over every hero (175, 184, 264, 269, 291 and the rest) | they take it in by itself |
| R8 | `test_r8_a_figure_is_lent_whole` | a hero and a monster: not drawn, squeezed, and whole again in the first frame nobody asks |
| R9 | `test_r9_it_waits_for_something_to_give` | below the share it does something else; at it, it is used; a share outside 0 to 1 is refused |

R5 is shown by the tables of `parties`, in the pull request: before the first change and after the last.

**Shots and clips to look at and to put in the pull request:** each ability bare and with all five augments, at 1x and
3x, in a full party on flat ground and at a ledge; one of the four areas for each; the twenty augments side by side; its
card, its tree and its pictures. Set them beside the page's own (below).

## Notes for the lane

- **Files to begin with:** `C:/Users/pruit/Desktop/dev/colony/.shots/cast/out/shellback/` in the main checkout holds the
  tables above written out as the four `.tres` files and the class table. 403's lane ran them: they pass `validate()`,
  match the class table, and broke no rule in 560 fights. Of the class table there take the abilities and their
  augments, in the row helpers `ClassTable` has; its fields and what the class goes without stay as they are in
  `tests/support/classes/` (its outfits come with 415).
- **How it looked when Zak picked it:** `C:/Users/pruit/Desktop/dev/colony/.shots/roster_page/` (its README says how).
  `node look.js <out.png> <scale> <WxHxFLOOR> <times> ab_shell_<1 to 4> [columns]`, run in that folder, draws the four
  abilities at any moment, and `moves/shell.js` is their code. The augments were only ever words: they are yours to
  draw, in the same hand. `specs/405-how-the-eight-stand/page.js` explains the page's names.
- While it is in its shell the figure itself is not drawn (R8): the shell is, by the look, and it rolls along where the
  fight walks it. `hold_pose(&"bare")` (404) takes the shell off its arm for the moments in which the look draws it. An
  ordinary strike from inside is drawn from the shell.
- The light in the spiral is the share of its maximum health the shell has kept (403's count): the one thing about a
  fight this hero shows all the time. It is drawn on the shell's own pixels, follows a wounded colour and a colourway,
  and is dark at the start of a fight.
- Read each card against its whole tree before drawing anything: an augment that makes a move last longer can break
  another's "at the end" or "while", and whoever an effect looks up as it lands late is often somebody else in a crowd.
  `C:/Users/pruit/Desktop/dev/colony/.shots/cast/lab_back.gd` is the Clockmaker's lab for that, some 100 lines that play
  many fights in 25 seconds: copy it and ask it your own questions.
- Which act has the hero's figure, until a stun, a fall, another ability or the fight's end takes it, is written here
  and in 411. Whichever of the two lands second moves it into `ClassDrawer`, has both stand on it, and says so in the
  guide: six heroes will want it.
- What a look borrows, a pose (404) or the companion (405), it asks for again in every frame it needs it, in its `tick`:
  the frame nobody asks, it is back by itself. Give it back yourself only where the move ends on a beat of its own.
- `QuietFightFixture` (`tests/support/quiet_fight_fixture.gd`) is a fight of the simulation alone in which nobody does
  anything of itself. The same in the drawn world, told second by second, is what R2 needs, and all eight heroes with
  you: the Clockmaker's test wrote it first (411), and it goes on a fixture here, `tests/support/hero_cards_fixture.gd`,
  as one commit, pushed early. If 411 has landed before you, its test stands on the fixture too.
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

- `data/heroes/shellback.tres`, `data/abilities/` (its four), `data/tales/shellback_*.tres`,
  `data/camp_talk/shellback_*.tres`
- `game/effects/classes/shellback_*.gd`
- `game/effects/classes/class_drawer.gd`, `game/effects/classes/clockmaker_drawer.gd` (which act has the figure, if 411
  landed first)
- `game/entities/companions/shellback_companion.gd` (what a move needs of it, asked for a frame at a time)
- `assets/sprites/ui/pictures_shellback.*`
- `tests/support/classes/shellback.gd`, `tests/acceptance/test_406_the_shellback.gd`, `tests/recorded/` (its own lines)
- `tests/support/drawn_abilities_fixture.gd`, `tests/unit/test_talent_pictures.gd` and any other shared test or fixture
  whose fight lacks what a move waits for or asks about (a hurt ally, a blow that has been, damage kept): bring that
  about there, loosen nothing it asserts, and name it in the pull request
- `tests/acceptance/test_349_effects_that_follow_the_look.gd` (its name in `PLAYED`: its looks in a tone nobody has; what
  they mix from their tone stands in its class table)
- `tests/acceptance/test_380_every_class.gd` (the hurt it does its front hero is kept, too)
- `tests/support/hero_cards_fixture.gd`, `tests/acceptance/test_411_the_clockmaker.gd` (to stand on it)
- `game/dev/showcase_class_moments.gd` (what its moment has to bring about for each of its four to be seen: a hurt ally,
  damage kept)
- `game/effects/ability_effects.gd` (the dust of a push that comes later than the use: kicked up as it lands)
- `docs/combat/shellback.md`
- `game/entities/sprite_loans.gd`, `game/entities/character_sprite.gd` and what else R8 needs under `game/entities/`,
  `docs/style-bible.md`, `docs/guides/world.md`
- `sim/defs/ability_def.gd`, `sim/combat/battle_abilities.gd`, `tests/unit/test_ability_validation.gd`,
  `tests/support/class_table.gd` if a row needs it, `docs/guides/simulation.md`, `docs/architecture.md` (R9)

## Open questions

None.

# 419 — How the eight strike

- **Status:** landed, provisional
- **Milestone:** The whole cast
- **Depends on:** 404, 405
- **Pull request:** [#412](https://github.com/zakpruitt/colony/pull/412)

## Intent

An ordinary strike is what a hero does most: one a second, all day. The heroes of today swing or throw a streak in their
colour. On the roster page each of the eight does its own thing instead: the snake bites, the shell goes out on a string
of slime, the lamb takes a run at it. This spec brings those into the game. What a strike does stays as it is; how it
looks is each hero's own.

## Requirements

- **R1. A class may draw its own strike,** in a script found by its id (`game/effects/classes/<id>_strike.gd`), as its
  drawer is (402). It is told of each strike of its hero: the wind-up beginning, the shot leaving with its flight, the
  blow or the heal landing, and a wind-up that comes to nothing. For such a class the world draws no streak and no trail
  behind it, and the flash and number of the hit stay as they are. A class without one strikes as today, to the pixel.
- **R2. It keeps the fight's own time.** What is thrown touches the target on the tick the blow lands, whatever the
  distance, at the pace the game runs at. What comes back is back before the next strike's wind-up ends. A strike heard
  late (a stall, a window minimised) is shown from where it would be, or not at all.
- **R3. It lets go cleanly.** A hero that falls, is stunned or uses an ability has its figure whole and its companion back
  with it at once, and nothing of the strike is left hanging in the air. Where only the strike has lost its point (its
  target dies in between, its hero walks on, the fight ends) it is seen to its end: what is out goes home to its hero
  from where it is, as after a blow, and what has no way home (the flame, the arc) goes out where it is. That is no rare
  thing: in a new game's first hour a third of the strikes lose their target on the way out, and another third are cut
  as they land. A strike begun while one of its hero's abilities holds its figure or its companion is the streak of
  today: a hero strikes between its abilities, so most that last over a second meet one.
- **R4. The eight:**

  | Hero | Its strike |
  |---|---|
  | Shellback | The shell leaves its arm (pose `bare`) and goes out spinning on a string of slime, hits, and is reeled in; slime drips from the string |
  | Charmer | The snake draws back like a spring, shoots out over its head and bites, jaws open, its body stretched behind it, and is back at once |
  | Reaper | It fades into mist, only its eyes left for a moment, turns up beside the enemy, chops from above, and fades home |
  | Enforcer | A flick of the wrists; the puck runs along the floor on a streak of ice, hits, and finds its own way back under the stick |
  | Lamplighter | A little flame hops out of the lantern in an arc, leaving sparks |
  | Clockmaker | The watch swings round once on its chain (pose `bare`) and lashes out to the enemy, and back into its hand |
  | Druid | It swings its log through a green arc; to mend a friend it bonks them on the head the same way, leaves flying |
  | Shepherd | The lamb puts its head down, runs along the floor kicking up dust, butts the enemy, and trots back |

- **R5. A far one looks right too.** The eight strike from 1.4 to 5 tiles (their own specs may move that): every one of
  these reads at both ends, on flat ground, at a ledge and with the enemy above or below.
- **R6. It costs little:** no more a frame than the streaks and trails it replaces cost for a hero of today, plus what a
  drawer's one act costs (`python tools/dev.py perf`, told in the pull request). Nothing is made or loaded in a fight,
  from its first strike on: what is worked out once (the points of an arc, the paint of the snake) is worked out as the
  strike is set up or its hero dressed. Nor does a hero without a strike of its own cost more than before.

## Interfaces

```gdscript
# game/effects/classes/hero_strike.gd: what each class's strike extends.
class_name HeroStrike extends RefCounted   # or a node: the lane's choice
```

Its other members are the lane's. Push it early: hero lanes run beside this one. `CharacterSprite.hold_pose` (404) and
`CharacterSprite.companion` with `take`, `give_back` and `place` (405) are there for it.

## Acceptance

In `tests/acceptance/test_419_how_the_eight_strike.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_class_draws_its_own_strike` | found by id; told of each strike once; no streak beside it; the five that stay strike as before |
| R2 | `test_r2_it_lands_with_the_blow` | at 1.4, 3 and 5 tiles, what is thrown is at the target on the blow's tick; back before the next; heard late |
| R3 | `test_r3_nothing_is_left_behind` | each way a strike can be cut short, for all eight, with another enemy in reach where its target dies: whole at once, or home from where it was with no jump; one begun while an ability has the figure |
| R4, R5 | `test_r4_each_as_the_page_shows_it` | the pose, the companion, the act and what is painted of each, by the clock, to the right and to the left |
| R6 | `test_r6_nothing_is_made_in_a_fight` | the objects made over a fight, from its first strike on, by a test that runs alone too; arrays, which nothing counts, by reading |

**Clips to look at and to put in the pull request:** each of the eight striking a slime and a guardian, near and far, and
the Druid mending; beside the page's own (`card_<short id>` in `look.js`).

## Notes for the lane

- `page.js` holds the page's code for all eight. `specs/405-how-the-eight-stand/page.js` says what its names mean, and
  `.shots/roster_page/README.md` in the main checkout how to look at the page.
- `World._show` starts a wind-up (`play_attack`) and a flight (`Bolts.launch`); `BoltTrails` follows the bolts in flight.
  A fighter whose reach is at most `Battle.MELEE_REACH` (1.5 tiles) lands its blow at once, with no flight: the strike
  then has the wind-up alone to get there.
- The Reaper's body stays where the simulation has it; only its picture goes. Its bars and marks stay with its place.
- A pose and a companion are borrowed a frame at a time (405, R10): a strike asks for them in every frame it draws them,
  and the frame it stops asking they are back.
- The Lamplighter, the Clockmaker, the Druid and the Reaper need nothing of 405's companions: begin with them.

## Out of scope

What a strike does and how far it reaches, its sound, abilities, the strikes of today's heroes.

## Paths

- `game/effects/classes/` (`hero_strike.gd`, `<id>_strike.gd` for the eight), `game/world/bolts.gd`,
  `game/world/bolt.gd`, `game/world/world.gd` (where a strike is shown), `game/effects/bolt_trails.gd`
- `game/entities/character_sprite.gd`, `game/entities/sprite_loans.gd`, `game/entities/companions/` (only what a strike
  needs of them)
- `sim/combat/battle.gd` (one function that says how long a strike flies, asked by the fight and by the view: nothing of
  the fight changes)
- `tests/acceptance/test_419_how_the_eight_strike.gd`, `test_076`, `test_198` (if it is a new listener), `tests/support/`
- `docs/style-bible.md`, `docs/standards.md`, `docs/architecture.md`, `docs/guides/world.md`, `docs/guides/looking.md`,
  `docs/guides/performance.md`

## Open questions

None.

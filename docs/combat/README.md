# Combat animation checklist

Each hero has four actions. Each action has five augments. The checklists describe the visual cue for every node and the event or mechanical change it represents.

| Hero | Actions | Augments |
| --- | --- | ---: |
| [Knight](knight.md) | Cinder Cleave, Skyfall, Ember Guard, Whirl of Coals | 20 |
| [Rogue](rogue.md) | Crossed Fangs, Fan of Knives, Shadowstep, Red Thread | 20 |
| [Mage](mage.md) | Star Lance, Comet Fall, Orbit Darts, Eventide Rift | 20 |
| [Cleric](cleric.md) | Judgment, Mend, Consecrate, Sunburst | 20 |
| [Tinker](tinker.md) | Gadget Lob, Sentry, Scan Beam, Arc Welder | 20 |
| [Bard](bard.md) | Ballad, Crescendo, Earworm, Bassline | 20 |
| [Witch Doctor](witch_doctor.md) | Hex Swarm, Pinprick, Soul Siphon, Big Juju | 20 |
| [Shellback](shellback.md) | Duck In, Rollout, Slick, Give It Back | 20 |
| [Clockmaker](clockmaker.md) | Wind Up, Once More, Turn It Back, Stop the Clock | 20 |
| [Lamplighter](lamplighter.md) | Lit Ground, Moths, Dazzle, Pass the Flame | 20 |

## Reading a fight

- The body leans into the spell and the first shape signals where it will go. A stun, death or skipped stretch of simulation clears the preparation.
- The weapon, path or travelling edge carries the class colour. Keep the hot colour for the leading pixel or point of contact. Leave dark space inside large shapes.
- Additional hits have their own beat. A wider reach moves the boundary. A status belongs on the fighter that received it. Ground effects stay on the floor where they landed.
- The shared flash sits behind the action. Closely spaced hits on one fighter share a contact accent within a frame. Healing rises. An ordinary hit throws sparks away from its source.
- During a volley, secondary sparks become pinpoints. Display ordinary numbers at their settled size once six numbers are visible. Crits and additions to existing totals keep their emphasis.

## Checking a change

Run `python tools/dev.py test --only=test_talent_pictures` to compare each augment with its prerequisites in a fixed battle. This samples the class drawer at 21 points, excluding loose sparks, shared contacts and status marks. It checks that the drawing changes. Review the direction, timing and legibility in motion as well.

The three choreography suites exercise preparation, interruptions and recipients. `test_cast_sparks` covers shared hit feedback, bolts, numbers and names. `test_175` checks all four casts in sequence for each hero and pins the live act and spark counts per tick. Use the [style bible](../style-bible.md#ability-drawers) for palette and layering rules.

## Building a new hero's four

In this order: a step left for later is done twice.

1. **The data, and all else a finished hero is asked for.** With four abilities a class is finished, and every test over the finished classes asks at once for its pictures, its tale and its line at camp. One plain drawing four times will do for the pictures until the looks are settled. Open the pull request as a draft as soon as the data stands: the server plays the 40 or so scripts over the finished heroes on every push, while you draw.
2. **Watch the cards before you draw them.** `HeroCardsFixture` tells what each ability does to whom at which second, bare and with all five augments. Read that beside the cards. Only the whole tree shows that an augment which lengthens a status outlasts the one that comes "at the end", that a stun falls on an enemy who is held for as long already, or that "the nearest enemy" is another one by the time a later part lands. Then count over some hundred real fights how often what a card tells of comes about. Every monster strikes the tank, so whoever else is to dodge, or to have a blow undone, seldom gets the chance.
3. **Give the shared fights what a move waits for**: a hurt ally, a blow that has been (`ColonyTest.keep_hurt` brings about both), damage kept. Every finished hero plays in `DrawnAbilitiesFixture` (`_make_wanted`), `test_talent_pictures`, `test_r3_every_repeat_lands` of `test_380_every_class`, `test_382`, `test_349`, the two scripts of `test_399` and the showcase (`ShowcaseClassMoments`). `test_399` also counts by itself what each blow came from, so it has to learn a new way to deal one or to share it. The showcase gives a moment up after 20 seconds, and no shared test sees that: hold it in the hero's own.
4. **Draw one ability to its end and film it before you begin the next**, bare and with all five, over a ladder's shaft too.
   - Move the fighter's own figure (`SpriteLoans`). A ghost of it drawn beside it is a tangle.
   - A pale class colour comes out white under the glow. Paint lines between its dim and itself, and judge them in a shot.
   - What is worn on a back needs black round its lines, or the next hero's ribbon and weapon swallow it.
   - Cut a ring or a stroke off at the floor's row.
   - Say what a small sign is without knowing: a key drawn upright was a face, and a sword across a dial was "no entry".
   - Then hold it to that on the same fixture: each blow seen at those it reaches (`_check_seen_at`), the figure given back whatever cuts the move short (`_check_it_lets_go`), and what lands of a use the game skipped, bare and with all five (`_check_what_lands_unannounced`). A room is 12 to 14 tiles wide: whoever is put outside it walks back in while you measure.
5. **Its numbers last** ("Fit a hero by sets of numbers", `docs/guides/simulation.md`).

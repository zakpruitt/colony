# Combat animation checklist

Each hero has four actions. Each action has five augments. The checklists describe the visual cue for every node and the event or mechanical change it represents.

| Hero | Actions | Augments |
| --- | --- | ---: |
| [Knight](knight.md) | Cinder Cleave, Skyfall, Ember Guard, Whirl of Coals | 20 |
| [Rogue](rogue.md) | Crossed Fangs, Fan of Knives, Shadowstep, Red Thread | 20 |
| [Mage](mage.md) | Star Lance, Comet Fall, Orbit Darts, Eventide Rift | 20 |
| [Cleric](cleric.md) | Judgment, Mend, Consecrate, Sunburst | 20 |
| [Ranger](ranger.md) | Longshot, Skyward Volley, Pounce, Thornsnare | 20 |
| [Tinker](tinker.md) | Gadget Lob, Sentry, Scan Beam, Arc Welder | 20 |
| [Bard](bard.md) | Ballad, Crescendo, Earworm, Bassline | 20 |
| [Witch Doctor](witch_doctor.md) | Hex Swarm, Pinprick, Soul Siphon, Big Juju | 20 |

## Reading a fight

- The body leans into the spell and the first shape signals where it will go. A stun, death or skipped stretch of simulation clears the preparation.
- The weapon, path or travelling edge carries the class colour. Keep the hot colour for the leading pixel or point of contact. Leave dark space inside large shapes.
- Additional hits have their own beat. A wider reach moves the boundary. A status belongs on the fighter that received it. Ground effects stay on the floor where they landed.
- The shared flash sits behind the action. Closely spaced hits on one fighter share a contact accent within a frame. Healing rises. An ordinary hit throws sparks away from its source.
- During a volley, secondary sparks become pinpoints. Display ordinary numbers at their settled size once six numbers are visible. Crits and additions to existing totals keep their emphasis.

## Checking a change

Run `python tools/dev.py test --only=test_talent_pictures` to compare each augment with its prerequisites in a fixed battle. This samples the class drawer at 21 points, excluding loose sparks, shared contacts and status marks. It checks that the drawing changes. Review the direction, timing and legibility in motion as well.

The three choreography suites exercise preparation, interruptions and recipients. `test_cast_sparks` covers shared hit feedback, bolts, numbers and names. `test_175` checks all four casts in sequence for each hero and pins the live act and spark counts per tick. Use the [style bible](../style-bible.md#ability-drawers) for palette and layering rules.

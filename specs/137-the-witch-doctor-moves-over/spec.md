# 137 — The Witch Doctor moves over: four abilities, a tree each

- **Status:** landed (provisional)
- **Milestone:** M10
- **Depends on:** 136
- **Pull request:** [#139](https://github.com/zakpruitt/colony/pull/139)

## Intent

The Witch Doctor is the third class to live by the new design, after the Ranger and the Tinker (specs
129 and 136, whose pattern this follows). Its three paths, its abilities and its totems go; in their
place are the four abilities of the ability sheet (Hex Swarm, Pinprick, Soul Siphon, Big Juju), each
with five augments that make it visibly do more. It becomes a support that is half fighter (Zak,
2026-12-01: healing should not feel necessary, but be another way to overcome the game): it no
longer heals with its strikes, so nothing holds its abilities back; it curses, weakens and drains the
enemy, and what it drains mends the party. A party that takes it in the healer's place can win a hard
fight with no healer. With its totems gone no class summons a fighter.

## Requirements

- **R1.** `data/heroes/witch_doctor.tres` lists `hex_swarm`, `pinprick`, `soul_siphon`, `big_juju`, and
  the four exist under `data/abilities/` with the effects and augments of the tables below. Its role
  becomes `RANGED`, its `damage` 5 and its `damage_per_level` 1; its healing power and its other
  numbers do not change. Numbers are tunable data; the shapes (what lands, when, on
  whom) are the requirement. A bare number is a multiple of the Witch Doctor's damage; "hp" is of its
  healing power (`FIGHTER_HEALING`); "floor" is `GROUND`; "target" is `TARGET`.

  | Ability | Aims at | Cooldown, wind-up | Does |
  |---|---|---|---|
  | Hex Swarm | nearest enemy, anywhere | 7 s, 0.6 s | 2.0 to the target; the target bleeding 4 s, 0.2 hp a second |
  | Pinprick | weakest enemy, anywhere | 8 s, 0.4 s | 1.0 to the target, twice 0.5 s apart, from 0.3 s; 2.5 to the target at 1.3 s |
  | Soul Siphon | weakest enemy, anywhere | 9 s, 0.5 s | 1.0 to the target, three times 0.3 s apart, from 0.3 s; every ally healed 0.2 hp, three times 0.3 s apart, from 0.3 s |
  | Big Juju | nearest enemy, anywhere | 12 s, 0.8 s | around the target radius 1.5: 4.0 at 0.8 s |

  | Ability | Augment (id) | Needs | Adds |
  |---|---|---|---|
  | Hex Swarm | Lingering Hex (`lingering_hex`) | | the target bleeding 4 s, 0.2 hp a second, at 4.0 s |
  | | Spreading Swarm (`spreading_swarm`) | | around the target radius 1.5: bleeding 4 s, 0.15 hp a second |
  | | Wither (`wither`) | | the target weakened 5 s, 0.75 |
  | | Second Swarm (`second_swarm`) | Lingering Hex | the nearest enemy bleeding 4 s, 0.2 hp a second, at 1.0 s |
  | | Plague (`plague`) | Spreading Swarm | around the target radius 2: slowed 4 s, 1.4 |
  | Pinprick | Fourth Pin (`fourth_pin`) | | 3.0 to the target at 1.8 s |
  | | Nerve (`nerve`) | | the target stunned 1 s, at 1.3 s |
  | | Voodoo Mark (`voodoo_mark`) | | the target marked 5 s, 1.25 |
  | | Needle Storm (`needle_storm`) | Fourth Pin | 1.0 to the target, four times 0.2 s apart, from 2.0 s |
  | | Shared Pain (`shared_pain`) | Voodoo Mark | around the target radius 1.5: 1.5 at 1.3 s |
  | Soul Siphon | Deep Draw (`deep_draw`) | | 1.0 to the target, three times 0.3 s apart, from 1.2 s |
  | | Shared Soul (`shared_soul`) | | every ally healed 0.6 hp, at 1.2 s |
  | | Drain Strength (`drain_strength`) | | the target weakened 4 s, 0.75 |
  | | Soul Feast (`soul_feast`) | Shared Soul | every ally mending 4 s, 0.15 hp a second, at 1.2 s |
  | | Hollow (`hollow`) | Drain Strength | the target slowed 4 s, 1.4 |
  | Big Juju | Jawbreaker (`jawbreaker`) | | around the target radius 1.5: stunned 1 s, at 0.8 s |
  | | Bigger Juju (`bigger_juju`) | | widens 1.0 |
  | | Dread (`dread`) | | every enemy weakened 4 s, 0.8, at 0.8 s |
  | | Aftershock (`aftershock`) | Bigger Juju | floor radius 2: 1.5 at 1.6 s |
  | | Skull's Favour (`skulls_favour`) | Dread | every ally mighty 4 s, 1.2, at 0.8 s |

  If the data cannot say one of these shapes, the lane stops and says which.
- **R2.** Each ability and augment has a name and a one-line description in plain words that says what
  the player will see.
- **R3.** The Witch Doctor's old content is gone: `data/talents/witch_doctor.tres`, its abilities under
  `data/abilities/` and with them its totems. No file under `sim/`, `game/`, `tools/` or `data/` names
  one of those ids, and no ability in `data/` summons anything.
- **R4.** A recruited Witch Doctor plays: at level 1 it fights with Hex Swarm, and its strikes hurt
  the enemy and heal no one; `--spend-talents` fills its 23 nodes by level 24; over 30 minutes with every node
  each of the four is used at least five times; a party with a level-14 Witch Doctor holding the 13
  nodes the spender takes wins the fight the old paths were held to at least 3 times of 5, and the
  party without one never; a save holding a Witch Doctor with old talents is refused and the game
  starts new. The party of that fight has the Witch Doctor in the Cleric's place, so it wins with no
  healer. If the numbers of R1 do not win 3 of 5, the lane may raise `damage` (to 7 at most) and
  `damage_per_level` (to 2 at most) and a healing multiplier of Soul Siphon or its augments (to
  twice R1's at most), says what it chose and what each step won, and stops if that is not enough.
- **R5.** On screen each ability shows something of its own from what exists (`SpellEffects.KINDS` or
  `AbilityEffects`), in the Witch Doctor's violet: spirits circling the target and closing in, a doll
  by the Witch Doctor with a pin for each hit, a wavering stream from the target back to the staff with
  the healing shown on the party, a skull that hangs over the target and drops. Later landings
  draw as spec 128 draws them, the last one of a fight too, and the hero's body acts a move from
  `AbilityDef.MOVES`. The drawing is in a class of its own, as `TinkerEffects` is, and decides nothing
  from the live battle. The Deepglow visuals of the ability sheet are a later lane.
- **R6.** The four abilities have pictures: `pictures_witch_doctor` holds four parts named for them and
  its other parts go. The hero window's tab shows them at the heads of the columns.
- **R7.** The words follow, as they do for the Ranger and the Tinker: nothing says paths or ranks for a
  Witch Doctor, and nodes are named by their display names. The help's line reads true for three
  classes of four without naming each (within its five lines of 100 characters). The showcase's
  `witch_doctor_actions` moment shows the four abilities with every node taken, and what the showcase
  did to keep a healing totem busy goes; the whole pass stays under 228 s (the lane says what it takes).
- **R8.** The wiki is true: `docs/wiki/heroes.html` gives the Witch Doctor its four abilities and 20
  augments in a table, the paragraph about who still has paths names the four classes left, and no page says a
  hero summons a totem.

## Interfaces

None new.

## Acceptance

In `tests/acceptance/test_137_the_witch_doctor_moves_over.gd`, written before the code and seen to
fail. A test file that is only about the Witch Doctor's old paths, abilities or totems is replaced by
it: its checks that are not about those move into it unchanged, and the pull request lists each moved
and each dropped assert with the check that survives a dropped one, in a situation at least as hard.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_four_abilities_and_their_augments` | Each row of both tables, read from the data, the scale of each too; the class's role and numbers as R1 gives them; the data check passes |
| R2 | `test_r2_every_node_has_its_words` | 24 names and descriptions, none empty, none longer than the card holds |
| R3 | `test_r3_the_old_witch_doctor_is_gone` | None of the old ids is an ability; no talent tree, no path colours; no ability in `data/` has a summoning effect; no file names an old id |
| R4 | `test_r4_a_witch_doctor_plays` | Level 1 loadout, and its strike heals no hurt ally; the spender at level 24 leaves 23 nodes and no point; 30 minutes with all 23, each ability used five times or more; each repeating effect's own landings counted by its index; the wins of R4; an old save is refused |
| R5 | `test_r5_each_ability_is_seen` | For each of the four used in a `Main`: a visual of its own kind started, a move played, a mark or burst for its later landings; Soul Siphon's healing draws on the party and its damage on the target |
| R5 | `test_r5_a_last_landing_still_draws` | A later landing that ends the fight is drawn |
| R6 | `test_r6_four_pictures` | `UiIcon` has a picture for each of the four and none for the old ones; the tab's heads show them; the sheet stands where it stood in `UiIcon.SHEETS` |
| R7 | `test_r7_the_words_say_nodes_not_paths` | The journal line, the goal, the frame tip and the title for a Witch Doctor; the help's line; the showcase moment runs, the Witch Doctor stands in and the hero it stood in for is back after |
| R8 | none | Zak reads the page |

For Zak's playtest: the lane shoots `witch_doctor_actions` as a sequence and the Witch Doctor's Talents
tab at both rooms, looks, and says what it saw for each ability: does it read as its own thing, does an
augment read as "more", can the party be seen to mend when it drains.

## Out of scope

- The Deepglow visuals of its abilities.
- Balance beyond R4: the numbers are a first guess. The Witch Doctor's health and healing power. How
  a healer chooses between healing and acting.
- Any other class. Removing `SummonDef`, `BattleSummons`, the placeholder summon sheet or the tests of
  summoning as a mechanism (`test_115`, `test_116`, which make their own summons): a later lane.
  Removing paths, ranks or `TalentTreeDef`.

## Paths

- `data/heroes/witch_doctor.tres`, `data/talents/witch_doctor.tres` (removed), `data/abilities/` (the
  Witch Doctor's removed, four added)
- `assets/sprites/ui/pictures_witch_doctor.px`, `.png`, `.json`; `docs/wiki/sprites/` copies
- `game/ui/ui_icon.gd`, `game/ui/picture_specimen.gd`
- `game/effects/spell_effects.gd`, `game/effects/ability_effects.gd`,
  `game/effects/witch_doctor_effects.gd`, and its `.uid`
- `game/ui/windows/path_colours.gd`, `game/ui/windows/help_panel.gd`, `game/hud/journal.gd`
- `game/dev/showcase.gd`, `game/dev/showcase_class_moments.gd`
- `tests/colony_test.gd`, `tests/acceptance/test_137_the_witch_doctor_moves_over.gd`, and its `.uid`
- `tests/acceptance/test_120_the_witch_doctor.gd`, `tests/acceptance/test_120_every_ability_is_seen.gd`
  (replaced, as Acceptance says)
- Tests that name a Witch Doctor ability or totem, or count every class's paths, every ability or
  every summon, may follow, `test_118_the_bard` (its Marching Song is sung to a `healing_totem`: it
  makes a summon of its own instead, as `test_115` does), `test_129` and `test_136` (the help's line)
  among them; the lane lists each and what it changed, and a check that held for six classes must
  still hold for the five
- `docs/wiki/heroes.html`, `docs/wiki/gallery.html`, `docs/wiki/monsters.html`, `docs/architecture.md`

## Open questions

None.

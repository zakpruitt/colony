# 129 — The Ranger moves over: four abilities, a tree each

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 126, 127, 128
- **Pull request:** [#136](https://github.com/zakpruitt/colony/pull/136)

## Intent

The Ranger is the first class to live by the new design. Its three paths, 15 abilities and four beasts
go; in their place are the four abilities of the ability sheet (Longshot, Skyward Volley, Pounce,
Thornsnare), each with five augments that make it visibly do more. It is the pattern the other seven
classes follow, so it also brings what a first class needs: the showcase moment, the help's and wiki's
words, and the rule for tests that walk every class.

## Requirements

- **R1.** `data/heroes/ranger.tres` lists `longshot`, `skyward_volley`, `pounce`, `thornsnare`, and the
  four exist under `data/abilities/` with the effects and augments of the tables below. Numbers are
  tunable data; the shapes (what lands, when, on whom) are the requirement. Damage multipliers are of
  the Ranger's damage; "floor" is `GROUND`; "target" is `TARGET`.

  | Ability | Aims at | Cooldown, wind-up | Does |
  |---|---|---|---|
  | Longshot | furthest enemy, anywhere | 6 s, 0.8 s | 2.2 to the target |
  | Skyward Volley | nearest enemy, anywhere, only with 2 or more enemies | 10 s, 0.5 s | floor radius 3: 0.5, three times 0.25 s apart, from 0.6 s |
  | Pounce | weakest enemy, anywhere | 7 s, 0.3 s | 1.3 to the target, and 1.3 again at 0.25 s |
  | Thornsnare | nearest enemy, anywhere | 12 s, 0.5 s | around the target radius 1: stunned 2 s; floor radius 1: 1.5 at 1.5 s |

  | Ability | Augment (id) | Needs | Adds |
  |---|---|---|---|
  | Longshot | Split Shaft (`split_shaft`) | | 0.8 to the target at 0.3 s |
  | | Pierce (`pierce`) | | 0.8 around the target, radius 1.5 |
  | | Pinning Arrow (`pinning_arrow`) | | the target stunned 1 s |
  | | Thorn Burst (`thorn_burst`) | Split Shaft | floor radius 2: 1.0 at 1.0 s |
  | | Leaf Whirl (`leaf_whirl`) | Pierce | floor radius 2: 0.3, three times 0.5 s apart, from 0.5 s |
  | Skyward Volley | Second Flight (`second_flight`) | | floor radius 3: 0.5, three times 0.25 s apart, from 1.6 s |
  | | Wide Sky (`wide_sky`) | | widens 1.5 |
  | | Barbed Heads (`barbed_heads`) | | floor radius 3 at 0.6 s: bleeding 4 s, 0.3 a second |
  | | Last Arrow (`last_arrow`) | Second Flight | floor radius 1.5: 2.0 at 2.6 s |
  | | Pinned Down (`pinned_down`) | Barbed Heads | floor radius 3 at 0.6 s: slowed 3 s, 1.5 |
  | Pounce | Third Claw (`third_claw`) | | 1.3 to the target at 0.5 s |
  | | Rend (`rend`) | | the target bleeding 4 s, 0.4 a second |
  | | Maul (`maul`) | | the target weakened 4 s, 0.75 |
  | | Second Beast (`second_beast`) | Third Claw | 1.3 to the nearest enemy at 0.3 s and again at 0.55 s |
  | | Howl (`howl`) | Rend | every ally mighty 4 s, 1.2, at 0.8 s |
  | Thornsnare | Spreading Roots (`spreading_roots`) | | widens 1.5 |
  | | Second Bloom (`second_bloom`) | | floor radius 1: 1.0 at 2.5 s |
  | | Open Wounds (`open_wounds`) | | around the target radius 1: marked 5 s, 1.25 |
  | | Briar Patch (`briar_patch`) | Spreading Roots | floor radius 2: 0.3, five times 1 s apart, from 1 s |
  | | Healing Blossom (`healing_blossom`) | Second Bloom | every ally mending 4 s, 0.3 of the Ranger's damage a second, at 2.5 s |

  Healing Blossom's mending is scaled by `FIGHTER_DAMAGE` (the Ranger has no healing power). The beast
  of Pounce is something the view draws; the simulation has no summon for it.
- **R2.** Each ability and augment has a name and a one-line description in plain words that says what
  the player will see ("A second arrow follows the first").
- **R3.** The Ranger's old content is gone: `data/talents/ranger.tres`, its 15 abilities under
  `data/abilities/` and with them its four summons. No file under `sim/`, `game/`, `tools/` or `data/`
  names one of the 15 ids or the four summon ids, except an id another class's content still uses
  (the lane lists any it had to keep, and why).
- **R4.** A recruited Ranger plays: at level 1 it fights with Longshot; `--spend-talents` fills its 23
  nodes by level 24; a fight in which it has every node ends, with `EFFECT_LANDED` events from its
  floors and second hits. A save holding a Ranger with old talents is refused and the game starts new.
- **R5.** On screen each ability shows something of its own from what exists: `SpellEffects.KINDS` or
  `AbilityEffects` give each of the four a visual (Longshot and Skyward Volley arrows, Pounce a
  streak, Thornsnare a green burst), its later landings draw as spec 128 draws them, and the hero's
  body acts a move from `AbilityDef.MOVES`. The Deepglow visuals of the ability sheet are a later lane.
- **R6.** The four abilities have pictures: `pictures_ranger` holds four parts named for them (the lane
  may redraw or rename four of the 15 it has) and the other 11 go. The hero window's tab (spec 127)
  shows them at the heads of the columns.
- **R7.** The words follow: the journal, goals, frame tip, tally, the hero window's title, the Heroes
  tab at camp and the roster card say nothing of paths or ranks for a Ranger and name nodes by their
  display names. The help panel explains a tree of four in one or two lines beside what it says of
  paths. The showcase's `ranger_actions` moment shows the four abilities with every node taken, and a
  new moment `ability_trees` opens a Ranger's tab and takes a node.
- **R8.** The wiki is true: `docs/wiki/heroes.html` gives the Ranger its four abilities and 20 augments
  in a table and says in one paragraph that the other classes still have paths until they move over.

## Interfaces

None new. A test that walks every class's paths skips a class that lists abilities through one helper:

```gdscript
# tests/colony_test.gd
## The ids of the hero classes that still have three paths.
func path_class_ids() -> Array[StringName]
## The ids of the hero classes that have four abilities.
func tree_class_ids() -> Array[StringName]
```

## Acceptance

In `tests/acceptance/test_129_the_ranger_moves_over.gd`. `test_117_the_ranger.gd` and
`test_117_every_ability_is_seen.gd` are replaced by it (their recruiting checks that are not about
paths, abilities or beasts move into it unchanged; the lane lists each moved and each dropped assert in
the pull request).

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_four_abilities_and_their_augments` | Each row of both tables, read from the data: aim, cooldown, each effect's place, time, repeats and size; each augment's need and what it adds; the data check passes |
| R2 | `test_r2_every_node_has_its_words` | 24 names and descriptions, none empty, none longer than the card holds |
| R3 | `test_r3_the_old_ranger_is_gone` | None of the 15 ids is an ability; the Ranger has no talent tree; no summon of the four can be made |
| R4 | `test_r4_a_ranger_plays` | Level 1 loadout; the spender at level 24 leaves 23 nodes and no point; a fight with all 23 ends and sent `EFFECT_LANDED`; an old save is refused |
| R5 | `test_r5_each_ability_is_seen` | For each of the four used in a `Main`: a visual of its own kind started, a move played, a mark or burst for its later landings |
| R6 | `test_r6_four_pictures` | `UiIcon` has a picture for each of the four and none for the 11; the tab's heads show them |
| R7 | `test_r7_the_words_say_nodes_not_paths` | The journal line for a node taken, the goal, the frame tip and the title for a Ranger; no "path" or "rank" in any; both showcase moments run |
| R8 | none | Zak reads the page |

For Zak's playtest: a Ranger recruited (or a throwaway scene with one in the four), each ability used
with and without its augments; whether an augment reads as "more" on screen.

## Out of scope

- The Deepglow sprite of the Ranger and the Deepglow visuals of its abilities.
- Balance beyond "a fight ends": the numbers are a first guess for the playtest.
- Any other class. An old ability of another class that a Ranger test borrowed is left alone.
- Removing `SummonDef`, `BattleSummons` or summon sprites: the Tinker and the Witch Doctor still summon.
- Removing paths, ranks or `TalentTreeDef`.

## Paths

- `data/heroes/ranger.tres`, `data/talents/ranger.tres` (removed), `data/abilities/` (the Ranger's 15
  removed, four added)
- `assets/sprites/ui/pictures_ranger.px`, `.png`, `.json`; `docs/wiki/sprites/` copies
- `game/ui/ui_icon.gd`, `game/ui/picture_specimen.gd`
- `game/effects/spell_effects.gd`, `game/effects/ability_effects.gd`
- `game/ui/windows/path_colours.gd`, `game/ui/windows/tally_window.gd`, `game/ui/windows/hero_windows.gd`,
  `game/ui/windows/roster_card.gd`, `game/ui/windows/help_panel.gd`
- `game/hud/journal.gd`, `game/hud/goals.gd`, `game/hud/defeat_note.gd`, `game/ui/frame/hero_frame_view.gd`
- `game/dev/showcase.gd`, `game/dev/showcase_moments.gd`, `game/dev/showcase_class_moments.gd`
- `tests/colony_test.gd`, `tests/acceptance/test_129_the_ranger_moves_over.gd`, and its `.uid`
- `tests/acceptance/test_117_the_ranger.gd`, `tests/acceptance/test_117_every_ability_is_seen.gd` (removed)
- Tests that name a Ranger ability or beast, or count every class's paths or every ability, may follow:
  `test_025`, `test_028`, `test_049`, `test_115`, `test_116`, `test_118_the_bard`, `test_124`, and any
  test that calls `Content.talent_tree` or `Content.ability_ids()` over every class (the lane lists
  each and what it changed; a check that held for eight classes must still hold for the seven)
- `docs/wiki/heroes.html`, `docs/wiki/gallery.html`, `docs/wiki/levels.html`, `docs/architecture.md`

## Open questions

None.

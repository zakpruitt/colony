# 136 — The Tinker moves over: four abilities, a tree each

- **Status:** landed (provisional)
- **Milestone:** M10
- **Depends on:** 129
- **Pull request:** [#137](https://github.com/zakpruitt/colony/pull/137)

## Intent

The Tinker is the second class to live by the new design, after the Ranger (spec 129, whose pattern
this follows). Its three paths, its abilities and its machines go; in their place are the four
abilities of the ability sheet (Gadget Lob, Sentry, Scan Beam, Arc Welder), each with five augments
that make it visibly do more. The Tinker's rule on the sheet is hard lines: squares, brackets and
straight beams, never rings.

## Requirements

- **R1.** `data/heroes/tinker.tres` lists `gadget_lob`, `sentry`, `scan_beam`, `arc_welder`, and the four
  exist under `data/abilities/` with the effects and augments of the tables below. Numbers are tunable
  data; the shapes (what lands, when, on whom) are the requirement. Damage multipliers are of the
  Tinker's damage; "floor" is `GROUND`; "target" is `TARGET`.

  | Ability | Aims at | Cooldown, wind-up | Does |
  |---|---|---|---|
  | Gadget Lob | nearest enemy, anywhere | 6 s, 0.6 s | around the target radius 1.5: 1.5 |
  | Sentry | nearest enemy, anywhere | 11 s, 0.5 s | 0.4 to the target, five times 0.4 s apart, from 0.6 s |
  | Scan Beam | furthest enemy, anywhere | 9 s, 0.4 s | the target marked 5 s, 1.25; 1.6 to the target at 0.9 s |
  | Arc Welder | weakest enemy, anywhere | 8 s, 0.3 s | 0.25 to the target, four times 0.2 s apart, from 0.2 s; 1.2 to the target at 1.0 s |

  | Ability | Augment (id) | Needs | Adds |
  |---|---|---|---|
  | Gadget Lob | Cluster (`cluster`) | | floor radius 1.5: 0.4, three times 0.2 s apart, from 0.4 s |
  | | Shock Coil (`shock_coil`) | | around the target radius 1.5: stunned 1 s |
  | | Big Bang (`big_bang`) | | widens 1.5 |
  | | Second Lob (`second_lob`) | Cluster | around the target radius 1.5: 1.0 at 0.8 s |
  | | Live Wire (`live_wire`) | Shock Coil | floor radius 1.5: 0.3, four times 0.5 s apart, from 0.5 s |
  | Sentry | Long Belt (`long_belt`) | | 0.4 to the target, five times 0.4 s apart, from 2.6 s |
  | | Twin Barrels (`twin_barrels`) | | 0.4 to the nearest enemy, five times 0.4 s apart, from 0.8 s |
  | | Tracer (`tracer`) | | the target marked 4 s, 1.2, at 0.6 s |
  | | Last Round (`last_round`) | Long Belt | around the target radius 1.5: 1.5 at 4.8 s |
  | | Suppress (`suppress`) | Twin Barrels | around the target radius 1.5 at 0.6 s: slowed 3 s, 1.5 |
  | Scan Beam | Lock On (`lock_on`) | | 1.0 to the target at 1.4 s |
  | | Weak Point (`weak_point`) | | the target weakened 4 s, 0.75 |
  | | Wide Scan (`wide_scan`) | | around the target radius 2: marked 5 s, 1.25 |
  | | Overload (`overload`) | Lock On | around the target radius 1.5: 1.2 at 1.9 s |
  | | Readout (`readout`) | Weak Point | every ally mighty 4 s, 1.2, at 0.9 s |
  | Arc Welder | Long Arc (`long_arc`) | | 0.25 to the target, four times 0.2 s apart, from 1.2 s |
  | | Slag (`slag`) | | the target bleeding 4 s, 0.4 a second, at 1.0 s |
  | | Flash (`flash`) | | around the target radius 1: stunned 1 s, at 1.0 s |
  | | Chain Arc (`chain_arc`) | Long Arc | 0.8 to the nearest enemy at 1.2 s and 0.8 again at 1.5 s |
  | | Patch Up (`patch_up`) | Slag | every ally mending 4 s, 0.3 of the Tinker's damage a second, at 1.0 s |

  Patch Up's mending is scaled by `FIGHTER_DAMAGE`. The sentry and the drone are things the view
  draws; the simulation has no summon for them. If the data cannot say one of these shapes (a repeat
  on a target, an effect on the nearest enemy that is not the target), the lane stops and says which.
- **R2.** Each ability and augment has a name and a one-line description in plain words that says what
  the player will see.
- **R3.** The Tinker's old content is gone: `data/talents/tinker.tres`, its abilities under
  `data/abilities/` and with them its summons. No file under `sim/`, `game/`, `tools/` or `data/` names
  one of those ids, except an id another class's content still uses (the lane lists any it had to
  keep, and why).
- **R4.** A recruited Tinker plays: at level 1 it fights with Gadget Lob; `--spend-talents` fills its
  23 nodes by level 24; over 30 minutes with every node each of the four is used at least five times;
  a save holding a Tinker with old talents is refused and the game starts new.
- **R5.** On screen each ability shows something of its own from what exists (`SpellEffects.KINDS` or
  `AbilityEffects`): a lobbed gadget and a square burst, a small sentry that stands by the Tinker while
  its shots fly, a straight beam, a stream of sparks. Its bursts are squares, not rings: what the
  Tinker's own visuals start at use holds no ring. Later landings draw as spec 128 draws them (its
  `LaterRing` included; squaring those is the later lane's), and the hero's body acts a move from `AbilityDef.MOVES`. The Deepglow
  visuals of the ability sheet are a later lane.
- **R6.** The four abilities have pictures: `pictures_tinker` holds four parts named for them and its
  other parts go. The hero window's tab shows them at the heads of the columns.
- **R7.** The words follow, as they do for the Ranger: nothing says paths or ranks for a Tinker, and
  nodes are named by their display names. The help's line reads true for two classes of four ("A
  Ranger or a Tinker has four abilities…", within its five lines of 100 characters). The showcase's
  `tinker_actions` moment shows the four abilities with every node taken; the whole pass stays under
  228 s (it is 225.4 s on `dev`; the lane says what it takes).
- **R8.** The wiki is true: `docs/wiki/heroes.html` gives the Tinker its four abilities and 20 augments
  in a table, and the paragraph about who still has paths names six classes.

## Interfaces

None new.

## Acceptance

In `tests/acceptance/test_136_the_tinker_moves_over.gd`, written before the code and seen to fail. A
test file that is only about the Tinker's old paths, abilities or machines is replaced by it: its
checks that are not about those move into it unchanged, and the pull request lists each moved and each
dropped assert with the check that survives a dropped one.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_four_abilities_and_their_augments` | Each row of both tables, read from the data; the data check passes |
| R2 | `test_r2_every_node_has_its_words` | 24 names and descriptions, none empty, none longer than the card holds |
| R3 | `test_r3_the_old_tinker_is_gone` | None of the old ids is an ability; the Tinker has no talent tree; none of its summons can be made; no file names one |
| R4 | `test_r4_a_tinker_plays` | Level 1 loadout; the spender at level 24 leaves 23 nodes and no point; 30 minutes with all 23, each ability used five times or more, with `EFFECT_LANDED` from its repeats; an old save is refused |
| R5 | `test_r5_each_ability_is_seen` | For each of the four used in a `Main`: a visual of its own kind started, a move played, a mark or burst for its later landings that is that ability's; no `FxRing` but spec 128's `LaterRing` is started by a Tinker's ability |
| R6 | `test_r6_four_pictures` | `UiIcon` has a picture for each of the four and none for the old ones; the tab's heads show them; the sheet stands where it stood in `UiIcon.SHEETS` |
| R7 | `test_r7_the_words_say_nodes_not_paths` | The journal line, the goal, the frame tip and the title for a Tinker; the help's line; the showcase moment runs, the Tinker stands in and the Mage is back after |
| R8 | none | Zak reads the page |

For Zak's playtest: the lane shoots `tinker_actions` as a sequence and the Tinker's Talents tab at both
rooms, looks, and says what it saw for each ability: does it read as its own thing, are the bursts
square, does an augment read as "more".

## Out of scope

- The Deepglow visuals of its abilities; the drone of spec 134 doing anything in a fight.
- Balance beyond "a fight ends and no ability starves": the numbers are a first guess.
- Any other class. Removing `SummonDef`, `BattleSummons` or summon sprites: the Witch Doctor still
  summons. Removing paths, ranks or `TalentTreeDef`.

## Paths

- `data/heroes/tinker.tres`, `data/talents/tinker.tres` (removed), `data/abilities/` (the Tinker's
  removed, four added), the Tinker's summons under `data/` (removed)
- `assets/sprites/ui/pictures_tinker.px`, `.png`, `.json`; the Tinker's summon sprites (removed);
  `docs/wiki/sprites/` copies
- `game/ui/ui_icon.gd`, `game/ui/picture_specimen.gd`
- `game/effects/spell_effects.gd`, `game/effects/ability_effects.gd`
- `game/effects/tinker_effects.gd`, and its `.uid` (the Tinker's drawing, moved out of `spell_effects.gd`
  to keep that file under its line cap)
- `game/ui/windows/path_colours.gd`, `game/ui/windows/help_panel.gd`, `game/hud/journal.gd`
- `game/dev/showcase.gd`, `game/dev/showcase_class_moments.gd`
- `tests/colony_test.gd`, `tests/acceptance/test_136_the_tinker_moves_over.gd`, and its `.uid`
- A test file that is only about the Tinker's old content (replaced, as Acceptance says)
- Tests that name a Tinker ability or machine, or count every class's paths, every ability or every
  summon, may follow, `test_118_the_bard` (its Marching Song borrows `gun_turret`) and `test_129` (the
  help's line) among them; the lane lists each and what it changed, and a check that held for seven
  classes must still hold for the six
- `docs/wiki/heroes.html`, `docs/wiki/gallery.html`, `docs/wiki/monsters.html`, `docs/architecture.md`

## Open questions

None.

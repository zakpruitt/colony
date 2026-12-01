# 138 — The Bard moves over: four abilities, a tree each

- **Status:** landed (provisional)
- **Milestone:** M10
- **Depends on:** 136
- **Pull request:** [#138](https://github.com/zakpruitt/colony/pull/138)

## Intent

The Bard is the next class to live by the new design, after the Ranger and the Tinker (specs 129 and
136, whose pattern this follows). Its three paths and their songs go; in their place are the four
abilities of the ability sheet (Ballad, Crescendo, Earworm, Bassline), each with five augments that
make it visibly do more. On the sheet all four strike an enemy with sound; the Bard stays the party's
support through its augments, which haste, strengthen, mend and shield the party as the song plays.

## Requirements

- **R1.** `data/heroes/bard.tres` lists `ballad`, `crescendo`, `earworm`, `bassline`, and the four exist
  under `data/abilities/` with the effects and augments of the tables below (`crescendo` is a new
  ability under an id the old Bard used). Its role and its other numbers do not change. Numbers are
  tunable data; the shapes (what lands, when, on whom) are the requirement. A bare number is a
  multiple of the Bard's damage; "hp" is of its healing power (`FIGHTER_HEALING`); "floor" is
  `GROUND`; "target" is `TARGET`.

  | Ability | Aims at | Cooldown, wind-up | Does |
  |---|---|---|---|
  | Ballad | nearest enemy, anywhere | 6 s, 0.5 s | 1.5 to the target, twice 0.4 s apart, from 0.5 s |
  | Crescendo | nearest enemy, anywhere | 9 s, 0.6 s | to the target 0.8 at 0.3 s, 1.5 at 0.7 s and 3.5 at 1.1 s |
  | Earworm | furthest enemy, anywhere | 8 s, 0.4 s | 0.6 to the target, three times 0.4 s apart, from 0.5 s; the target weakened 4 s, 0.8 |
  | Bassline | nearest enemy, anywhere | 11 s, 0.6 s | around the target radius 1.5: 3.0 at 0.5 s |

  | Ability | Augment (id) | Needs | Adds |
  |---|---|---|---|
  | Ballad | Third Verse (`third_verse`) | | 1.5 to the target at 1.3 s |
  | | Marching Beat (`marching_beat`) | | every ally hasted 4 s, 0.85 |
  | | Soothing Verse (`soothing_verse`) | | every ally mending 4 s, 0.2 hp a second |
  | | Encore (`encore`) | Third Verse | 1.0 to the target, three times 0.3 s apart, from 1.8 s |
  | | Rousing Chorus (`rousing_chorus`) | Marching Beat | every ally mighty 4 s, 1.15 |
  | Crescendo | Fortissimo (`fortissimo`) | | 4.0 to the target at 1.5 s |
  | | Resonance (`resonance`) | | around the target radius 1.5: 1.5 at 1.1 s |
  | | Deafen (`deafen`) | | the target stunned 1 s, at 1.1 s |
  | | Standing Ovation (`standing_ovation`) | Fortissimo | every ally mighty 4 s, 1.2, at 1.5 s |
  | | Echo (`echo`) | Resonance | around the target radius 2: 1.0 at 1.6 s |
  | Earworm | Stuck in the Head (`stuck_in_the_head`) | | 0.6 to the target, three times 0.4 s apart, from 1.7 s |
  | | Catchy (`catchy`) | | around the target radius 1.5: weakened 4 s, 0.8 |
  | | Off Beat (`off_beat`) | | the target slowed 4 s, 1.4 |
  | | Singalong (`singalong`) | Catchy | around the target radius 1.5: 0.6, three times 0.4 s apart, from 0.5 s |
  | | Dizzy (`dizzy`) | Off Beat | the target stunned 1 s, at 1.7 s |
  | Bassline | The Drop (`the_drop`) | | around the target radius 1.5: stunned 1 s, at 0.5 s |
  | | Sub Bass (`sub_bass`) | | widens 1.0 |
  | | Groove (`groove`) | | every ally hasted 4 s, 0.85, at 0.5 s |
  | | Reverb (`reverb`) | Sub Bass | floor radius 2: 1.2 at 1.1 s |
  | | Feel the Beat (`feel_the_beat`) | Groove | every ally shielded 4 s, 0.5 hp, at 0.5 s |

  If the data cannot say one of these shapes, the lane stops and says which.
- **R2.** Each ability and augment has a name and a one-line description in plain words that says what
  the player will see.
- **R3.** The Bard's old content is gone: `data/talents/bard.tres` and its abilities under
  `data/abilities/`. No file under `sim/`, `game/`, `tools/` or `data/` names one of those ids
  (`crescendo`, which lives on as a new ability, apart).
- **R4.** A recruited Bard plays: at level 1 it fights with Ballad; `--spend-talents` fills its 23 nodes
  by level 24; over 30 minutes with every node each of the four is used at least five times; a party
  with a level-14 Bard holding the 13 nodes the spender takes wins the fight the old paths were held
  to at least 3 times of 5, and the party without one never; a save holding a Bard with old talents
  is refused and the game starts new. If the numbers of R1 do not do this, the lane stops and says
  what they do; it does not tune them.
- **R5.** On screen each ability shows something of its own from what exists (`SpellEffects.KINDS` or
  `AbilityEffects`), in the Bard's pink: arcs of sound flying to the target, three widening waves each
  bigger than the last, a wavering staff of notes from the Bard to the target with notes circling its
  head, a row of bars racing along the floor to the target. An augment that helps the party shows on
  the party (the marks statuses already have will do). Later landings draw as spec 128 draws them,
  the last one of a fight too, and the hero's body acts a move from `AbilityDef.MOVES`. The drawing is
  in a class of its own, as `TinkerEffects` is, and decides nothing from the live battle. The Deepglow
  visuals of the ability sheet are a later lane.
- **R6.** The four abilities have pictures: `pictures_bard` holds four parts named for them and its
  other parts go. The hero window's tab shows them at the heads of the columns.
- **R7.** The words follow, as they do for the Ranger and the Tinker: nothing says paths or ranks for a
  Bard, and nodes are named by their display names. The help's line reads true for every class of
  four without naming each (within its five lines of 100 characters). The showcase's `bard_actions`
  moment shows the four abilities with every node taken; the whole pass stays under 228 s (the lane
  says what it takes).
- **R8.** The wiki is true: `docs/wiki/heroes.html` gives the Bard its four abilities and 20 augments in
  a table, and the paragraph about who still has paths is true for the classes left.

## Interfaces

None new.

## Acceptance

In `tests/acceptance/test_138_the_bard_moves_over.gd`, written before the code and seen to fail. A test
file that is only about the Bard's old paths or abilities is replaced by it: its checks that are not
about those move into it unchanged, and the pull request lists each moved and each dropped assert with
the check that survives a dropped one, in a situation at least as hard.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_four_abilities_and_their_augments` | Each row of both tables, read from the data, the scale of each too; the class's role and numbers as on `dev`; the data check passes |
| R2 | `test_r2_every_node_has_its_words` | 24 names and descriptions, none empty, none longer than the card holds |
| R3 | `test_r3_the_old_bard_is_gone` | None of the old ids but `crescendo` is an ability, and `crescendo` is the new one; no talent tree, no path colours; no file names an old id |
| R4 | `test_r4_a_bard_plays` | Level 1 loadout; the spender at level 24 leaves 23 nodes and no point; 30 minutes with all 23, each ability used five times or more; each repeating effect's own landings counted by its index; the wins of R4; an old save is refused |
| R5 | `test_r5_each_ability_is_seen` | For each of the four used in a `Main`: a visual of its own kind started, a move played, a mark or burst for its later landings; an augment's haste shows its mark on an ally |
| R5 | `test_r5_a_last_landing_still_draws` | A later landing that ends the fight is drawn |
| R6 | `test_r6_four_pictures` | `UiIcon` has a picture for each of the four and none for the old ones; the tab's heads show them; the sheet stands where it stood in `UiIcon.SHEETS` |
| R7 | `test_r7_the_words_say_nodes_not_paths` | The journal line, the goal, the frame tip and the title for a Bard; the help's line; the showcase moment runs, the Bard stands in and the hero it stood in for is back after |
| R8 | none | Zak reads the page |

For Zak's playtest: the lane shoots `bard_actions` as a sequence and the Bard's Talents tab at both
rooms, looks, and says what it saw for each ability: does it read as its own thing, does an augment
read as "more", can the party's buffs be seen.

## Out of scope

- The Deepglow visuals of its abilities.
- Balance beyond R4: the numbers are a first guess. The Bard's role, health, damage and healing power.
- Any other class. Removing paths, ranks or `TalentTreeDef`.

## Paths

- `data/heroes/bard.tres`, `data/talents/bard.tres` (removed), `data/abilities/` (the Bard's removed,
  four added)
- `assets/sprites/ui/pictures_bard.px`, `.png`, `.json`; `docs/wiki/sprites/` copies
- `game/ui/ui_icon.gd`, `game/ui/picture_specimen.gd`
- `game/effects/spell_effects.gd`, `game/effects/ability_effects.gd`, `game/effects/bard_effects.gd`,
  and its `.uid`
- `game/effects/later_layout.gd`, and its `.uid` (one helper that says which effect a later landing
  is, from the nodes a hero held as the fight began; `BardEffects` and `TinkerEffects` both use it),
  `game/effects/tinker_effects.gd`, `tests/acceptance/test_136_the_tinker_moves_over.gd`
- `game/ui/windows/path_colours.gd`, `game/ui/windows/help_panel.gd`, `game/hud/journal.gd`
- `game/dev/showcase.gd`, `game/dev/showcase_class_moments.gd`
- `tests/colony_test.gd`, `tests/acceptance/test_138_the_bard_moves_over.gd`, and its `.uid`
- `tests/acceptance/test_118_the_bard.gd`, `tests/acceptance/test_118_every_ability_is_seen.gd`
  (replaced, as Acceptance says)
- Tests that name a Bard ability, or count every class's paths or every ability, may follow,
  `test_129` and `test_136` (the help's line) among them; the lane lists each and what it changed, and
  a check that held for the classes with paths must still hold for those left
- `docs/wiki/heroes.html`, `docs/wiki/gallery.html`, `docs/architecture.md`

Spec 137 (the Witch Doctor) is stopped on a question, with a branch of its own that touches the shared
files here (`help_panel.gd`, the showcase, `colony_test.gd`); it rebases onto this one when it resumes.

## Open questions

None.

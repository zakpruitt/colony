# 139 — The starters move over: four abilities, a tree each

- **Status:** landed (provisional)
- **Milestone:** M10
- **Depends on:** 137, 138
- **Pull request:** [#140](https://github.com/zakpruitt/colony/pull/140)

## Intent

The Knight, the Rogue, the Mage and the Cleric are the last classes with three skill paths. They move
together, because the shared tests treat the four of them as "the classes with paths" and no one of
them can go alone. After this every hero in the game has the four abilities of the ability sheet, each
with five augments, and a new game starts with a party that already has an ability each. Nothing in
the game has a path any more; the code that only served paths is left unreachable for the next spec
(140) to delete. The Cleric stays the party's healer, one way to win among others.

This is a large lane. It follows specs 129, 136, 137 and 138 for everything they settled.

## Requirements

- **R1.** Each of `data/heroes/knight.tres`, `rogue.tres`, `mage.tres` and `cleric.tres` lists its four
  abilities, first to last as in the tables below, and the 16 exist under `data/abilities/` with the
  effects and augments of the tables (`fan_of_knives` and `shadowstep` are new abilities under ids
  the old Rogue used). Roles and the classes' other numbers do not change. Numbers are tunable data;
  the shapes (what lands, when, on whom) are the requirement. A bare number is a multiple of the
  hero's damage; "hp" is of its healing power (`FIGHTER_HEALING`), and a Cleric's damage in hp is
  `damage_from_healing`; "mh" is a share of the receiver's maximum health
  (`RECEIVER_MAX_HEALTH`); a burning or bleeding number is a multiple of the hero's damage a second
  (`FIGHTER_DAMAGE`); "floor" is `GROUND`; "target" is `TARGET`; "around the target" is
  `AROUND_TARGET`; "enemies within" is `ENEMIES` with that radius; "every ally" and "every enemy" are
  `ALLIES` and `ENEMIES` with radius 0. "Melee" is a reach of 1.5 tiles, not anywhere.

  **Knight**

  | Ability (id), move | Aims at | Cooldown, wind-up | Does |
  |---|---|---|---|
  | Cinder Cleave (`cinder_cleave`), heavy_swing | nearest enemy, melee | 6 s, 0.4 s | around the target radius 1.5: 2.0; the target burning 3 s, 0.5 |
  | Skyfall (`skyfall`), leap | nearest enemy, anywhere | 10 s, 0.5 s | around the target radius 1.5: 3.0; the target stunned 1 s |
  | Ember Guard (`ember_guard`), brace | itself | 12 s, 0.3 s | itself shielded 5 s, 0.2 mh; itself taunting 5 s; enemies within 2: 1.0 |
  | Whirl of Coals (`whirl_of_coals`), spin | nearest enemy, melee | 9 s, 0.4 s | enemies within 2: 0.8, three times 0.3 s apart, from 0 s; enemies within 2: 2.5 at 1.0 s |

  | Ability | Augment (id) | Needs | Adds |
  |---|---|---|---|
  | Cinder Cleave | Wide Arc (`wide_arc`) | | widens 0.5 |
  | | Searing Edge (`searing_edge`) | | around the target radius 1.5: burning 4 s, 0.5 |
  | | Backswing (`backswing`) | | around the target radius 1.5: 1.5 at 0.5 s |
  | | Third Cut (`third_cut`) | Backswing | around the target radius 1.5: 2.0 at 1.0 s |
  | | Scorched Floor (`scorched_floor`) | Searing Edge | floor radius 1.5: 0.8, three times 1 s apart, from 1.0 s |
  | Skyfall | Crater (`crater`) | | widens 0.5 |
  | | Flame Columns (`flame_columns`) | | floor radius 2.5: 1.2, twice 0.4 s apart, from 0.4 s |
  | | Heavy Landing (`heavy_landing`) | | around the target radius 1.5: slowed 4 s, 1.4 |
  | | Afterburn (`afterburn`) | Flame Columns | around the target radius 1.5: burning 4 s, 0.5 |
  | | Shockwave (`shockwave`) | Heavy Landing | around the target radius 2.5: pushed 1.5 tiles |
  | Ember Guard | Banked Coals (`banked_coals`) | | itself mending 5 s, 0.03 mh a second |
  | | Bash Back (`bash_back`) | | enemies within 2: pushed 1.5 tiles |
  | | Kindle (`kindle`) | | enemies within 2: burning 4 s, 0.5 |
  | | Stagger (`stagger`) | Bash Back | enemies within 2: weakened 4 s, 0.8 |
  | | Shared Wall (`shared_wall`) | Banked Coals | every ally shielded 4 s, 0.1 mh |
  | Whirl of Coals | Second Wind (`second_wind`) | | enemies within 2: 0.8, three times 0.3 s apart, from 1.3 s |
  | | Wave (`wave`) | | enemies within 3.5: 1.5 at 1.0 s |
  | | Bloodheat (`bloodheat`) | | itself mending 4 s, 0.02 mh a second |
  | | Ring of Fire (`ring_of_fire`) | Wave | enemies within 3.5: burning 4 s, 0.5, at 1.0 s |
  | | Last Ember (`last_ember`) | Second Wind | enemies within 2: 3.0 at 2.2 s |

  **Rogue**

  | Ability (id), move | Aims at | Cooldown, wind-up | Does |
  |---|---|---|---|
  | Crossed Fangs (`crossed_fangs`), dash | nearest enemy, melee | 5 s, 0.2 s | 1.5 to the target, twice 0.2 s apart, from 0 s; the target bleeding 3 s, 0.5 |
  | Fan of Knives (`fan_of_knives`), throw | nearest enemy, anywhere | 8 s, 0.3 s | around the target radius 2: 1.5 |
  | Shadowstep (`shadowstep`), dash | weakest enemy, anywhere | 10 s, 0.3 s | itself untouchable 1.5 s; 4.0 to the target at 0.5 s |
  | Red Thread (`red_thread`), throw | nearest enemy, anywhere | 9 s, 0.3 s | the target bleeding 3 s, 1.0; 3.5 to the target at 1.5 s |

  | Ability | Augment (id) | Needs | Adds |
  |---|---|---|---|
  | Crossed Fangs | Third Fang (`third_fang`) | | 2.0 to the target at 0.6 s |
  | | Deep Cuts (`deep_cuts`) | | the target bleeding 5 s, 0.8 |
  | | Opening (`opening`) | | the target marked 4 s, 1.2 |
  | | Flurry (`flurry`) | Third Fang | 1.0 to the target, four times 0.15 s apart, from 0.9 s |
  | | Exposed (`exposed`) | Opening | the target weakened 4 s, 0.8 |
  | Fan of Knives | More Knives (`more_knives`) | | around the target radius 2: 1.0 at 0.4 s |
  | | Barbed Tips (`barbed_tips`) | | around the target radius 2: bleeding 4 s, 0.5 |
  | | Pinning (`pinning`) | | around the target radius 2: slowed 4 s, 1.4 |
  | | Knives in the Floor (`knives_in_the_floor`) | More Knives | floor radius 2: 0.6, three times 1 s apart, from 1.0 s |
  | | Hamstring (`hamstring`) | Pinning | around the target radius 2: stunned 1 s |
  | Shadowstep | Slip Away (`slip_away`) | | itself nimble 4 s, 0.5 |
  | | Throat Cut (`throat_cut`) | | the target bleeding 4 s, 1.0, at 0.5 s |
  | | Cull (`cull`) | | 2.0 to the target at 0.5 s, three times as much below 0.3 of its health |
  | | Twist the Knife (`twist_the_knife`) | Throat Cut | 2.5 to the target at 1.0 s |
  | | Smoke Bomb (`smoke_bomb`) | Slip Away | around the target radius 2: weakened 4 s, 0.8, at 0.5 s |
  | Red Thread | Longer Thread (`longer_thread`) | | the target bleeding 3 s, 1.0, at 1.5 s |
  | | Barbed (`barbed`) | | 1.0 to the target, three times 0.5 s apart, from 0.3 s |
  | | Snare (`snare`) | | the target slowed 3 s, 1.5 |
  | | Rip (`rip`) | Barbed | 3.0 to the target at 1.8 s, ignoring armor |
  | | Tangle (`tangle`) | Snare | around the target radius 1.5: slowed 3 s, 1.5 |

  **Mage**

  | Ability (id), move | Aims at | Cooldown, wind-up | Does |
  |---|---|---|---|
  | Star Lance (`star_lance`), cast | nearest enemy, anywhere | 6 s, 0.6 s | 2.0 to the target |
  | Comet Fall (`comet_fall`), channel | nearest enemy, anywhere | 11 s, 0.8 s | around the target radius 2.5: 2.0 at 0.6 s |
  | Orbit Darts (`orbit_darts`), cast | weakest enemy, anywhere | 8 s, 0.4 s | 0.6 to the target, five times 0.2 s apart, from 0.4 s |
  | Eventide Rift (`eventide_rift`), channel | nearest enemy, anywhere | 14 s, 0.8 s | around the target radius 2: slowed 2 s, 1.5; around the target radius 2: 4.0 at 1.0 s |

  | Ability | Augment (id) | Needs | Adds |
  |---|---|---|---|
  | Star Lance | Piercing Light (`piercing_light`) | | around the target radius 1.5: 1.0 |
  | | Lingering Glare (`lingering_glare`) | | the target burning 4 s, 0.3 |
  | | Twin Lance (`twin_lance`) | | 1.5 to the target at 0.5 s |
  | | Third Star (`third_star`) | Twin Lance | 2.0 to the target at 1.0 s |
  | | Blinding (`blinding`) | Lingering Glare | the target weakened 4 s, 0.8 |
  | Comet Fall | Bigger Comets (`bigger_comets`) | | widens 1.0 |
  | | Craters (`craters`) | | floor radius 2.5: 0.5, three times 1 s apart, from 1.6 s |
  | | Impact (`impact`) | | around the target radius 2.5: stunned 1 s, at 0.6 s |
  | | Fourth Comet (`fourth_comet`) | Bigger Comets | around the target radius 2.5: 1.5 at 1.2 s |
  | | Smoulder (`smoulder`) | Craters | floor radius 2.5: 1.5 at 4.6 s |
  | Orbit Darts | Seven Stars (`seven_stars`) | | 0.6 to the target, twice 0.2 s apart, from 1.4 s |
  | | Scatter (`scatter`) | | around the target radius 1.5: 0.4, five times 0.2 s apart, from 0.4 s |
  | | Guiding Star (`guiding_star`) | | the target marked 4 s, 1.2 |
  | | Supernova (`supernova`) | Seven Stars | around the target radius 1.5: 2.0 at 2.0 s |
  | | Star Ward (`star_ward`) | Guiding Star | itself shielded 4 s, 0.2 mh |
  | Eventide Rift | Wider Rift (`wider_rift`) | | widens 1.0 |
  | | Drawn In (`drawn_in`) | | around the target radius 2: stunned 1 s |
  | | Star Dust (`star_dust`) | | floor radius 2: 0.5, three times 1 s apart, from 2.0 s |
  | | Collapse (`collapse`) | Drawn In | around the target radius 2: 2.5 at 1.5 s |
  | | Afterglow (`afterglow`) | Star Dust | every ally mighty 4 s, 1.15, at 1.0 s |

  **Cleric**

  | Ability (id), move | Aims at | Cooldown, wind-up | Does |
  |---|---|---|---|
  | Judgment (`judgment`), cast | nearest enemy, anywhere | 7 s, 0.5 s | 1.0 hp of damage to the target |
  | Mend (`mend`), prayer | weakest ally, anywhere, when an ally is below 0.7 of its health | 6 s, 0.4 s | the target healed 1.5 hp |
  | Consecrate (`consecrate`), channel | nearest enemy, anywhere | 10 s, 0.6 s | floor radius 2: 0.3 hp of damage, four times 1 s apart, from 0.5 s |
  | Sunburst (`sunburst`), channel | itself | 14 s, 0.8 s | every enemy 1.0 hp of damage at 0.5 s; every ally healed 0.5 hp at 0.5 s |

  | Ability | Augment (id) | Needs | Adds |
  |---|---|---|---|
  | Judgment | Halo (`halo`) | | every ally mending 3 s, 0.1 hp a second |
  | | Wider Light (`wider_light`) | | around the target radius 1.5: 0.5 hp of damage |
  | | Verdict (`verdict`) | | the target weakened 4 s, 0.8 |
  | | Second Column (`second_column`) | Wider Light | around the target radius 1.5: 0.8 hp of damage at 0.8 s |
  | | Sentence (`sentence`) | Verdict | the target marked 4 s, 1.2 |
  | Mend | Second Ring (`second_ring`) | | the target healed 0.8 hp at 0.8 s |
  | | Lasting Mend (`lasting_mend`) | | the target mending 4 s, 0.2 hp a second |
  | | Ward (`ward`) | | the target shielded 4 s, 0.8 hp |
  | | Overflow (`overflow`) | Second Ring | every ally healed 0.4 hp at 0.8 s |
  | | Stand Firm (`stand_firm`) | Ward | the target mighty 4 s, 1.15 |
  | Consecrate | Wider Ground (`wider_ground`) | | widens 1.0 |
  | | Longer Rite (`longer_rite`) | | floor radius 2: 0.3 hp of damage, three times 1 s apart, from 4.5 s |
  | | Blessed Floor (`blessed_floor`) | | every ally mending 4 s, 0.1 hp a second |
  | | Pyre (`pyre`) | Longer Rite | floor radius 2: 1.0 hp of damage at 7.5 s |
  | | Sanctified (`sanctified`) | Blessed Floor | every ally shielded 4 s, 0.4 hp |
  | Sunburst | Blinding Rays (`blinding_rays`) | | every enemy weakened 4 s, 0.8, at 0.5 s |
  | | Warm Light (`warm_light`) | | every ally mending 4 s, 0.15 hp a second |
  | | Second Dawn (`second_dawn`) | | every enemy 0.8 hp of damage at 1.5 s |
  | | High Noon (`high_noon`) | Second Dawn | every enemy stunned 1 s, at 1.5 s |
  | | Rise (`rise`) | Warm Light | every ally shielded 4 s, 0.5 hp |

  If the data cannot say one of these shapes, the lane uses the nearest shape it can say, and lists
  each such change with why; it stops only if an ability would lose what makes it itself.
- **R2.** Each of the 16 abilities and 80 augments has a name and a one-line description in plain words
  that says what the player will see.
- **R3.** The old content is gone: `data/talents/` holds no tree, and the starters' 60 old abilities are
  gone from `data/abilities/` (`fan_of_knives` and `shadowstep` live on as the new ones), so it holds
  the 32 abilities of the eight classes and no other. No file under `sim/`, `game/`, `tools/` or `data/`
  names an old id as an ability. An old id that is also something else stays where it is that:
  `prayer` the move, `challenge` the guardian order, `overload` and `plague` the augments of the
  Tinker and the Witch Doctor.
- **R4.** The game plays with them.
  - A new game's four heroes each fight with their first ability at level 1; the Cleric still heals
    the hurt with its strikes. `--spend-talents` fills each one's 23 nodes by level 24.
  - Over 30 minutes with every node, each of the 16 is used at least five times.
  - The hard fight the paths were held to (`ColonyTest.PATH_FIGHT`) keeps its meaning: the four
    starters at `PATH_PARTY_LEVEL` with no node taken never win it in 5 seeds; with any one starter
    holding the 13 nodes the spender takes, the party wins at least 3 of 5, for each of the four; and
    each of the four classes that moved before still passes its own R4 unchanged (wins with it, never
    without). To get there the lane may change `PATH_FIGHT_LEVEL`, and the multipliers, seconds and
    cooldowns of R1 (each to between half and twice what R1 says); it says what it chose and what
    each step won.
  - Every test or tool that measures how far a party gets in a time (stages reached, a boss beaten, a
    capstone in fair time) passes with its numbers unchanged. If one cannot, by tuning within the
    bounds above, the lane stops and says which and what it measured. Three rulings of the lead
    (2026-12-01, each told to Zak): every ability is ready as a fight starts, as R1's tables imply,
    and `test_036`'s limit for a new game's first upgrade may rise from 90 s to 95 s for it; the
    time to a path's capstone, which no class has now, becomes the level a hero has reached at 25
    and at 50 minutes, held to no less than `dev` reaches on the same seeds; and "fewer wipes before
    the Slime King with nodes than without" becomes "no more", since a new party no longer wipes
    there at all.
  - A save holding a starter with old talents is refused and the game starts new, as for the classes
    before (Zak, 2026-11-30: no save migration).
- **R5.** On screen each of the 16 shows something from what exists: a `SpellEffects.KINDS` row of a
  kind already drawn (an old spell's kind may be kept under the new ability it suits: a thrown fan, a
  smoke step, a falling rock, a column of light, a healing glow), or what `AbilityEffects` draws for
  its effects; later landings draw as spec 128 draws them, and the hero's body acts the move of R1.
  No ability is used with nothing drawn. No new drawing class is asked for: the Deepglow visuals of
  the ability sheet are a later lane, and a kind no ability uses any more may stay until then.
- **R6.** The 16 abilities have pictures: `pictures_knight`, `pictures_rogue`, `pictures_mage` and
  `pictures_cleric` each hold four parts named for their class's abilities and their other parts go
  (an old part that shows the same thing may be kept under the new name). The hero window's tab shows
  them at the heads of the columns.
- **R7.** Nothing a player reads says paths, tiers or path ranks: the hero window, the journal, the
  goals, the frame's tips, the roster's cards and the help (whose line about paths is replaced by one
  true of every hero, within its five lines of 100 characters). The showcase shows no path: a moment
  that showed a path tree, a rank or a path's glow shows the same thing for four abilities or goes,
  and its status samples use abilities that exist; the whole pass stays under 228 s (the lane says
  what it takes and which moments went).
- **R8.** The wiki is true: `docs/wiki/heroes.html` gives each starter its four abilities and 20 augments
  in a table and says nothing of paths or ranks as things the game has; the other pages follow.

## Interfaces

None new. `Content.talent_tree()`, `TalentTreeDef`, `PathRanks`, `PathTraining`, `SimEvent.PATH_RANKED`,
the `"paths"` field of a save and the path views stay as they are, unreachable, for spec 140.

## Acceptance

In `tests/acceptance/test_139_the_starters_move_over.gd` (and a second file or a test base if it
would pass 985 lines), written before the code and seen to fail.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_knight`, `test_r1_rogue`, `test_r1_mage`, `test_r1_cleric` | Each row of both of the class's tables, read from the data, the scale of each too; the class's role and numbers as on `dev`; the data check passes |
| R2 | `test_r2_every_node_has_its_words` | 96 names and descriptions, none empty, none longer than the card holds, names unique within a class |
| R3 | `test_r3_the_paths_are_gone` | No class has a talent tree; the abilities are exactly the 32; no file names an old id but as R3 allows |
| R4 | `test_r4_a_new_party_plays` | Level 1 loadouts; a hurt ally is healed by the Cleric's strike; the spender at level 24 leaves each 23 nodes and no point; 30 minutes with every node, each of the 16 used five times or more; each repeating effect's own landings counted by its index |
| R4 | `test_r4_worth_having_knight`, `…_rogue`, `…_mage`, `…_cleric`, `test_r4_the_bare_party_loses` | The wins of R4, counting only fights the heroes won; the 13 nodes are what `TalentSpender` takes at level 14 |
| R4 | `test_r4_an_old_save_is_refused` | A save with a starter's old talents starts a new game |
| R5 | `test_r5_each_ability_is_seen` | For each of the 16 used in a `Main`: something drawn as it lands, a move played, a mark or burst for its later landings |
| R6 | `test_r6_sixteen_pictures` | `UiIcon` has a picture for each of the 16 and none for an old id; the tab's heads show them; each sheet stands where it stood in `UiIcon.SHEETS` |
| R7 | `test_r7_no_words_of_paths` | The journal lines, the goal, the frame tip, the roster card and the window title for each starter; the help's line; the showcase's moments run and none names a path |
| R8 | none | Zak reads the page |

The tests of the path system lose their subject (`test_051`, `test_055`, `test_064`,
`test_109_three_paths_of_five`, `test_109_every_ability_is_seen`, `test_110`, `test_111`,
`tests/unit/test_hud_talents.gd`, the path helpers of the test bases, the Python tests
`test_051_sim_talents.py` and `test_110_capstone_in_fair_time.py`). For each such file the pull request
says, test by test, one of: dropped because it is about paths, tiers or ranks and nothing else;
kept, now about four abilities (and where); or already shown by a named test of specs 124 to 138. A
check that is not about paths (a window that opens, a point that is spent, a save that round-trips,
a capstone reached in fair time, a talent point goal) is kept, in a situation at least as hard. A
test that only used a starter's ability as its example (`test_050`, `test_056`, `test_057`,
`test_063`, `test_076`, `test_115`, `test_124`, the unit tests) keeps every assert, with an ability
that exists or one built in the test.

For Zak's playtest: the lane shoots a new game's first fight, a fight at level 14 with nodes spent,
and each starter's Talents tab at both rooms, looks, and says what it saw for each of the 16: is it
drawn at all, can it be told from the hero's ordinary strike.

## Out of scope

- The Deepglow visuals of the abilities; a drawing class per starter.
- Deleting the path system's code, the `"paths"` field of a save or a save version step (spec 140).
- How a healer chooses between healing and acting. Balance beyond R4: the numbers are a first guess.
- The starters' roles, health, damage and healing power. The four classes that moved before, but for
  `PATH_FIGHT_LEVEL`.

## Paths

- `data/heroes/knight.tres`, `rogue.tres`, `mage.tres`, `cleric.tres`; `data/talents/` (removed);
  `data/abilities/` (the starters' removed, 16 added)
- `assets/sprites/ui/pictures_knight`, `pictures_rogue`, `pictures_mage`, `pictures_cleric` (`.px`,
  `.png`, `.json`); `docs/wiki/sprites/` copies
- `game/ui/ui_icon.gd`, `game/ui/picture_specimen.gd`
- `game/effects/spell_effects.gd`, `game/effects/ability_effects.gd`
- `game/ui/windows/` (only to make a word true or to take a starter's row out of a table; a path view
  is not deleted here), `game/hud/journal.gd`
- `game/dev/showcase.gd`, `game/dev/showcase_moments.gd`, `game/dev/showcase_class_moments.gd`
- `tools/godot/talent_spender.gd`, `tools/godot/run_sim.gd` (only if a starter's path is named there),
  `tools/tests/` (the Python tests named above and any that names a starter's path or old ability)
- `tests/` (any file, as Acceptance says; each changed file listed in the pull request with what
  changed), new `.uid` files
- `docs/wiki/`, `docs/architecture.md`, `docs/standards.md`
- Nothing under `sim/` but a comment made untrue. If the sim must change for R4, the lane stops and
  says why.

## Open questions

None.

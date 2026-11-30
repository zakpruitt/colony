# 126 — A hero with four abilities

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 124, 125
- **Pull request:** [#127](https://github.com/zakpruitt/colony/pull/127)

## Intent

Spec 124 gave a class a place to list four abilities and the rules of their trees; nothing reads them.
This spec makes a hero of such a class live by them: it fights with its first ability from level 1,
earns a point a level, spends it on a node, and is paid in paragon points once all 23 are taken. A class
that lists no abilities (all eight, today) keeps its three paths exactly as they are. So the classes
can move over one lane at a time, each deleting its own old paths and abilities, and the old system is
removed when the last has gone.

## Requirements

- **R1.** Nothing the game does changes, because no class in `data/` lists abilities:
  `python tools/dev.py sim --seed=7 --minutes=10 --spend-talents` prints the summary it prints on `dev`
  before the lane (both quoted in the pull request).

For a hero whose class lists abilities ("a four-ability hero"):

- **R2.** It fights with `AbilityTree.loadout` of its class and its nodes: at level 1 with nothing taken,
  its class's first ability. The loadout is worked out when its nodes change, not for every fight.
- **R3.** Its unspent points are `AbilityTree.points_at(level)` less the nodes it has taken. It may take
  a node when it has a point and the node is in `AbilityTree.open`. `Simulation.take_talent(hero_id,
  node_id)` takes it at the next step with `TALENT_TAKEN` (`ability_id` the node's id, `amount` the
  points left); a node that is not open, or with no point, changes nothing and sends nothing. It fights
  with the node from its next fight on, as today.
- **R4.** `TALENT_POINT_GAINED` is sent at each level from 2 to 24 and at no other. Its paragon points
  are `AbilityTree.paragon_points_at(level)` less those spent, so the first comes at level 25.
- **R5.** It earns no path XP and no `PATH_RANKED` event, and its three path ranks read 0.
- **R6.** `Simulation.reset_talents` gives back every node for the same price and under the same
  conditions as today; it still fights with its first ability.
- **R7.** It saves and loads: its nodes in the order taken, its paragon points, and `used`. A save in
  which a four-ability hero holds an id that is not a node of its class, an augment whose ability it
  does not hold, an augment whose needed augment it does not hold, or more nodes than its level pays
  for, is refused, as a bad talent is today. The save version stays 12: a save made before a class
  moved over holds that class's old talents and is refused by this rule, which is the "no save is
  carried over" Zak chose.
- **R8.** `tools/dev.py sim --spend-talents` spends a four-ability hero's points too: on each point, the
  first node in `AbilityTree.open`.

## Interfaces

No public method is added to `Hero` (it is at the cap of 20): `talents`, `talent_points`, `can_take`,
`take_talent`, `set_talents`, `reset_talents`, `paragon_points` and `combatant` each answer by
`AbilityTree` when `def().abilities` is not empty, and as today otherwise.

```gdscript
# sim/party/talent_rules.gd
## The talent points a hero of [param class_def] has earned at [param level_number].
static func points_at(class_def: HeroClassDef, level_number: int) -> int
## The paragon points a hero of [param class_def] has earned at [param level_number].
static func paragon_at(class_def: HeroClassDef, level_number: int) -> int
## True if reaching [param level_number] earns a hero of [param class_def] a talent point.
static func level_pays(class_def: HeroClassDef, level_number: int) -> bool
```

`TalentRules.talent_points_at(level)` and `paragon_points_at(level)` stay for their callers under
`game/`; the three above are what `Hero`, `Expedition` and `TalentSave` ask.

## Acceptance

In `tests/acceptance/test_126_a_hero_with_four_abilities.gd`. The test builds a class with four
abilities of five augments each, every one made in the test with `AbilityDef.new()` under an id of its
own (`test_…`), not a duplicate of an ability in `data/`: the class lanes delete those. It puts the class
and the abilities in `Content` with `_put_content` and takes them out in `after_each`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_class_with_paths_is_as_it_was` | A knight of level 10 has 5 points, the open nodes of its paths and no abilities until it takes one; the sim summary is in the pull request |
| R2 | `test_r2_it_fights_with_its_loadout` | Level 1: `combatant().abilities` is the first ability alone; after two nodes, the loadout of those; two `combatant()` calls with no change between return the same ability objects |
| R3 | `test_r3_a_point_buys_an_open_node` | Level 3: two points; an open node is taken at the next step with the event; a closed one and a third are not, with no event |
| R4 | `test_r4_a_point_a_level_then_paragon` | Levelled 1 to 26 through the expedition's own level-up: 23 `TALENT_POINT_GAINED`, at levels 2 to 24; paragon points 0 at 24, 1 at 25, 2 at 26 |
| R5 | `test_r5_no_path_ranks` | After won fights in which it used its abilities: no `PATH_RANKED`, every rank 0, while a knight beside it still ranks |
| R6 | `test_r6_a_reset_gives_every_node_back` | The gold is paid, the nodes are empty, the points are back, the loadout is the first ability; refused in a fight and without the gold |
| R7 | `test_r7_it_saves_and_loads_and_a_bad_save_is_refused` | A round trip keeps nodes in order, paragon and `used`; each of the four bad saves gives a problem naming the hero's talents |
| R8 | `test_r8_the_spender_spends_its_points` | `TalentSpender` on a level 6 four-ability hero leaves no point unspent and five nodes taken |

## Out of scope

- Any class moving over, any file under `data/`.
- The window: a four-ability hero's Talents tab may show nothing useful until the next spec. It must
  not error: opening it for such a hero is in R2's test (`make_main()`, open the hero window, one frame).
- Removing paths, ranks, `TalentTreeDef`, the save's `paths` field or the old upgrade steps: the last
  lane of the round.
- The journal's, goals' and tally's words for nodes.

## Paths

- `sim/party/hero.gd`, `sim/party/talent_rules.gd`
- `sim/simulation.gd`, `sim/talent_save.gd`, `sim/roster_save.gd`
- `sim/expedition/expedition.gd` (the one line that sends `TALENT_POINT_GAINED`; the file is held to 900
  lines), `sim/expedition/path_training.gd`
- `tools/godot/talent_spender.gd`, `tools/godot/run_sim.gd`
- `game/ui/windows/hero_talents_tab.gd` (only what keeps it from erroring for such a hero)
- `tests/acceptance/test_126_a_hero_with_four_abilities.gd`, and its `.uid`
- `tests/unit/test_save_progress.gd`
- `docs/architecture.md`

## Open questions

None.

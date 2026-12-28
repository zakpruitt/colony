# Caps, and where a new job goes

Read this before adding a method or a state to a class named here, or to any file near 650 lines.

gdlint caps a class at 20 public methods (statics apart) and a file at 1000 lines. A script that once grew too
big is held tighter, so there stays room to add to it, and what was moved out of it has one job and at most 12
public methods. The caps are one table, `CAPS` in `tools/devkit/caps.py`: a new cap is a row. The `harness`
step checks them all, so `check --only=harness` tells in seconds, and names a row whose script has moved.

| At its cap | Where a new job goes |
|---|---|
| `World` | Who stands in the world: `World.cast` (`WorldCast`, the Characters node; it holds `StageCast` as `ahead`). The bolts: `World.bolts`. Where the feet are: `World.party_feet` |
| `CharacterSprite` | Its looks, the pose it is drawn in among them: `CharacterSprite.look` (`SpriteLook`). The poses of a class's figure: `HeroPoses`. What lives beside the figure: its class's `HeroCompanion`, which `HeroLife` drives. What it lends a drawer for a frame, itself among it: `CharacterSprite.loans` (`SpriteLoans`). Its sitting and its rig's shift: `CharacterSprite.seat` (`SpriteSeat`). Its sheet's hulls: `SheetHulls` |
| `Simulation`, `Hero`, `Battle` | A command the player gives: the field of `Simulation` for its part (`camp`, `training`, `roster`; `docs/standards.md`) |
| `Expedition` | A question about a chamber: `Expedition.chambers` (`Chambers`). About the work in hand (a quest or a gate): `Expedition.work` (`QuestWork`). Another read-only helper: a small class of its own under `sim/expedition/`, as `ClimbProgress` is |
| `Works` (the camp's workshops and great works) | A small class it holds, as the great works' stages are `Works.great` (`GreatWorks`), or a static that takes the works, as those of `MaterialRules` are |
| `QuestProps`, `SideProps` | A question about one prop: the prop they hand out (`QuestProps.at` a `QuestProp`, `SideProps.gate_at` and `cache_at` a `SideProp`). About the work on show: `QuestProps.work`, `SideProps.worked` |
| `HeroWindow`, `TallyWindow` | A choice of tab, measure or span: a `UiChoice` (`HeroWindow.pages`, `TallyWindow.measures` and `spans`). A line, a colour, what a caption or a rolling number says and when it rewords: its words (`HeroWindow.readout`, a `HeroReadout`; `TallyWindow.text`, a `TallyText`) |
| `Hud` | What the place panel and the countdown say: `Hud.words` (`PlaceWords`). A piece on the frame: a `FramePiece` (`Hud.add_piece`) |
| `Goals` | A goal: the class that knows its part (`StageGoals`, `CampGoal`, `SkillGoals`) |
| `AmbienceLevel` | What moves by itself: `AmbienceLevel.motion` (`AmbienceMotion`) |
| `ShowcaseMoments` | Bringing the game to a place, a fight or a level: `ShowcaseMoments.cuts` (`ShowcaseCuts`) |
| `tools/godot/run_sim.gd` | What the player does: `RunPlayer`. What is counted: `RunBook` |
| `HeroFrameView` | What a hero's frame shows: `HeroFrameView.shown` (`HeroFrameShown`) |
| `StageList` | Its scroll: `StageList.scroll` (`StageScroll`). Its places: `StageList.layout` (`StageLayout`, which asks the scroll, never the other way) |
| `MonsterMoves` | A piece more than one monster's script draws: `MonsterPieces`, as a static taking the moves |
| `ColonyTest`, a test file | A helper: a fixture in `tests/support/`, or a class of its own there that a test asks (`Pictures`, `Shelves`). A check of every class, monster or drawer: the `test_380_every_…` script for them |

What moving a part out has cost before:

- **A private member that only the moved code still writes or reads** (`_climb_from_y`, once `StageCrossing` set
  it) is "declared but never used in the class", a warning, so an error in every script that loads the class:
  leave the assignment in the class and move the working out into a function that returns the value.
- **A place with no prop answers a shared empty prop** (one for quests; a gate and a cache for side paths), which
  answers for the place last asked: ask it at once, never keep it.
- **A live `World` holds nodes outside the tree**, which a test counting orphans will see: the two empty side
  props, freed with `SideProps`; and while it is played, a number that changes from frame to frame. A stage made
  ahead (spec 195) keeps its decoration in one `AmbienceLevel` with its layers under it (`Ambience`) and its
  monsters' sprites, one more a `sync`, in `World.cast.ahead`; after a change of stage the sprites of the stage
  left stay out until freed, two a `sync`. All go with the `World` and the `Ambience`: count orphans after those
  are gone, or on a `World` whose party is going nowhere.

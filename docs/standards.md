# Standards

Colony grows by extension: for each kind of thing the game has, there is one base type or one table, and a
new one is made by extending it or adding a row. This page is the index. If what you are adding has a row
here, do it that way; if it does not and you are about to add the second of its kind, the spec that adds
it also adds the row. `docs/architecture.md` explains how the pieces fit; this page only says where to
plug in.

## Extension points

| To add a… | Do this | Where | What holds you to it |
|---|---|---|---|
| Hero class, monster, upgrade, ability, area, resource, quest, microskill, gate | A `.tres` under `data/<kind>/`, named for its id (a class's talents are its four abilities, below) | `data/` | `check`'s `data` step runs every definition's `validate()` |
| Monster | Its `.tres` (above), a Deepglow sheet `assets/sprites/monsters/<id>.px` baked, and a script `<id>_moves.gd` extending `MonsterMoves` that poses it and draws its pieces; a part's name chooses nothing of how it moves. From `MonsterMoves` it takes `hover()`, `hop()` (the pixels its walk rises each step, 1.5 unless it overrides), `lead()` and `tail()`, and to draw, `dot`, `line`, `rect` (a rectangle or a row, painted and recorded) and `on_body` (a sheet pixel to its place on the posed body); the clock `mock(u, LEAD, LANDS)` (its wind-up stretched to land its blow at `LANDS`); the numbers `luck_of`, `strand_length`, `cot` and `angle_span` (a swept band's columns on a row); and the pieces `draw_strand`, `draw_wave` (the slimes' a column at a time, `_draw_ripple`), `draw_smoke`, `draw_halo` (on a `MonsterRing`, made once a script) and `draw_bead`: never a copy of its own; one that differs is its own, named for what it does | `data/monsters/`, `assets/sprites/monsters/`, `game/entities/monsters/` | `check`'s `data` step names a monster with no script; `CharacterSprite.for_monster` refuses one with an error; the `harness` step fails on a monster script declaring a name in `MONSTER_HELPERS` (`tools/dev.py`), such as `_rect`, `_mock` or `_draw_wave`, and holds `MonsterMoves` to 15 public methods |
| Colours of a hero class or an area | Lines in `assets/style/deepglow.txt`: a class's `<id>`, `<id>_hot`, `<id>_dim`; an area's `<id>_light` (with `_hot` and `_dim`), `<id>_0` to `<id>_7` (darkest first) and `<id>_flora`, `<id>_flora_2`; the game asks `Deepglow.of_class`, `of_area`, `ramp`, `flora` | `assets/style/deepglow.txt`, `game/art/deepglow.gd` | spec 122's tests (every class and area in `data/` has all its lines); a missing one shows magenta |
| Augment of an ability, or a class's abilities | An `AugmentDef` in its ability's `augments` (none or five, sub-resources of the ability's `.tres`); a class lists its four abilities in `HeroClassDef.abilities`; their rules are `AbilityTree`'s | `data/abilities/`, `data/heroes/`, `sim/party/ability_tree.gd` | `AbilityDef.validate` and `HeroClassDef.validate` (the `data` step); spec 124's tests |
| Job a microskill does in a number of seconds (quest, gate, and the next kind) | A def class that extends `JobDef` (`id`, `display_name`, `description`, `microskill`, `work_seconds`; its `validate()` checks them), adds only its own fields and checks (calling `super()`) and gives its own `work_range()`; then the rows for a kind of content | `sim/defs/job_def.gd` | spec 103's tests: every quest and gate is a `JobDef`, with the same problems reported |
| Kind of content | A row in `Content.KINDS`, a `Content.Kind` name, its two getters, a def class extending `ContentDef` (`key()`, `validate()`) | `sim/defs/content.gd` | spec 072's tests compare every getter with its folder; spec 078's, every definition with its key |
| Check on a definition | A function on `DefChecks` that returns problems | `sim/defs/def_checks.gd` | |
| Check on a save field | `SaveChecks.check_whole` / `check_counts` | `sim/save_checks.gd` | spec 072's tests pin every problem's wording |
| Question about place on a stage (where a distance is, which chamber, which way, where a party arrives or leaves) | Ask the stage's `StageCourse` (`LabyrinthLevel.course`); a level of a new shape builds its own with `begin` and `line_to` | `sim/labyrinth/stage_course.gd` | spec 088's tests walk a course that bends; nothing under `sim/expedition/` names a level's floor row, tunnels or shafts |
| Command the player gives | A method on the field of `Simulation` for its part of the game: `camp` (`Camp`: upgrades, auto-buy), `training` (`Training`: nodes, paragon points, a fresh start), `roster` (`Roster`: recruits, swaps), or a new class made the same way: its own queue, applied in `Simulation.step` in its place in the order, returning its events (a shared read-only empty list on a quiet step). Never a new method on `Simulation` unless it is an order to the party (`set_target_depth`, `set_pace` and the rest) | `sim/party/` | `check`'s `harness` step: `Simulation` has at most 17 public methods (a row in `CAPS`); spec 189's tests |
| Question a fight is asked (whom to aim at), or something a hero keeps | A method on `Battle.aim` (`BattleAim`), or a class of the hero's own as `Hero.paragon` (`Paragon`) is | `sim/combat/battle_aim.gd`, `sim/party/` | `check`'s `harness` step: `Battle` and `Hero` have at most 17 public methods |
| Read-only question about the expedition | A small class under `sim/expedition/`; a question about a chamber goes on `Expedition.chambers` (`Chambers`), one about the work in hand (a quest or a gate) on `Expedition.work` (`QuestWork`) | as `ClimbProgress`, `ChamberRules`, `PartyPlaces`, `Chambers` | `check`'s `harness` step: `Expedition` at most 16 public methods and `expedition.gd` at most 800 lines (rows in `CAPS`) |
| Window on the button bar | A `WindowEntry` in `WindowBook`, whose content extends `WindowContent` | `game/ui/windows/` | spec 074's tests: button, key, tooltip, help line |
| Key | A row in `KeyBook.ROWS`; input asks `KeyBook.pressed`, text asks `KeyBook.label` | `game/ui/key_book.gd` | spec 030's tests (every key listed and pressed); `check`'s `harness` step (only `KeyBook` reads `.echo`) |
| Panel of the screen's frame | A class that extends `FramePiece` (`advance`, `catch_up`, `add_tips`), added with `Hud.add_piece` and placed in `Hud._lay_out_frame` | `game/ui/frame/` | spec 080's new-piece and idle-frame tests |
| Passing effect (particle, text, flash) | A class that extends `FxNode` and overrides `advance(delta) -> bool`, added with `World.fx.add(node, budget)` | `game/effects/` | spec 076's budget and empty-layer tests; `FxPool.add` takes nothing but an `FxNode` |
| Line a quest's story says | A `QuestLine` (beat, speaker, class or any, text) in its `QuestDef.lines`; `QuestStory` picks and says it at its beat | `data/quests/`, `sim/defs/quest_line.gd` | `QuestDef.validate` (the `data` step); spec 107's tests |
| Line a character says | `World.say(speaker, text)` (a hero or monster id, or a `Callable` returning a world point); a listener uses `World.say_for(event, …)` | `game/world/world.gd`, `game/ui/speech_bubbles.gd` | spec 105's tests (follows its speaker, under the windows, nothing for a stale event) |
| A class's abilities drawn | A look for each ability, a class that extends `AbilityLook` (directly or through its class's base, such as `MageLook`, which holds the typed `drawer` and what that class's looks share) and overrides the hooks it draws something for; each is added to the class's drawer, which extends `ClassDrawer`, in its `_init` (`add_look(id, look)`). The drawer names its class (`class_id`), sets what its `LandingBook` is made with (`_slack`, `_whole_side`, `_book_asks_middles`) and holds what only that class draws; `ClassDrawer` keeps the looks and the book and hands every event, act and landing to its look. A look asks its drawer for the shared helpers (`world`, `rng`, `floor_row`, `find`, `keep`, `shape_of`, `reached_count`, `reached`, `reached_at`, `height_of`, `middle_of`, `head_of`, `standing`; `DrawerEffects`' `last_landing`, `added_by`, `own_later` and `floor_wave`; `DrawerMath`'s `ease_out`, `play_out` and `blinked`) rather than copy them | `game/effects/classes/` | `check`'s `harness` step (no other drawer declares `_settle`, `_reach`, `_find_shots` or `_drop_landings`, none declares one of `DRAWER_HELPERS` outside its home, `ClassDrawer` has at most 17 public methods and a class's drawer 12); spec 160's, 175's and 188's tests |
| View that reacts to events | Its own `_on_sim_event`, connected in its own setup, asking `World.may_animate(event)` | | spec 076's old-event tests |
| Colour on the UI layer, and of the world's words and bits | A `UiColours` name (`fill`, `mid`, `edge`, `bone`, `soft`, `faint`, `gold`, `white`, a class's colour or an area's light), asked with `UiColours.colour(name)`; a shared piece (the theme, button, bar, marker, tooltip, window, text) holds no colour of its own. The Deepglow list is the one list of colours (every sheet names its own from it); nothing under `game/` asks a `Palette`, and a name the list lacks is an error. A state is said in words, brightness or blinking, never by a colour | `game/ui/ui_colours.gd`, `assets/style/deepglow.txt` | spec 177's and 180's tests; `check`'s `harness` step (a script under `game/` that asks `Palette.`) |
| Label's text or colour | `WindowText.set_text` / `set_colour`, which set only on a change | `game/ui/windows/window_text.gd` | spec 075's idle-screen test; `check`'s `harness` step (a font colour set by hand in the UI's code) |
| Number or time shown to the player | `UiFormat` | `game/ui/ui_format.gd` | spec 075 |
| Tag on a bar button | `WindowContent._show_badge(count)` | | spec 075's badge test |
| Showcase moment | A row in `Showcase.ROWS`; how it begins and is seen in `ShowcaseMoments` | `game/dev/` | spec 018's test plays every row |
| Test | `extends ColonyTest`, or the fixture that builds what it drives: `HudFixture` (World, effects, Hud, UI layer), `PlayFixture` (frames as played), `MainFixture` (the main scene in a UI room); a helper two tests need goes on the fixture or `ColonyTest` (as the blink clock's `to_bar_step`, `to_blink_whole` and `to_blink_dim`, and `_frames`, the wait for a draw) | `tests/colony_test.gd`, `tests/support/` | `check`'s `harness` step (a script under `tests/unit` or `tests/acceptance` that does not reach `ColonyTest` fails, and so does a third copy of a helper; `tools/local_test_helpers.json` lists the names that are different helpers); `tests/unit/test_fixtures.gd` |
| Rule about what source text may say | A check in `rule_problems`, with a test that builds a made-up tree; never a GUT test that reads scripts | `tools/dev.py`, `tools/tests/` | `check`'s `harness` step |
| Cap on one file's lines or public methods | A row in `CAPS` | `tools/dev.py` | `check`'s `harness` step |
| Tool test | A `test_*.py` in `tools/tests/`, or in `tools/tests/godot/` if it starts Godot | | `check`'s `art` step; its `tools` step |
| Kind of decoration in a room (stalagmite, urn, pillar...) | A row in its area's entry of `AmbienceDecor.TABLE`: kind, place (floor, ceiling, floor to ceiling, back wall), how often, sheet, parts, and what more holds for it | `game/ambience/ambience_decor.gd` | spec 101's tests (every decoration placed is a row of its area; a row added to a copy stands) |
| Manner of cutting a room | A row of `ZoneLook.CUTS` (a `RoomCut`) | `game/world/zone_look.gd` | spec 100's tests |
| Sprite | A `.px` file, baked | `create-sprite` skill | `check`'s `art` step |
| Sound | A `.sfx` recipe, baked | `tools/sfx.py` | the sound lint |

## Rules every extension keeps

- **`sim/` decides, `game/` shows.** A rule lives in `sim/` once; `game/` asks, and never works the answer
  out again for itself.
- **Work on a change, not on a frame.** A view words text, sets a colour or redraws when its value changes.
  A per-frame or per-tick path builds no array, dictionary or string it throws away.
- **A thing is handed what it needs.** In `setup`, by whoever makes it: no finding a parent by type, no
  node looked up by name, no signal emitted for another object.
- **Public means used elsewhere.** A constant or function nothing outside its file uses is private.
- **A comment states a contract or a why.** No spec numbers, no history. `check`'s `harness` step reads
  every comment in `sim/`, `game/`, `tools/`, `tests/colony_test.gd` and `tests/support/`, holds the files in `CAPS` to their own caps, and warns of a
  file or class near gdlint's.
- **Nothing changes a state hash or an old save by accident.** A spec that means to says so.

## When the standard does not fit

Say so in the spec's open questions before building around it. A second way of doing a thing that has a
row above is a defect, however well it works.

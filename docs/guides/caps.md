# Caps, and where a new job goes

Read this before adding a method or a state to a class named here, or to any file near 650 lines. The caps
themselves are one table, `CAPS` in `tools/dev.py`.

- **gdlint caps a class at 20 public methods (statics apart) and a file at 1000 lines.**
  `World` and `CharacterSprite` are held to 850 lines and 17 public methods (spec 202): who stands
  in the world is `World.cast` (`WorldCast`, the Characters node; it holds `StageCast` as `ahead`), the
  bolts `World.bolts`, where the feet are `World.party_feet`; a sprite's looks are
  `CharacterSprite.look` (`SpriteLook`), its sitting and rig shift `CharacterSprite.seat`
  (`SpriteSeat`), its sheet's hulls `SheetHulls`. A new job of the world's or a sprite's goes in
  such a class, not on the script. Tighter still, `tools/tests/test_202_room_in_the_world.py`
  holds `world.gd` to 800 lines and `character_sprite.gd` to 780 (and `WorldCast`, `SpriteLook`
  and the other classes moved out of them to 12 public methods). Only the `art` step of `check`
  runs it, so `--only=compile,tests` passes over a file past those lines. `Simulation`, `Hero` and `Battle` are held to 17: a command the player gives goes on
  the field of `Simulation` for its part (`camp`, `training`, `roster`; `docs/standards.md`).
  `Works` (the camp's workshops and great works) stands at 20 already: a new job of the works
  (a second kind of thing raised, a question about a store) goes on a small class it holds, and a
  value only its save restores is a public field (`Works.stages`), not a `restore_` method.
  `QuestProps` and `SideProps` are held to 17 too: a question about one prop is a method on
  the prop they hand out (`QuestProps.at` a `QuestProp`, `SideProps.gate_at` and `cache_at` a
  `SideProp`), and one about the work on show on `QuestProps.work` or `SideProps.worked`. A place
  with no prop answers a shared empty prop (one for quests; a gate and a cache for side paths),
  which answers for the place last asked: ask it at once, never keep it. The two side ones are
  nodes outside the tree, freed with `SideProps`, so a live `World` holds two orphan nodes that a
  test counting orphans will see. A played `World` holds more, and their number changes from
  frame to frame: while a stage is made ahead (spec 195) its decoration is one `AmbienceLevel`
  outside the tree with its layers under it (`Ambience`), and its monsters' sprites, one more a
  `sync`, are outside it too (`World.cast.ahead`, a `StageCast`); after a change of stage the sprites of the stage
  left are outside it until freed, two a `sync`. All are freed with the `World` and the
  `Ambience`, so count orphans after those are gone, or on a `World` whose party is going nowhere.
  `HeroWindow` and `TallyWindow` are held to 17 too: a window's
  choice of tab, measure or span is a `UiChoice` (`HeroWindow.pages`, `TallyWindow.measures` and
  `spans`), and its words are a class it holds (`HeroWindow.readout`, a `HeroReadout`;
  `TallyWindow.text`, a `TallyText`), so a new line or colour goes there. Both files are also held
  to 650 lines and 13 public methods by `tools/tests/test_197_…py`, which only the `art` step of a
  full `check` runs (`--only=compile,harness` passes without it): what a window says and when it
  rewords (a caption, a rolling number) goes in its words class, which may hold 12. `HeroFrameView` and `StageList` are held to 17 too: what a
  hero's frame shows is `HeroFrameView.shown` (`HeroFrameShown`), and the stage list's scroll and
  places are `StageList.scroll` (`StageScroll`) and `StageList.layout` (`StageLayout`, which asks
  the scroll, never the other way). A read-only helper goes in its own small class (as `ClimbProgress` does under
  `sim/expedition/`); a question about a chamber goes on `Expedition.chambers` (`Chambers`), and one
  about the work in hand (a quest or a gate) on `Expedition.work` (`QuestWork`). `expedition.gd` is
  held to 16 public methods and 800 lines by the `harness` step, and tighter, to 13 and 750, by
  `tools/tests/test_190_…py`, which only a full `check`'s `art` step runs: a spec that would pass
  either must first move a part out of it. A private member
  that only the moved code still writes or reads (`_climb_from_y`, once `StageCrossing` set it) is
  "declared but never used in the class", a warning, so an error in every script that loads
  `Expedition`: leave the assignment in the class and move the working out into a function that
  returns the value. The tighter caps (those, 700 lines for `combat_effects.gd`, 750 for `showcase.gd`,
  850 lines for `world.gd` and `character_sprite.gd`, 15 public methods for `hud.gd` and for
  `MonsterMoves`, 17 for `Simulation`, `Hero`, `Battle`, `World`, `CharacterSprite`,
  `QuestProps`, `SideProps`, `HeroWindow`, `TallyWindow`, `HeroFrameView` and `StageList`)
  are one table, `CAPS` in `tools/dev.py`; a new cap is a row. A piece more than one monster's
  script draws goes in `MonsterPieces`, as a static taking the moves, not on `MonsterMoves`.
  A test file is held under 985 lines (spec 081's `test_r4_no_test_file_is_near_the_cap`, run in the `art`
  step, not by `test`): when asserts move into one near that, move a whole check into its test base
  (`talent_tree_test_base.gd` exists for `test_064`).

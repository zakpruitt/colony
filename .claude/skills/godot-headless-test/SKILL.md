---
name: godot-headless-test
description: Write, fix or read Colony's GUT tests (tests/unit, tests/acceptance) and diagnose failures of `python tools/dev.py check` or `test`. Use when adding an acceptance or unit test, when a test fails or prints SCRIPT ERROR, when a test passes with broken code, or when a check step fails in CI but not locally.
---

# Headless tests in Colony

Tests are GUT 9 scripts: functions named `test_*`, in files named `test_*.gd` under `tests/`. The suite
runs as several Godot processes at once, each with its own part of the scripts, so which scripts share a
process (and its statics) depends on the machine: a test must pass whatever ran before it.

## Is it tested already?

What every class, monster, figure and system holds is one test over all of them, which finds new content by
itself. Look here before writing the same for yours:

| New | Held without a test of your own | What you write |
|---|---|---|
| A hero class | `test_380_every_class` (its numbers, its spender, every ability used, its nodes worth having, shown as itself, told in the wiki), `test_380_every_drawer` (each ability drawn, its later landings too), `test_380_every_figure` | its table, `tests/support/classes/<id>.gd` (a `ClassTable`), and a test of what its cards promise and of the looks only it has, on `HeroCardsFixture` |
| A monster | `test_380_every_monster` (its sheet and light; hit, stalled, cancelled, unseen, dead), `test_380_every_figure` | a test of the moves only it makes, on `ScriptedMonsterFixture` |
| A rule, a command, a kind of event | `test_380_recorded_games` (everything else plays as it did) | a place for it in the busy colony (`RecordedGames`), and its own test |
| A window, a page, a piece of the Camp or the world | `test_380_a_game_watched` (a game shown plays as one no one sees) | what it shows and answers |

A thing every one of them should hold is a check added there, not a copy in each one's script.

## Start from `ColonyTest`

Every test script `extends ColonyTest` (`tests/colony_test.gd`), itself or through a fixture; `check`'s
`harness` step fails on one that does not. It holds what a test of anything may need (each says more above it):

| For | Helpers |
|---|---|
| Keys and the mouse | `press(keycode, shift)`, `mouse_move(at, held)`, `mouse_button(at, pressed, button)`, `click(at, button)`: pushed into the viewport, in the world's 640x360 pixels. The mouse stays where it clicked: move it away if a hover would get in the way |
| Levels | `raise(hero, level)`, `raise_party(sim, level)` and `raise_spent(hero, level)` (its points spent) level up as in play; `set_level(hero, level)`, `set_level_keeping_health(hero, level)` and `set_party_level(sim, level)` set the level outright; `take_talent(sim, hero, node)` |
| Each hero | Never a list of their ids, nor their number: heroes come, leave and stand in the data half built. `finished_classes()` (each with its four abilities, in play or not), `classes_in_play()` (those a player can meet), `classes_to_find()` (of those, the ones no new game starts with), `classes_drawn()` (each with a figure of its own), `class_parties()` (the finished ones, in parties of one hero for each role). What a test has to be told of one hero stands in its table, `ClassTable.of(id)`: also what it goes without (`has_ribbon()`, `has_extras()`, `has_outfits()`; `ClassTable.dressed()` gives those with outfits) |
| Who there is | `hero_of(party, class_id)`, `bench_hero(sim, def, level)`, `bench_others(sim, count)`, `bring_to_camp(sim, class_ids)`, `give_trip(sim, class_id, left)`, `stand_in(party, class_id)` (in the place of the hero of its role; a place as the third argument takes another's, and a save of such a four does not load), `full_party(classes)`, `add_recruit_class()`, `add_class_like(like, id, named)` (a class of the test's own, for a role the game has too few heroes of). A party's places are the roles in order, so of the starting four the Knight is hero 1, the Rogue 2, the Bard 3 and the Cleric 4 |
| Where the party is | `put_on_stage(sim, depth, deepest, stable)`, `before_guardian(sim, depth, back, reached)`, `guardian_fought(sim)`, `end_fight(sim)`, `winding_simulation(seed)`, `winding_labyrinth(seed, area)` |
| Playing on | `run_ticks(sim, ticks)` and `run_battle(battle)` return the events told; `run_until_told(sim, kind, limit)` and `step_until(sim, done, limit)` fail the test at the limit |
| Events | `_of_kind(events, kind, source)`, `_of_kinds`, `_kinds_of`, `_ticks_of`; `event_lines(events)`, to compare two runs as text |
| Time | `STEP` (a frame), `FRAMES_PER_TICK`, `ticks_in(seconds)`, `LIMIT_TICKS` and the shorter `LIMIT_TICKS_…` for a wait |
| The screen | `make_main()`, `_frames()` (waits for a draw), `draws_of(item)`, `_labels_in(node)`, `_shown_labels(node)`, `number_over(effects, target_id, …)`, `path_under(root, node)`, `to_bar_step`, `to_blink_whole`, `to_blink_dim` |
| A figure | `sprite_part`, `rig_of`, `rig_feet`, `advance_for(sprite, seconds)`, `posed_monster(…)`, `as_first_sprite(make)` (the same phase whatever ran before) |
| Files and data | `save_path(tag, extension)`, `_through_json(data)`, `_put_content(kind, id, def)`, `make_monster_def(overrides)`, `make_hero_def(role, overrides)` |
| Numbers no one chose | `assert_as_recorded(what, found)`: see below |

## Then a fixture (`tests/support/`)

A test that builds more than the simulation extends a fixture, which brings the build and the frame:

| Fixture | Reach for it when the test | Its own |
|---|---|---|
| `HudFixture` | drives a World, its CombatEffects and the Hud (and the UI layer) without `Main` | `_build_hud`, `_make_hud(sim)`, `_frame(ticks, delta)` over `_frame_parts`, `_step_until(done)`, `_click_at`, `_hear_events()` into `_events`, `GAME_STEP` |
| `PlayFixture` (a `HudFixture`) | plays frames as the game does, a tick every `FRAMES_PER_TICK` | `_show(sim, with_effects, hurried)`, `_play_frame()`, `_play_until(kind)` |
| `MainFixture` | needs the whole main scene in a UI room (`ROOM_SMALL`, `ROOM_LARGE`) | `_main(room)`, `_main_of(simulation, room)` (a game the test set up, saved and loaded: the way in for a recruited class, whose artifact it adds), `_frame(main, ticks)` over `_frame_parts`, `_until(…)`, `_click(main, control)`, `_press`, `_drag` |

Most parts of the game have one of their own on top of these, with what their tests share: `CampFixture`,
`RosterFixture` (the Heroes tab), `CastFixture` (nine at camp, everything in it at any rank), `WorksFixture`,
`HeroWindowFixture`, `TalentTreeFixture`, `LooksFixture`, `FrameFixture`, `FrameNewsFixture`,
`GoalsFixture`, `StillFightFixture` (two sides who stand still), `CrowdedFightFixture` (the words over a fight:
any four grown heroes, or one name with a number laid on it), `GuardianFixture`, `SidePathFixture`, `DarkStageFixture`, `CaveFixture`, `AbilityKitFixture` (abilities in a
battle nobody watches), `QuietFightFixture` (one in which nobody does anything of itself, so a blow, a status or a
use dealt by hand is all there is), `AbilityScreenFixture`, `DrawnAbilitiesFixture`, `HeroCardsFixture` (one hero's
four moves, each alone in a calm fight that is drawn: what its cards promise, told second by second, where the enemies
stand to be looked at, that it lets go of its figure, that what lands of a use the game skipped is in its place, and
that what is up as the fight is won goes; an enemy it fells is lying there for the rest of that fight, and what only the
lent figure shows, a lean or a mist, is not in `_snap`: ask the sprite),
`ScriptedMonsterFixture`,
`MovesFixture`, `ResourcesFixture`. The comment under `extends` says what each is for.

Beside them are classes a test asks without extending them: `Pictures` (the pixels a texture shows),
`PxSource` (a `.px` file's colours by name), `PaintedStrokes` (what a drawer painted), `DeepglowList`,
`Shelves` (the Camp's upgrades), `KeptReaches`, `StandInAbilities`, `FourAbilityClass`, `WeakGuardians`,
`FlatRooms`, `BentLabyrinth`, `QuestBrink`, `Saves` (a save written by hand).

Set what a frame moves and how long a wait lasts in `before_each` (`_frame_parts`, `_frame_ticks`,
`_tick_seconds`, `_hud_each_tick`, `_step_limit`, `_mouse_rest`) rather than writing your own `_frame` or
`_step_until`. A shared helper's limit is a claim the test makes ("within ten minutes"): when you move a
script onto a fixture, keep the bounds it had, never the fixture's longer default. `tests/unit/test_fixtures.gd` pins what each one does.

**When a second test needs a helper, put it on the fixture it belongs to, or on `ColonyTest`; do not copy
it.** The `harness` step holds the tests to one form:

- A function of one name is in no more than two test scripts. A name that is really several different helpers
  is listed in `tools/local_test_helpers.json` with why and the scripts that define it (another script defining
  it fails again).
- What several scripts share is under `tests/support/`, with a `class_name` they extend or ask it by: no
  script under `tests/unit/` or `tests/acceptance/` is anything but a test, and none loads another.
- A member nothing uses is deleted with the last test that used it.

A helper that is one test's alone stays in that file. A copy that does something slightly different (another
step order, a frame of the HUD after) is a local helper built on the shared one, not a change to the shared
one. Do not name a local, a parameter or a function after one of the base's (`press`, `click`): a local
shadows it, a warning, so an error, and a function with other parameters does not compile. Before adding one to
a base, search `tests/` for its name. A script that overrides `after_each` or `after_all` calls `super()` in
it, or its `save_path` files are left behind. A constant named `MAIN_SCENE` is the base's.

## Numbers no one chose

A digest, a trace, a layout read off the screen: a number the test took from the game, so that it notices when
it moves. It is never typed into a test (`harness` refuses one): `assert_as_recorded("what", found)` holds
`str(found)` to `tests/recorded/<script>.json`, and one command takes every such number again:

```
python tools/dev.py record                 # all of them, and says which moved
python tools/dev.py record --only=test_038  # one script's
```

- A change meant to alter nothing leaves `tests/recorded/` as it is: that is how a refactor is shown to be one.
- A change meant to alter something takes the record once it is settled, reads what moved (what should not have
  is a mistake found) and commits the files with it.
- A long text is held by its length and digest. Taking the record also writes it whole under
  `.shots/recorded/`: keep that folder from before the change, take it again after, and compare the two to see
  what moved.
- A number someone did choose stays in the test, with underscores if it is long (`5_800_000`).
- A decimal goes on record through `Recorded.decimal(value, places)`: `%.2f` rounds 0.125 up on Windows and
  down on CI's Linux. A sum of many frames differs there in its last digits too: leave it out, or round it.

```
python tools/dev.py test                  # all tests, split over several Godot processes at once
python tools/dev.py test --only=test_003  # scripts whose name contains this
python tools/dev.py test --shard=2/4      # the second of four parts, in one process
python tools/dev.py test --jobs=1         # all tests in one process, one script after another
python tools/dev.py test --times          # then the slowest 30 scripts and tests, with seconds
python tools/dev.py test --record-times   # the whole suite, then its seconds into tests/test_times.json
python tools/dev.py check --only=compile,tests
python tools/dev.py check --only=tools    # the tools' own tests that need no Godot (seconds)
python tools/dev.py runs                  # those that start it (minutes); --only= and --shard= as `test` has them
```

`test` imports the project before it runs, so a new `class_name` is seen without `dev.py import`. It
splits the scripts into parts of about the same time (by `tests/test_times.json`) and runs each part in
a Godot of its own, all at once: `--jobs=N` says how many, and left out it is one for every two cores,
no more than the free memory holds at 1.5 GB each, eight at most. Ctrl-C, or a part that times out,
stops every Godot the run started. `check` runs its tests the same
way. A failure is printed under its process (`[process 3/8 (alone: test --shard=3/8)]`), and that
shard is the same scripts in the same order: run it to see the failure again. CI runs the suite as four
shards side by side, each in four processes (`--shard=I/4 --jobs=4`). When a job or a part is much
slower than the others, run `test --record-times`: it writes the scripts' seconds into
`tests/test_times.json` (a new script it does not list counts as the middle one of those listed).

The tools have tests of their own, in Python (`tools/tests/`). Each module runs in a Python of its own, and one
alone is `python -m unittest tests.test_rules`, from `tools/`. Those that need no Godot are the `tools` step, where
one that starts it fails. Those that play the game are in `tools/tests/runs/`: the `runs` step, which prints every
module's seconds, slowest first, pass or fail, and which CI shares over its jobs by `tools/tests/runs/times.json` (a
module it does not list counts as the middle one; `runs --record-times` writes it again).

## What makes a test slow

Hardly any of the suite's time is waiting on a clock: the tests step the thing they test. The time is work
(`test --times` says whose), and it is in three places.

- **Frames played.** A frame of a whole `Main` played by hand (`MainFixture._frame`) is about 1 ms, several
  with a fight or an open window in it, so frames are what most slow tests are made of. Play the frames the
  requirement needs: step the simulation alone to the moment (`step_until`, some 20 ticks a millisecond),
  then build the view and play only what is watched. Six frames a tick cost six times one: play them only
  when the test is about what happens between ticks.
- **Things built.** A `Main` is about a quarter of a second to build (twice that for the first in a process).
  A test that needs the sim alone builds no `Main`, one that needs a HUD takes `HudFixture`, and a loop over
  classes or seeds builds its `Main` once outside the loop when the cases cannot leak into each other. What a test
  has built stays in the tree until it ends, and every awaited frame plays all of it: with 25 fights behind it a
  picture took 55 ms and not 8. Free the last one before the next (`HeroCardsFixture._fight`).
- **Long runs of the simulation.** Ten minutes of a fresh game are 0.4 s, and a late game several
  times that. A test that plays to a milestone over many seeds pays for every seed: keep the seeds
  the requirement names (`PATH_SEEDS`), not more, and as few as still notice the broken code. Two hours of a
  `Main` to show that a new piece of the Camp changes nothing is 10 s that `test_380_a_game_watched` has spent.

- **Orphans GUT lists.** A test that plays frames by hand and never awaits one leaves everything the game
  `queue_free`d still waiting (the queue runs at the end of a real frame). GUT then lists each as an orphan,
  in a time that grows with the square of their number: `test_175` played for 12 seconds and waited 125 for
  a list of 49,488 particles. A big `Orphans` number in the output is the sign; two
  `await get_tree().process_frame` at the top of `after_each` (then `super()`) are the cure.

**A replay of a minute or two away can end in its first frame.** `Main` replays 90 ms of real time a frame, some 1,300
ticks of a young party (about 90 seconds away). Give a test that asserts `is_catching_up()` after a frame ten minutes
or more, and wait for the end only while `is_catching_up()` holds: `wait_until` looks at the next physics frame at the
soonest, and by then the driver has played a frame live, a dozen ticks in which a fight can end.

Do not wait on the wall clock (`create_timer`, `wait_seconds`): give the thing its seconds
(`advance(delta)`, `UiBar.tick`). `test` runs Godot at a fixed 60 frames a second, so an awaited frame is a
sixtieth of a second on every machine and follows at once; run by hand without `--fixed-fps 60`, Godot sleeps
7 ms in each. A test over 5 seconds should be able to say what its last second proves.

## A test must be able to fail

- Write the test before the code and watch it fail because the behaviour is missing. A test that has never
  failed has not been shown to test anything.
- For a change to existing behaviour, put the old value back (copy the file aside; do not `git checkout` over
  uncommitted work), see the test fail, restore.
- **A test sent to another party, other seeds or another stage can pass and check less.** With a Mage in the party
  `test_296` failed when names over fighters no longer parted; with a new game's four no two names of its six
  fights ever meet, and nothing in the suite noticed (spec 400). Break what the test guards after such a move too.
  Where it no longer notices, stage the case by hand (`test_r2_names_part` in `test_400`) rather than look for
  seeds that have it.
- **What is the same in every case a test plays may as well not be read by the code.** Every guardian's `fury` is 0.3,
  so all of `test_395` passed with 0.3 written into the sum in its place: play one more case, a copied def with
  another value, and hold it to that def's own number. A state is caught out the same way: with the safe stage always
  the one above the guardian's, the wrong rule for where a beaten party falls back to gave the right stage.
- **Failing first does not show that a test sees each part.** Take one thing at a time out of the code, in a copy of the
  tree, and see it fail again: of 68 things the Lamplighter's looks draw, 13 went unseen (the light behind the figures,
  a shadow's arms), by a test that had failed before there was anything to see.
- **An event a test makes up needs the shape the simulation gives it.** `SimEvent` does not say which end names the
  hero, and it differs: a level names it as the target (its source is -1), a talent point and a skill learned as the
  source. `test_219` sent its levels the other way round, and so passed over stats that no level had ever flashed (spec
  398). Have the simulation send it (`sim.expedition.bench.give(hero, xp)`, then `_hear(sim.expedition.drain_events())`),
  or copy the ends from the `_emit` that does.
- **Take each thing a look draws out, one at a time, and see its test fail.** A script that makes one change in a copy of
  the tree (`.shots/`), plays the one test there and puts the file back does a hundred in half an hour beside your work.
  Of 120 things the Reaper's four moves draw 45 could go with every test passing, and asking for each of them found a cut
  that was gone for a frame. Most holes were a "more light than before" where something else is lit as well: look where
  only that one thing can be.
- **Set a limit halfway between what it reads with the thing there and what it reads without.** Have a copy's
  `addons/gut/test.gd` print the numbers each assert compares, and look at the nearest: of the Reaper's 250 kinds eight
  were a few pixels from one side (87 where 93 was the limit), which the next small change to its look would have set off
  for nothing.
- Assert the outcome the requirement names. "No error occurred" and "the method was called" are not outcomes.
- A comparison of a count with sums made in the test passes when both are 0. Spec 045's Healing check on the
  last fight passed with healing left out of it, because that fight had no healing; make the test wait for
  data that has something in it (spec 046 found this by breaking the code on purpose).
- **A tool that measures needs a test that it measured what it was asked to.** Numbers that add up are not
  that: with the wrong hero left out, the hero still in the fight "without" it, or the guardian standing for
  three ordinary monsters, spec 391's rows added up and 15 tests passed. Have a row say what was measured,
  read off the thing itself and not off the request (who fought, against whom, for how long), and hold that
  to the question. Then hold the numbers to how each option must move them: a higher level deals more, no
  Camp needs a higher level. Break one line for each option and see which test says so.
- When you break code on purpose to see a test fail, keep it compiling: a mutant that leaves a parameter or
  a local unused is a warning, so an error, and then every test that touches the class fails at once for
  the wrong reason (`Invalid call ... in base 'Nil'` by the thousand). Use the parameter
  (`return "" if id != &"zzz" else ...`) and run `check --only=compile` on the mutant first.

## Testing the sim

The sim is plain objects (`docs/architecture.md`), so most tests need no scene, no frames and no waiting.

- Build the state, step it, assert. Ten minutes of game time is a loop, not a wait.
- Fix the seed: `SimRng.new(1234)`. A test whose result depends on an unseeded roll is a flake.
- For "always" and "never" claims, run many seeds in a loop, and print the seed in the assertion message so a
  failure can be replayed.
- Determinism has its own kind of test: run the same seed and commands twice and compare the whole state.
- "Nothing else changes" needs no test of its own: the recorded games say it of every change
  (`RecordedGames`; `docs/guides/simulation.md`). What is yours to test is that the
  new thing off, unbought or unasked leaves a run equal to one that never heard of it: play both and compare
  `state_hash()`.
- What is recorded on Windows is checked on CI's Linux, and a float written finer than it needs rounds
  differently there: a clock summed from sixtieths of a second and written to a thousandth (1.512 here, 1.513
  on CI) once failed eight monsters on CI alone. Record what the test is about (poses to a hundredth, floored
  pixels), never a running clock, and step by a frame whose sums fall on no edge between two pixels
  (`test_380_every_figure`'s `FRAME`). When CI alone fails a digest, print its text in a throwaway commit and
  compare it with yours under `.shots/recorded/`.
- `pow()` itself rounds its last digit differently on the two, so a long run's gold drifts: seed 2 over 27
  real hours ended a coin apart in 180,300 with every other number the same (spec 274). A digest of a run
  of more than about 18 hours rounds the gold and leaves out `state_hash`, which holds it.
- A record of what the screen shows needs the camera's shake seeded: `main.world.camera._rng.seed = 1` before the
  first frame. Nothing else seeds it, and whatever flies to a place on the HUD (a coin, a drop) is placed through
  the shaken camera, so the same fight's picture differed from one process to the next (spec 399).
- A fingerprint that writes a dictionary's `StringName` keys sorts them by `String(a) < String(b)`:
  `a < b` on two `StringName`s compares where the names are interned, so the order (and the hash) moves
  with whichever tests ran first in the process. Spec 199's stage-list walk passed alone and failed among
  the `test_1` scripts until it sorted by text.
- **See a new test pass once by itself** (`-gunit_test_name=<test>`, by hand under `timeout`), not only behind its
  script's others: what they left in a static can be all it stands on. "No sheet is read in a fight" (spec 408) passed
  in its script and failed alone, and one of the late readings it had hidden was a real one. A thing taken out to see
  such a test fail proves nothing either, as it fails with the thing in place.
- A check of an ability's repeats (`test_380_every_class`'s `_check_repeats`) only holds while each target outlives
  them, and a party holding every node kills fast. Make the monsters 1000 times tougher with 1 damage and
  let the battle's last tick end the fight (`Battle.MAX_TICKS`: it ends as a loss, every hero falls at once),
  rather than tuning a multiplier that the next stronger class breaks. A watch of N ticks that asserts "no one
  falls" must stop before it (3000 ticks), and a guardian grows furious all the while: hold its
  `damage`, or keep the heroes whole each tick as `GuardianFixture._play_on` does.
- An old ability id a test only used as its example can be built in the test: `StandInAbilities`
  (`tests/support/`) holds the starters' old abilities, installed through `_put_content` and removed in
  `after_all`.
- A burst or banner of `UiMoment` stops on a frame the world catches up only if that frame advances the
  moment: `MainFixture._frame` moves on `_frame_parts` (`[&"hud"]` by default), so a stale-event check
  passes `[&"hud", &"moment"]`, or it sees a burst the game would have dropped.
- `var a: Array[T] = x if c else [] as Array[T]` compiles and fails at run time ("an array of type
  Array"): the ternary loses the element type. Declare it empty and assign in an `if`.
- To make a fighter use an action now (or never), set `Combatant.action_ready_tick[id]` from the
  battle's clock, `battle.tick`, not `Simulation.tick`: `BattleAbilities.ready_target` compares it with
  `Battle.tick`, which counts from the fight's start. A ready tick taken from the simulation can lie in
  the battle's future, and the action never comes (a shot scene forcing a cast that way never cast).
- Bound a battle loop by its own step count, not `battle.tick`, and fail the test at the limit:
  `Battle.step()` stops moving the tick once the battle has a result, so a broken `result()` spins forever
  with the tick standing still.
- Tests run through `tools/dev.py`. The one exception is seeing a guard on an endless loop fail: with the
  loop made endless, `dev.py test` runs the whole file and any other unbounded loop in it hangs until the
  timeout, so run only the guarded test, by hand, under `timeout` (`-gunit_test_name=<test>`). If `timeout`
  stops `godot_console`, the `godot.exe` under it keeps running: stop it by its process id (its command line
  names your worktree), never by name.
- An event the expedition sends from a call a test makes directly (`_start_rest()`, `_place()`) sits in
  the expedition until the next `Simulation.step()` moves it into the simulation's events, so a `World`
  synced before that step sees the new state with no event (a rest found "late", not set up). Step the sim
  once after such a call, then sync.
- Code under `game/` that asks `World.catching_up()` must be among the homes of the harness's rule "a late
  event" (`tools/devkit/rules.py`), which only allows clearing what runs. A view whose `animate` is called by the world gets a `catch_up()` the world
  calls in a stalled frame instead (`CampView`).
- Content resources are loaded once and shared by every test in the run, so a test that changes one leaks
  into the tests after it. To break a def for a `validate()` check, copy it, and know that
  `Resource.duplicate()` copies a typed array property (`HeroClassDef.abilities`, `AbilityDef.effects`)
  by reference: `copy.abilities[3] = &"x"` changes the real class too. Give the copy its own array
  (`copy.abilities = original.abilities.duplicate()`), or set the value back before the test ends.
- Content's id lists are shared the same way, and their order is part of what the game shows (the trip
  panel's rows follow `Content.trip_ids()`). Put a definition in or take it out only through
  `ColonyTest._put_content(kind, id, def)` (null to take it out), which lists the kind again as Content
  does on loading; `harness` refuses `Content._ids` or `Content._defs` anywhere else under `tests/`.
  When `_put_content` sorted every kind by id, `test_253`'s quick trip, put in and taken out, left the
  trips as day, long, short, and `test_254` read "about 30 glowcaps" from the wrong row, but only when
  the two shared a process (`test --only=test_25 --jobs=1` finds such a leak in a group; alone it passes).
- When a script is near its cap of lines (984 for a test, `docs/guides/caps.md`), gdformat may split an edited
  line in two and push it over: run `format`, then `check --only=harness`, after every edit there. Python's `write_text` on
  Windows writes CRLF; when editing files from a script, read and write bytes.

## Testing nodes (`game/`)

- `add_child_autofree(node)` so GUT frees it; a leaked node is reported as an orphan.
- Do not time things with the wall clock. Headless frames do not take a frame's worth of time. Drive time
  yourself: call the method with a delta, or step the sim directly.
- `await get_tree().process_frame` resumes before that frame's `_process` calls have run. To see what a node's
  `_process` did, await two frames, or use GUT's `await wait_process_frames(2)`.
- The headless window is tiny: place a click from the control's own rect, never from a fixed screen point.
- Two `CharacterSprite`s of the same sheet do not pose alike: each starts at its own `_phase` (breathing,
  blinking, the walk's step), so the same frames give a head a pixel apart. A test comparing two copies
  sets `copy._phase = first._phase` first (spec 132's R6), and a cached measure made from a fresh sprite
  (`SpriteBounds.reach`) gives another answer once its cache is cleared, so compare it only with the cache.
  What a figure measures is on record for every one of them (`test_380_every_figure`), made by
  `ColonyTest.as_first_sprite` so that its phase is the same whatever ran before; a test that measures more
  itself gives the shared measures back with a `KeptReaches`.
- A swing timed against the simulation's blow stands on the fight's dice. A sprite lets go in the frame before
  the hit is told, and a crit by anyone holds every sprite's pose for four frames (`World.freeze`), so one blow
  in a few lets go late. Which one moves with whoever is in the party: skip a blow in which `_world._frozen`
  was above 0 (`test_200`'s R4), and ask `sprite._released` before saying a swing was cut short (`test_307`'s R5).
- A mouse event pushed into the viewport (`get_viewport().push_input(event, true)`) does reach a HUD's
  `_gui_input` and its hover, but only if the HUD is on a `CanvasLayer` above GUT's own window (layer 128,
  whose panel otherwise takes every click) and not on the root canvas (where the world's camera moves it away
  from its screen rect). Spec 042's test builds the HUD in a `CanvasLayer` with `layer = 129`; move the mouse
  away in `after_each`, since the viewport remembers where it was. A test that clicks a whole `Main` raises
  its layers the same way (`main.hud_layer.layer = 129`, `main.ui.layer = 130`, spec 058's `_main`).
- A click on the UI layer (spec 058) is pushed at world coordinates: the root viewport thinks in world
  pixels from the window's corner, 640x360 of them in a 16:9 window and more in any other. Turn a point on a window into one with `main.ui.ui_to_world(point)`, and lay the
  layer out for the room under test with `main.ui.set_room_for_test(Vector2i(960, 540))` first (the headless
  window is too small to give it a real room).
- A window on the UI layer lays out a frame after it opens or its content changes (its containers sort, then
  the window refits): `await get_tree().process_frame` (two, after content shows or hides) before reading a
  control's rect to click it, or the click lands where the control is not yet and silently does nothing.
- A test without `set_room_for_test` (a HUD-only test, or a `Main` in the headless window) gets a room of
  640x360, smaller than any real one, and a tall window's lower controls (the map's foot) fall outside it,
  where no click reaches. Press those by their signal and leave the real click to a test that sets the room.
- Since spec 059 the shop, the area map and the tally are window contents made by the HUD: without a
  `UiRoot` their `open()` does nothing. A HUD-only test that opens one adds `UiRoot.new()` (layer 130 if the
  HUD is on 129) and calls `ui.setup(sim, hud, null)`.
- Since spec 062 everything the HUD shows is on the UI layer, so a HUD-only test that clicks or hovers a
  piece (a goal row, the stage list, the ticker) must raise its `UiRoot` above GUT's window too
  (`ui.layer = 130`), not only the HUD's layer. Left at 20, the pushed events never reach the piece, and the
  failure can show up in a later script instead (spec 060's Tab tests failed only in the full run).
- A `CanvasLayer` that draws into another viewport (`custom_viewport`) must be given it before it enters the
  tree (`Main` does it on `NOTIFICATION_SCENE_INSTANTIATED`). Set in `_ready`, freeing the scene prints
  `Attempt to disconnect a nonexistent connection ... canvas_parent_mark_dirty`, which fails every test that
  frees a `Main` (spec 058).
- Gold set directly (`sim.party.gold = 10_000`) is counted up on the HUD like coins, after
  `Hud.GOLD_CATCH_UP_SECONDS`. A test of "the gold count drops at once" must let the count catch up first
  (`hud.advance(Hud.GOLD_CATCH_UP_SECONDS + 0.1)`), or the count is still below the gold and has nothing to
  drop from.
- A lambda captures a local variable's value when it is made. Recording events with
  `world.sim_event.connect(func(e: SimEvent) -> void: events.append(e))` and then emptying the list with
  `events = []` leaves the lambda filling the old array, and the test sees nothing happen. Empty it with
  `events.clear()`, or keep the list in a member variable.
- A "stall" in a World test (the simulation stepped several ticks, then one long `sync`) is only a stall to
  the world when it is more than `World.STALL_TICKS` ticks since the last sync (half a second of real
  time and a little more). Shorter, the frame does not snap and the test of "a stall keeps X" passes whatever the code does.
  Assert the stall's length in the test.
- The game runs at one pace (`GamePace.RATE`, spec 200), so a test says which clock it means. A
  frame of play is a sixtieth of a real second and a tick comes every `PlayFixture.FRAMES_PER_TICK`
  frames (4); a count of frames that stands for game time is written in ticks (`15 * FRAMES_PER_TICK`),
  never as a bare 90. A test of what plays in game time (an ability's drawing, a pinned fight) steps
  `HudFixture.GAME_STEP` a frame, and one that waits out a wind-up given in ticks waits
  `GamePace.real(seconds)` (`_wait_game` in the abilities' base). A time the game words is
  expected through `GamePace` too (`UiFormat.clock(GamePace.real(left))`), not typed: only spec
  200's tests and `test_game_pace` name the pace's value. A hurried `_show` (a tick a frame, each
  frame four times as long) is too coarse to time anything by: call `_pace_frames(false)` before the
  part that counts frames.
- A test that compares what the world draws with what placed it proves nothing (spec 048 R7). To measure where
  a character's pixels are as drawn, ask `Pictures.covered_by(sprite, world)`, which maps each opaque pixel of
  its parts through their own transforms.
- A test that measures a figure can be green for weeks and then red in somebody else's pull request. When a sprite
  breathes, hops or tucks its legs goes by how many were made before it in its process (`CharacterSprite._created`),
  and any new script in the suite changes which ones share a process. Set the count to 0 before the test builds its
  world. To find out whether a test needs that, set it to 1, 2 and so on up to 24 there and run the script for each.
- A canvas that draws nothing, or on the wrong side, fails nothing by itself: headless Godot paints no picture. But
  it knows what was drawn. After two real frames `RenderingServer.debug_canvas_item_get_rect(canvas.get_canvas_item())`
  is the room of all a canvas drew, empty for none (`StrikeFixture._drawn_on`).
- To hold that nothing is made in a stretch of code, count by the numbers objects are given in their ids
  (`CountedStrike.objects()`), before it and after: that counts what is let go of again at once, which
  `Performance.OBJECT_COUNT` does not, and nothing another test left to be freed. Begin with the very first time, or
  what is made only then is missed. An array has no number: those are found by reading.
- A test that calls a Control's `_gui_input` directly must also send what the GUI sends around it: call
  `_notification(Control.NOTIFICATION_MOUSE_ENTER)` before the first motion and `NOTIFICATION_MOUSE_EXIT` when
  the mouse leaves. Since spec 047 the stage list (`StageList`, the depth ladder before spec 062) counts the
  mouse as over it only from those (a press dragged off it keeps sending `_gui_input` from outside), so a test
  that only sends motion has no mouse over it.
- A hover test must let a scrolling panel settle before putting the mouse on a row: a hover follows the row
  under a still mouse as rows move (spec 047), so a mouse placed mid-scroll ends on a different row.
- gdlint caps a script at 20 public methods (`max-public-methods`), and `StageList` is at the cap. A read
  added for a test there has to replace one, or be a public variable, which does not count.
- A hidden button still runs its handler when a test emits `pressed`, so a page's handler must check that the
  page is shown. Check the page (`is_visible_in_tree()` on the page), not the button: a control whose
  visibility a refresh sets lags one HUD frame, and a key pressed right after a level up finds it still hidden
  (spec 055 broke spec 030's `1-3` test this way).
- The showcase's whole pass is held under `PASS_LIMIT` (150 s) by test_018. A new
  moment gets about a second: do its clicks at once and a few tenths apart, and keep its linger short. To
  measure, swap the `PASS_LIMIT` assert for `assert_lt(showcase.elapsed, 1.0)` locally, read the value, and
  restore it.
- Typed GDScript turns shadowing into an error: a local, loop variable or parameter cannot share a name with a
  method of its class (`node`, `state`), and a function cannot be named for a builtin (`wrap`).
- A headless run's window is 640x360, so a `Main` or a `UiRoot` a test does not size has a UI room of 640x360
  at a scale of 1: UI pixels are then world pixels, and anything laid out for the 960x540 it is promised
  overflows the bands. Call `ui.set_room_for_test(...)` where a place matters, compare a UI-layer piece with
  an old-HUD one through `UiFormat.on_screen(control)` (screen pixels, never a camera's), and click one with
  `UiFormat.on_screen(control).get_center()` (spec 061).
- `HudFixture._frames_top()` is for a `Hud` built alone. On a `Main` the hero frames are on the UI layer,
  their rects in UI pixels and below 360, so it answers 360, the bottom of the screen, and an "above the
  frames" check made from it passes whatever the window's height: spec 035's `_check_fits` passes with
  the Orders window 43 pixels over the frames at 960x540 (spec 061's r10 is the check that holds, by
  the windows' default places against the frame's pieces). On a `Main` ask
  `ui.world_to_ui(Vector2(0, ui.frames_top())).y`, the frames' line in UI pixels (486 at 960x540).
- A wrapping `Label`'s minimum height is right only once its container has sorted it, a frame later. A box
  sized from `get_combined_minimum_size()` the moment its text changes comes out hundreds of pixels tall:
  size it from the label's own `get_minimum_size()` after setting its width (`UiTip._show`, spec 061), and
  assert a box's height against its line count, since the tall box passed every other check.
- Every view starts a move, effect, sound or flash only when `World.may_animate(event)` says so: the
  event is recent and the world is not catching up. `catching_up()` is true for a sync after more than
  `World.STALL_TICKS` ticks until the next sync, so a test that steps
  the simulation far between syncs silently starts nothing. Step in small runs with a `sync` between, call
  `main.world.sync(STEP)` once more before testing a start with no events (spec 063's `_settled`), and
  assert `catching_up()` is false where it matters. The world's first sync is not catching up.
  An assert that nothing is drawn passes on its own while the world catches up (spec 138's first
  mid-fight check did, after one `sync` past `step_until`): pair it with the same event drawing
  something once the case changes (`test_380_every_drawer`'s `_check_landing`).
- `UiMoment` runs its bursts and banners in its own `_process`, and a test's loop runs no frames: in a loop
  that drives the showcase or the world by hand, call `main.ui.moment.advance(dt)` (and `main.hud.advance(dt)`)
  each step, or no banner ever shows (spec 064 R14).
- `SoundPlayer` counts time in its own `_process` too, and has eight voices: in a loop that runs no frames
  its clock stands still, every voice stays busy with the first sounds of a fight, and a later sound never
  starts (`drain_started()` comes back without it). Call `main.sound._process(dt)` each step of a loop
  that then asserts on a sound (spec 066 R7).
- A control past the first view of a `ScrollContainer` (a hero window's paragon medallions, spec 064) cannot
  be clicked until it is scrolled into view, and the container learns how tall its content has grown only a
  frame later. Before a real click there, `await` a frame, then push wheel events over the scroll until its
  rect encloses the control (`TalentTreeFixture._into_view`).
- A click that follows a click on something that changes under the mouse can miss: the strip under a talent
  tree shows the node under the mouse, so moving straight from a node to the strip's `Learn` finds the
  button hidden until the HUD's next frame. Move the mouse away and advance a frame first (`_point_away`).

- A light that is in `Ambience.lights()` is not yet a light on screen: `AmbienceDarkness` draws the ones it
  chose (`_near`), and it chooses again only when it sees the list or the view change. Spec 097's first
  tests asserted the list handed over and passed while a walking party's newly lit torches had flames and
  no pools (the choice was skipped on every frame the camera moved); only a screenshot showed it. Assert
  what the shaders take (`test_097`'s `_reaches_shaders`), and look at a shot with the party moving.
- Headless, `Texture2D.get_image()` (and so `SpriteBounds.image_of`) hands back the image the texture
  itself keeps, not a copy: change its pixels in place (`set_pixel`, `set_data`, a `convert` to another
  format) and every later reader of that sheet, in that test and the rest of the run, sees the change.
  A rendering window gives a copy, so the game looks right while tests pass for the wrong reason
  (spec 131's rim first passed this way: the sheet's "own" pixels were already rimmed). Call
  `.duplicate()` before changing a sheet's image.
- A node's `name` is not its identity once a second one of that name joins the same parent: Godot
  renames it (`@Node2D@900`), so counting `FxPool` rings by `name == "LaterRing"` miscounts as soon as
  two later landings overlap (68 "other" rings, once). Ask the pool by budget instead
  (`World.fx.nodes(&"ring")`).

## Files

`user://` is one folder shared by every worktree on the machine. A test that writes there takes its path from
`ColonyTest.save_path`, which names it for the process and deletes it after each test and after the last one
(a `Main` with a save store saves again when GUT frees it, after `after_each`):

```gdscript
var _path: String = save_path()  # in test_019_away_progress.gd: user://test_019_away_progress_<pid>.save
var _b: String = save_path("b", "settings")  # user://test_019_away_progress_b_<pid>.settings
```

A test names no `user://` path of its own: the `harness` step fails on a `user://` string literal in a
test script other than `colony_test.gd`, except in an assertion about a game class's `DEFAULT_PATH`.

```gdscript
assert_eq(SaveStore.DEFAULT_PATH, "user://colony.save")  # allowed: the game's own default
```

The `harness` step also fails on a test script that mentions `user://` with no `after_all` in it or a base
it extends, and on a tracked `.gd` without its tracked `.gd.uid`.

Code that must not raise engine errors on a missing or damaged file (and a test that checks one with
`assert_engine_error_count(0)`) avoids two calls that print them: `JSON.parse_string` on text that is not JSON
(use `JSON.new().parse(text)` and check the returned `Error`), and `FileAccess.get_file_as_string` on a missing
file (check `FileAccess.file_exists` first). JSON also turns every number into a float, so compare parsed data
by value, not with `assert_eq` against ints.

## Reading a failure

- `[format] FAIL`: run `python tools/dev.py format`. If `gdlint` complains, fix the code, not the rule.
- `[boundary] FAIL`: something under `sim/` named a node, a clock or a global random function. Pass the value
  in instead (ticks for time, a `SimRng` for rolls).
- `[compile] FAIL` with `Warning treated as error`: almost always a missing type. `var x := dict.get(k)` infers
  a `Variant`; write `var x: int = dict.get(k)`. The same goes for elements of an untyped `Array` or
  `Dictionary` passed straight to a typed parameter, `assert_eq` included (`requires the subtype "Variant" but
  the supertype "Variant" was provided`): copy the element into a typed local first.
- `[14.5500001907349] expected to equal [14.55]`: a `Vector2` holds 32-bit floats, a `float` 64. A
  position read back from one (`Expedition.hero_position(id).x`) is not `==` the `float` it was made from
  (`Combatant.x`) unless that is a whole or half tile: use `assert_almost_eq`, or compare two `Vector2`s.
- `Trying to assign an array of type "Array" to a variable of type "Array[StringName]"` at run time, though
  the script compiled: a ternary of array literals (`var c: Array[StringName] = [&"a"] if x else [&"b"]`)
  makes a plain `Array`; only a literal assigned directly is typed. Put each list in a typed `const` and pick
  between the constants.
- Code that is meant to `push_error` (a rejected input, say) fails the test unless the test claims the error
  with `assert_push_error("part of the message")`.
- `[compile] FAIL` with `is shadowing an already-declared function`: a local or parameter has the name of a
  method of the class (a `chamber()` method and a `var chamber` local). Rename the local.
- gdformat (4.5.0) mangles a lambda of more than one line written as a value in a dictionary literal: it
  copies every comment in the file into the lambda, and the file then fails `--check` for ever. Keep such
  lambdas to one line (`"x": func() -> void: _helper(a),`), and if it has happened, cut the copied comments
  out by hand.
- `[harness] FAIL` with `it is held to 984`: gdlint stops at 1000 lines, but the `harness` step holds a test to
  984, so one trimmed until `format` passes may still fail. Ask `check --only=harness` (seconds) before each
  commit: it says so too when a helper's name is taken by two other scripts. A long acceptance file stays
  under it with small helpers (one that returns the amounts of every event of a kind, say) rather than
  repeated `if x.size() == 1:` guards. Scripts of `sim/` have caps of their own: `sim/expedition/expedition.gd` is
  near its 750, so put a new rule's arithmetic on its def (spec 025's `QuestDef.reward_at`), not in the expedition.
  When a spec's tests outgrow one file, the helpers they share go into a fixture under `tests/support/`
  with a `class_name` (`python tools/dev.py import` makes its `.uid` and lets the others see it).
  If GUT then says `Ignoring script ... because it does not extend GutTest`, the script (or its
  parent) failed to parse: `check --only=compile` names the line.
- To prove a test can fail, break the code with a change that still compiles: `if false:` is dead code, a
  warning, so the script stops loading and everything fails (or a `SceneTree` script hangs) for the wrong
  reason. Prefer `if <condition> and <something never true>:`.
- `SCRIPT ERROR ... Could not find type "X"`: a new `class_name` the import cache has not seen. Run
  `python tools/dev.py import` (the full `check` does this for you).
- `test_030 ... test_r3_every_key_is_listed` fails with `KEY_SOMETHING is a key`: the test reads every word
  starting `KEY_` under `game/` as a key the game handles. A constant named `KEY_HINT` counts; name it
  something else (`HIDE_HINT`).
- A HUD test that jumps the simulation from one situation to the next can finish spec 037's goals on the way
  (a deeper depth, a level that learns a microskill); the finished goal holds its row for 3 s. Advance the
  HUD a frame, then past `Goals.CELEBRATE_SECONDS`, before reading `goals.lines()`.
- `[tests] FAIL` names each test that failed (`script::test`) with its first three asserts, then each
  `SCRIPT ERROR` once, with where it was. All that process printed is in the log it names
  (`.shots/tests_<n>.log`); in CI there is only what is shown. A run that passes writes no log and leaves the last
  one's there: read the `[tests]` line first, or an old failure reads as a new one.
- A failing `assert_string_contains(wiki, phrase)` says the whole text it searched before the phrase, and
  the failure shows a line's first 300 letters: which phrase is missing is never seen. Look for a phrase in a
  long text with `assert_true(text.contains(phrase), "...: %s" % phrase)` (spec 065).
- `[Failed]: Unexpected Errors ... at line -1` is a `push_error`, or a `SCRIPT ERROR` (often a parse error in
  a script the test loads, or a freed object touched): the failure's last lines say where.
- A test that needs a party that *cannot* do a quest must stay robust to faster levelling (spec 036):
  a level-1 rogue can reach level 2 and learn Lockpicker on one walk. Pick a quest whose microskill comes
  late (a rune stone, Runereader at level 4) rather than the locked chest.
- A test's `print` output is only in the log of a run that failed. To read a trace while debugging, end the
  test with a failing assertion and open the log, and delete the test (and its `.uid`) afterwards. GUT
  writes each failure twice there (as it runs and again in the summary): when you capture a recording this
  way (an event list to compare against later), cut it at the first copy, or you record everything twice.
- A table of cases (`var cases: Array = [[...], ...]`) gives `Variant` elements, and passing `case[1]`
  straight to a typed parameter, or even to `assert_eq`, is an `unsafe_call_argument` error. Copy each into
  a typed local first (`var health: int = case[1]`). A file near gdlint's 1000 lines: write enum values by
  name through a small setter (`_set_all(effect, {"lands": "TARGET"})`) rather than in full.
- `[boot] FAIL`: the main scene printed an error while starting; the line is in the output.
- Something drawn row by row never shows, and nothing errors: a span worked out as `floori` or `ceili` of
  a division that can be infinite (a slope's cotangent at 0 or 90 degrees, a width over a zero height)
  is a huge negative `int` (what an x86 processor gives for a float too large for one; another may
  give something else), so the loop runs zero times. Clamp the float before rounding it (spec 157's
  `BAND_REACH`), and have a test count the pixels drawn, not only that the call ran.
- **Passes locally, fails in CI:** CI is Linux, where paths are case-sensitive (`res://Sim/x.gd` is not
  `res://sim/x.gd`) and nothing untracked exists. `git status` for files you forgot to add, `.uid` files included.
- **One Godot run at a time per machine, from you.** Other lanes run theirs too, and a test that errors
  every frame or recurses without end (a helper that calls itself where it meant to call another object's
  method) prints a stack trace per call: two or three such runs at once exhausted the machine's memory
  (spec 060). Never run tests from several forks or background jobs in one worktree at once. To find
  which file floods, run Godot directly with the output capped on disk:
  `timeout -k 5 300 godot --headless --path . -s res://addons/gut/gut_cmdln.gd -gexit -gselect=<file> 2>&1 | head -c 2000000 > out.txt`
  and read its tail; stop a stray run by its process id (`Stop-Process -Id`), never by name.
- **Exit 3221226505 is what a run gives that a time limit cut off from outside** (a `timeout` on the command):
  it says nothing of the code or of memory. Beside other lanes a start alone can take 30 s, so give it longer.
  Seen with no limit of your own, it is a real crash.
- **A view told by a signal needs a test that starts with the state already there.** A content that
  announces its count during its own setup does so before anything listens (the `Hud` is set up before
  `UiRoot`), and never again while the count stays the same: spec 075 lost the Camp tag on a loaded save this
  way, and its test, which began from no gold, could not see it. Load a save that already has the state.
- **A rule about source text is a `harness` check, never a GUT test.** A GUT test asserts what is shown or
  returned. A standing rule only the source can show (no call to X outside one file, a file under a cap)
  goes in `tools/devkit/`: a row of `RULES` (`rules.py`) that says what to do instead, with an example of the
  mistake in `tools/tests/test_rules.py`, or a row of `CAPS` (`caps.py`). A test that only proves a refactor happened (a name is gone, a call
  moved) is not written: it fails on a harmless rename and catches nothing new; the reviewer reads the diff.
- **`[tests] FAIL` with no test named is a `SCRIPT ERROR` outside every test.** The step fails on any
  `SCRIPT ERROR` in the output. One cause seen: a test helper named after a `Node` callback that runs once
  as a node is made or added (`_init`, `_enter_tree`, `_ready`). GUT makes the script's instance and adds it
  before any `before_each`, so a helper that reads the fight errors there (`_process` and `_physics_process`
  would run every frame instead). Never name a test helper after a `Node` callback.
- **A test cannot reach an `assert` in the code it tests.** A failed `assert` prints `SCRIPT ERROR:
  Assertion failed`, which fails the `tests` step whatever GUT's asserts say, and returns from the function
  there. Put the error a test checks in a `push_error` (`assert_push_error`) on a path the test takes, and
  the `assert` on a path it does not (`CharacterSprite.for_monster` pushes the error naming a
  monster with no script and returns null; `MonsterLife.make` asserts).
- **Two `StringName`s compare by where they are stored, not by their letters.** `a.name < b.name` (a
  node's name is a `StringName`) sorts in an order that changes from one process to the next, so a test
  that sorts parts that way and hashes what it reads passes once and fails the next run. Compare
  `String(a.name) < String(b.name)`.
- **`check` runs each lint on the repository once.** A tool test tries the lint on a made-up tree
  (`TempFolder` and `TempRepo` in `tools/tests/support.py`); it does not run it on the repository again, and it does
  not call a real step that runs the tool tests (patch `shell.run` or `godot.headless` and read the commands, as
  `test_tool_tests.py` does).
- **A cleared room refills in seconds near the surface, and the view forgets it.** A room of stage 1 holds
  monsters again 5 seconds after it is cleared (`DepthTiming.respawn_seconds_at`, rising with depth), and a lit room
  the party is not in that holds monsters goes black, its torches out (spec 099). A test that walks on and
  then expects a room behind to be lit or seen must keep it cleared
  (`expedition._chambers[Vector2i(stage, room)].cleared_tick = sim.tick`), and one that wants it to refill
  sets that tick far back instead of waiting. A point "in an unseen place" within `Ambience.PARTY_RADIUS` of
  the party's light is not black: measure further off.

## Small traps

- GUT's own window (its `TestOutput` panel) lies under the game in the same viewport. A real click
  that nothing of the game stops (on the world, or through the moment's banner, which takes no
  click) lands on it, and the panel keeps the keyboard focus. Every later test in that process
  then loses Tab to focus moving (`test_113`'s "Tab never opens the bench", seen only in one CI
  shard). `MainFixture._click_ui` lets go of a focus taken outside the UI layer. A test that clicks
  through by `ColonyTest.click` does the same: `get_viewport().gui_get_focus_owner()`, then
  `release_focus()`.

- GUT fails a test on a `push_error` it did not expect: a test that asks for something unknown on
  purpose (an unknown colour) follows it with `assert_push_error("<part of the message>")`.
- A `Main` with a save store (`MainFixture._main_of`, `_party_of`) saves as it is freed, and `push_error`s a
  state `Simulation.save_problems` refuses (300 paragon ranks at level 60). A test that builds an impossible
  state sets `main.save_store = null` first. Ask `assert_push_error` before `assert_push_error_count`: the
  count claims every error, and the text is then not found.
- A lambda of more than one line as a dictionary's value (`"x": func(d) -> void:` with its body
  on the lines under it) breaks `gdformat`: `dev.py format` copies every `##` comment of the file
  into that spot, more each run, and the test still parses. Keep a table's lambdas on one line, or
  name a static function and put it in the table (`test_239`'s R1), and look at `git diff` after
  formatting.
- A helper's name can clash with a fixture's member (`_ui` on `HudFixture` is a parse error,
  "Member is not a function") or be the third copy of one two tests already have (`_named`,
  `_particles`), which `harness` fails: search `tests/` for the name first.
- A throwaway shot script that calls a static function through an instance gives a plain grey
  shot: `godot_console --headless --path . --check-only -s res://.shots/<script>.gd` prints the
  error.

A test's `UiTip` follows no mouse, so `mouse_move` alone hovers nothing: a test of tips calls
`main.ui.tip.point_at(<UI point>)` itself (it skips a control a clipping parent hides at that point).
`ScrollContainer.scroll_vertical` is clamped to the bar's maximum: to scroll a row partly out, pick a
row near the top, or the scroll silently stops short.

`gut.p()` output does not reach `dev.py test`'s summary: to read a number while measuring, assert it
equal to an impossible value in a scratch test and delete the test after. A test that gives XP or a
reward outside a step drains `sim.expedition.drain_events()` for the events: `Simulation.drain_events()`
holds only what `step()` moved across.

A count of draws against the shared clock (`UiBar.step()`, `FramePiece.blink_dim()`) reads the turn
where the drawer reads it and starts a frame after setting the clock. `UiRoot._process` runs the clock
on by the frame's real time after the window contents advance, so a test that reads the blink after
`await process_frame` is ahead of whatever `hud.advance` redraws: a turn in that sliver is drawn and
not counted (test_216's R8 failed three CI runs by one draw this way). Set the clock (`to_blink_whole`,
`to_bar_step`), play one frame uncounted, connect the draw hooks, and read the turn right after the
advance that redraws the thing, not after the await (`test_216`'s `_draws_over`).

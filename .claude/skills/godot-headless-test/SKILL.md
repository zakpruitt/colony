---
name: godot-headless-test
description: Write, fix or read Colony's GUT tests (tests/unit, tests/acceptance) and diagnose failures of `python tools/dev.py check` or `test`. Use when adding an acceptance or unit test, when a test fails or prints SCRIPT ERROR, when a test passes with broken code, or when a check step fails in CI but not locally.
---

# Headless tests in Colony

Tests are GUT 9 scripts: functions named `test_*`, in files named `test_*.gd` under `tests/`. The suite
runs as several Godot processes at once, each with its own part of the scripts, so which scripts share a
process (and its statics) depends on the machine: a test must pass whatever ran before it.

## Start from `ColonyTest`

Every test script `extends ColonyTest` (`tests/colony_test.gd`), directly or through a per-spec
base; `check`'s `harness` step fails on one under `tests/unit` or `tests/acceptance` that does not. `colony_test.gd` stands at 984 lines, the most a test file may hold (spec 081's R4, run only by a
full `check`, so `--only=format,harness,compile` passes without it): a line added there,
a parameter too, is a line taken out of it elsewhere, or the helper goes on a fixture. It holds
what the tests used to copy:

| Helper | Does |
|---|---|
| `press(keycode, shift = false)` | presses and releases a key, pushed into the viewport |
| `mouse_move(at, held = false)` | moves the mouse, in the world's 640x360 pixels |
| `mouse_button(at, pressed, button = LEFT)` | one press or release |
| `click(at, button = LEFT)` | moves there and clicks; the mouse stays (move it away yourself if a hover would get in the way) |
| `raise(hero, level)` / `raise_party(simulation, level)` | gains a level's experience (levelling up as in play) and full health |
| `set_level_keeping_health(hero, level)` | sets level and experience outright: no levelling up, health untouched |
| `set_party_level(simulation, level)` | the same for the whole party, then full health |
| `step_until(simulation, done, limit)` | steps until `done` is true, checking first; fails the test after `limit` ticks |
| `make_main()` | the main scene, instantiated, not in the tree, no save store or settings |
| `save_path(tag = "", extension = "save")` | a per-process file under `user://`, deleted with its `.bak` and `.tmp` after each test and after the last |
| `before_guardian(simulation, depth, back, reached, held)` | the party just short of `depth`'s guardian, walking in, auto-push off |
| `run_ticks(simulation, ticks)`, `ticks_in(seconds)`, `_of_kind(events, kind)` | ticks with their events; seconds as ticks; the events of a kind |
| `LIMIT_TICKS`, `LIMIT_TICKS_10_MIN`, `_5_MIN`, `_3_MIN`, `_90_S` | ceilings for a loop that waits on the simulation |

A new class's tests (specs 117 to 120) share `ColonyTest`'s class helpers: `stand_in`, `_check_paths_win`
and `_path_win_seconds` (the path fight), `_unseen_standing_in` and `_full_party` (every ability seen), each
taking the place the class goes down in (`MAGE_PLACE`, or `CLERIC_PLACE` for a healer). Their built-battle
helpers are not shared, and `_with_ally`, `_run_to_use`, `_strength` and `_lasted` already have two copies
(`test_117` to `test_119`): a fifth class's test that copies one again fails `harness`. Move the helpers you
need into `talent_tree_test_base.gd` (your spec's **Paths** must list it and the files losing their copy), or
write ones of a different shape (`test_120` reads statuses from the fighters and durations from
`STATUS_BEGAN`'s amount, which is the status's ticks).

## Then a fixture (`tests/support/`)

A test that builds more than the simulation extends a fixture instead, which brings the build and the frame:

| Fixture | Reach for it when the test | Gives |
|---|---|---|
| `HudFixture` | drives a World, its CombatEffects and the Hud (and the UI layer) without `Main` | `_build_hud(with_ui, layered)`, `_make_hud(sim, …)`, `_frame(ticks, delta)` over `_frame_parts`, `_step_until(done)`, `_click_at` / `_click`, `_hear_events()` into `_events` |
| `PlayFixture` (a `HudFixture`) | plays frames as the game does, a tick every `FRAMES_PER_TICK` | `_show(sim, with_effects, hurried)`, `_play_frame()`, `_play_until(kind)` |
| `MainFixture` | needs the whole main scene in a UI room (`ROOM_SMALL`, `ROOM_LARGE`) | `_main(room)`, `_frame(main, ticks)` over `_frame_parts`, `_click(main, control)`, `_press`, `_drag` |

Extend one by its path (`extends "res://tests/support/hud_fixture.gd"`): the `harness` step follows
`extends` by path or class name to check every script reaches `ColonyTest`.
Set what a frame moves and how long a wait lasts in `before_each` (`_frame_parts`, `_frame_ticks`,
`_tick_seconds`, `_hud_each_tick`, `_step_limit`, `_mouse_rest`) rather than writing your own `_frame` or
`_step_until`. A shared helper's limit is a claim the test makes ("within ten minutes"): when you move a
script onto a fixture, keep the bounds it had, never the fixture's longer default. `tests/unit/test_fixtures.gd` pins what each one does.

**When a second test needs a helper, put it on the fixture it belongs to, or on `ColonyTest`; do not copy
it.** The `harness` step fails when a function of one name is defined in more than two test scripts; a name
that is really several different helpers is listed in `tools/local_test_helpers.json` with why and the
scripts that define it (another script defining it fails again). A helper
that is one test's alone stays in that file. A copy that does something
slightly different (another step order, a frame of the HUD after) is a local helper built on the shared one,
not a change to the shared one. Do not name a local or a parameter after a `ColonyTest` method (`press`,
`click`): it shadows it, a warning, so an error. A script that overrides `after_each` or `after_all` calls
`super()` in it, or its `save_path` files are left behind. A constant named `MAIN_SCENE` is the base's.

A spec whose tests share more than that gets a base of its own, named `*_test_base.gd` (GUT loads only
`test_*.gd`, so a base named `test_…` is loaded as an empty test), that extends `ColonyTest` or the fixture
its tests need, and holds only that spec's own helpers.

```
python tools/dev.py test                  # all tests, split over several Godot processes at once
python tools/dev.py test --only=test_003  # scripts whose name contains this
python tools/dev.py test --shard=2/4      # the second of four parts, in one process
python tools/dev.py test --jobs=1         # all tests in one process, one script after another
python tools/dev.py test --times          # then the slowest 30 scripts and tests, with seconds
python tools/dev.py test --record-times   # the whole suite, then its seconds into tests/test_times.json
python tools/dev.py check --only=compile,tests
python tools/dev.py check --only=tools --shard=2/4   # the second of four parts of the tool tests that start Godot
```

`test` imports the project before it runs, so a new `class_name` is seen without `dev.py import`. It
splits the scripts into parts of about the same time (by `tests/test_times.json`) and runs each part in
a Godot of its own, all at once: `--jobs=N` says how many, and left out it is one for every two cores,
no more than the free memory holds at 1.5 GB each, eight at most. Ctrl-C, or a part that times out,
stops every Godot the run started. `check` runs its tests the same
way. A failure is printed under its process (`[process 3/8 (alone: test --shard=3/8)]`), and that
shard is the same scripts in the same order: run it to see the failure again. CI runs the suite as four
shards side by side, each in two processes (`--shard=I/4 --jobs=2`). When a job or a part is much
slower than the others, run `test --record-times`: it writes the scripts' seconds into
`tests/test_times.json`. That file names every test script with its seconds (a new script it does not list counts as the middle one of those listed) and
lives under `tests/` because the tests of banned words (spec 141's reads every `.json` under `tools/`)
do not read that folder: a script named for a removed id may be listed there and nowhere else. Tool tests (Python, `tools/tests/`) that start Godot
go in `tools/tests/godot/`, which the `tools` step runs; the `art` step runs the rest and must start
no Godot.

The `tools` step runs each module in a Python of its own and then prints every module's seconds, slowest
first, pass or fail. CI runs them as four jobs, `tool tests 1/4` to `4/4`, split by
`tools/tests/godot/tool_times.json` (a module it does not list counts as the middle one). When one of the
four is much slower than the others, write that file again from a run's own logs, all four in one:
`gh run view <run> --log > .shots/ci.log`, then `python tools/dev.py tool-times .shots/ci.log`.

## What makes a test slow

Measured over the whole suite (spec 186; `test --times` measures it again). Under 2% of the time is
waiting on a clock: the tests already step the thing they test. The time is work, and it is in three
places.

- **Frames played.** A frame of a whole `Main` played by hand (`MainFixture._frame`) is about 4.5 ms and
  a frame of a `World` with a fight in it more than that, so frames are what most slow tests are
  made of. Play the frames the requirement needs: step the simulation alone to the moment (`step_until`, 15 ticks a millisecond), then build
  the view and play only what is watched. Six frames a tick cost six times one: play them only when
  the test is about what happens between ticks.
- **Things built.** A `Main` is about 0.45 s to build (a second for the first in a process), a
  `Simulation` 12 ms. A test that needs the sim alone builds no `Main`, one that needs a HUD takes
  `HudFixture`, and a loop over classes or seeds builds its `Main` once outside the loop when the
  cases cannot leak into each other.
- **Long runs of the simulation.** Ten minutes of a fresh game are 0.4 s, and a late game several
  times that. A test that plays to a milestone over many seeds pays for every seed: keep the seeds
  the requirement names (`PATH_SEEDS`), not more.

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
(`advance(delta)`, `UiBar.tick`). An awaited real frame costs 7 ms headless (a Godot that cannot draw
sleeps 6.9 ms in each), so await the two frames a `_draw` needs, not a hundred. A test over 5 seconds
should be able to say what its last second proves.

## A test must be able to fail

- Write the test before the code and watch it fail because the behaviour is missing. A test that has never
  failed has not been shown to test anything.
- For a change to existing behaviour, put the old value back (copy the file aside; do not `git checkout` over
  uncommitted work), see the test fail, restore.
- Assert the outcome the requirement names. "No error occurred" and "the method was called" are not outcomes.
- A comparison of a count with sums made in the test passes when both are 0. Spec 045's Healing check on the
  last fight passed with healing left out of it, because that fight had no healing; make the test wait for
  data that has something in it (spec 046 found this by breaking the code on purpose).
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
- An "off changes nothing" test compares hashes recorded before the change. If `dev` changes the game after
  you recorded, record again on it with your sim code set aside: commit your work, merge `origin/dev`,
  `git checkout origin/dev -- sim`, run a throwaway recorder test that only uses `Simulation` (one that names
  a `game/` class will not load against the old `sim/`), then `git checkout HEAD -- sim` and delete the
  recorder.
- A change to the default game (tuning, timing) breaks every recorded hash at once, and they are in several
  files with different intervals (016 and 022 every 1500 ticks, 035 every 600, and others since). `grep -rn
  RECORDED_HASHES tests/` and re-run each test's own loop; a later merge can bring in a new one.
- A hash recorded on Windows is checked on CI's Linux, and a float written finer than it needs rounds
  differently there: spec 191's monster fingerprints wrote a clock summed from sixtieths of a second to a
  thousandth (1.512 here, 1.513 on CI) and failed eight monsters on CI alone. Hash what the test is about
  (poses to a hundredth, as `test_161` does; floored pixels), never a running clock; when CI fails a hash
  that passes locally, print the hashed lines in a throwaway commit and compare them line by line.
- `pow()` itself rounds its last digit differently on the two, so a long run's gold drifts: seed 2 over 27
  real hours ended a coin apart in 180,300 with every other number the same (spec 274). A digest of a run
  of more than about 18 hours rounds the gold and leaves out `state_hash`, which holds it.
- A fingerprint that writes a dictionary's `StringName` keys sorts them by `String(a) < String(b)`:
  `a < b` on two `StringName`s compares where the names are interned, so the order (and the hash) moves
  with whichever tests ran first in the process. Spec 199's stage-list walk passed alone and failed among
  the `test_1` scripts until it sorted by text.
- A check of an ability's repeats (`ColonyTest._check_repeats`) only holds while each target outlives
  them, and a party holding every node kills fast. Make the monsters 1000 times tougher with 1 damage and
  let the battle's 90-second limit end the fight (it ends as a loss, every hero falls at once), rather
  than tuning a multiplier that the next stronger class breaks. A watch of N ticks that asserts "no one
  falls" must stop before that limit (900 ticks).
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
- Code under `game/` that asks `World.catching_up()` must be listed in test_076's `CLEARING`, which only
  allows clearing what runs. A view whose `animate` is called by the world gets a `catch_up()` the world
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
- When a test file or `sim/expedition/expedition.gd` is near gdlint's 1000 lines, gdformat may split an edited
  line in two and push it over: run `check --only=format` after every edit there. Python's `write_text` on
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
  To pin a reach against a number measured before a change, measure both with
  `CharacterSprite._created` set to 0 and that sheet's cache entry erased (spec 134's R7), and set the
  count back after.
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
- `python tools/dev.py test` prints only the last 400 lines. For a long failing run, call Godot with GUT
  yourself (`godot --headless --path . -s res://addons/gut/gut_cmdln.gd -gexit -gselect=<part>`) and write
  the whole output to a file to read the failures.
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
- `dev.py test` and `check` print only the last 150 lines of a process that failed, so with
  several failing scripts in one process the summaries of all but the last are cut off, and the
  run looks nearly clean. Run the scripts by `--only=` one at a time, or see the whole of it from a
  scratch script under `.shots/` that sets `dev.tail` to return its output and calls `dev.main()`.
- A test that compares what the world draws with what placed it proves nothing (spec 048 R7). To measure where
  a character's pixels are as drawn, walk its `Sprite2D` parts and map each opaque pixel of the part's
  `AtlasTexture` region through `World.global_transform.affine_inverse() * part.global_transform`
  (`test_038_rough_edges.gd`, `_drawn`).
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
  something once the case changes (`ColonyTest._check_layout_kept`).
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
  rect encloses the control (`talent_tree_test_base.gd`'s `_into_view`).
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
  two later landings overlap (spec 136's R5 first counted 68 "other" rings this way). Ask the pool by
  budget instead (`World.fx.nodes(&"ring")`), as `test_136`'s `_rings` does.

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
  out by hand. Format writes CRLF on Windows; git turns it back to LF (`.gitattributes`). Until then
  the file on disk is CRLF, so a Python edit that matches `"...\n"` text in a file `format` has just
  touched finds nothing (its assert fails, or a plain `replace` silently does nothing): use the Edit
  tool there, or strip the `\r`s first (`sed -i 's/\r$//' <file>`).
- `[format] FAIL` with `max-file-lines`: gdlint caps a file at 1000 lines. A long acceptance file stays
  under it with small helpers (one that returns the amounts of every event of a kind, say) rather than
  repeated `if x.size() == 1:` guards. `tests/acceptance/test_005_expedition_loop.gd` sits at exactly 1000:
  an update there must not add lines. The cap counts for `sim/` too: `sim/expedition/expedition.gd` is near
  it, so put a new rule's arithmetic on its def (spec 025's `QuestDef.reward_at`), not in the expedition.
  When a spec's tests outgrow one file, move the helpers they share into a base with no tests of its own
  (spec 050's `tests/unit/ability_kit_test_base.gd`, which `extends ColonyTest`) and have each test file
  `extends "res://tests/unit/ability_kit_test_base.gd"`; a helper another spec could use goes on
  `ColonyTest` instead. If GUT then says `Ignoring script ... because it does not extend GutTest`, the
  script (or its parent) failed to parse: `check --only=compile` names the line.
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
- `[tests] FAIL`: GUT prints the failing assertion with its file and line above the summary.
- A failing `assert_string_contains(wiki, phrase)` prints the whole text it searched, twice, and `dev.py
  test` shows only the last 400 lines of output: one such failure on the wiki pushes every other failure,
  and the test names, out of view. Look for a phrase in a long text with
  `assert_true(text.contains(phrase), "...: %s" % phrase)` (spec 065).
- `[Failed]: Unexpected Errors ... at line -1` with no message: a `SCRIPT ERROR` (often a parse error in a
  script the test loads, or a freed object touched) that `dev.py test` cut from what it shows. Run GUT
  yourself to see it: `godot_console --headless --path . -s res://addons/gut/gut_cmdln.gd -gexit
  -gselect=test_038 -gunit_test_name=<test>` and grep the output for `SCRIPT ERROR`.
- A test that needs a party that *cannot* do a quest must stay robust to faster levelling (spec 036):
  a level-1 rogue can reach level 2 and learn Lockpicker on one walk. Pick a quest whose microskill comes
  late (a rune stone, Runereader at mage level 4) rather than the locked chest.
- `dev.py test` shows a test's `print` output only when something fails. To read a trace while debugging,
  end the test with a failing assertion, and delete the test (and its `.uid`) afterwards. GUT prints each
  failure twice (as it runs and again in the summary): when you capture a recording this way (an event list
  to compare against later), cut it at the first copy, or you record everything twice.
- A table of cases (`var cases: Array = [[...], ...]`) gives `Variant` elements, and passing `case[1]`
  straight to a typed parameter, or even to `assert_eq`, is an `unsafe_call_argument` error. Copy each into
  a typed local first (`var health: int = case[1]`). A file near gdlint's 1000 lines: write enum values by
  name through a small setter (`_set_all(effect, {"lands": "TARGET"})`) rather than in full.
- `[boot] FAIL`: the main scene printed an error while starting; the line is in the output.
- `[harness] FAIL` says a test does not extend `ColonyTest` though its chain does: the `harness` step reads
  only files git tracks, so a new base or fixture it extends is missing to it. `git add -N <file>` (or add
  it) before running the step.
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
- **A view told by a signal needs a test that starts with the state already there.** A content that
  announces its count during its own setup does so before anything listens (the `Hud` is set up before
  `UiRoot`), and never again while the count stays the same: spec 075 lost the Camp tag on a loaded save this
  way, and its test, which began from no gold, could not see it. Load a save that already has the state.
- **A rule about source text is a `harness` check, never a GUT test.** A GUT test asserts what is shown or
  returned. A standing rule only the source can show (no call to X outside one file, a file under a cap)
  goes in `tools/dev.py`: a check in `rule_problems` that names the file and line and says what to do
  instead, or a row in `CAPS`, with a test in `tools/tests/` that builds a made-up tree with the mistake in
  it (`test_082_text_rules.py`). A test that only proves a refactor happened (a name is gone, a call
  moved) is not written: it fails on a harmless rename and catches nothing new; the reviewer reads the diff.
- **A failing run prints only its last 400 lines.** A test that fails an assert for every seed and stage
  fills them, and the names of the other failing tests are cut off: `Failing Tests 4` with two names in
  sight. Keep the output (`python tools/dev.py test --shard=2/4 > .shots/shard2.log 2>&1`), and when the
  names are still missing run the scripts of that shard one at a time with `--only=`. Do not pipe a shard
  through a `grep` that keeps a few lines round each failure: it loses the same names.
- **`[tests] FAIL` with every test passing is a `SCRIPT ERROR` above the last 400 lines.** The step fails on
  any `SCRIPT ERROR` in the output, and orphan lists push it out of the tail. Run that shard's scripts
  through Godot yourself to see it all, putting the failing shard's I and N where `I, N` stands:
  `python -c "import sys; sys.path.insert(0,'tools'); import dev; print(','.join('res://'+s for s in
  dev.shard_scripts(dev.test_scripts(), I, N)))" > .shots/s.txt`, then `godot_console --headless --path
  . -s res://addons/gut/gut_cmdln.gd -gexit -gconfig= -glog=1 "-gtest=$(cat .shots/s.txt)" >
  .shots/s.log 2>&1`, and search it for `SCRIPT ERROR`. One cause seen: a test helper named after a
  `Node` callback that runs once as a node is made or added (`_init`, `_enter_tree`, `_ready`). GUT
  makes the script's instance and adds it before any `before_each`, so a helper that reads the fight
  errors there (`_process` and `_physics_process` would run every frame instead). Never name a test
  helper after a `Node` callback.
- **A test cannot reach an `assert` in the code it tests.** A failed `assert` prints `SCRIPT ERROR:
  Assertion failed`, which fails the `tests` step whatever GUT's asserts say, and returns from the function
  there. Put the error a test checks in a `push_error` (`assert_push_error`) on a path the test takes, and
  the `assert` on a path it does not (spec 161: `CharacterSprite.for_monster` pushes the error naming a
  monster with no script and returns null; `MonsterLife.make` asserts).
- **Two `StringName`s compare by where they are stored, not by their letters.** `a.name < b.name` (a
  node's name is a `StringName`) sorts in an order that changes from one process to the next, so a test
  that sorts parts that way and hashes what it reads passes once and fails the next run. Compare
  `String(a.name) < String(b.name)`.
- **`check` runs each lint on the repository once.** A tool test tries the lint on a made-up tree; it does
  not run it on the repository again, and it does not call a real step that runs the tool tests (patch
  `dev.run` and read the commands, as `test_077`'s art step test does).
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
- `ColonyTest` is two under gdlint's cap of public methods: a new shared helper there is `static`
  or private. A test that defines the same name with other parameters then fails to compile, so
  search `tests/` for the name first. The blink clock's helpers are `to_blink_whole`,
  `to_blink_dim` and `to_bar_step`; waiting for a draw is `_frames`.

To reuse a static helper of another test script, call it as `preload(...).call(&"name", ...)`: a direct
call on the preloaded `GDScript` is a typing error, so the script does not load.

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

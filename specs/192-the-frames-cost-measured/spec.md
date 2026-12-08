# 192 — The frame's cost, measured by one command

- **Status:** landed (provisional)
- **Milestone:** M11
- **Depends on:** 075, 076, 080
- **Pull request:** [#189](https://github.com/zakpruitt/colony/pull/189)

## Intent

`CLAUDE.md` says to measure a stutter, not guess, and then describes a throwaway script each
session writes again under `.shots/`. The lead's copy, run for a minute on Zak's level-60 save on
2026-12-08, showed about 2.1 ms of script a frame (`World.sync` 0.93, the `Hud` 0.63, the ambience
0.27, the heroes' sparks 0.11 and ribbons 0.09), another millisecond in `_draw` (the ribbons 0.69,
`AmbienceLevel` 0.23) and one frame of 25 ms in `World.sync` as a fight began. Nobody can say
which lines those are without writing the script once more. This spec makes the measuring a
command, so the specs that cut the cost can name what they cut and show it. Nothing the game does
changes.

## Requirements

- **R1. One command measures a played game.** `python tools/dev.py perf` runs the main scene
  headless for `--seconds` of real time (default 60) at `--speed` (1, 2 or 4; default 1), from
  `--save=<file>` (a save file, read and never written) or, without one, from a new winding game
  of `--seed` (default 7) whose party is raised to `--level` (default 60) with every node taken,
  and prints one JSON object. It writes no save, settings or window file, and leaves the player's
  own untouched.
- **R2. The table says where a frame's script time goes.** The JSON holds, for the run: the
  frames counted, and the average and the worst milliseconds a frame of each part. The parts are
  the driver, `World.sync`, the effects, every other script's `_process` by script name, each
  listener of `World.sim_event` by script and by event kind, and each script's `_draw` by script
  name (calls a frame and estimated time). The sum of the parts is given as `script_ms`. The first
  30 frames are left out.
- **R3. It names what is inside the two largest.** `World.sync` and `Hud.advance` are each broken
  into their steps (for `World.sync`: catching up with the state, showing events, settling and
  removing, the class drawers, the camp and the quests, following, acting, advancing the
  sprites, the ambience, the camera, the bubbles; for `Hud.advance`: the hero frames, the
  journal, each frame piece by script, the gold and the depth, the shop, the hero windows, the
  goals, the tally, the area map, the layout, the defeat note, the tip, the veil), each with its
  average and worst. The steps are timed from outside: `game/` gains no timer, counter or branch
  for it. If a step cannot be timed from outside, the lane says so in the pull request and the
  table gives the nearest whole it can.
- **R4. It lists the slow frames.** Every frame whose `script_ms` is over `--slow` (default 8)
  is listed with its number, its milliseconds, its three largest parts and the kinds of event
  heard in it; at most 50.
- **R5. `--top=N`** prints, instead of JSON, the N largest parts as a table a person reads.
- **R6. The docs point at it.** `CLAUDE.md`'s "Measuring a stutter" and its Commands table say to
  run it, keep only the traps that still hold, and drop the instructions for writing the script
  by hand.

## Interfaces

```
python tools/dev.py perf [--save=<file>] [--seed=7] [--level=60] [--seconds=60] [--speed=1]
                         [--slow=8] [--top=N]
```

The Godot script it runs lives in `tools/godot/`. A model of the measuring (a `Main` subclass that
turns off the driver's, the world's and the effects' processing and calls them itself, and wraps
each `sim_event` listener) is described in `CLAUDE.md` today; the lead's copy is on this machine
(see the brief).

## Acceptance

| Requirement | Test | What it shows |
|---|---|---|
| R1, R2 | `tools/tests/godot/test_192_perf_command.py` | `perf --seconds=5` exits 0 and prints JSON with `frames` above 30, `script_ms`, and parts named for the driver, `World.sync`, `hud.gd` and at least one `_draw`; the sum of the parts' averages is `script_ms` within 1% |
| R1 | the same file | Run with `--save` pointing at a save the test wrote, the file's bytes are unchanged after, and no file appears beside it |
| R3 | the same file | The steps of `World.sync` sum to its average within 10%, and so do `Hud.advance`'s |
| R4 | the same file | With `--slow=0` every frame counted is listed, up to 50 |
| R5 | `tools/tests/test_192_perf_table.py` | The table made from a made-up JSON: sorted, N rows |
| R6 | read by the reviewer | |

In the pull request: the table from a 60-second run at speed 1 and at speed 4 on the lane's
machine.

## Out of scope

- Making anything faster. No file under `game/` or `sim/` changes.
- A check step or a test that fails on a timing: timings differ by machine.

## Paths

- `tools/dev.py`, `tools/godot/perf.gd` (and scripts beside it that it needs)
- `tools/tests/test_192_perf_table.py`, `tools/tests/godot/test_192_perf_command.py`
- `CLAUDE.md`, `docs/wiki/technical.html` (the command, if the page lists commands)

## Open questions

None.

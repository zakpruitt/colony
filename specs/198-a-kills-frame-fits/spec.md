# 198 — A kill's frame fits

- **Status:** landed (provisional); R5 not met, see the pull request
- **Milestone:** M11
- **Depends on:** 192, 193, 194, 195, 200, 202
- **Pull request:** [#203](https://github.com/zakpruitt/colony/pull/203)

## Intent

With the stalls gone (spec 193) and the still frame cheaper (spec 194), the frames a player still
feels are the busiest ones of a fight: a kill, or a cast that lands on several monsters. On Zak's
level-60 save they hold 15 to 35 events and cost 12 to 20 ms of script at speed 1 and 19 to 25 ms
at speed 4, of a frame's 16.7 ms. No part of one is large any more. The cost is the number of
small things done once an event: each of the 26 listeners on `World.sim_event` is called for
every event and most return at once, the combat effects answer four hits, a dozen gains of
experience and three of gold, a dozen statuses end, and the frame's panels take in the result.
This spec finds where those frames spend their time and takes it out, without putting anything
off to a later frame. Nothing the game shows changes.

## What was measured

At the pace, after spec 202 (`dev` at a8b0df7), six runs of `perf --save=<the level-60 save>
--seconds=120` (the lead's scratch `perf202/`): `script_ms` 1.90 to 1.99. Of the frames over 12 ms,
0 to 6 a run hold events (a kill or a cast landing), the worst 15 to 24 ms, its largest part
`combat_effects.gd` on `HIT` (up to 9.9 ms in one frame); `XP_GAINED` reaches 2.3 ms. Another 2 to
10 a run hold no event at all and their largest part is anything (`hero_sparks.gd`'s process, the
ambience, a frame's draw, `World.sync` with no stage change): hiccups of the machine, the same on
either build, and not this spec's.

The tables below are from before spec 200, at the old speeds 1 and 4; the pace is between them
(15 ticks a second, where speed 1 was 10 and speed 4 was 40).

`python tools/dev.py perf --save=<the level-60 save> --seconds=120`, on `dev` after spec 194
(tables in the lead's `.shots/194/`, `after_s1f.json` and `after_s4f.json`), frames after the
first 5 seconds:

| Speed | Frames over 8 ms | Over 12 ms | Over 16 ms | Worst that holds no stage change |
|---|---|---|---|---|
| 1 | 42 | 8 | 1 | 20.5 ms |
| 4 | 50 | 37 | 13 | 25.4 ms |

| A frame at speed 1 | Script | Its three largest parts | Heard in it |
|---|---|---|---|
| Three kills | 20.5 ms | `combat_effects.gd` on `HIT` 3.6, `World.sync` 2.8, `combat_effects.gd` on `DIED` 1.7: 8.1 of 20.5 | `HIT` x4, `DIED` x3, `XP_GAINED` x12, `GOLD_GAINED` x3, `STATUS_ENDED` x9 |
| A cast landing | 15.8 ms | `HIT` 2.4, `World.sync` 2.3, the Knight's drawer's draw 1.3: 6.0 of 15.8 | `ABILITY_USED` x2, `STATUS_BEGAN` x16, `HIT` x4, `EFFECT_LAID` x2 |
| A fight's last kill | 15.2 ms | `World.sync` 3.7, the frame 2.2, `HIT` 1.8: 7.7 of 15.2 | `HIT`, `DIED`, `XP_GAINED` x4, `GOLD_GAINED`, `STATUS_ENDED` x10, `ENCOUNTER_ENDED` |

In each, the three largest parts are about half; the other half is spread over parts under
1 ms. The worst a listener takes for one kind in a frame: `combat_effects.gd` on `HIT` 4.2 ms
(3.8 at speed 4), on `HEALED` 3.8 at speed 4, on `GOLD_GAINED` 2.2, on `XP_GAINED` 2.2;
`tally_window.gd` on `HEALED` 2.1; `loop_beats.gd` on `LEVEL_UP` 2.3.

## Requirements

- **R1. The cost is found first.** At the pace, for the five worst frames of a 120 s run, the pull request accounts for at least 85% of the frame's script time by name
  (each listener by kind with its count of calls, the cost of the calls that return at once,
  the steps of `World.sync` and `Hud.advance`, each `_draw` and `_process`), measured with a
  clock in a throwaway copy under `.shots/`, and says of each cost whether it is once an event,
  once a frame or once a thing showing.
- **R2. An event reaches only who hears its kind.** A listener says which kinds it hears as it
  connects, and is called for no other: one home for the connecting (the lane names it; on
  `World`, beside `sim_event`), used by every listener under `game/`, with the order listeners
  hear an event in kept as it is today (the pull request lists the order before and after). A
  `harness` rule fails a `sim_event.connect` under `game/` outside that home. Tests and tools
  may still connect to `sim_event` itself, which is sent as today.
- **R3. What is worked out once an event and is the same for the next is worked out once a
  frame or kept.** Named by R1; at the least the lane looks at: the numbers of several hits on
  one target in one frame, the experience motes of one kill (four heroes, one origin), a dozen
  statuses ending in one frame (marks, frames, the tally), the panels of the frame taking in a
  kill, and the tally's and the journal's rows.
- **R4. Nothing is put off and nothing is dropped.** Every effect, number, mote, coin, sound and
  word that a frame starts today starts in the same frame, at the same place, with the same
  values; no budget is lowered. Every existing test passes unedited, save a line that connects
  to `sim_event` in a way R2 moves.
- **R5. The frames fit, at the one pace.** The game has one pace (spec 200), so there is one
  bar. In three side-by-side pairs of `perf --save=<the level-60 save> --seconds=120`, frames
  after the first 5 seconds that hold events: none is over 12 ms of script, and no listener
  takes over 3 ms for one kind in a frame. `script_ms` is no higher. A frame that holds no event
  is not counted (see "What was measured"). The base is the pull request's own runs of `dev`; if a bar cannot be met without breaking R4, the lane stops short of it
  and the pull request says by how much and where the rest is, with R1's account of that
  frame after the change.
- **R6. Written down.** `CLAUDE.md`'s paragraph on hot code and its paragraph on a view that
  reacts to events say how a listener connects and what was found; `docs/architecture.md` and
  `docs/standards.md` (a row "A view that hears events") follow.

## Acceptance

In `tests/acceptance/test_198_a_kills_frame_fits.gd` and `tools/tests/`.

| Requirement | Test | What it shows |
|---|---|---|
| R2 | `test_r2_a_listener_hears_only_its_kinds` | A listener connected for two kinds is called for those and no other over a played fight; one connected for every kind hears all |
| R2 | `test_r2_listeners_hear_in_the_order_they_did` | Written first and seen to pass on the unchanged code: over a played fight with a kill, a cast and a quest, the order in which the game's listeners are called for each event (recorded by a spy on each, by script name) is as recorded |
| R2 | `tools/tests/` beside the rules' other tests | A made-up script under `game/` that connects to `sim_event` itself fails the step, naming the file and line |
| R3 | `test_r3_…` named for what R1 finds | Each thing found: a counter beside the work (as `NumberPlace.arcs_made` is) rises once a frame, not once an event, in a frame built to hold several |
| R4 | `test_r4_a_kills_frame_starts_what_it_did` | Written first and seen to pass on the unchanged code: for a frame given four hits on two targets, three deaths, twelve gains of experience, three of gold and a dozen statuses ending, a fingerprint of everything on the effects layer and in the pool after it (each text's words, place and colour name, each particle's and coin's and mote's place and velocity, the sounds asked for), and of the frame's panels' words; and the same for a cast landing on four |
| R4 | the suite | |
| R1, R5 | the tables in the pull request | |

For the lead to look at: the showcase's fight moments and a kill at level 60, shot before and
after.

## Out of scope

- The stage change (spec 195).
- What any effect looks like, how many there are, and when they start.
- The simulation: how many events a tick sends.

## Paths

- `game/world/world.gd` (the connecting: a small script beside `World` that `World` holds)
- every script under `game/` that connects to `sim_event`, for its connecting and for what R1
  finds in it; `game/effects/`, `game/hud/`, `game/ui/frame/`, `game/ui/windows/tally_window.gd`,
  `game/ui/windows/journal_window.gd`, `game/audio/`
- `tools/dev.py` (the rule), `tools/tests/`, `tools/godot/perf.gd`, `perf_meter.gd` and
  `perf_steps.gd` (which time each listener: they follow the new connecting)
- `tests/acceptance/test_198_a_kills_frame_fits.gd`; any test only on a line R2 moves
- `CLAUDE.md`, `docs/architecture.md`, `docs/standards.md`

## Open questions

None.

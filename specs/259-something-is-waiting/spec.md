# 259 — Something is waiting

- **Status:** in-progress, provisional
- **Milestone:** Camp works
- **Depends on:** 254, 256, 257
- **Pull request:** —

## Intent

The camp works ask for a look every couple of hours, so the game says when there is something to do: the Camp
button counts a hero back with a haul, an idle kiln and a Beacon stage that can be paid, the tab that holds
each is marked, and the "While you were away" report says what the works did and what now waits.

## Requirements

- **R1. The Camp button counts what waits.** Its count is what it is today plus: each hero back with a haul
  (`Gathering.waiting()`); 1 while a built kiln is idle and a batch can be queued (`Works.idle` and
  `Works.can_queue`); 1 while the Beacon's next stage can be paid (`Works.can_raise`). As today, it shows
  nothing while the Camp is open.
- **R2. The tab is marked.** The Heroes tab's button carries a marker (as the hero window's tabs carry
  theirs) with the number of heroes back; the Works tab's with 1 or 2 for the idle kiln and the stage. A
  marker shows with the Camp open, also on the tab shown, and goes when its count is 0.
- **R3. The away report tells the works.** `AwayReport` counts, over the replay: trips ended, batches fired
  and the firebrick they made. The report's story gains, each only when it has something to say:
  - "2 heroes came back from gathering." ("A hero came back from gathering." for one)
  - "The kiln fired 3 batches: 30 firebrick." ("a batch" for one)
  - and, last, what waits when the replay ends, in `gold`: "The kiln stands idle.", and "The Beacon's Tower
    can be built." with the next stage's name.
- **R4. It follows the simulation and is cheap.** The counts are worked out when an event that can move them
  is heard (`TRIP_ENDED`, `TRIP_COLLECTED`, `BATCH_QUEUED`, `BATCH_FIRED`, `WORKSHOP_BUILT`,
  `GREAT_WORK_RAISED`, and the resources or firebrick a queue or a stage needs changing), and at setup, not
  every frame: 60 still frames ask the works nothing. A save loaded with a hero back shows the count on the
  first frame.
- **R5. Nothing counted changes.** No file under `sim/` or `data/` changes.

## Interfaces

```gdscript
# game/save/away_report.gd
var trips_ended: int
var batches_fired: int
var firebrick_made: int

# game/ui/windows/shop_window.gd
## What waits on each tab: heroes back, and the idle kiln plus the payable stage.
func heroes_waiting() -> int
func works_waiting() -> int
```

The events are heard through the listener `ShopWindow` already has (its kinds grow); no new listener of the
world's is added.

## Acceptance

`tests/acceptance/test_259_something_is_waiting.gd`, extending `MainFixture`, one test a requirement: R1 the
count with nothing, with one hero back, an idle kiln with and without the clay for a batch, a payable stage,
all three, and none shown while open; R2 each tab's marker at 0, 1 and 2; R3 a replay of four hours with a
trip ending and two batches firing words those lines, one of each words the singular, and a replay with
neither adds no line; R4 the works asked nothing in 60 still frames, and a loaded save's first frame; R5 the
hash of an hour.

## Out of scope

A sound, a banner or a journal line for a trip or a batch. A notification outside the game. Collecting or
queueing from the report.

## Paths

- `game/ui/windows/shop_window.gd`, `game/ui/windows/works_tab.gd`, `game/ui/windows/roster_tab.gd`
- `game/save/away_report.gd`, `game/save/away_replay.gd`, `game/hud/away_story.gd`
- `tests/acceptance/test_259_something_is_waiting.gd`; an older test that pins the Camp button's count or the
  report's lines, only where it does, each named in the pull request
- `game/dev/showcase_moments.gd` only if a moment of the report must show the new lines
- `docs/architecture.md`, `docs/guides/ui.md`, `docs/wiki/`

## Open questions

None.

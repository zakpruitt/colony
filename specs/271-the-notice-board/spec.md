# 271 — The notice board, in the simulation

- **Status:** provisional
- **Milestone:** Camp, second round
- **Depends on:** 248, 255, 264, 268
- **Pull request:** —

Status is one of `draft`, `approved (YYYY-MM-DD)`, `provisional`, `in-progress`, `landed`.

## Intent

The run feeds the camp, but the camp never asks anything of the run. After this the camp keeps a notice
board of three requests, each a small job for the party in the labyrinth (kill so many in an area, bring
down champions, open caches, finish quests, beat a guardian again) with a reward the camp pays when the
player hands it in. A request done waits to be handed in, and a new one is pinned an hour of play after,
so the board is one more reason to look in and gives a session a direction. This is the simulation's
half; the next spec shows the board.

## Requirements

- **R1. Requests, as data.** `data/requests/` holds `RequestDef` resources. A request has an id, a
  `line` (who asks and why, one sentence of 70 characters at most, with `{area}` where its area is
  named), a `kind`, a `count`, a `weight`, and a reward: `gold_kills` (gold worth that many average
  kills of the stage the party is on when it is handed in, as a cache's gold is counted) and optionally
  `material` and `material_count`. Kinds and the first requests, every number tunable data:

  | kind | Counts, in the request's area | First requests (count, gold in kills, material) |
  |---|---|---|
  | `KILLS` | monsters killed | 120 (40); 300 (110, 3 tonics) |
  | `CHAMPIONS` | champions slain | 2 (60); 5 (160, 5 firebrick) |
  | `CACHES` | caches opened | 3 (50); 8 (150, 3 tonics) |
  | `QUESTS` | quests done | 4 (50); 10 (140, 5 firebrick) |
  | `GUARDIAN` | the area's guardian slain | 1 (120, 3 tonics) |

  Each kind has at least two different lines among its requests (nine requests and more are welcome,
  the lane writes the lines in the tales' voice). `validate()` refuses an unknown kind or material, a
  count or weight below 1, an empty line and a material count without a material.
- **R2. The board.** The board opens the first time a guardian is beaten (before, it holds nothing and
  nothing is counted). It has three places. An empty place whose wait is over takes a request drawn by
  weight from those not on the board, with an area drawn evenly from the open ones (a `GUARDIAN`
  request only for an area whose guardian has been beaten; a request whose material no built workshop
  makes is not drawn), with `REQUEST_POSTED`. The three places fill as the board opens. Draws are made
  from a `SimRng` of the game's seed, the place and the tick, forked for nothing else.
- **R3. Counting.** A posted request counts what happens in its area from the step after it is posted:
  each monster killed, champion slain, cache opened, quest done or guardian slain there, whoever the
  four are and through time away. Nothing before it was posted counts, and nothing counts past its
  count. On the step it reaches its count it is done, with `REQUEST_DONE`, and waits.
- **R4. Handing in.** `Requests.hand_in(place)` on a done request pays its reward on the next step, with
  `REQUEST_PAID`: the gold to the party, the material into the works' store. The place is then empty for
  60 game minutes, after which R2 fills it. Handing in a request not done, or an empty place, does
  nothing. A done request waits for any length of time.
- **R5. Taking one down.** `Requests.dismiss(place)` on a request not done empties its place on the next
  step, with `REQUEST_DISMISSED`, and the place waits 180 game minutes. A done request cannot be
  dismissed.
- **R6. Asked.** For each place: the request's id (`&""` when empty), its area, how far it is and its
  count, whether it is done, the ticks until an empty place fills, and what handing it in now would
  pay in gold. `Requests.waiting()` is how many are done and not handed in.
- **R7. Saved, and old saves load.** The board is saved under `requests` (open or not, and a place's
  request, area, progress and wait), written only once it is open. The save version stays 13; a save
  without it loads with the board shut, and opens it at once if a guardian is already beaten in that
  save. Each bad value is refused with a problem naming the field. A simulation whose board is shut has
  the state hash it has today.
- **R8. What does not change.** Nothing of a fight, a drop or a price reads the board. Two runs of one
  seed, one handing in every request and one handing in none, differ only in gold, the store and the
  board.

## Interfaces

```gdscript
# sim/defs/request_def.gd
class_name RequestDef
extends ContentDef
enum Kind { KILLS, CHAMPIONS, CACHES, QUESTS, GUARDIAN }
@export var id: StringName
@export var line: String
@export var kind: Kind
@export var count: int
@export var weight: int
@export var gold_kills: int
@export var material: StringName = &""
@export var material_count: int = 0

# sim/defs/content.gd
static func request(id: StringName) -> RequestDef
static func request_ids() -> Array[StringName]    # by id

# sim/party/requests.gd
class_name Requests
extends RefCounted
const PLACES: int = 3
func hand_in(place: int) -> void
func dismiss(place: int) -> void
func is_open() -> bool
func request_at(place: int) -> StringName
func area_at(place: int) -> StringName
func progress_at(place: int) -> int
func done_at(place: int) -> bool
func wait_at(place: int) -> int
func gold_at(place: int) -> int
func waiting() -> int
func hash_parts() -> Array

# sim/simulation.gd
var requests: Requests     # sees each step's events after the expedition has stepped

# sim/sim_event.gd, added after the last kind; source_id is the place for all four
REQUEST_POSTED,      # target_id: the request's place in Content.request_ids()
REQUEST_DONE,
REQUEST_PAID,        # amount: the gold paid
REQUEST_DISMISSED,
```

`sim/request_save.gd` (`RequestSave`, as `TripSave`). How the board learns of a kill, a cache or a
quest (the step's events, or a call from where each is counted) is the lane's, with one rule: nothing
is counted twice and nothing is added to `Expedition` (it is at its caps: `docs/guides/caps.md`).

## Acceptance

`tests/acceptance/test_271_the_notice_board.gd`, one test a requirement:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_requests_as_data` | The kinds and counts of the table are in the data; each validates; each refusal |
| R2 | `test_r2_the_board` | Shut and empty before a guardian falls; three posted on the step after, all different, each area open; no `GUARDIAN` request for an unbeaten area; no request paying a material nothing makes; twins of one seed post the same |
| R3 | `test_r3_counting` | For each kind, the thing done in the request's area moves it by one and in another area by none; what happened before posting is not counted; done on the step of the last, with the event, and no further |
| R4 | `test_r4_handing_in` | Gold and material given, the event, the place empty for 60 game minutes and filled on the tick after; a hand-in of one not done does nothing; a done one still waits 100,000 ticks later |
| R5 | `test_r5_taking_one_down` | Dismissed, empty for 180 game minutes, then filled; a done one is not dismissed |
| R6 | `test_r6_asked` | Each answer for an empty place, one in progress and one done |
| R7 | `test_r7_saved` | A board with one in progress, one done and one waiting loads the same through JSON; an old save with a beaten guardian opens the board; refusals by name; a shut board's hash and save keys are today's |
| R8 | `test_r8_unchanged` | The two runs' party levels, depth and resources are equal after 30 game minutes |

## Out of scope

Anything on screen (the next spec: a Board tab, the goals list, the camp's board). Requests that ask
for resources, for a stage reached or a hero's level; chains of requests; a reward that is an item, a
pet or a look; more than three places; the `sim` tool's player and `docs/balance.md` (the balance spec).

## Paths

- `sim/party/requests.gd`, `sim/request_save.gd`, `sim/defs/request_def.gd` (new), `data/requests/` (new)
- `sim/defs/content.gd`, `sim/simulation.gd`, `sim/sim_event.gd`, `sim/party/works.gd` (a material paid
  in), and under `sim/expedition/` only a call where a kill, a cache or a quest is already counted, if
  the step's events do not say enough
- `tests/acceptance/test_271_the_notice_board.gd`, `tests/unit/test_save_progress.gd`
- `tools/tests/godot/test_260_the_works_in_a_run.py`, only its `PLAYER_SHA`, and only once the lane has
  shown that a plain run's summary differs from `dev`'s in `state_hash` alone (the board is in the hash
  once it is open)
- `docs/architecture.md`, `docs/guides/simulation.md`, `docs/standards.md`, `docs/wiki/`

## Open questions

None.

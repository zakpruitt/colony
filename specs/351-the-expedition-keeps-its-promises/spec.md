# 351 — The expedition keeps its promises

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 025, 093, 310, 348, 358
- **Pull request:** [#363](https://github.com/zakpruitt/colony/pull/363)

## Intent

A close read of `sim/expedition/` and `sim/labyrinth/` found the loop sound in most of what it does
and wrong in four places a player meets.

A quest nobody in the party can do is marked missed and never leaves, so its room never fills again.
Every other plain room rolls a quest three times in ten on each refill, so one by one the rooms of a
stage draw a quest the party cannot do and go dead. A level-24 party held on Mossy Hollow 4 for 8 game
hours with the Knight's skill changed from Strongarm to Trapspotter had all 6 of its plain rooms dead
by the third hour and earned 14,811 gold against 33,969 (seed 1; 35,233 against 45,011 on seed 2).
Since a hero's skill became the player's choice this is easy to reach, and any party without a Knight
starts there.

A side path the party can open is passed by when a fight carries the front hero beyond it: the party
gathers where that hero stands, and only paths ahead are looked for. In six runs of 10 game hours, 127
of 444 won fights with an openable gate still ahead in the room jumped it.

On the first stages a cleared room fills again around a party still standing in it (stage 1 refills in
5 seconds, a rest takes up to 25), and the party walks out through monsters that never fight: 21 to 87
times in 10 game hours.

A swap asked for on the Heroes tab says `At the next Camp`, and a strong party hardly camps: the
longest wait measured was 69 real minutes, the average 3 to 14. A losing party does not camp either:
a swap asked for at the first wipe on the Bold pace was never made in 290 game minutes and 26 more
losses (seeds 1 and 2), though every hero is healed and standing at each revival.

## Requirements

- **R1. A quest nobody can do does not close its room.** It waits, as today, for as long as a cleared
  room on its stage takes to refill, and a hero able to do it who comes by in that time does it. Then
  it is gone, and the room fills again as a cleared room does (monsters, or another quest). The miss
  is still told once. The hazard, which clears itself at once, is unchanged. The view follows: a quest that
  comes with the refill is shown as any newly met quest is, not as one already known (today
  `QuestReveal` reads the room's `missed` flag, which is cleared only when a step moves the record
  on), and a room that draws the same quest again gets a new prop, not the old one left standing
  (`QuestProps.scan` compares the quest's id alone).
- **R2. A gate passed in a fight is still taken.** When a won fight leaves the party beyond a side
  path it can open and that still holds its cache (between where the party stood as the fight began
  and where it gathers after), the party goes back to it as it does for a path reached before its room
  was clear. Under Press on it does not.
- **R3. A room does not fill again around the party.** A cleared room's time to refill still counts
  while the party stands in it, and it fills only once the party has left. "Has this cleared room
  refilled yet" is asked in one place (it is written out five times in `chambers.gd` and
  `chamber_rules.gd`, one of them reaching into `Chambers`' private records).
- **R4. A waiting swap is made soon.** A swap that waits is made at the first of these: the party's
  next camp, as today; the moment it stands up after a wipe; the moment it sets out on a journey. And
  while a swap waits, the party makes camp after its next won fight, hurt or not, and the swap is made
  there. A camp of one tick is a flicker on screen (its fire is a tenth laid when it is struck, and
  a rest begun and ended inside one frame shows no camp at all), so a camp made for a swap lasts at
  least a fixed short time, a constant in `sim/` in game seconds, long enough for the camp to be
  laid out and the newcomer seen arriving: the lane sets it from a clip and says what it chose. A
  hero swapped in at a revival is not shown rising from the ground with those who fell. A party
  with no swap waiting rests exactly as today.
- **R5. Nothing only a test calls.** `PartyOrders.short_of`, `LabyrinthLevel.shaft_chamber` and
  `LabyrinthLevel.chamber_at` go; their tests ask `short_of_stretch` and `StageCourse.chamber_at`.
  Each is searched for in `sim/`, `game/` and `tools/` first; one with a caller there stays and the
  pull request says so.
- **R6. The wiki says what happens.** `docs/wiki/loop.html` on a quest nobody can do and on a gate
  passed in a fight; `docs/wiki/heroes.html` on when a swap is made; `docs/wiki/levels.html`, which
  says benched heroes "earn nothing", gains "until the colony builds a Drill Yard" (the heroes page
  already says so).
- **R7. The game by the hour holds.** Recorded hashes are recorded again where these rules move
  them, each listed in the pull request. The bands of
  `tools/tests/godot/test_328_the_game_by_the_hour.py` hold as they are; if one does not, the lane
  stops and reports the numbers instead of moving it.

## Interfaces

No command, event kind or save field is added unless R1 or R4 cannot be met without one; if one is, an
old save still loads and the pull request names it. Nothing in `game/` decides any of this.

## Acceptance

`tests/acceptance/test_351_the_expedition_keeps_its_promises.gd`, each seen to fail first.

- R1: a party with nobody able to do a room's quest walks past it; the quest is still there before
  the room's refill time has passed and gone after, and the room then holds what a refilled room
  holds; a hero given the skill inside that time does it. And the measured case: the level-24 party
  above, Knight on Trapspotter, held on Mossy Hollow 4 for 8 game hours on seeds 1 and 2: no plain
  room holds a missed quest for longer than its refill time, and the pull request gives the gold
  beside the figures above.
- R2: a staged fight that ends with the front hero beyond an openable gate; the gate is opened before
  the party leaves the room. The same under Press on: it is not.
- R3: a party resting in a cleared room on stage 1 past its refill time; the room holds no monsters
  until the party has left it, then does.
- R4: a party at full health with a swap waiting; the swap is made at the camp after its next won
  fight. A party that wipes with a swap waiting stands up with the new hero. A party that sets out on
  a journey with a swap waiting sets out with the new hero. A party with no swap waiting and nobody
  hurt does not camp. A clip of the swap's camp goes in the worktree's `.shots/` and the pull request
  names it.
- R5 and R6 are read by the reviewer. R7 is the tool test.

## Out of scope

Where a wiped party stands up when it fell above its safe stage. What a load or a journey makes a
room forget. The flat labyrinth. A skill's rank at a gate against at a quest. `AreaTravel`'s two
records of beaten guardians. Each is noted for Zak.

## Paths

`sim/expedition/`, `sim/labyrinth/labyrinth_level.gd`, `sim/party/roster.gd` and `sim/simulation.gd`
(only what R4 needs), `game/world/quest_reveal.gd` and `game/world/quest_props.gd` (R1's view),
`game/world/fallen_party.gd`, `game/world/camp_view.gd` and `game/world/roster_arrivals.gd` (R4's
view), `game/dev/showcase_moments.gd` (only its cut to the way on, which must not stop on a side
path R2 now takes, and where its refill moment holds the party, which by R3 must be with
everyone out of the room), `tests/`, `tools/tests/`, `docs/`, `specs/351-the-expedition-keeps-its-promises/`

## Open questions

None.

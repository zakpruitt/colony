# 359 — The map says what will happen

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 342, 344, 358
- **Pull request:** [#358](https://github.com/zakpruitt/colony/pull/358)

## Intent

A close read of travel found no fault in its rules: eight games of 200,000 ticks with 1,808
journeys, asked for in fights, rests, climbs and while down, opened no area twice and lost nothing
across 1,608 saves. What the map and the frame say about it is wrong in six places. The map calls
a guardian's stage `Within reach` by the stage's level and not the guardian's: Claypits 5 is level
10 and its Colossus is balanced for level 22, so a level 10 party is told it is within reach, and
in play (seeds 1 to 3) the Colossus fell at level 21. `Travel to The Claypits 5` arrives at
Claypits 1 when that is the safe stage there. A journey asked for in a fight shows nothing until
the fight ends, up to a minute later. The map opens again with the last trip's stage chosen and Go
lit, so one click sends the party back. A target set for the area the party is travelling to is
marked on the stages of the area it is leaving. And `Mastery 0: rank 1 gives +4%` does not say of
what.

## Requirements

- **R1. A guardian's stage is judged by its guardian.** On the stage list and on the map, a stage
  whose guardian has not been beaten is safe, within reach or dangerous by that guardian's level
  (`Goals.guardian_level`) where a stage with no guardian, or a beaten one, goes by its own. The
  map's tip for such a stage names the guardian: `The Clay Colossus on stage 5 is level 22; the
  heroes are level 10 at the lowest.` The rule stays in `StageRisk`, asked by both. A stage is never judged easier than its own level: the harder of the two counts. A level 10
  party reads `Dangerous` on Claypits 5 and `Within reach` from level 21.
- **R2. Go says where the party will arrive.** For another area whose safe stage is nearer than
  the stage chosen, Go's tip reads `Send the party to The Claypits: 7 seconds on the way. It
  arrives at stage 1, its safe stage there, and heads for stage 5.` With the stage chosen at or
  above the safe one the tip is as today.
- **R3. A journey that waits says so.** A destination asked for that the simulation still holds
  after a step is waiting: the map asks nothing else to know it, and copies no rule of when a
  journey may leave. Its row's tag then reads, by what the party is doing, `Leaving after this
  fight`, `Leaving after this quest`, `Leaving after this gate` or `Leaving when the party stands`,
  and `Leaving soon` for anything else, in place of `Travel`. Go, pressed while the party is doing
  one of those, says the same once in the journal's ticker (`Leaving for The Claypits after this
  fight`); when the choice is also dangerous the one line says both (`Leaving for The Claypits 5
  after this fight: dangerous for level 10 heroes`), so the warning is not written over.
- **R4. The map opens with nothing chosen.** Closing the map forgets the area and stage chosen:
  opened again, its foot shows the hint and Go is off.
- **R5. No target on the wrong area.** During a journey the stage list marks no stage as the
  target and the frame's top panel shows no target number; both come back on arrival. The number
  asked for is still the target the party arrives with.
- **R6. Mastery says what it gives.** Before the first rank the row reads `Mastery 0: next +4%
  gold`, and fits its place at 960x540 without widening the map.
- **R7. The wiki agrees.** `docs/wiki/loop.html` says where the party arrives (the stage chosen,
  or the area's safe stage if that is nearer, heading for the stage chosen) and `levels.html` or
  `loop.html`, wherever the stage list's words are explained, says a guardian's stage is judged by
  its guardian. The comment on `DepthLadder.risk` says the same.
- **R8. Nothing else moves.** No rule in `sim/` changes. The older tests of the map, the stage
  list and the frame's top panel (033, 043, 047, 053, 207, 213, 227, 342, 344 and
  `tests/unit/test_hud_stage_risk.gd` among them) pass, changed only where they pin a word, a risk
  or a mark this spec changes; the pull request lists each.

## Interfaces

None in `sim/`. `Goals.guardian_level` is asked, not moved.

## Acceptance

`tests/acceptance/test_359_the_map_says_what_will_happen.gd`, each seen to fail first: R1 the risk
of Claypits 5 for a party of level 10, 20 and 21 with the Colossus standing and beaten, on the map
and on the stage list, and the tip's words; R2 the tip with the safe stage nearer and not; R3 the
tag and the ticker's line in a fight, on a quest, at a gate and while down, the one line for a
dangerous choice, `Travel` again once the party has left, and for each of those that the
simulation does not leave on its next step while a free party does; R4 the map closed and opened; R5 the list's mark and the panel's number during a journey
and after arrival; R6 the words and their fit at 960x540. Screenshots of the map with a guardian's
stage chosen and with a journey waiting, at both sizes, go in the worktree's `.shots/` and the pull
request names them.

## Out of scope

Where a journey arrives. Whether an area refills while the party is away (spec 333). The map
offering the area just left during a journey. The words `Safe`, `Within reach` and `Dangerous`
themselves. The frame's status line during a fight.

## Paths

`game/hud/stage_risk.gd`, `game/hud/depth_ladder.gd`, `game/ui/windows/area_map_window.gd`,
`game/ui/windows/area_map_row.gd`, `game/ui/frame/stage_list.gd`, `game/ui/frame/place_panel.gd`,
`game/hud/hud.gd` (only the target it hands the top panel), `tests/`, `docs/`,
`specs/359-the-map-says-what-will-happen/`

## Open questions

None.

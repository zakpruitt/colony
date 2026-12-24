# 303 — A defeat says why

- **Status:** landed, provisional
- **Milestone:** Combat feel
- **Depends on:** 041, 048, 224, 295, 301
- **Pull request:** [#305](https://github.com/zakpruitt/colony/pull/305)

## Intent

A party loses a fight in two ways: its heroes fall, or the fight reaches `Expedition.BATTLE_LIMIT_SECONDS`
and the party is chased home with everyone still standing. The second is how nearly every guardian
fight is lost, and the game tells both the same: "Beaten by the Slime King". A player reads that as
"my heroes are too weak to live" and buys health, when what is missing is damage. After this the game
says which it was, and how close it came, everywhere it tells a defeat. No rule changes.

## Requirements

- **R1. The simulation says which.** `PARTY_WIPED` carries whether the fight was lost to the time limit
  and, if so, the share of their health the monsters still had, all of them together, in thousandths
  (at least 1). A wipe where the heroes fell, or any wipe outside a fight, carries false and 0. Nothing
  else about a run changes: the state hash of any run is what it was.
- **R2. The defeat note says it.** After a fight lost to the limit, the note's first line reads
  `Ran out of time against the Slime King on Mossy Hollow 5` (with `(3 times)` as today), or
  `Ran out of time on Mossy Hollow 7` against ordinary monsters, and its one reason line reads
  `It had 23% of its health left: more damage wins this` (`They had` for several monsters; `under 1%`
  below one in a hundred), in place of today's reasons: the note keeps its two lines. A fight lost with
  the heroes fallen reads as today.
- **R3. The suggestions are today's.** The same suggestions are offered, in the same order, after
  either kind of defeat.
- **R4. Everywhere a defeat is told.** The journal's line, the place plate's line while the party
  regroups (`Out of time! Regrouping` in place of `Chased home! Regrouping`), the guardian's goal row
  (`Out of time, 23% left. Trying again in 4:10, or a level sooner`, `<1% left` below one in a hundred,
  no wider than today's line at any share; after
  time away too, as the guardian's wariness keeps the share of the loss it came from) and the
  away report's count of wipes (so many of them out of time, when any were) say it the same way.
  The place plate says it whenever the party is down after such a fight, heard or not (a game that
  wakes from time away with the party down).
- **R5. The words on the world keep their weight.** The big `WIPED` over the fallen party reads
  `OUT OF TIME` after a fight lost to the limit, drawn and timed as `WIPED` is.
- **R6. The wiki says so.** `docs/wiki/combat.html` and `docs/wiki/loop.html`, where they tell a defeat.

## Interfaces

```gdscript
# sim/sim_event.gd, for PARTY_WIPED:
#   flag: true when the fight reached the time limit with a hero standing
#   amount: the monsters' health left, in thousandths of their maximum together; 0 unless flag
```

How the away report counts them (a number kept by `AwayReplay`, or by the report) is the lane's
business; if the save or the `sim` summary gains a key, the tests that list exact keys follow.

## Acceptance

`tests/acceptance/test_303_a_defeat_says_why.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_simulation_says_which` | a guardian fight run to the limit: flag and the thousandths worked out in the test; a party killed: false and 0; a run's hash against the unchanged code's, written in the test |
| R2 | `test_r2_the_defeat_note_says_it` | both first lines, the reason line at 23%, under 1%, several monsters, none of the older reasons beside it; a fallen party's note as today |
| R3 | `test_r3_the_suggestions_follow` | the same suggestions in the same order after each kind of defeat |
| R4 | `test_r4_everywhere_a_defeat_is_told` | the journal, the plate, the goal row and the away report after each kind |
| R5 | `test_r5_the_words_on_the_world` | the big word after each kind, its place and time as today |
| R6 | reviewer | the pages read true |

For Zak's playtest: whether "more damage wins this" is the right advice in his own words, and whether
`OUT OF TIME` in big letters is too much.

## Out of scope

- The time limit, what a defeat costs, how long a guardian is wary, or any number.
- The boss bar (spec 301 shows the time on it).
- New suggestions, new goals, or advice on which talent or upgrade to take.
- The guardians' abilities (spec 298).

## Paths

- `sim/expedition/expedition.gd` (the wipe's event only), `sim/sim_event.gd` (its comment),
  `sim/expedition/guardian_wariness.gd` (the share of the loss kept, outside `hash_parts` and unsaved like
  the rest of it), and a new small class under `sim/expedition/` if the last wipe's kind and share are
  kept for the views (unhashed, unsaved), with the few lines in `expedition.gd` that fill it
- `game/hud/defeat_note.gd`, `game/hud/journal.gd`, `game/hud/goals.gd`, `game/hud/hud.gd` (the place
  plate's line only), `game/hud/away_story.gd`, `game/save/away_replay.gd`, `game/save/away_report.gd` (one count), `game/ui/windows/away_window.gd`,
  `game/world/fallen_party.gd` and `game/effects/loop_beats.gd` (whichever draws `WIPED`), and a new
  small class under `game/hud/` for the words if `DefeatNote` or `Goals` nears its cap
- `game/dev/showcase*.gd` only if a moment must follow
- `tests/acceptance/test_303_a_defeat_says_why.gd` (new); `test_027`, `test_041`, `test_046`,
  `test_048`, `test_062`, `test_209`, `test_224`, `test_293`, `test_295` where one loses a fight to the
  limit and pins words that now differ (each named in the pull request with the old and new words)
- `docs/wiki/combat.html`, `docs/wiki/loop.html`, `docs/wiki/index.html` and their media,
  `docs/architecture.md`, `docs/guides/simulation.md`

Not `sim/combat/`, `sim/defs/` or `data/`: spec 298 is changing them. Not `game/ui/frame/boss_bar_view.gd`.

## Open questions

None.

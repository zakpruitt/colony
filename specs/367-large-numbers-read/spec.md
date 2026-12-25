# 367 — Large numbers read

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 010, 304, 364
- **Pull request:** [#374](https://github.com/zakpruitt/colony/pull/374)

## Intent

Looked at 20, 40 and 100 hours in, the purse, the prices, the map and the tally all hold their
large numbers: each is grouped (`642,043`) or shortened (`167k`). Two places do not. The numbers
that fly up from a blow are bare digits, `1344` at 20 hours and `14540`, `16330` and `15416`
printed over each other in a full game. And a party at the level cap is told of rewards of nothing:
`Cache: +11,183 gold, +155 embers, 0 XP each`, and a quest that pays in XP says `0 XP each` too.

## Requirements

- **R1. A blow's number is written as the rest are.** Grouped below ten thousand (`1,344`) and
  shortened from there (`14.5k`, `1.2M`), by `UiFormat.short_count`; a heal keeps its `+` and a
  critical blow its `!`. Numbers that join keep adding the true amounts and show the sum the same
  way. The words are made when a number appears or grows, never each frame.
- **R2. A reward of nothing is not said.** A cache's line leaves out `0 XP each`, and a finished
  quest whose XP comes to nothing reads as its words alone (`Hurt Wanderer healed`). A reward that
  is not nothing reads as today.
- **R3. The wiki agrees** where it shows a blow's number or quotes these lines.
- **R4. Nothing else moves.** The tests of 010 and 304 and of the Journal's quest lines pass,
  changed only where they pin a number this spec writes differently; the pull request lists each.
  `python tools/dev.py perf --seconds=60` is run twice before and after, and the step that draws
  the fight's numbers is no dearer.

## Interfaces

None.

## Acceptance

`tests/acceptance/test_367_large_numbers_read.gd`, each seen to fail first: R1 blows of 999, 1,344,
14,540 and 1,234,567, a heal, a critical blow and two that join; R2 the cache's line and a quest's
line with XP of nothing and of something. Screenshots of a fight in a late game at 960x540 and
1280x720 go in the worktree's `.shots/` and the pull request names them (saves of a late game are in
`C:/Users/pruit/Desktop/dev/colony/.shots/review_late/`).

## Out of scope

What XP is for at the level cap (the Camp's `+14% XP` and the Wise draught still show there): a
question for Zak. Where a fight's numbers stand when many land at once.

## Paths

`game/effects/fight_numbers.gd`, `game/hud/side_path_words.gd`, `game/hud/journal.gd` (a finished
quest's line only), `tests/`, `docs/`, `specs/367-large-numbers-read/`

## Open questions

None.

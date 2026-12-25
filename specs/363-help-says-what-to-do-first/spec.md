# 363 — Help says what to do first

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 030, 074, 329
- **Pull request:** [#361](https://github.com/zakpruitt/colony/pull/361)

## Intent

Help opens by itself on a new game. Its first five lines use `stable`, `wipe`, `milestone`, `works`
and `augments` before the player has met any of them, and none says what to do first. Under them
are 22 keys, one of them `Show the clock (for testing)`. And in Settings the zoom's two choices
read `Whole room` and `Close`, the second of which reads as "close the window".

## Requirements

- **R1. Three lines a new player can act on.** Help's idea is three lines, each with its word
  before it as today: `Party` `Explores and fights by itself, even while the game is closed.`;
  `Camp` `Spend the party's gold there: upgrades first, more as new areas open.`; `Heroes` `A gold
  number on a hero's frame is a talent point: click the hero and spend it.` The footer stays.
  Each fits its line at 960x540; one that does not is shortened by the lane, keeping its sense,
  and the pull request says so.
- **R2. No key for testing in the list.** `F3` still shows the clock and stays in `KeyBook`, so
  the check of the book against the input code holds, but Help does not list it. The keys' two
  columns stay even.
- **R3. The zoom says `Near`.** Settings' second zoom choice reads `Near` where it read `Close`.
- **R4. The wiki agrees** wherever it quotes Help's lines or the zoom's words.
- **R5. Nothing else moves.** The tests of 030, 074 and the Settings window pass, changed only
  where they pin a word or a row this spec changes; the pull request lists each.

## Interfaces

None.

## Acceptance

`tests/acceptance/test_363_help_says_what_to_do_first.gd`, each seen to fail first: R1 the three
lines and their words, and that each fits at 960x540; R2 `F3` handled and in the book, absent from
Help's rows; R3 the button's word. Screenshots of Help on a new game at 960x540 and 1280x720 go in
the worktree's `.shots/` and the pull request names them.

## Out of scope

The words `Safe` and `Stable` on the frame (one question for Zak). The keys themselves. A tutorial.

## Paths

`game/ui/windows/help_panel.gd`, `game/ui/key_book.gd`, `game/ui/windows/settings_panel.gd`,
`tests/`, `docs/`, `specs/363-help-says-what-to-do-first/`

## Open questions

None.

# 375 — The hero window and the Tally say what is so

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 361, 364
- **Pull request:** [#381](https://github.com/zakpruitt/colony/pull/381)

## Intent

The same look at the windows outside the Camp found the hero window and the Tally reading well,
with six places that mislead.

A skill's first rank reads `Grows with every quest and gate`; only quests and gates of that skill
train it. On the Talents tab at 960x540 a level-60 hero's tab wears `10` and its top line reads
`All 23 learned` in grey: the ten are paragon points, whose buttons are below the fold. `Reset
6,000` does not say gold, and its question, `Reset the Knight's tree for 2,500 gold?`, does not say
that paragon points stay. The Tally's Session page lists the party's skill ranks under its damage,
though they are not the session's and stand on each Hero tab. Its `No healing yet` sits left of
centre after some pages. And the defeat note says a guardian `is balanced for about 9`, a
designer's word.

## Requirements

- **R1. A skill grows by its own use.** The first rank reads `Grows each time it is used`.
- **R2. Points waiting below are said above.** With no talent point to spend and paragon points
  waiting, the Talents tab's top line reads `10 paragon points to spend, below`, in the colour of
  points to spend. With talent points waiting the line is today's.
- **R3. Reset says what it costs and what it keeps.** The button reads `Reset: 6,000 gold`, and
  the question `Take back the Knight's talents for 2,500 gold? Paragon points stay.` The lane
  shortens either if it does not fit at 960x540, keeping its sense. What a reset does is today's.
- **R4. The Session page holds the session.** The lines of skill ranks leave the Tally; the
  quests each hero did stay.
- **R5. Empty words stand in the middle.** `No damage yet` and `No healing yet` are centred on
  their page whichever page was shown before, at both sizes.
- **R6. The note says it plainly.** After a wipe with the party under the level, the defeat note
  reads `Heroes are level 6: about level 9 can win`.
- **R7. The wiki agrees** where it quotes these.
- **R8. Nothing else moves.** The older tests of the hero window, the Tally and the defeat note
  pass, changed only where they pin a word or a line this spec changes; the pull request lists
  each.

## Interfaces

None.

## Acceptance

`tests/acceptance/test_375_the_hero_window_and_the_tally_say_what_is_so.gd`, each seen to fail
first: R1 the line; R2 the top line with paragon points alone, with talent points too, and with
neither; R3 the button and the question, whole at 960x540; R4 the Session page of a party with
ranks; R5 the label's middle against its page's, reached from each other page, at both sizes; R6
the note. Screenshots of the Talents tab with paragon points alone and of the Tally's Session
page, at 960x540 and 1280x720, go in the worktree's `.shots/` and the pull request names them (a
reviewer's scenes and saves are in
`C:/Users/pruit/Desktop/dev/colony/.shots/review_windows/`).

## Out of scope

What a reset costs. The `Nobody carries:` line and `Answers:`. The Looks
tab and its prices.

## Paths

`game/ui/windows/hero_skills_tab.gd`, `game/ui/windows/talent_points.gd`,
`game/ui/windows/hero_abilities_tab.gd` (the top line's colour only),
`game/ui/windows/tally_text.gd`, `game/ui/windows/tally_parts.gd`, `game/hud/defeat_note.gd` (the
one line), `tests/`, `docs/`, `specs/375-the-hero-window-and-the-tally-say-what-is-so/`

## Open questions

None.

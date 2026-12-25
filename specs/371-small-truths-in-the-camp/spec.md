# 371 — Small truths in the Camp

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 263, 338, 354
- **Pull request:** [#369](https://github.com/zakpruitt/colony/pull/369)

## Intent

Four small things in the Camp say something other than what is so. The camp's rank bar tells its
tooltip `Build 6 more here`, which reads as six purchases; the rank counts a building only at its
first rank, half-way and at the top, and counts heroes recruited, pets found and guardians beaten
too, so most purchases leave the bar still. The Drill Yard's tooltip reads `Each rank gives
benched heroes earn +9% of the party's XP`. War Banner asks 36 clay and 4 bones where its price is
4 of each resource, the clay standing in for what the party lacks; only the tooltip says so, and
the price looks arbitrary. And a speech bubble stays at the picture's left edge with nobody under
it when the camp is panned away from its speaker, while one of three lines covers two heroes'
heads at 960x540.

## Requirements

- **R1. The rank's tooltip says what moves the bar.** It reads, in place of `Build 6 more here for
  …`, `6 more for Outpost (4%): …`, then everything `CampRank` counts, each said once and in the
  words the Camp uses for it (a workshop's new look, not its mark of use), ending `each count.`
  The number, the rank's name and its percent are today's. It fits a tooltip at 960x540.
- **R2. The Drill Yard's sentence is whole.** Its tooltip reads `Each rank gives benched heroes
  +9% of the party's XP`, and every other place the upgrade's words appear still reads as a
  sentence.
- **R3. Withdrawn.** The scales on a swapped part of a price need the row to hand the price
  asked to its button and the button to be remade when a swap begins, against what spec 354 holds;
  more than the hint is worth. The tooltip goes on saying what is swapped.
- **R4. A bubble stays with its speaker.** A speech bubble in the camp's picture, a tale's or the
  heroes' small talk, shows only while its speaker is inside the part of the camp in view, and is
  no more than two lines, wider if it must be. The two-line fit is `SpeechBubble`'s, asked for by
  the camp's two; a bubble anywhere else is today's.
- **R5. The wiki agrees** where it quotes these.
- **R6. Nothing else moves.** The older tests of the rank plate, the prices and the camp's tales
  pass, changed only where they pin a word or a place this spec changes; the pull request lists
  each.

## Interfaces

None.

## Acceptance

`tests/acceptance/test_371_small_truths_in_the_camp.gd`, each seen to fail first: R1 the tooltip's
words below the top rank and at it; R2 the tooltip and the row's own words; R4 a tale and a line
of small talk, each with its speaker in view and panned out of view, and the longest of each at
960x540. Screenshots of a bubble, at 960x540 and 1280x720, go in the worktree's `.shots/` and the
pull request names them.

## Out of scope

What the rank counts and what a swap costs. How long a tale or a line of talk stays up: its time
runs on while its speaker is out of view.

## Paths

`game/ui/windows/camp/camp_rank_plate.gd`, `data/upgrades/drill_yard.tres` (its description only),
`game/ui/windows/camp/camp_tales.gd`, `game/ui/windows/camp/camp_talk.gd`,
`game/ui/speech_bubble.gd`, `tests/`, `docs/`, `specs/371-small-truths-in-the-camp/`

## Open questions

None.

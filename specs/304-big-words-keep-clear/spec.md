# 304 — Big words keep clear

- **Status:** landed, provisional
- **Milestone:** Combat feel
- **Depends on:** 205, 303
- **Pull request:** [#307](https://github.com/zakpruitt/colony/pull/307)

## Intent

Damage numbers and ability names already find room among themselves (spec 205). The big words do not
take part: `LEVEL UP` lands on a `438` and half covers `Cinder Cleave`, and the wipe's word, a
guardian's name and `GUARDIAN SLAIN` can sit on numbers the same way. The biggest words on screen are
the ones that read worst. After this a big word has its place to itself. View only.

## Requirements

- **R1. Numbers and names keep clear of a big word.** While a big word shows (every word `LoopBeats`
  makes: a level up, a stage made stable, the wipe's word, a guardian's name and its line,
  `GUARDIAN SLAIN`; and a quest's big words if `QuestEffects` makes any), a damage or heal number and an
  ability's name made in that time start and travel clear of the big word's box, by the same search
  that keeps them clear of each other. A big word that stays on screen while the camera moves is still
  kept clear of, wherever the camera is.
- **R2. A big word does not land on what is showing.** When a big word that belongs to a hero (the
  level up) is made, it takes the first of its usual place and up to four rows above it whose box is
  clear of the numbers and names showing then and inside the view; if none is clear, its usual place.
  A big word with a fixed place on screen (the wipe's, the guardian's) keeps that place.
- **R3. Alone, nothing moves.** A big word with no number or name near it is where it is today, to the
  pixel, and a number or name with no big word showing is placed as today: the placing of spec 205's
  tests does not change.
- **R4. It costs nothing a frame.** No allocation per frame while a big word shows; the box of a big
  word is worked out when it is made (and when the camera moves it, if it must be), and a number's
  placing tries no more steps than today. `test_193` and `test_198` hold unedited.

## Interfaces

None that another spec depends on. How `NumberPlace` and the names' rows are told of a big word is the
lane's.

## Acceptance

`tests/acceptance/test_304_big_words_keep_clear.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_numbers_and_names_keep_clear` | for each big word: numbers and a name made under it never overlap its box at any step of their paths, with the camera still and after it has moved; with the keeping-clear taken out the test fails (say so in the pull request) |
| R2 | `test_r2_a_big_word_finds_a_row` | a level up over a hero with a number and a name on its usual place: the row taken, and the usual place when all five are taken |
| R3 | `test_r3_alone_nothing_moves` | each big word's place alone against today's, written in the test; a number's and a name's place with no big word against today's |
| R4 | `test_r4_it_costs_nothing_a_frame` | no array or rect made per frame while one shows (as `test_205` counts), and the steps tried |

For Zak's playtest: whether a level up in a crowded fight now reads at a glance.

## Out of scope

- The words themselves, their size, colour, life or fixed places.
- The UI layer's notes (the defeat note, the news ticker), which are not in the world.
- Statuses' names and marks.

## Paths

- `game/effects/loop_beats.gd`, `game/effects/number_place.gd`, `game/effects/fight_numbers.gd`,
  `game/effects/fx_text.gd`, `game/effects/combat_effects.gd`, `game/effects/ability_effects.gd` (the
  names' rows only), `game/effects/quest_effects.gd` (its big words only), a new small class under
  `game/effects/` if one is cleaner
- `tests/acceptance/test_304_big_words_keep_clear.gd` (new); `tests/support/` for a helper shared with
  `test_205`; `test_205_words_that_find_room.gd` only to move a helper there
- `docs/guides/world.md`, `docs/architecture.md`, `docs/wiki/combat.html` if it tells how words are placed

## Open questions

None.

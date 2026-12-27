# 387 — One LEVEL UP for the party

- **Status:** landed, provisional
- **Milestone:** What there is, made clean
- **Depends on:** 205, 304, 316
- **Pull request:** [#388](https://github.com/zakpruitt/colony/pull/388)

## Intent

The four who start together share every kill's XP, so they level on the same tick, every time. Each then wrote its
own `LEVEL UP`: a ladder of four up the screen, the lowest on the numbers and the names of the fight, as the first
had taken the only row that was clear. It is the moment a player sees most in the first hours. The journal says
`The party reached level 7` once for all of them; the word over the party now does too.

## Requirements

- **R1. Heroes who level on one tick share one `LEVEL UP`,** over the middle of them, as high as one hero's. Each
  still has its own rising sparks, and its frame its own flash. Levels on different ticks have a word each, apart.
- **R2. It does not land on the fight.** It takes the first row, of its place and up to seven above it, that is clear
  of the numbers and names showing; no higher than the ladder of four stood.
- **R3. `Learned …` keeps clear of the abilities' names:** it starts above those showing, and names and numbers that
  come while it shows keep off it, as they do off a big word.
- **R4. A hero who levels alone** has the word where it was.

## Acceptance

In `tests/acceptance/test_387_one_level_up_for_the_party.gd` unless said.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_one_word_for_all_who_level_together` | the four, the first and the last, the two between, one alone: one word, over their middle, and sparks at each |
| R1 | `test_r1_a_level_on_another_tick_has_its_own` | two words, never touching |
| R2 | `test_r2_it_is_clear_of_the_fight_it_comes_in` | with a blow, a heal and a name over each of the four, the word touches none of them while it shows |
| R3 | `test_r3_a_lesson_and_the_names_keep_apart` | names showing as it starts, and names that come while it shows |
| R4 | `test_205_…::test_r5_words_over_heroes_stack`, `test_304_…::test_r3_alone_nothing_moves` | as they were |

For Zak's playtest: the first levels of a new game.

## Out of scope

The word's size, colour and life; the frames' flashes; the banner at the top that names a skill learned.

## Paths

`game/effects/`, `tests/acceptance/`, `docs/architecture.md`, `docs/wiki/`,
`specs/387-one-level-up-for-the-party/`

## Open questions

None.

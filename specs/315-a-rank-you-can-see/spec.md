# 315 — A rank you can see

- **Status:** landed, provisional
- **Milestone:** Quests and skills
- **Depends on:** 108, 312, 313
- **Pull request:** —

## Intent

Spec 312 gave each skill a rank that grows with use, told only by a line in the journal. After this the
rank is seen where the skill is: on each slot of the Hero page's row, as a bar of practice on the held
skill's card with what the rank gives and what the next will, and in the world at the moment a rank is
reached. View only.

## Requirements

- **R1. A rank on every slot.** Each of the five slots of the Skills row (spec 313) carries its skill's
  rank as one to five small pips under the picture, lit in gold for ranks reached and faint for the
  rest, beside the natural skill's mark without hiding it.
- **R2. The card shows the practice.** The held skill's card gains a rank name after the skill's
  (`Lockpicker · Adept`; the five are Novice, Apprentice, Adept, Expert, Master), a bar of the practice
  from this rank to the next with its count (`7 / 20`), full and reading `Master` at rank 5, and one
  line for what the rank gives now (`Rank 3: 30% quicker, pays 30% more`, nothing at rank 1 but
  `Grows with every quest and gate`). The numbers are read from `SkillRanks`, not written in the words.
- **R3. The tip says what is next.** A slot's tip (spec 313) gains the rank's name, the practice still
  wanted, and what the next rank will give.
- **R4. A rank reached is a moment.** On `SKILL_RANKED` the hero who led the work gets words over them
  as "Learned <skill>" has (`Lockpicker: Adept`), in gold, keeping clear of the other words by the
  rules those follow; the hero's frame tag counts it until the Hero page is opened, as it counts a
  skill learned. Nothing starts for an event `may_animate` refuses.
- **R5. It fits.** The row, the card and the abilities under them fit the hero window with nothing cut
  or overlapping at 1280x720 and in the 960x540 room, for every class.
- **R6. Told plainly.** The help panel, `docs/wiki/heroes.html` (with a fresh picture of the window if
  it shows one) and `docs/guides/ui.md`.

## Interfaces

None that other work relies on.

## Acceptance

`tests/acceptance/test_315_a_rank_you_can_see.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_rank_on_every_slot` | The pips of each slot at ranks 1, 3 and 5, after a refresh; the natural mark still drawn |
| R2 | `test_r2_the_card_shows_the_practice` | The card's name, bar and line at rank 1, mid-way through rank 3 and at rank 5 |
| R3 | `test_r3_the_tip_says_what_is_next` | The tip's lines at rank 2 and at rank 5 |
| R4 | `test_r4_a_rank_reached_is_a_moment` | The words over the lead on the event, their colour, the frame tag's count before and after the page opens; nothing for a refused event |
| R5 | `test_r5_it_fits` | For each class, at both sizes: no control of the page outside the window or over another |
| R6 | reviewer | The pages read true |

For Zak's playtest: whether the pips and the bar read at a glance. The lane looks at the window at
both sizes and at the moment in the world, and says what it saw.

## Out of scope

- Any change to the simulation: what a rank gives, how practice is earned.
- A window of all five skills for the whole party; ranks on the Camp's roster; a goal for a rank (spec
  317); a sound.

## Paths

- `game/ui/windows/hero_skills_tab.gd` and the files spec 313 added beside it, `hero_page.gd`,
  `game/ui/frame/hero_frame_view.gd`, `game/ui/windows/help_panel.gd`
- `game/effects/quest_effects.gd` or a small file beside it for the words of R4
- `tests/acceptance/test_315_a_rank_you_can_see.gd` (new), `tests/support/`
- Any existing test that fails only because a slot has pips, the card has a bar, or the tag counts a
  rank may follow it, keeping what it proves; the pull request lists each and why
- `docs/wiki/heroes.html`, `docs/wiki/` media through `tools/wiki_media.py`, `docs/guides/ui.md`,
  `docs/architecture.md`

## Open questions

None.

# 313 — Choosing a skill

- **Status:** landed, provisional
- **Milestone:** Quests and skills
- **Depends on:** 219, 310
- **Pull request:** [#314](https://github.com/zakpruitt/colony/pull/314)

## Intent

Spec 310 lets a hero hold any of the five skills, but only a command can change it. After this the Hero
page's Skills section is where the player does it: the five skills stand in a row, the one the hero
holds is lit, a click gives the hero another, and the section says in plain words which skills nobody
in the party carries. The mix is seen and changed in one place.

## Requirements

- **R1. Five in a row.** The Skills section of a hero's Hero page starts with one row of the five
  skills, in `Content.microskill_ids()` order, each its picture in a 28 by 28 slot. The one the hero
  holds is shown owned and framed in the hero's class colour; the other four are shown dimmer, plainly
  able to be picked. The class's natural skill carries a small mark under its slot whether held or not.
- **R2. A click chooses.** Clicking a slot the hero does not hold gives the hero that skill through
  `Simulation.set_skill`; the row, the card under it and every other open hero window show it on the
  next refresh. The chosen slot answers the click with a short pop. Clicking the held slot does
  nothing. It works while the hero is fighting, working or fallen.
- **R3. The held skill's card.** Under the row stands one card for the held skill: its name in bold,
  what it does, and what it answers (its quests and its gate, as today's card words the quests). Its
  last line says how the hero stands with it: `Natural to the <class>: a quarter quicker` when it is
  the class's natural skill, else `The <class>'s natural skill is <skill>`. Below the learning level a
  line says `From level <n>` and the card is faint, as a skill to come is today. The quarter is read
  from `QuestWork.NATURAL_SHARE`, not written in the words.
- **R4. What the party goes without.** A last line names every skill no hero going down holds:
  `Nobody carries: Trapspotter` (two or more joined with commas), in the section's one warning tone;
  a party of four can never carry all five, so the line is always there. Skills held only by heroes below their learning level count as carried and
  are not named.
- **R5. A slot says what it is.** Pointing at a slot shows a tip: the skill's name, what it does, what
  it answers, who going down holds it (`Held by the Rogue`, or `Nobody carries it`), and on a slot
  that can be picked `Click to make the <class> a <skill>`.
- **R6. It fits.** The section and the four abilities under it fit the hero window with nothing cut or
  overlapping at 1280x720 and in the 960x540 room, for every class and for a hero below its learning
  level; the abilities take what the skills leave, as today.
- **R7. Told plainly.** The help panel's words about skills and quests, `docs/wiki/heroes.html` and
  `docs/guides/ui.md` say how a skill is chosen. `docs/wiki/` gets a fresh picture of the hero window
  if it shows one.

## Interfaces

None that other work relies on. `HeroSkillsTab` keeps its name and its place in `HeroPage`; its `cards`
holds the one card, and it gains what tests need to find the five slots (`slots`). A later spec adds a
rank to each slot and a practice bar to the card: leave the row and the card as parts that can each
grow by a line.

## Acceptance

`tests/acceptance/test_313_choosing_a_skill.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_five_skills_in_a_row` | Five slots in order; the held one owned and framed in the class's colour; the natural one's mark, held or not |
| R2 | `test_r2_a_click_chooses` | A real click on a slot: the hero's skill in the simulation, the row and the card after a refresh, a second open window too; a click on the held slot changes nothing |
| R3 | `test_r3_the_card_says_how_the_hero_stands` | The card's lines for a natural, for another skill, and below the learning level |
| R4 | `test_r4_what_nobody_carries` | The line for the default party, after a change that covers the gap and opens another, and with two heroes on one skill |
| R5 | `test_r5_a_slot_says_what_it_is` | The tip's lines over a held slot, an unheld one and one nobody carries |
| R6 | `test_r6_it_fits` | For each class, at both sizes: no control of the page outside the window or over another |
| R7 | reviewer | The pages read true |

For Zak's playtest: whether the row reads as something to click, and whether the mix is plain at a
glance. The lane looks at the window at both sizes (`docs/guides/looking.md`) and says what it saw.

## Out of scope

- Ranks, practice or anything of spec 312.
- Choosing a skill for a hero on the bench from the Camp; a party-wide skills window; a new key.
- A sound; anything said or shown in the world when a skill is chosen.
- New pictures for the skills.

## Paths

- `game/ui/windows/hero_skills_tab.gd`, `hero_page.gd`, `hero_window.gd`, `hero_windows.gd`, a new
  small file beside them if the row is its own class, `game/ui/ui_icon.gd` (a state for a slot that
  can be picked, if none fits), `game/ui/windows/help_panel.gd`
- `tests/acceptance/test_313_choosing_a_skill.gd` (new), `tests/support/`
- The tests that read the Skills column may follow it, keeping what they prove:
  `test_060`, `test_064`, `test_075`, `test_179`, `test_211`, `test_219`, and any other that fails only
  because the section has a row and one card; the pull request lists each and why
- `docs/wiki/heroes.html`, `docs/wiki/` media through `tools/wiki_media.py`, `docs/guides/ui.md`,
  `docs/architecture.md`

## Open questions

None.

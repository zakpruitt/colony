# 364 — A mark means one thing

- **Status:** landed, provisional
- **Milestone:** Read back and made plain
- **Depends on:** 310, 312, 322, 332, 357, 359, 363
- **Pull request:** [#366](https://github.com/zakpruitt/colony/pull/366)

## Intent

Followed through a new game's first hour, four marks on the frame say something other than what a
new player reads. The gold number on a hero's frame adds talent points to skills newly learned and
ranks not yet looked at: the Knight shows `+3` beside a goal that says `2 points`, and with every
point spent it still shows `+1`. `Nobody carries: Trapspotter` stands in gold on a hero's page all
hour, though with five skills and four heroes one is always missing; the Journal repeats it and the
away report says it twice. The place panel's `Mossy Hollow [1]` counts new areas and reads as
stage 1. And each level the party gains writes eight lines in the Journal, a quarter of its page.

## Requirements

- **R1. The tag on a hero's frame is points to spend.** It counts the hero's unspent talent and
  paragon points and nothing else, and is gone when there are none. A skill learned or a rank
  gained is still told by its card and the Journal. Help's `Heroes` line says what the tag is,
  `A gold tag on a hero's frame counts points to spend: click the hero.`, and Help leaves a key
  for testing out by its action, not by the letters on its key.
- **R2. A missing skill is said only when it can be put right.** The hero page's gold `Nobody
  carries:` line shows only while two heroes going down hold the same skill, which is when
  `SkillGoals` offers its goal. The away report loses its `Most needed:` row; `Quests missed` and
  the gate's line stay.
- **R3. The place panel carries no count.** The mark for areas newly opened stays on the Map's
  button and leaves the area's name.
- **R4. A level the whole party gains is one line.** When every hero going down gains the same
  level on one tick, the Journal writes `The party reached level 7: a talent point each` in place
  of a line a hero and a line a point. Heroes who level apart are told as today.
- **R5. The wiki agrees** where it describes the frame's number, the hero page's line, the away
  report's rows and the Journal.
- **R6. Nothing else moves.** The older tests of the hero frames, the hero page's skills, the away
  report and the Journal pass, changed only where they pin what this spec changes; the pull request
  lists each.

## Interfaces

None in `sim/`. `SkillGoals` is asked whether a skill is doubled, by a method the lane may make
public; it does not change what it decides.

## Acceptance

`tests/acceptance/test_364_a_mark_means_one_thing.gd`, each seen to fail first: R1 the tag with
points unspent, with a skill just learned and none unspent (no tag), and with both, Help's line
fitting at 960x540, and a made-up row sharing a testing key's letters still listed in Help; R2 the line
with five skills over four heroes each different (absent) and with two heroes on one skill
(present), and the report's rows; R3 the panel with an area newly opened and the Map's button
still marked; R4 four heroes levelling on one tick, and one hero levelling alone. Screenshots of
the frame at a level-up and of a hero's page, at 960x540 and 1280x720, go in the worktree's
`.shots/` and the pull request names them (saves of a first hour are in
`C:/Users/pruit/Desktop/dev/colony/.shots/review_first_hour/`).

## Out of scope

The `Hold here` button of the defeat note. The words `Safe` and `Stable`. `Stout Armor` beside a
row called Armor.

## Paths

`game/ui/frame/hero_frame_view.gd`, `game/ui/windows/hero_skills_tab.gd`, `game/hud/away_story.gd`,
`game/ui/windows/help_panel.gd` and `game/ui/key_book.gd` (R1's line and how a testing key is left out),
`game/hud/journal.gd`, `game/hud/skill_goals.gd` (only to make the question askable),
`game/hud/hud.gd` and `game/ui/frame/place_panel.gd` (only the area's mark), `tests/`, `docs/`,
`specs/364-a-mark-means-one-thing/`

## Open questions

None.

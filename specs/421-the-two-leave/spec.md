# 421 — The two leave

- **Status:** provisional
- **Milestone:** The whole cast
- **Depends on:** 414
- **Pull request:** —

Zak, 2026-12-27: "lets move onto implementing the new characters and removing the old ones".

## Intent

The Tinker and the Witch Doctor leave the game: the Lamplighter and the Clockmaker take over the Tinker's work, the
Druid the Witch Doctor's. After it there are thirteen heroes: three tanks, four damage heroes, three supports, three
healers.

## Requirements

- **R1. The two are gone.** Nothing in the game, its data, its art, its tools, its tests, its guides or its wiki is
  theirs or names them: their definitions, abilities, sheets, pictures, colours, drawers, looks, outfits, tales, camp
  lines, combat checklists, clips, and what was made for them alone in shared code (the drone and the pack's lamp in
  `HeroLife`, the goggles' exception in the art's tests, a material, a row of sparks). What another hero uses stays.
  History stays too: `specs/`, `docs/balance.md`'s older sections, `docs/design/`.
- **R2. Nothing that needed them is stuck.** Every quest and gate has a hero in play who can do it; a trader's, a
  request's and a tale's words fit the cast.
- **R3. An old save does not load,** and says so as any other of an older version does. No conversion is written.
- **R4. Nothing else moves.** The heroes who stay fight, look and cost as before.

## Acceptance

In `tests/acceptance/test_421_the_two_leave.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_thirteen_are_left` | thirteen classes, all in play, by role 3, 4, 3, 3 |
| R2 | `test_r2_every_quest_and_gate_has_its_hero` | for each skill at the level its quests and gates ask for |
| R3 | in the save's tests | the version before is refused |

R1 is shown besides by a search (`git grep -il "tinker\|witch.\?doctor"` and their abilities' ids) that finds history
only, and by the art lint and the data check. R4 by the recorded figures and fights of those who stay.

## Notes for the lane

- `git ls-files | grep -i "tinker\|witch_doctor"` lists their own files. Their abilities: `gadget_lob`, `sentry`,
  `scan_beam`, `arc_welder`, `hex_swarm`, `pinprick`, `soul_siphon`, `big_juju`. Their outfits are six:
  `tinker_brasswork`, `tinker_redline`, `witch_doctor_bloodhex`, `witch_doctor_bonefire`, `gadget_lob_ultraviolet`,
  `hex_swarm_ghostlight`.
- Some seventy tests name one of the two, most of them only as an example of a hero who is recruited. There the
  Clockmaker takes the Tinker's place and the Druid the Witch Doctor's: same role, same skill at camp or near it. A test
  about what only they did goes with them. Do this part by script, then read what is left.
- `ShowcaseClassMoments.TREES_CLASS`, `wiki_scene.gd`'s `RECRUIT`, the examples in comments ("The Tinker learns Sentry")
  want another hero. 404 let one pair of colours be closer than its rule, the Reaper's and the Witch Doctor's: that
  exception goes too.
- "The tinkers need old locks" in `data/requests/empty_the_caches.tres` is a trade, not the hero: reword it all the
  same.
- `docs/wiki/`: their parts, rows, sprites and clips, and the counts. The eight's are 414's, built beside this on the
  same day: until it lands, start from its branch, or from `dev` with the eight's `artifact_chance` set in a commit of
  your own that you drop as you rebase.

## Out of scope

Any number of the eight, outfits for them (415), the new rules in the wiki (418).

## Paths

- Everything that names the two, and `sim/save_codec.gd` or wherever the save's version stands
- `tests/`, `tools/`, `docs/` but `specs/` and `docs/design/`

## Open questions

None.

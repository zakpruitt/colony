# 414 — The whole cast comes in

- **Status:** provisional
- **Milestone:** The whole cast
- **Depends on:** 406, 407, 408, 409, 410, 411, 412, 413, 416
- **Pull request:** —

Zak, 2026-12-27: "lets move onto implementing the new characters and removing the old ones".

## Intent

The eight new heroes stand finished in the data and nobody can find them. With this spec they are in play, and the
Tinker and the Witch Doctor leave the game: the Lamplighter and the Clockmaker take over the Tinker's work, the Druid
the Witch Doctor's. After it there are thirteen heroes: three tanks, four damage heroes, three supports, three healers.

## Requirements

- **R1. The eight are in play.** Each has an `artifact_chance` above 0: the Mage's, until 417 fits them all. A cache may
  bring any of the nine a new game does not start with; the Heroes tab, the count of the hidden and the camp's rank take
  them in.
- **R2. The two are gone.** Nothing in the game, its data, its art, its tools, its tests, its guides or its wiki is
  theirs or names them: their definitions, abilities, sheets, pictures, colours, drawers, looks, outfits, tales, camp
  lines, combat checklists, clips, and what was made for them alone in shared code (the drone and the pack's lamp in
  `HeroLife`, the goggles' exception in the art's tests, a material, a row of sparks). What another hero uses stays.
  History stays too: `specs/`, `docs/balance.md`'s older sections, `docs/design/`.
- **R3. Nothing that needed them is stuck.** Every quest and gate has a hero in play who can do it; a trader's, a
  request's and a tale's words fit the cast.
- **R4. An old save does not load,** and says so as any other of an older version does. No conversion is written.
- **R5. Nothing else moves.** The heroes of today who stay fight, look and cost as before.

## Acceptance

In `tests/acceptance/test_414_the_whole_cast_comes_in.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_cache_may_bring_any_of_the_nine` | over many caches each of the nine is found once; thirteen classes in play, by role 3, 4, 3, 3 |
| R3 | `test_r3_every_quest_and_gate_has_its_hero` | for each skill at the level its quests and gates ask for |
| R4 | in the save's tests | the version before is refused |

R2 is shown by a search (`git grep -il "tinker\|witch.\?doctor"` and their abilities' ids) that finds history only, and
by the art lint and the data check. R5 by the recorded figures and fights of the five who stay.

## Notes for the lane

- `git ls-files | grep -i "tinker\|witch_doctor"` lists their own files. Their abilities: `gadget_lob`, `sentry`,
  `scan_beam`, `arc_welder`, `hex_swarm`, `pinprick`, `soul_siphon`, `big_juju`. Their outfits are six:
  `tinker_brasswork`, `tinker_redline`, `witch_doctor_bloodhex`, `witch_doctor_bonefire`, `gadget_lob_ultraviolet`,
  `hex_swarm_ghostlight`.
- Some seventy tests name one of the two, most of them only as an example of a hero who is recruited. There the
  Clockmaker takes the Tinker's place and the Druid the Witch Doctor's: same role, same skill at camp or near it. A test
  about what only they did goes with them. Do this part by script, then read what is left.
- `ShowcaseClassMoments.TREES_CLASS`, `wiki_scene.gd`'s `RECRUIT`, `camp_preview.gd`, the examples in comments ("The
  Tinker learns Sentry") want another hero.
- "The tinkers need old locks" in `data/requests/empty_the_caches.tres` is a trade, not the hero: reword it all the
  same.
- `docs/wiki/`: only take the two out here (pages, sprites, clips). The eight's pages are 418's: until then the page of
  heroes may say that they are coming.

## Out of scope

Any number of the eight (406 to 413 set them, 417 fits them), outfits for them (415), their pages in the wiki (418).

## Paths

- Everything that names the two, and `data/heroes/` (the eight's `artifact_chance`), `sim/save_codec.gd` or wherever the
  save's version stands
- `tests/`, `tools/`, `docs/` but `specs/` and `docs/design/`

## Open questions

None.

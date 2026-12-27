# 388 — The Ranger leaves

- **Status:** landed, provisional
- **Milestone:** Four roles, one hero each
- **Depends on:** 387
- **Pull request:** [#391](https://github.com/zakpruitt/colony/pull/391)

## Intent

On 2026-12-27 Zak chose a party of one tank, one damage hero, one support and one healer
(`docs/design/plan.md`, "Four roles, one hero each"). The Ranger leaves with it: it is the closest to the Mage, both
fighting from the back. This spec takes it out whole, so the specs after it change a game in which every class has a
place. Its skill, Trapspotter, passes to the Tinker, so each of the five skills still has a hero born to it.

## Requirements

- **R1. There is no Ranger.** `Content.hero_class_ids()` holds the other seven. No cache holds a Ranger's Whistle, and
  nothing on screen, in the showcase or in the wiki names or shows a Ranger.
- **R2. What only the Ranger used goes with it:** its four abilities, two colourways, ability skin, camp talk and trip
  tale; its sheet, its pictures and its nine colours; its drawer and looks; its ribbon, its sparks (fireflies and
  leaves), the leaf material with its part of the shader, and the two bow poses. A piece another class, a monster or
  an area also uses stays. Nothing replaces any of it.
- **R3. Trapspotter is the Tinker's natural skill,** learned at level 3, in place of Lockpicker, which stays the
  Rogue's.
- **R4. A save that knows the Ranger** (going down, benched, or its artifact found) is refused as a save with any
  unknown class is today: kept beside as `.refused`, and a new game begins. Nothing is converted.
- **R5. Nothing else plays otherwise.** The recorded games of the starting party that open no cache (`flat 3`,
  `flat 7`, `every gate shut` and the four guardians') stay as recorded. A winding game moves only if a cache in it
  rolled for an artifact. The games by class and the busy colony are recorded again. The pull request lists each game
  that moved and what moved it. The hours the game is held to (`tools/tests/runs/test_sim_hours.py`) pass with their
  tables as they are: the lead measured every one within 4% of its table.

## Interfaces

None new. These names go: `&"ranger"`, `&"longshot"`, `&"skyward_volley"`, `&"pounce"`, `&"thornsnare"`,
`&"rangers_whistle"`, the colours `ranger…`, `RangerDrawer` and its looks, `HeroMaterial.Kind.LEAF`,
`HeroSparks.Look.FIREFLY` and `Look.LEAF`.

## Acceptance

In `tests/acceptance/test_388_the_ranger_leaves.gd` unless said.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_seven_classes` | the class, its abilities, its looks, its talk, its tale and its artifact are not in `Content`; every cache's roll, over many seeds, finds only the Bard's, the Tinker's or the Witch Doctor's |
| R2 | `test_r2_nothing_is_kept_for_it` | each table with a row a class (`ClassDrawers.SCRIPTS`, `HeroCloth.CLOTHS`, `HeroMaterial.KINDS`, `HeroSparks.EXTRAS`) holds exactly the classes the game has, so the next class to go is caught too; no colour and no picture part is named for the Ranger |
| R3 | `test_r3_the_tinker_spots_traps` | the Tinker's natural skill and its level; a benched Tinker swapped in opens a Hidden Crack at the pace of a natural |
| R4 | `test_r4_a_save_with_a_ranger_is_set_aside` | one going down, one benched and one only found: each refused, kept as `.refused`, and a new game plays |
| R5 | the recorded games; `python tools/dev.py runs --only=test_sim_hours` | as said in R5 |

## Notes for the lane

- **A test that used the Ranger as "a hero who is recruited" takes the Tinker or the Witch Doctor,** never the Bard: the
  next spec makes the Bard a starter, and such a test would have to be changed twice. A test about the Ranger's own
  drawing goes (`test_147`). A test of a rule the Ranger happened to show (`test_160`, `test_188`, `test_231`,
  `test_234`, `test_235`, `test_291`) keeps the rule and shows it on another class.
- The Camp's rank counts the heroes there are to recruit (`CampRank.most`): 69 things to build become 68, so Hamlet,
  Village and Stronghold come one thing sooner. That is meant.
- Counts of eight become seven: classes in `test_007`, `test_130`, `test_212`, `test_233`, `test_264` (`KNACKS`) and
  `test_310` (`NATURAL`), the lists of eight in `test_219` and `test_313`, and ability skins in `test_235`.
- The showcase's `ranger_actions` moment goes and `ability_trees` shows the Tinker's tree. A moment fewer shifts the
  random rolls of every moment after it: run `test_018`.
- The wiki's Ranger clips and pictures go, and its recruiting clip is recorded again with the Tinker
  (`tools/godot/wiki_scene.gd`, `tools/wiki_media.py`; `docs/guides/looking.md`).
- `docs/architecture.md`, `docs/style-bible.md`, `docs/combat/README.md` and the guides say what is so now.
  `docs/balance.md` and `docs/deepglow-roadmap.md` are records of what was measured and done: leave them.
- A Druid may come later and want the green and the leaves back. It takes them from this pull request's parent
  commit, so nothing is kept for it here.

For Zak's playtest: nothing on its own.

## Out of scope

Roles, the starting party, find chances and prices, the Heroes tab, the second tank.

## Paths

- `data/`, `assets/sprites/heroes/`, `assets/sprites/ui/`, `assets/style/deepglow.txt`
- `game/effects/classes/`, `game/entities/`, `game/dev/`, `game/ui/ui_icon.gd` (the sheet's row in `SHEETS`), and
  comments in `game/hud/journal.gd` and `game/ui/windows/`
- `tests/`, `tools/tests/runs/`, `tools/tests/test_art_sheets.py` and `test_wiki.py` (their counts of eight),
  `tools/wiki_media.py`, `tools/godot/wiki_scene.gd`
- `docs/architecture.md`, `docs/style-bible.md`, `docs/combat/`, `docs/guides/`, `docs/wiki/`
- `specs/388-the-ranger-leaves/`

## Open questions

None.

# 402 — A hero is its own files

- **Status:** landed, provisional
- **Milestone:** The whole cast
- **Depends on:** 397
- **Pull request:** [#403](https://github.com/zakpruitt/colony/pull/403)

Zak, 2026-12-27: "lets move onto implementing the new characters and removing the old ones and getting this all ready to
go". Eight heroes come in (specs 406 to 413) and two leave (414).

## Intent

A new hero today is its own files and, besides them, a row in five tables of the game and a line in some 25 tests that
say which heroes there are. Eight heroes built side by side would meet in every one of those. With this spec a hero is
added by its own files alone, it may stand in the data while it is still being built, and the game speaks of it only once
a cache may hold it.

## Requirements

- **R1. Found by its id.** A class's drawer (`game/effects/classes/<id>_drawer.gd`), its abilities' pictures
  (`assets/sprites/ui/pictures_<id>.png`), its moment in the showcase, and its place in `CharacterDemo` and in the camp
  preview are found from the classes in the data, with no table to add it to. A class with no drawer or no pictures of
  its own is shown as it is today. Whatever has to be loaded for it is loaded as the world, or the first window, is
  built, never in a fight. The tables of how a figure looks stay tables (`HeroCloth.CLOTHS`, `HeroMaterial.KINDS`,
  `HeroSparks.EXTRAS`, `HeroLife`, the colours in `assets/style/deepglow.txt`).
- **R2. In play only once a cache may hold it.** `artifact_chance` may be 0 for a class a new game does not start with.
  Such a class is not in play (`HeroClassDef.in_play()`): no cache brings it, the Camp neither shows it nor counts it
  among the hidden, the camp's rank does not wait for it, and nothing a player reads names it. Put into a party by a
  tool, a scene or a test, it fights and is drawn as any other.
- **R3. Built in steps.** A class that lists no abilities is not finished (`HeroClassDef.is_finished()`): it may stand in
  the data, never in play (`validate()` says so). A check over every class asks an unfinished one only for what it has:
  its definition is usable, its figure stands and moves. From the moment a class lists its four abilities every check
  holds it to everything a hero has. What a finished class goes without its `ClassTable` says: left unsaid, it has a
  ribbon, idle extras and outfits, and the checks ask for them. (The eight get their outfits last, in 415: until then
  their tables say so.) Each class has a line of its own at camp for any time; that the line names the class, as 269 had
  it, is not asked any more.
- **R4. The eight stand in the data,** unfinished and not in play, with the values of the table below. Each looks like
  a hero of its role (`looks_like`) until its own figure comes (404).
- **R5. Tests take the heroes from the data.** No test, in `tests/` or `tools/tests/`, lists the classes to mean all of
  them, or holds their number. What a test knows about one hero stands in that hero's `ClassTable`, or is read from the
  table of the code it checks. The list in step 8 of the hero row of `docs/standards.md` names the ones known today: 007,
  025, 057, 130, 132, 133, 134, 135, 184, 188, 198, 216, 230, 231, 233, 235, 253, 264, 276, 291, 298, 310, 388, 389,
  394, `test_talent_pictures`, and in `tools/tests/` `test_art_sheets`, `test_wiki` and `runs/test_sim_saves`.
- **R6. One hero can be measured.** `python tools/dev.py parties --hero=<id>` fights two parties in place of all of
  them: the four a new game starts with, and the same four with this hero in its role's place (for a starter, just the
  four). It takes a hero that is not in play, and goes with `--guardian`, `--without`, `--seeds`, `--camp` and
  `--json`; `--heroes --hero=<id>` watches that hero and the starter of its role. Without `--hero`, `parties` fights and
  watches the classes in play, as it does today.
- **R7. Nothing in the game changes.** `tests/recorded/` stays as it is, but for lines that hold a class's place in the
  list of classes, and for what 398 changes if it lands first. The new classes' figures go on record with 404.
- **R8. The checklist is short again.** The hero row of `docs/standards.md` says what a hero is now: the files, in
  order, the tables that stay, and what checks each. No test is named there for a line to be added.

## The eight (R4)

Health, damage and healing are at level 1, then the gain a level. These numbers are where each hero's own spec starts to
measure from.

| id | Name | Role | Health | Damage | Healing | Armour | Interval, wind-up | Range | Crit | Skill, level | Knack | looks_like |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `shellback` | Shellback | tank | 140 + 17 | 6 + 1 | 0 | 5 | 1.4, 0.4 | 1.8 | 0.05 | strongarm 3 | `mossy_hollow` | `knight` |
| `charmer` | Charmer | tank | 135 + 16 | 6 + 1 | 0 | 3 | 1.1, 0.4 | 3.0 | 0.1 | strongarm 3 | `ember_deep` | `knight` |
| `reaper` | Reaper | damage | 62 + 9 | 14 + 4 | 0 | 1 | 1.4, 0.4 | 1.8 | 0.15 | lockpicker 2 | `mossy_hollow` | `rogue` |
| `enforcer` | Enforcer | damage | 70 + 9 | 13 + 3 | 0 | 2 | 1.2, 0.3 | 5.0 | 0.15 | lockpicker 2 | `claypits` | `rogue` |
| `lamplighter` | Lamplighter | support | 60 + 8 | 4 + 1 | 0 | 1 | 1.2, 0.4 | 5.0 | 0.1 | trapspotter 3 | `old_crypt` | `bard` |
| `clockmaker` | Clockmaker | support | 60 + 8 | 4 + 1 | 0 | 1 | 1.4, 0.4 | 4.0 | 0.05 | trapspotter 3 | `ember_deep` | `bard` |
| `druid` | Druid | healer | 75 + 10 | 4 + 1 | 18 + 1 | 2 | 1.4, 0.4 | 1.8 | 0.05 | mender 3 | `old_crypt` | `cleric` |
| `shepherd` | Shepherd | healer | 72 + 10 | 4 + 1 | 18 + 1 | 1 | 1.4, 0.4 | 4.0 | 0.05 | mender 3 | `claypits` | `cleric` |

Move speed is 2.5 for all. The Druid's strikes mend (`strikes_mend`), the Shepherd's do not. Each one's artifact, with
its price until 417 fits the prices; its picture's id is its name in small letters (`shellbacks_old_shell`), and until
404 draws it the shared placeholder shows:

| id | Artifact | Price |
|---|---|---|
| `shellback` | Shellback's Old Shell | 500 gold, 40 glowcaps |
| `charmer` | Charmer's Flute | 1400 gold, 25 embers |
| `reaper` | Reaper's Hourglass | 1000 gold, 30 old bones |
| `enforcer` | Enforcer's Puck | 600 gold, 30 clay |
| `lamplighter` | Lamplighter's Matchbox | 800 gold, 30 old bones |
| `clockmaker` | Clockmaker's Key | 1600 gold, 25 embers |
| `druid` | Druid's Acorn | 700 gold, 40 glowcaps |
| `shepherd` | Shepherd's Bell | 900 gold, 30 clay |

## Interfaces

```gdscript
# sim/defs/hero_class_def.gd
## Whether the game may hand this class out: a new game starts with it, or a cache may hold its
## artifact.
func in_play() -> bool
## Whether it has its four abilities; one that has none is still being built.
func is_finished() -> bool

# tests/colony_test.gd: for every test that means "each hero".
## Every class with its four abilities, in play or not, in [method Content.hero_class_ids] order.
static func finished_classes() -> Array[StringName]
## Every class in play.
static func classes_in_play() -> Array[StringName]
```

`Content.hero_class_ids()` keeps giving every class in the data.

## Acceptance

In `tests/acceptance/test_402_a_hero_is_its_own_files.gd`, and for R6 in `tools/tests/`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_drawer_and_pictures_are_found_by_id` | every class whose files stand under its id has its drawer and pictures, with none loaded in a fight; one without them gets the rings and the placeholder |
| R2 | `test_r2_a_class_no_cache_holds_is_not_in_play` | caches opened by the hundred bring none of them; the Heroes tab, the count of the hidden and the camp's rank are what they are without the class in the data; in a party it fights |
| R3 | `test_r3_an_unfinished_class_stands_in_the_data` | no abilities and a chance above 0 is a problem said by `validate()`; none and 0 is not |
| R4 | `test_r4_the_eight_stand_in_the_data` | each is there with its role, skill, area, artifact and price, unfinished and not in play |
| R6 | in `tools/tests/runs/test_parties.py` | `--hero` fights the two parties, takes a class not in play and refuses an id nobody has |

R5, R7 and R8 are shown by the suite and the diff. **And by a trial, told in the pull request:** in a copy of the
worktree, a finished ninth hero made of the Mage's files under another id (definition, four abilities with new ids,
sheet, pictures, drawer, table, outfits, tale, camp line, colours and the rows of the look tables), in play. Say which
files it took and which tests failed before and after this spec; after it, none may but those that hold numbers on
record. It isn't committed.

## Notes for the lane

- `ClassDrawers.SCRIPTS`, `UiIcon.SHEETS`, `Showcase.ROWS` and `CLASS_MOMENTS`, `CharacterDemo.HEROES`, `BENCH` in
  `game/dev/camp_preview.gd`. The camp preview shows three at camp; let it take the first three that no new game starts
  with.
- Where the game counts the classes: `ArtifactFinds._candidates`, `Roster.is_hidden` and `still_hidden`,
  `CampRank.most`, `RosterRow.follow` and `place_wide`, `tools/godot/sim_series.gd` (`_all_capped`),
  `tools/godot/parties.gd`. A row of the Heroes tab with four places is 416's; here nothing on screen moves.
- 398 is being built at the same time and touches 184, 253, 264, 380, 390 and `round_player.gd`; 403 and 404 follow.
  Rebase on whatever lands first.
- `tools/wiki_media.py` keeps its table of clips: the wiki's pages are 418's.

## Out of scope

The eight's figures (404, 405), their abilities and how those are drawn (406 to 413), the Tinker and the Witch Doctor
leaving (414), outfits (415), the Camp's look with more than three waiting (416), any number of a hero in play, the wiki.

## Paths

- `sim/defs/hero_class_def.gd`, `sim/defs/content.gd`, `sim/expedition/artifact_finds.gd`, `sim/party/roster.gd`,
  `sim/party/camp_rank.gd`
- `data/heroes/`
- `game/effects/classes/class_drawers.gd`, `game/ui/ui_icon.gd`, `game/ui/windows/camp/roster_row.gd`,
  `game/ui/windows/augment_picture.gd` (`_owned`) and `game/ui/picture_specimen.gd` (`_sheet_place`), which read
  `UiIcon.SHEETS`,
  `game/ui/windows/roster_tab.gd`, `game/entities/character_demo.gd`, `game/art/gallery.gd`, `game/dev/`
- `tools/godot/parties.gd`, `tools/godot/guardian_fights.gd`, `tools/godot/sim_series.gd`, `tools/devkit/parties.py`,
  `tools/wiki_media.py` (`hero_classes()` gives the classes in play), `tools/tests/`
- `tests/`
- `docs/standards.md`, `docs/architecture.md`, `docs/guides/`, `CLAUDE.md` (its row on `parties`), `docs/style-bible.md`
  (its two lines on `UiIcon.SHEETS`), `.claude/skills/write-spec/SKILL.md` (what it says of taking a class out)

## Open questions

None.

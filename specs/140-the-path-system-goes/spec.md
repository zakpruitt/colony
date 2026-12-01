# 140 — The path system goes

- **Status:** landed (provisional)
- **Milestone:** M10
- **Depends on:** 139
- **Pull request:** [#141](https://github.com/zakpruitt/colony/pull/141)

## Intent

Since spec 139 no class has a skill path, and the code that served paths, tiers and path ranks is
unreachable. This spec deletes it, so the next reader finds one way a hero learns things: four
abilities, a tree each. The save loses its field for path XP and becomes version 13; as Zak decided
(2026-11-30, no save migration), a save of any earlier version is refused and the game starts new, so
the steps that brought old saves forward go too.

## Requirements

- **R1.** Nothing a player with a new game sees or the simulation does changes: every test that is not
  about paths, path ranks or an old save's upgrade passes unedited but for names that moved, and no
  recorded state hash changes.
- **R2.** The path system is gone from `sim/`, `game/` and `tools/`: `TalentTreeDef`, `SkillPathDef`,
  `PathRanks`, `PathTraining`, `SimEvent.PATH_RANKED`, `Content.talent_tree()` and its `TALENTS` kind,
  `Hero.ranks`, and the views that only drew paths (`TalentTreeView`, `TalentNode`, `PathBanner`,
  `RankBar`, `RankStanding`, `PathColours`, and whatever of `HeroTalentsTab`, `NextStrip` and
  `HeroWindows` only they used). A branch that asked "has this class a tree?" is gone with the side
  that answered yes. No file there says path, tier or rank of a talent, in code or comment, where it
  meant this system (a stage's course, a file path and a camp upgrade's rank are other things).
- **R3.** A save is version 13 and holds no `"paths"` field. `Simulation.upgrade_save` and every step
  behind it (`_save_1_to_2` to `RosterSave.upgrade_11_to_12`) are gone. A save of version 12 or
  earlier, or of a later or unreadable version, is refused with a problem that names its version,
  and the game starts new, keeping the refused file as the game already keeps a save it cannot read.
  A version 13 save with a `"paths"` field is refused too.
- **R4.** The headless run's JSON summary (`dev.py sim`) no longer reports path ranks; what else it
  reports is unchanged, but that `capstone_at`, which only a path had, goes too.
- **R5.** The docs are true: `docs/architecture.md`, `docs/standards.md`, `docs/design/plan.md` where it
  describes paths as built, the wiki's pages, and the skills under `.claude/skills/` say nothing of
  paths, path ranks or save upgrade steps as things the game has.

## Interfaces

Removed, as R2 and R3 list. `Simulation.SAVE_VERSION` is 13. Nothing added.

## Acceptance

In `tests/acceptance/test_140_the_path_system_goes.gd`, written before the code and seen to fail,
except R1, which is the suite.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | the unedited suite | Every recorded state hash as on `dev`; the pull request lists each test file it changed and why |
| R2 | `test_r2_no_path_code` | None of R2's class names, members or events is declared or named in a script under `sim/`, `game/` or `tools/`; `data/talents` does not exist; `Content` has no talents kind |
| R3 | `test_r3_a_save_is_version_13` | A new game's save is version 13 with no `"paths"`; it round-trips to the same state hash |
| R3 | `test_r3_an_older_save_is_refused` | Versions 1, 9, 12 and 14, and a version 13 with `"paths"`: each refused with its version named; a `Main` given one starts a new game and the file is kept |
| R4 | `tools/tests/` (a Python test) | The summary's keys: none of ranks, the others as before |
| R5 | none | Zak reads the pages |

A test of a save upgrade step, or a part of a test that builds an old version's save to see it brought
forward, loses its subject: the pull request lists each, with what it checked. A check in such a test
that is not about the step (a level worked out from XP, a roster's order, a field's bounds) is kept on
a version 13 save.

## Out of scope

- The summon system (`SummonDef`, `BattleSummons`, `SummonSprites`): the next spec.
- Renaming talents to anything else: "talents", "talent points" and `TalentSave` stay.
- Any ability, number or drawing.

## Paths

- `sim/defs/talent_tree_def.gd`, `sim/defs/skill_path_def.gd`, `sim/party/path_ranks.gd`,
  `sim/expedition/path_training.gd` (removed, with their `.uid`); `sim/defs/content.gd`,
  `sim/party/hero.gd`, `sim/party/party.gd`, `sim/party/talent_rules.gd`,
  `sim/expedition/expedition.gd`, `sim/sim_event.gd`, `sim/simulation.gd`, `sim/talent_save.gd`,
  `sim/area_save.gd`, `sim/resource_save.gd`, `sim/roster_save.gd`, and any other file under `sim/`
  only to delete what R2 or R3 names
- `game/ui/windows/` (the path views removed; the rest only to delete what R2 names),
  `game/hud/` and `game/ui/frame/` (only a comment or word R2 makes untrue), `game/hud/journal.gd`, `game/ui/picture_specimen.gd`, `game/dev/` (only to delete what R2 names)
- `tools/godot/run_sim.gd`, `tools/godot/talent_spender.gd`, `tools/dev.py` (a rule or cap that names
  a removed file, and a command's help that speaks of paths), `tools/tests/`
- `tests/` (as Acceptance says), new `.uid` files
- `docs/`, `.claude/skills/`, `CLAUDE.md` (only a sentence made untrue)

## Open questions

None.

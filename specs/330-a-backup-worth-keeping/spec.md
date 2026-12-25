# 330 — A backup worth keeping

- **Status:** landed, provisional
- **Milestone:** Saves that hold
- **Depends on:** 250, 321
- **Pull request:** [#329](https://github.com/zakpruitt/colony/pull/329)

## Intent

A reviewer read how the game saves and found no way for ordinary play to lose a save, but found that the
backup protects less than it seems to. Closing the window saves twice, fifty milliseconds apart, so after
every quit the backup is a copy of the same moment as the save; a save that is cut short is treated as no
save at all, and the next two writes delete it and its backup; and the game writes whatever state it is
in without asking whether it could load it again. This spec makes the backup the save before this one,
keeps a damaged file as a refused one is kept, and stops the game writing a save it would refuse.

## Requirements

- **R1. Quitting saves once.** Closing the window writes the save once. After a quit, `colony.save.bak`
  is what the last autosave before it wrote, not a copy of the closing save. The game still saves when
  it leaves the tree with no close request.
- **R2. A damaged file is kept.** A save file that is there but is not a save the game can read (cut
  short, not JSON) is set aside before anything is written, under the names spec 250's R2 gives a
  refused file. This replaces the sentence of 250's R3 that leaves a damaged file where it is. When the
  save is damaged and the backup is good, the game goes on from the backup and the backup is still on
  disk, unchanged, after the first autosave.
- **R3. The game writes no save it would refuse.** Before writing, the game asks the simulation's own
  check of a save for problems. With one, nothing is written, the files on disk stay as they are, and an
  error names the problem in the log, once for each problem and not every thirty seconds. A write the
  store reports as failed is logged the same way.
- **R4. A write that did not finish is not put in place.** The store checks that the whole file reached
  the disk before it renames the temporary file over the save; if not, the save and its backup stay and
  the write reports failure.
- **R5. Looking away during the opening bar.** A game started and left for another window while the
  catch-up bar runs is held to the background's frame limit from its first played frame, as one left
  after the bar is.
- **R6. Tests read as the game reads.** `SaveStore.read`, which only tests call and which repeats the
  loop of `read_accepted`, is gone; its tests go through `read_accepted`.

## Interfaces

`SaveStore.write` returns whether the save is in place, as today. `SaveStore.read_accepted` keeps its
name and its meaning for a good and for a refused file.

## Acceptance

`tests/acceptance/test_330_a_backup_worth_keeping.gd`, one test for each requirement, each writing only
under `ColonyTest.save_path()`. R1 counts the writes of one close in `main.tscn` and reads the backup
after it. R2 has a cut-short save with a good backup, with a cut-short backup, and with none. R3 has a
state the check refuses (gold below zero): two autosaves later both files are as they were. R4 uses a
store whose write is made to fail. Tests of 250 that pin a damaged file staying in place move with this.

## Out of scope

Two copies of the game open on one save, and telling the player on screen that a save was set aside or
not written: both need words on screen and are Zak's to decide. A file that cannot be opened at all. The
save's format and version. What the simulation's check accepts (spec 325).

## Paths

`game/save/save_store.gd`, `game/main.gd`, `game/sim_driver.gd`, `tests/`, `docs/`,
`specs/330-a-backup-worth-keeping/`

## Open questions

None.

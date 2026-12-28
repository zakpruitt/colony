# 414 — The whole cast comes in

- **Status:** provisional
- **Milestone:** The whole cast
- **Depends on:** 406, 407, 408, 409, 410, 411, 412, 413, 416, 422
- **Pull request:** —

Zak, 2026-12-27: "lets move onto implementing the new characters and removing the old ones".

## Intent

The eight new heroes stand finished in the data and nobody can find them. With this spec they are in play: a cache may
bring any of them, and the wiki tells of each. The Tinker and the Witch Doctor leave right after (421).

## Requirements

- **R1. The eight are in play.** Each has an `artifact_chance` above 0: the Mage's, until 417 fits them all. A cache may
  bring any of those a new game does not start with; the Heroes tab, the count of the hidden and the camp's rank take
  them in.
- **R2. The wiki tells of each** what its checks ask of a hero in play: its part of `heroes.html` by role (figure,
  numbers, strike, four abilities with their augments, artifact and price, knack, skill at camp) and its rows in that
  page's tables and in those of `combat.html` and `camp.html`; five clips, its strike and each ability with its whole
  tree; the front page's counts. Every number is the data's. What the new moves' rules are is told in 418.
- **R3. Nothing else moves.** The heroes of today fight, look and cost as before. What a recorded game finds in its
  caches changes, and is recorded again.
- **R4. The parties' check knows that the fit is still to come.** Each of the eight was fitted beside the four a new
  game starts with, and no two of them beside each other. Where a party of `parties --pairs` (422) is further from the
  easiest than `test_parties.py` allows, or a role is worth less in it, the check allows what is measured, with a line
  that says it is 417's to set back. A party that never wins, or a role that is worth nothing, is not allowed: stop and
  say so.
  The few do not show all (with the Shellback in play they passed at the Deep Maw, and all sixteen were nine levels
  apart): play every party there is once, `parties --seeds=3`, and look for one that never wins.

## Acceptance

In `tests/acceptance/test_414_the_whole_cast_comes_in.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_cache_may_bring_any_of_them` | over many caches each class a new game does not start with is found once, and none twice |
| R2 | `tools/tests/test_wiki.py`, `test_380_every_class`, `test_389` | they ask the wiki for each class in play |

R3 by the recorded figures and fights: no line of a hero of today moves but in the games that open caches. R4 by
`tools/tests/runs/test_parties.py`, and in the pull request the table of `parties --pairs --without --seeds=12` at each
guardian, and of every party there is how far the hardest is from the easiest at each, and which they are.

## Notes for the lane

- `python tools/wiki_media.py --only=<class id>` makes a class's clips. A clip is at most 400 KB and all of `docs/wiki/`
  at most 20 MB (`WIKI_BYTES` in `tools/tests/test_wiki.py`, 16 today): raise it here. Three at a time are as many as
  the machine takes well.
- `docs/combat/<id>.md` and the abilities' own words say what each does: a script can write most of a hero's part from
  `data/`, in the form the parts of today have. Then read each as a player would.
- The sprites of the wiki are copies of the sheets (`docs/wiki/sprites/`).
- `_stage_hero` (`tools/godot/wiki_scene.gd`) hurts a hero for a move that waits for the hurt. `Give It Back` waits
  until its hero has kept a share of its health (406, R9), and wants the same there.
- 421 is built beside this on the same day and takes the two out: leave everything of theirs alone.

## Out of scope

Any number of the eight (406 to 413 set them, 417 fits them), outfits for them (415), the wiki's telling of the new
rules and its last reading (418), the two who leave (421).

## Paths

- `data/heroes/` (the eight's `artifact_chance`), `tests/support/classes/` (the same)
- `tools/tests/runs/test_parties.py` (its two limits)
- `docs/wiki/`, `tools/wiki_media.py`, `tools/godot/wiki_scene.gd`, `tools/godot/wiki_*.gd`, `tools/tests/test_wiki.py`
- `tests/acceptance/test_414_the_whole_cast_comes_in.gd`, `tests/recorded/`, `tests/support/recorded_games.gd`, and an
  older test that fails because there are more classes in play

## Open questions

None.

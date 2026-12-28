# 418 — The wiki with the whole cast

- **Status:** provisional
- **Milestone:** The whole cast
- **Depends on:** 415, 417
- **Pull request:** —

## Intent

The wiki is where Zak reads how the game works. It should show the thirteen heroes as they now are.

## Requirements

- **R1. The thirteen are on it.** `heroes.html` has each hero by role with its figure, its numbers, its strike, its four
  abilities with their augments, its artifact and price, its knack, its skill at camp, its outfits, and five clips: the
  strike and each ability with its whole tree. `combat.html`, `gallery.html`, `camp.html`, `index.html` and the others
  name, count and show the cast as it is.
- **R2. The rules the new moves brought are told once,** in plain words with their numbers: a blow that turns critical,
  a foe blinded, the clock stopped, a blow taken back, a shell that keeps damage, a guardian that shakes off stuns.
- **R3. Nothing is out of date.** No page names a hero who has left, a number that has moved or a "Planned" that is
  real.
- **R4. It stays light:** each clip at most 400 KB as today, all of `docs/wiki/` at most 20 MB (16 today).

## Acceptance

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `tools/tests/test_wiki.py` | five clips for each class in play, each named by a page; each class, ability and augment of the data on `heroes.html` |
| R3 | same | no page names an id or a name that the data does not hold |
| R4 | same | the new limit |

The rest is read page by page beside `data/`.

## Out of scope

Anything the game does. The page of hero quests.

## Paths

- `docs/wiki/`, `tools/wiki_media.py`, `tools/godot/wiki_scene.gd`, `tools/godot/wiki_*.gd`, `tools/tests/test_wiki.py`

## Open questions

None.

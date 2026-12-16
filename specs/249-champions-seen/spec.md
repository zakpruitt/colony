# 249 — Champions seen

- **Status:** landed on dev (2026-12-16)
- **Milestone:** Finds
- **Depends on:** 247, 248
- **Pull request:** [#248](https://github.com/zakpruitt/colony/pull/248)

## Intent

248 puts a champion in one chamber in many. This makes it something a player spots across the room.

## Requirements

- **R1. Plainly marked.** In the world it stands in a slow, bright ring of the crown's gold, and its lit
  lines are drawn in that gold, so that beside one of its kind, and with its feet hidden in a melee, its
  body alone tells it apart. (Its kind's lines are all but the area's hot light already.) Over its head, from the fight's start to its death, is a small
  health bar, the only one over any monster: 24 world pixels wide and 2 high, a dark track filled in the
  area's hot light, with a small crown at its left end. It follows the head, empties as the champion is
  hurt, and gives way to the callouts and names over heads as they do to each other. Waiting, before a
  fight, the champion shows the ring, the gold lines and the crown alone. A monster beside it is drawn as
  before. It is drawn from its kind's own sheet.
- **R2. Said.** Met fresh, a callout over it (`Champion!`); slain fresh, the gains are drawn large and the
  journal has a line (`The party slew a champion Ghoul`). Stale, the line alone. The away report counts
  them.
- **R3. It costs little.** A frame with a champion on screen costs within 0.1 ms of the same frame
  without, by `dev.py perf`; at rest it allocates nothing.
- **R4. The showcase plays one,** met and slain, and the wiki's monsters page tells of them with a picture.

## Interfaces

```gdscript
# game/entities/champion_mark.gd: the ring, the crown and the bar, on a champion's sprite and on no other's
class_name ChampionMark
```

## Acceptance

`tests/acceptance/test_249_champions_seen.gd`, one test for each of R1, R2 and R4, named for it, each with
its other case: an ordinary monster beside it unmarked, a stale event, an away time with none.

For Zak's playtest: whether 1 in 40 feels like a treat; whether the mark reads in a melee.

## Out of scope

New monster sheets, the boss plate at the top of the screen for it, bars over other monsters, a sound of its own, changing 248's numbers.

## Paths

- `game/world/`, `game/entities/`, `game/effects/`, `game/hud/`, `game/save/`, `game/ui/`, `game/dev/`
- `assets/sprites/effects/`, `assets/style/deepglow.txt`, `tools/tests/test_121_deepglow_sheets.py`
- `tests/acceptance/test_249_champions_seen.gd`, `tests/support/`, and existing tests that pin the journal's
  order or the showcase's moments, changed only that far and named in the pull request
- `docs/architecture.md`, `docs/wiki/`, `docs/guides/`

## Open questions

None.

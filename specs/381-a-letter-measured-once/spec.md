# 381 — A letter measured once

- **Status:** landed, provisional
- **Milestone:** The code, kept easy to add to
- **Depends on:** 058, 061, 198, 379
- **Pull request:** [#378](https://github.com/zakpruitt/colony/pull/378)

## Intent

Looking for why the tests are slow (spec 380) found that the game is, in one place: a hero's window took 46
milliseconds to make on Zak's machine, near three frames in which the picture stands still, and the main
scene 340. Most of the first and nearly half of the second was three small things done over and over. Every
time a label was measured, each of its letters was measured again from its 108 pixels; each control given a
tooltip looked through all those given one before it; and each part of the screen that listens to the world
had the whole list of listeners sorted again. Each is now done once: the window takes 7 milliseconds and the
main scene 195. Nothing on screen changes.

## Requirements

- **R1. A letter's width is worked out once,** as the font is built. Every text is as wide as it was.
- **R2. Giving a control a tooltip does not look through all that have one.** Those freed since are still
  forgotten, and never pile up.
- **R3. Who hears which event is worked out once they have all come,** not as each comes. Each hears what it
  heard, in the order it did, and one that comes while an event is told hears from the next on.

## Interfaces

None changes: `UiText.width(text, bold) -> int`, `UiText.advance(character, bold) -> int`,
`UiTip.attach(...)`, `WorldListeners.hear(...)`, `stop(...)`, `tell(...)`.

## Acceptance

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_381` `test_r1_...` | each letter as wide as drawn, a text the sum, the engine's font the same |
| R2 | `test_381` `test_r2_...` | hundreds of controls given a tip and freed leave few behind |
| R3 | `test_381` `test_r3_...`, 198's R2 | the order, and one who comes mid-event |

The time to make a hero's window and the main scene, before and after, is in the pull request.

## Out of scope

Anything seen or heard. `SoundPlayer`, which loads its sounds afresh for each main scene (8.6 ms).

## Paths

`game/ui/ui_text.gd`, `game/ui/ui_tip.gd`, `game/world/world_listeners.gd`,
`tests/acceptance/test_381_a_letter_measured_once.gd`, `docs/guides/performance.md`,
`specs/381-a-letter-measured-once/`

## Open questions

None.

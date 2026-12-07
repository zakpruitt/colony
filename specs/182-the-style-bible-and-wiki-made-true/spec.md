# 182 — The style bible and the wiki made true

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 177, 178, 179, 180
- **Pull request:** —

## Intent

The game is in Deepglow, but `docs/style-bible.md` still opens with the master palette and
describes shaded sprites, coloured states and old UI colours for hundreds of lines before its
Deepglow sections, and several wiki pages still name red, green, cyan and orange things that are
gone. A reader cannot tell which rule is alive. This spec rewrites both to say what the game is
now. It changes no code.

## Requirements

- **R1. The style bible leads with Deepglow.** It opens with the look as it is: black figures
  with one colour a class, very dark caves each with a pale light, bright effects, the UI's eight
  colours and what each means, and the one rule for a colour in the world's words (spec 180).
  Its Deepglow sections are kept, in an order a newcomer can follow: colours, figures, monsters,
  caves and props, effects, the UI, text, sound, workflow.
- **R2. What is dead is gone; what is kept is marked.** A rule that describes art or UI no
  longer in the game (shading ramps for heroes, state colours, old bars and frames, old effect
  colours) is deleted. The master palette's section shrinks to what still uses it: the pictures
  and icons baked by `tools/art.py` (`pictures_*`, `hud_icons`, `resource_icons`) and their lint,
  said plainly as the one place old art remains.
- **R3. Every rule kept is checked against the code.** For each number, name or path the style
  bible states (a colour's hex, a constant, a file, a cap), find it in `assets/style/`, `game/`
  or `tools/` and correct or delete what does not match. The line on particle caps is among them.
- **R4. The wiki is true.** On every page of `docs/wiki/`, a sentence that names a colour of
  something on screen names the colour it has now, or names none. `combat.html`, `heroes.html`,
  `loop.html`, `monsters.html`, `gallery.html` and `camp.html` are known to hold old ones. Each
  page's numbers are checked against `data/` and the sim as `CLAUDE.md` asks, and corrected.
- **R5. The wiki shows the look.** `index.html` has a short part, "How it looks", saying the
  look in plain words with two or three pictures taken from `dev` with `tools/dev.py shot` (a
  fight, a window, a guardian), saved under `docs/wiki/` beside its other pictures.
- **R6. Other docs point right.** `docs/architecture.md` and `docs/standards.md` name no deleted
  class or file (`Palette`, `UiColours.OLD`, old effect scripts); `specs/README.md`'s process text
  is untouched.
- **R7. Plain words.** Short sentences, no history ("used to", "the old", "no longer") in the
  style bible: it says what is. The wiki keeps its voice.

## Interfaces

None.

## Acceptance

No test: no code changes. The pull request lists, by section, what was deleted, what was
corrected (the old value and the new, and where the new one was read), and anything found wrong
in the code or data rather than the docs, which is reported and not fixed.

## Out of scope

- Any file under `game/`, `sim/`, `data/`, `tools/`, `tests/`, `assets/` (but for pictures saved
  under `docs/wiki/`).
- `docs/deepglow-roadmap.md` and `docs/wiki/roadmap.html`: the lead's.
- `docs/design/plan.md`.

## Paths

- `docs/style-bible.md`, `docs/architecture.md`, `docs/standards.md`
- `docs/wiki/` (every page but `roadmap.html`), and new pictures there

## Open questions

None.

# 183 — The wiki shows the game moving

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 180, 182
- **Pull request:** —

## Intent

The wiki's words are true to Deepglow (spec 182), but eight of its eleven screenshots were taken
before the look went in, the three new ones carry the showcase's caption, and nothing on it
moves. Zak asked for the wiki to show the game as it is now, with animations as the art sheets
he approved showed them: each class and its abilities playing, each monster moving, the screens
in use. This spec retakes every picture from `dev` and adds short looping clips recorded from
the game itself, so what the wiki shows is what the game does.

## Requirements

- **R1. A `clip` command.** `python tools/dev.py clip --name=<n> [--scene=res://…] [--seconds=S]
  [--fps=F] [--start=S] [--crop=x,y,w,h] [--scale=N] [--ui-room=…]` runs a scene as `shot` does,
  saves frames at a steady game-time step (the frame count and timing do not depend on how
  loaded the machine is), and has `ffmpeg` (found on `PATH`) write `.shots/<n>.mp4` (H.264,
  yuv420p, no sound, nearest-neighbour scaling so pixels stay sharp) and `.shots/<n>.png`, its
  first frame, as a poster. With no `ffmpeg` it says so and exits non-zero. It is not part of
  `check`. `CLAUDE.md`'s command table lists it.
- **R2. A showcase moment without its caption.** A scene can play one showcase moment with the
  caption hidden (a switch on `Showcase`, off by default), so a clip or shot of it shows only
  the game.
- **R3. Every picture is of today's game.** Each `<img>` under `docs/wiki/` that shows the game
  is retaken from `dev`, at 1280x720, with no caption, and shows what its page says beside it.
  A picture no page uses is deleted. Captions and alt texts say what is in the picture.
- **R4. Clips of the heroes.** `heroes.html` has, for each of the eight classes, a clip of the
  hero standing and striking, and one clip of each of its four abilities landing on a monster,
  cropped to the fight and scaled so the figures read (the world's pixels at a whole multiple).
- **R5. Clips of the monsters.** `monsters.html` has, for each monster and each guardian, a clip
  of it moving and landing its blow, grouped by area.
- **R6. Clips of the game's moments.** `index.html`'s "How it looks" leads with one clip of a
  fight at full size. `combat.html`: a fight with a critical hit, a status put on and wearing
  off, a guardian's arrival and death. `loop.html`: a climb between stages, a rest at camp, a
  wipe and revival, a side quest worked. `camp.html`: an upgrade bought, a hero recruited.
  `levels.html`: a level gained and a talent taken in the hero window.
- **R7. Clips are small and loop cleanly.** Each clip is 2 to 8 seconds, at most 400 KB, and the
  whole of `docs/wiki/` grows by at most 15 MB. A clip loops: it starts and ends at rest, or on
  the same pose. A moment whose point is a change (a running fight, a climb to the next stage,
  a rest after a fight, a window after an upgrade, a recruit or a talent) may end changed.
- **R8. The page stays light and polite.** A clip is a `<video muted loop playsinline
  preload="none">` with its poster; one small script in `docs/wiki/` plays a clip only while it
  is on screen and pauses it when it leaves; with `prefers-reduced-motion` nothing plays by
  itself and each clip shows its controls. `image-rendering: pixelated` keeps the pixels sharp.
  Without the script every clip still shows its poster and can be played. The pages still pass
  whatever tests read them (`test_059`, `060`, `061`, `065`, `067`, `068`).
- **R9. How to redo it.** `docs/wiki/technical.html` gains a short part, "Retaking the wiki's
  pictures and clips", and the commands for every picture and clip are kept in one script,
  `tools/wiki_media.py` (standard library only), that retakes all of them or one by name.
- **R10. Seen.** Open every clip's poster and at least three frames of each clip; say in the
  report which clips read well and which do not, and why.

## Interfaces

- `tools/dev.py clip`, as R1.
- `tools/wiki_media.py [--only=<name>] [--list]`.

## Acceptance

`tools/tests/`: the `clip` command's arguments, its `ffmpeg` command line (built, not run) and
its clear failure with no `ffmpeg`; `wiki_media.py --list` names every `<img>` and `<video>`
file the wiki's pages use, and every listed file exists and is within R7's sizes. R2 has one
acceptance test, `tests/acceptance/test_183_the_wiki_shows_the_game_moving.gd`: a showcase with
the switch on shows no caption, and with it off shows one. R3 to R6 are checked by the lists in
`wiki_media.py` and by looking (R10).

## Out of scope

- Anything the game does or draws, but for R2's switch.
- Sound. `docs/wiki/roadmap.html`. The sprite gallery's sheets.
- Redrawing art still in the master palette: it is recorded as it is.

## Paths

- `tools/dev.py`, `tools/godot/` (the script `shot` runs, or one beside it), `tools/wiki_media.py`,
  `tools/tests/`
- `game/dev/showcase.gd`, `game/dev/showcase_moments.gd` (R2's switch only)
- `tests/acceptance/test_183_the_wiki_shows_the_game_moving.gd`, and its `.uid`
- `docs/wiki/` (every page but `roadmap.html`; `images/`, a new `clips/`, the script, `wiki.css`)
- `CLAUDE.md` (the command table only)

## Open questions

None.

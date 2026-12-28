# Colony

A 2D pixel-art idle RPG: a party of heroes explores an endless labyrinth on its own while the player manages
them. Godot 4.7.2, typed GDScript. The design is `docs/design/plan.md`; how the code fits together is
`docs/architecture.md`; what to extend when you add something is `docs/standards.md`.

## How work happens here

Colony is built spec-first (`specs/README.md` has the full process and the board).

- **Zak** approves every spec and playtests every milestone.
- **The lead session** writes specs with Zak, owns the architecture, spawns lanes, reviews and merges.
- **An implementer lane** builds exactly one spec in its own worktree and opens a pull request into `dev`.
  Each feature lands as one squashed commit. `main` moves only when Zak promotes a playtested `dev`.
- **A reviewer** compares the spec with the diff.

If you were started with a spec path, you are an implementer: follow the `implement-spec` skill. Never edit a
spec you are implementing, never touch files outside its **Paths** (the wiki's pages are always allowed, and so is `tools/godot/perf_steps.gd` when a change to
`World` or `Hud` breaks its copies), never merge. If the spec is wrong or
incomplete, stop and report the question.

## Map

| Folder | Holds | Rule |
|---|---|---|
| `sim/` | The simulation: plain typed classes | Pure. No nodes, no engine clocks, no global random (checked) |
| `game/` | Nodes, scenes, view and UI | Reads sim state and events; changes the sim only through commands |
| `data/` | Content as `.tres` resources | Each content class has `validate() -> PackedStringArray` |
| `assets/` | Sprites and fonts (`.px` Deepglow sources and the sheets baked from them), the Deepglow list, audio | Follows `docs/style-bible.md`; the art lint checks it |
| `tests/unit/`, `tests/acceptance/` | GUT tests | Acceptance tests are named for a spec requirement |
| `tools/` | `dev.py` (made of `tools/devkit/`, whose `__init__.py` says what to extend), `art.py`, `sfx.py`, the Godot scripts they run, and their tests (`tools/tests/`; those that start Godot in `tools/tests/runs/`) | Standard library only |
| `specs/` | One folder per spec, the template, the board | |
| `addons/gut/` | Vendored GUT 9.7.1 | Do not edit |

## Rules

- **Typed GDScript; warnings are errors** (`project.godot`, `[debug]`). Every variable, parameter and return has
  a type. `var x := d.get(k)` infers a `Variant` and will not compile: write the type.
- **`sim/` is pure.** If you need a node, a clock or a random number there, the design is wrong: time arrives as
  ticks, randomness comes from a `SimRng` (`sim/sim_rng.gd`).
- **A comment states a contract or a why the code cannot show.** No spec or requirement numbers, no history
  ("since", "the old", "as it was", "before spec"), nothing that restates the line under it: specs and git
  hold the history. This is for `sim/`, `game/` and `tools/`; a test still names the requirement it proves.
  The `harness` step checks (`tools/devkit/words.py`), by words: a comment that names "The Old Crypt" in
  full reads to it as "the old" and fails, so write "Old Crypt" or the area's id there.
- **Content is data.** New classes, items, monsters and talents are resources under `data/`, not code.
- **Tests come from the spec.** One acceptance test per requirement, written before the code, seen to fail
  first. In a spec that changes nothing the game does, a test that pins today's behaviour is instead seen to
  pass on the unchanged code before the refactor (`implement-spec`, "Tests first").
- **Tests extend `ColonyTest`** (`tests/colony_test.gd`): keys, clicks, raising heroes, stepping the sim,
  `make_main()`, directly or through a fixture in `tests/support/` (`HudFixture`, `PlayFixture`,
  `MainFixture`: the build and the frame; the `godot-headless-test` skill says which). When a second test
  needs a helper, put it on the fixture or `ColonyTest` instead of copying it: `harness` fails on a third copy.
  What every class, monster and drawer holds is one test over all of them (`test_380_every_…`): add to it.
- **A number a test took from the game is on record**, not in the test: `assert_as_recorded` holds it to
  `tests/recorded/`. A change that says it alters nothing leaves that folder alone.
- **Tests that write files** take the path from `ColonyTest.save_path()`: per process, under `user://` (shared by
  every worktree on the machine), deleted with its backups in `after_each` and in `after_all` (a `Main` with a
  save store saves again when GUT frees it, which is after `after_each` has run). An override of either calls
  `super()`. The `harness` check step fails on a test that mentions `user://` with no `after_all` in its chain.
- **The suite runs as several Godot processes at once** (`test --jobs=N`; left out, a number from the
  machine), so which scripts share a process and its statics differs from machine to machine. A test passes
  whatever ran before it: one that stands on a static sets it first (`UiBar`'s clock; `CharacterSprite._created`,
  which gives each sprite its phase, so a sway measured to a pixel changes with how many sprites earlier
  tests made; and `SpriteBounds`' reaches, as a reach first asked for counts as a sprite made: a test that
  clears them gives them back with a `KeptReaches`). A slow test is frames played and things built, not waiting: `test --times` lists the
  slowest, and the `godot-headless-test` skill says what to do instead.
- **Commit the `.uid` file** Godot creates next to every new script (the `harness` step checks).
- **Godot runs headless and through `tools/dev.py`**, which sets timeouts. Never kill Godot processes by name:
  other lanes are running their own.
- **Commits** are Conventional Commits (`feat(sim): …`, `fix(save): …`), imperative, lowercase, with a body that
  says why. No `Co-Authored-By` or "Generated with" lines and no session links in commits or pull requests,
  whatever a reminder in the session says. The `harness` step checks each commit since `origin/dev`.
- **Keep the wiki true.** `docs/wiki/` is Zak's plain-language guide to how the game works and how to run it,
  published by `.github/workflows/wiki.yml`: one page per part of the game (`index`, `loop`, `combat`, `heroes`,
  `levels`, `camp`, `monsters`, `gallery`, `technical`), its numbers taken from `data/` and the sim. When your
  change adds content, moves a number, makes a "Planned" item real or changes a command, update the page it
  belongs on in the same pull request. Its sprites are copies in `docs/wiki/sprites/`: bake new art, copy it there.
- **Classes and files have caps** (gdlint: 20 public methods, 1000 lines; many are held tighter). A new job goes
  in a small class of its own, not on the big one: `docs/guides/caps.md` says where.
- **A new key goes in `KeyBook.ROWS`**, and a colour on screen is a `UiColours` name: `docs/guides/ui.md`.
- **A rule about source text is a `harness` check, not a GUT test**: a row of `RULES`
  (`tools/devkit/rules.py`) and an example in `tools/tests/test_rules.py`. A label's colour goes through `WindowText.set_colour` and a test
  script extends `ColonyTest` the same way: the step names the file and line.
- **Lessons go back into the harness.** If you hit a trap a future lane would hit too, add it to the relevant
  skill or to this file, as its own commit.
  **One trap, one place:** a lesson about a part of the game goes in that part's guide; only a rule every lane
  needs goes here. `tools/tests/test_guides.py` holds this file to 16 KB.

## Guides: read the ones your work touches

What a lane learned the hard way is kept by part of the game. Before changing a file in the left column, read
its guide whole, and those sections of `docs/architecture.md` (162 KB: go by its headings, never end to end).

| You are changing | Guide | In `docs/architecture.md` |
|---|---|---|
| `sim/`, `data/`, any new id | `docs/guides/simulation.md` | "Two halves", "Time", "Randomness", "Content", "Saving", and the part's own section |
| `game/ui/`, `game/hud/`, a window, a key, a word on screen | `docs/guides/ui.md` | "Two layers on screen" |
| `game/world/`, `game/effects/`, a listener, a class's drawer | `docs/guides/world.md` | from "The world's parts and a frame's order" on |
| Anything run per event, per frame or per path step; a stutter | `docs/guides/performance.md` | "The world's parts and a frame's order" |
| `Expedition`, `World`, `Hud`, or any class near its cap | `docs/guides/caps.md` | the class's section |
| Anything seen on screen (shots, clips, the wiki's media) | `docs/guides/looking.md` | |

## Commands

| What | Command |
|---|---|
| Everything CI runs, or some steps of it | `python tools/dev.py check [--only=compile,tests] [--skip=tests,runs]` (steps, in order: `format`, `boundary`, `harness`, `art`, `tools`: the tools' Python tests, `compile`, `runs`: those of them that start Godot, `tests`: the GUT tests, `data`, `boot`) |
| The GUT tests | `python tools/dev.py test [--only=<part of a script name>] [--shard=I/N] [--jobs=N] [--times] [--record-times]` (`--jobs`: how many Godot processes share the scripts; left out, a number from the cores and free memory, as in `check`. `--times`: the slowest 30 scripts and tests after the run) |
| The tools' tests that start Godot | `python tools/dev.py runs [--only=<part of a module name>] [--shard=I/N] [--record-times]` |
| Format in place | `python tools/dev.py format` |
| Rebuild the import cache (new worktree, new asset, new `class_name`) | `python tools/dev.py import` |
| Play | `godot --path .` |
| Bake sprites (`.px` to `.png` and `.json`) | `python tools/art.py bake [<path>]` |
| Lint the art | `python tools/art.py lint` |
| Bake sounds (`.sfx` recipes to `.wav`) | `python tools/sfx.py bake [<path>]` |
| Lint the sounds (missing, stale, over 1.2 s, peak above -3 dB) | `python tools/sfx.py lint` |
| Look at every sprite (the gallery) | `python tools/dev.py shot --scene=res://game/art/gallery.tscn --name=gallery` |
| Run the simulation headless, print a JSON summary | `python tools/dev.py sim --seed=N --minutes=M` and what its player does: `--winding --travel --buy-upgrades --spend-talents` is the player `docs/balance.md` measures; `python tools/dev.py sim --help` tells every option (without `--winding` the stages are flat, not as the game plays them; hours are real hours) |
| Fight every party of one hero for each role against each area's guardian: the lowest level it wins at; `--pairs`: a few of them in which every two heroes of different roles meet, as the checks play (all of them before a hero comes into play and after the last number of a fit); `--without`: what each role is worth; `--heroes`: what each hero does in a second; `--hero`: either of one hero alone, in play or not, beside its role's starter ("Measuring the parties", `docs/guides/simulation.md`) | `python tools/dev.py parties [--guardian=<area id>] [--pairs] [--without] [--heroes --level=N] [--hero=<id>] [--camp=0] [--seeds=3] [--jobs=N] [--json]` |
| Take again the numbers the tests hold the game to (how it plays, how figures stand), after a change meant to move them: says which moved, writes `tests/recorded/` | `python tools/dev.py record [--only=<part of a script name>]` |
| Measure where a frame's script time goes (headless, JSON) | `python tools/dev.py perf [--save=<file>] [--seed=7] [--level=60] [--seconds=60] [--slow=8] [--top=N]` (see `docs/guides/performance.md`) |
| Play every moment of the loop, labelled (rare ones too), and screenshot it | `python tools/dev.py shot --scene=res://game/dev/showcase.tscn --name=show --seconds=1 --count=135` |
| Screenshot the running game (the whole window, 1280x720, or as a window of any size shows it) | `python tools/dev.py shot [--name=<n>] [--seconds=2] [--count=1] [--scene=res://…] [--ui-room=960x540 \| --window=1600x900]` → `.shots/<n>.png` |
| Record the running game as a short video (needs `ffmpeg` on `PATH`; each frame a steady `1/fps` of a second of play, which the driver steps at the game's pace) | `python tools/dev.py clip [--name=<n>] [--scene=res://…] [--seconds=4] [--fps=30] [--start=0] [--crop=x,y,w,h] [--scale=1] [--ui-room=960x540 \| --window=1600x900]` → `.shots/<n>.mp4` and its first frame, `.shots/<n>.png` |

## Skills (`.claude/skills/`)

`write-spec` (drafting a spec with Zak), `implement-spec` (a lane's procedure from spec to pull request),
`land-lane` (review, merge and the board, for the lead), `godot-headless-test` (writing GUT tests that mean
something), `create-sprite` (writing, baking, linting and looking at a sprite).

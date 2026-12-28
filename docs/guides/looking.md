# Looking at the game

Read this before taking or judging a shot, a clip or the wiki's media.

Tests cannot tell you whether something looks right. If your change affects what is on screen, run
`python tools/dev.py shot --name=<what> --seconds=<enough to see it>` and open the PNG with the Read tool. It
runs the main scene in a real window for a few seconds (headless Godot draws nothing) and saves the whole
composed window, the world and the sharp UI layer over it (spec 058), at 1280x720; `--ui-room=960x540` saves
it as a 1920x1080 window shows it, the UI's smallest room. Check UI work at both.
`--window=1600x900` saves it as a window of that size shows it, any from 640x360 up (not with `--ui-room`):
the world at a part scale, and with 2560x1080 or 1000x1000 the backdrop beside it. Check there whatever
places something from a point in the world. Use `--count`
for a sequence when motion matters, and `--scene=res://…` to run a scene other than the main one. Look before you call visual work done, and say what you saw in your report.
A plain grey shot means the scene's script did not load (a typing warning is an error, and `shot` does not
print it): run `python tools/dev.py check --only=compile` on it. A throwaway scene for a shot must not be
committed: write it and its script under `.shots/` (`--scene=res://.shots/<name>.tscn` loads it), which git
ignores and no check step reads. To shoot one showcase moment without the minute before it, make that throwaway scene a script that
`extends Showcase` and calls `skip_to(&"<moment>")` after `super._ready()`. The full showcase command
(`--seconds=1 --count=135`) is 135 seconds of play of the 260 the whole pass takes, and ends near moment
32 of 59 (`quest_stone`): a moment after it (the grand quest, the gates, the windows, the guardians' moves)
is only seen that way. A `shot`
run beside the whole test suite can time out (195 s) partway: run shots on a quiet machine, and never beside a test in the same worktree: both import the project, and the test then fails on a class "not declared in the current scope". The first frame of a `shot`
is as long as the scene took to load, so the world catches up in it and starts nothing for its events: what
begins a moment (a found quest's stir, a plea) is missing from every picture after it. Take a `clip`, whose
frames are steady, and cut stills from it. To shoot one moment of the
game (a ladder, a crossing, a wipe), make it a script that `extends Main` and overrides `_load_or_new()` to
return the simulation already standing there (`Simulation.new(SIMULATION_SEED, STAGE_SHAPE)`,
`Arrival.from_save`, then `expedition._place(<distance>)`, a distance along the stage's course): a party
moved after `super._ready()` is seen running to its new place. Its scene instances the main scene and
swaps the script (`[node name="Main" instance=ExtResource("<main.tscn>")]`, then `script = ...`): a bare
`[node type="Node"]` with the script has none of `Main`'s children (`$HUD`, `$WorldView`), so `_ready`
fails and the shot is grey with nothing printed. A `.gdignore` in `.shots/` is not the cause. A throwaway
script that extends a scene's script by path and awaits in its `_ready` shot grey too, with no error:
extend the `class_name` and do the late work in `_process` on a counted frame. Such a script is for
`dev.py shot` only: played with plain `godot` it is a played `Main`, which opens and writes the player's save.
A subclass of `Showcase` cannot declare a constant its parent has (a parse error, so a grey shot).
Where a scene has someone fall, leave it to a blow of the fight's own (put its health at 1): a monster felled
by hand between the step and the world's `sync` is out of the fight before its `DIED` is told, and its sprite is
gone with no fall.
A `clip` is steady only if something steps the sim by `delta`: `SimDriver` steps by the wall clock, so a
recorded scene extends `Showcase` or leaves its drivers to `shot.gd`'s clip mode; the wiki's scenes are
`tools/godot/wiki_scene.gd`, which no check step runs, so retake (`python tools/wiki_media.py`) after
changing what it reaches into.
To shoot a moment of the view that lasts half a second (a camp setting up), do not lower
`Engine.time_scale`: the simulation keeps its own clock and `shot`'s `--seconds` stretch with the scale, so
the shots land somewhere else. Turn off `world`'s processing and call `world.sync(delta * 0.1)` yourself
in the throwaway `Main`'s `_process`; time its stages by `Time.get_ticks_msec()`.
Screenshots stay in `.shots/` (ignored by git). A whole shot shown by the Read tool hides small things and
shifts colours (pale light pools looked like grey fog in it): before judging lighting or small props, crop a
region with `art.decode_png` / `art.encode_png` in a scratch script and enlarge it 3x.
Whatever is drawn into `WorldGlow`'s picture (every Deepglow figure, and every effect on the effects
layer but its text) is drawn there a second time, and the picture's two blurs are added at 0.9 and 1.0,
so a large flat area of a colour comes out about three times as bright on screen (a 0.25 grey flash on
the Slime King showed near 170/255; spec 155 settled on 0.08). Judge brightness in a shot, not from the
numbers in a shader or an effect.
A shot cannot show the mouse: `shot` runs the scene in a `SubViewport` of its own, which no mouse
reaches, and a node in the world gets no mouse events in the game either (`WorldView` ignores the mouse):
it polls `get_global_mouse_position()`. Give such a node a method that takes the point
(`SideProps.point_at`) and call it from the throwaway scene and from tests.
Shots are timed by the wall clock, so the same `--seconds` lands a few frames apart on a loaded machine, and
`show_NN` from two runs can be different moments. To show nothing changed against a baseline, pair shots by
the moment's label and compare the UI, not by file number or a pixel diff.

- **A clip in which a new effect is simply missing may be a script that did not compile**: the game plays on
  without it and `clip` prints nothing. Run `check --only=compile` before a round of clips.

- **A change meant to alter no picture is held against frames.** A `clip` of a staged fight with no crit and no
  kill (their shake is never the same twice) comes out the same twice, so
  `ffmpeg -i <clip> -f framemd5 -` of one from before and one from after names every frame that differs. Film two
  rounds of what repeats, and do it once more after the last change: what one strike left behind for the next (the
  Reaper's mist, 8 pixels off) failed no test, as each test began its fight afresh.

- **The wiki's clips hold numbers**: a blow, a heal, a health bar. A spec that moves a hero's, an ability's or a
  monster's numbers leaves its clips untrue though nothing looks different, so retake them
  (`python tools/wiki_media.py --only=<name>`). Ask `--probe=<name>` first whether they are still long enough: a
  monster given a trick uses it before its blow. By eye a 114 for a 140 goes unseen: put the retaken clip beside
  the one it replaces with ffmpeg (`-lavfi ssim=stats_file=-` tells each frame's likeness; look at the worst one),
  and put back a clip that differs by the camera's shake alone, which is not the same in two runs.
- **A wiki picture is the whole 1280x720 window made by `tools/wiki_media.py`**: `test_wiki.py` (the
  `tools` step) fails a hand-made or cropped one. The `harness` step counts a private test helper's
  name defined in three scripts as a copy even when the helpers differ: name one for what it does
  (`_scroll_down_over`, not `_wheel`). A test that puts classes who are found and recruited in
  a party through a save sets `party.artifacts` to those classes too, or `Simulation.save_problems` refuses the
  save and `Main` quietly starts the first four.

# 302 — A settings window

- **Status:** landed, provisional
- **Milestone:** UI
- **Depends on:** 021, 058, 067, 068, 263
- **Pull request:** [#303](https://github.com/zakpruitt/colony/pull/303)

## Intent

What a player can set is spread over keys only the help lists: `M` for sound, `Z` for zoom, `F11` for full
screen, and a `Reset` on the button bar that reads like wiping the game and in fact puts the windows
back. Sound is on or off, with no volume. After this one small window holds all of it, with a volume that
can be turned down, and the bar's last button opens that window. The keys go on working.

## Requirements

- **R1. A Settings window on the bar.** The bar's last button is `Settings`, with a gear picture, where
  `Reset` stood, after the same line; it opens and closes a window titled `Settings` as any bar button
  does, and `S` is its key. The help lists it. The window is as small as its rows need, opens at the
  right under the stage list's place, and is remembered like any window.
- **R2. Sound, with a volume.** A row `Sound` holds a switch (what `M` does) and a volume of eleven
  steps, 0 to 10, shown as ten pips that are clicked or dragged, with `-` and `+` beside them. Step 10 is
  today's loudness (`SoundPlayer.BUS_VOLUME_DB`), each step down is 3 dB quieter, and 0 is silent. A
  change is heard at once (one `ui_click` at the new volume, not more than one each 0.15 s while
  dragging), and is kept in the settings file beside the muted choice. A file without a volume means 10.
  `M` still mutes and unmutes, and the switch follows it while the window is open.
- **R3. The picture.** A row `Full screen` holds a switch that does what `F11` does and follows it. A
  row `Zoom` holds two choices, `Whole room` and `Close`, that do what `Z` does and follow it.
- **R4. The windows.** A row `Windows` holds a button `Put back` that does what the bar's `Reset` did,
  with its tooltip. It does not close the Settings window, which goes back to its own first place too.
- **R5. Each row says its key.** Each row shows the key that does the same in a key cap at its right
  (`M`, `F11`, `Z`), as the window's title shows `S`, and every control has a tooltip of one line.
- **R6. Nothing else changes.** No other key, window or saved choice changes; a game with an old settings
  file loads with every choice it had. The wiki's page on running the game lists the window.

## Interfaces

```gdscript
# game/audio/sound_settings.gd
## The volume step kept, 0 to 10; 10 if the file is missing, unreadable or says nothing sensible.
func volume() -> int
## Records the volume step (held to 0..10). Returns true if the file was written.
func set_volume(step: int) -> bool

# game/audio/sound_player.gd
const VOLUME_STEPS: int = 10
const STEP_DB: float = 3.0
func set_volume(step: int) -> void
func volume() -> int
```

## Acceptance

`tests/acceptance/test_302_a_settings_window.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_settings_window_on_the_bar` | the bar's last button, its word and key; a click and `S` open and close it; no `Reset` on the bar; the help's line |
| R2 | `test_r2_sound_with_a_volume` | the bus's dB at steps 10, 5 and 0; a click on a pip and a drag set it; the file round trip; a file with no volume gives 10; `M` moves the switch |
| R3 | `test_r3_the_picture` | the switch and `F11` each move the other (on a `WindowSettings` with no real window); the zoom's choices and `Z` each move the other |
| R4 | `test_r4_the_windows` | windows moved, `Put back` pressed: each at its first place, Settings still open |
| R5 | `test_r5_each_row_says_its_key` | the key caps' letters and each control's tooltip |
| R6 | `test_r6_nothing_else_changes` | a settings file written by the unchanged code loads with its muted and help-seen choices; `test_030`'s list of keys passes with one new row |

For Zak's playtest: whether the volume's steps feel even, and whether `S` is the right key.

## Out of scope

- Music, separate volumes, or any new sound.
- Presets of window size, a UI scale, a language, key rebinding.
- Wiping or exporting the save.
- A change to what `M`, `Z` or `F11` do.

## Paths

- `game/ui/windows/settings_panel.gd` (new, with a small class beside it if needed), `game/ui/windows/window_book.gd`,
  `game/ui/ui_button_bar.gd`, `game/ui/key_book.gd`, `game/ui/ui_icon.gd` and the UI icons' sheet for the gear
  (`assets/`, `assets/style/deepglow.txt`, `tools/tests/test_121_deepglow_sheets.py` if the list grows)
- `game/audio/sound_settings.gd`, `game/audio/sound_player.gd`
- `game/main.gd` and `game/ui/ui_root.gd` only to hand the panel the sound player, the window's settings
  and the world's camera; `game/window_settings.gd` and `game/world/world.gd` only for a method the
  panel calls or a signal it hears
- `tests/acceptance/test_302_a_settings_window.gd` (new); `test_030_help_and_hints.gd` (the key's case),
  `test_068_a_button_bar_that_says_what_it_opens.gd`, `test_021_sound_effects.gd`, the tests that name
  the bar's `reset_button` (`test_058`, `test_068`, `test_208`), `test_074_one_list_of_windows_and_keys.gd`
  (one row in `WINDOWS`, one line in `HELP_KEYS`, six entries to seven) and
  `test_184_pictures_and_icons_in_deepglow.gd` (a `settings` part at the end of `window_icons.px`'s list;
  `reset` stays, as the picture on `Put back`)
- `docs/wiki/technical.html`, `docs/wiki/index.html`, `docs/guides/ui.md`, `docs/architecture.md`

## Open questions

None.

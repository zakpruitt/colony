class_name SettingsPanel
extends WindowContent
## The content of the Settings window ([kbd]S[/kbd], the last button of the bar): a row for each
## thing the player can set, its name bold in a column, its controls after it and the key that
## does the same in a cap at the right. Sound has a switch and a volume, the picture full screen
## and the zoom, and the windows a button that puts each back in its first place.
##
## It keeps nothing itself: a control changes the thing it is for, and each frame it is open the
## panel shows what those things say, so a key pressed beside it moves its control too. A thing it
## is not given ([method setup]) has its controls off.

const ID: StringName = &"settings"
const TITLE: String = "Settings"
## The width of the names' column, and the UI pixels between a row's parts, between two controls
## that belong together and between two rows.
const NAME_WIDTH: float = 70.0
const COLUMN_GAP: int = 8
const CONTROL_GAP: int = 3
const ROW_GAP: int = 4
## The least seconds between two clicks heard as the volume is dragged.
const CLICK_SECONDS: float = 0.15
const SOUND_TIP: String = "Sound on or off"
const LESS_TIP: String = "A step quieter"
const VOLUME_TIP: String = "How loud: click or drag"
const MORE_TIP: String = "A step louder"
const FULL_TIP: String = "Fill the screen, or go back to a window"
const WHOLE_TIP: String = "See the whole room"
const CLOSE_TIP: String = "See the party at twice the size"
const BACK_TIP: String = "Put every window back in its place"

var sound_switch: OnSwitch
var less_button: UiButton
var pips: VolumePips
var more_button: UiButton
var full_switch: OnSwitch
## The zoom's two choices: the normal view and the one at twice the size.
var whole_button: UiButton
var close_button: UiButton
var back_button: UiButton
## The cap at the end of each row that has a key, by its action in [KeyBook].
var key_caps: Dictionary[StringName, UiWindow.KeyCap] = {}

var _sound: SoundPlayer
var _window: WindowSettings
var _camera: WorldCamera
## Seconds since the last click the volume played, and whether a change since is still to be heard.
var _since_click: float = CLICK_SECONDS
var _click_due: bool = false


## A switch that says On or Off, as wide either way, so what stands after it never moves.
class OnSwitch:
	extends AutoBuySwitch

	func _init(switch_name: String) -> void:
		super()
		name = switch_name
		text = "Off"

	func _ready() -> void:
		super()
		var said: String = text
		text = "Off"
		custom_minimum_size.x = hinted_width() + UiText.SPACING  # the engine counts it too
		text = said

	func show_on(on: bool) -> void:
		var words: String = "On" if on else "Off"
		if text != words:
			text = words
		lit = on


func _init() -> void:
	super()
	name = "SettingsPanel"
	closes_away = false
	add_theme_constant_override(&"separation", ROW_GAP)
	sound_switch = OnSwitch.new("SoundSwitch")
	sound_switch.pressed.connect(_on_sound)
	less_button = WindowText.button("Quieter", "-")
	less_button.pressed.connect(_step_volume.bind(-1))
	pips = VolumePips.new()
	pips.picked.connect(_set_volume)
	more_button = WindowText.button("Louder", "+")
	more_button.pressed.connect(_step_volume.bind(1))
	_row("Sound", [sound_switch, less_button, pips, more_button], &"sound")
	full_switch = OnSwitch.new("FullSwitch")
	full_switch.pressed.connect(_on_full_screen)
	_row("Full screen", [full_switch], &"full_screen")
	whole_button = WindowText.button("WholeRoom", "Whole room")
	whole_button.pressed.connect(_set_zoom.bind(1))
	close_button = WindowText.button("CloseUp", "Close")
	close_button.pressed.connect(_set_zoom.bind(2))
	_row("Zoom", [whole_button, close_button], &"zoom")
	back_button = WindowText.button("PutBack", "Put back")
	back_button.icon = _reset_icon()
	back_button.pressed.connect(_put_back)
	_row("Windows", [back_button])


## Call once, before the first frame: what the rows set. Any may be null.
func setup(sound: SoundPlayer, window_settings: WindowSettings, camera: WorldCamera) -> void:
	_sound = sound
	_window = window_settings
	_camera = camera
	_show()


func add_tips(tips: UiTip) -> void:
	if tips == null:
		return
	tips.attach(sound_switch, SOUND_TIP)
	tips.attach(less_button, LESS_TIP)
	tips.attach(pips, VOLUME_TIP)
	tips.attach(more_button, MORE_TIP)
	tips.attach(full_switch, FULL_TIP)
	tips.attach(whole_button, WHOLE_TIP)
	tips.attach(close_button, CLOSE_TIP)
	tips.attach(back_button, BACK_TIP)


## Follows what the keys changed, and plays a volume's click still due.
func advance(delta: float) -> void:
	if not is_open():
		return
	_since_click += delta
	_play_click()
	_show()


func _shown() -> void:
	_show()


func _hidden() -> void:
	_click_due = false


## Brings every control up to date with what it is for.
func _show() -> void:
	var heard: bool = _sound != null
	var step: int = _sound.volume() if heard else 0
	var on: bool = heard and not _sound.is_muted()
	_turn(sound_switch, heard)
	sound_switch.show_on(on)
	_turn(less_button, heard and step > 0)
	_turn(more_button, heard and step < SoundPlayer.VOLUME_STEPS)
	pips.show_step(step, on)
	_turn(full_switch, _window != null)
	full_switch.show_on(_window != null and _window.mode == WindowSettings.Mode.FULL_SCREEN)
	var level: int = _camera.zoom_level() if _camera != null else 0
	_turn(whole_button, _camera != null)
	_turn(close_button, _camera != null)
	whole_button.lit = level == 1
	close_button.lit = level == 2


## Turns [param button] on or off, only on a change: the engine redraws a button told either.
static func _turn(button: UiButton, on: bool) -> void:
	if button.disabled == on:
		button.disabled = not on


func _on_sound() -> void:
	if _sound != null:
		_sound.set_muted(not _sound.is_muted())
	_show()


func _step_volume(by: int) -> void:
	if _sound != null:
		_set_volume(_sound.volume() + by)


func _set_volume(step: int) -> void:
	if _sound == null:
		return
	_sound.set_volume(step)
	_click_due = true
	_play_click()
	_show()


## Plays the click a change of volume is heard by, once [constant CLICK_SECONDS] have gone since
## the last: a drag's last step is heard, if a moment late.
func _play_click() -> void:
	if _click_due and _since_click >= CLICK_SECONDS and _sound.play(&"ui_click"):
		_click_due = false
		_since_click = 0.0


func _on_full_screen() -> void:
	if _window != null:
		_window.toggle_full_screen()
	_show()


func _set_zoom(level: int) -> void:
	if _camera != null:
		_camera.set_zoom_level(level)
	_show()


func _put_back() -> void:
	var holder: UiWindow = window()
	var windows: UiWindows = holder.get_parent() as UiWindows if holder != null else null
	if windows != null:
		windows.reset_places()


## A row called [param title] holding [param controls], and the cap of the key that does
## [param action] at its end (&"" for no key).
func _row(title: String, controls: Array[Control], action: StringName = &"") -> void:
	var row := HBoxContainer.new()
	row.name = "Row%d" % get_child_count()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", COLUMN_GAP)
	row.custom_minimum_size.y = UiTheme.BUTTON_HEIGHT
	add_child(row)
	var named: Label = UiText.label(title, UiColours.BONE, true)
	named.custom_minimum_size.x = NAME_WIDTH
	named.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(named)
	var held := HBoxContainer.new()
	held.mouse_filter = Control.MOUSE_FILTER_IGNORE
	held.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	held.add_theme_constant_override(&"separation", CONTROL_GAP)
	row.add_child(held)
	for control: Control in controls:
		control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		held.add_child(control)
	if action == &"":
		return
	var cap := UiWindow.KeyCap.new(KeyBook.label(action))
	cap.custom_minimum_size = cap.size
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cap)
	key_caps[action] = cap


static func _reset_icon() -> Texture2D:
	var sheet: PixelSheet = PixelSheet.load_sheet(UiRoot.ICONS_PATH)
	return sheet.part(&"reset") if sheet != null else null

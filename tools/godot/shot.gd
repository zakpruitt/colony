extends SceneTree
## Runs the main scene in a real window and saves what it shows as PNG files,
## so an agent can look at the game. Needs a display: do not pass --headless.
##
## Each shot is the whole composed window: the world and the sharp UI layer over it,
## at the window's size, 1280x720 unless told. So that a size bigger than the screen still works,
## the scene runs in a [SubViewport] of exactly that size which stretches the world's 640x360
## pixels over it as the game's window does (its canvas items scaled by a whole number), and the
## shot is that viewport's picture.
##
## Run through `python tools/dev.py shot`, which passes:
##   --out=<absolute path without extension>  where to save
##   --seconds=<float>                        how long to run before each shot
##   --count=<int>                            how many shots to take
##   --scene=<res:// path>                    scene to run instead of the main scene
##   --window=<W>x<H>                         the window's size (1280x720 unless told)
##
## `python tools/dev.py clip` runs it too, for the frames of a video, and adds:
##   --fps=<int>                              save every frame, this many to a second of play
##   --start=<float>                          seconds of play before the first frame
##   --crop=<x>,<y>,<w>,<h>                   the part of the window to save, in its pixels
## With --fps it saves --seconds of frames as <out>_00001.png and on, and --count is not read.
## Godot is then run with --fixed-fps, so each frame is one step of the scene's clock (a
## [code]1 / fps[/code] of a second, which the driver turns into game time at the game's pace)
## however long it took to draw. A [SimDriver] steps by the real clock, so each one found running in the scene is
## stopped and given a frame's time every frame instead.

var _out: String = ""
var _seconds: float = 2.0
var _count: int = 1
var _scene: String = ""
var _window: Vector2i = Vector2i(1280, 720)
var _fps: int = 0
var _start: float = 0.0
var _crop: Rect2i = Rect2i()
var _frame: SubViewport
var _drivers: Array[SimDriver] = []


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--seconds="):
			_seconds = arg.trim_prefix("--seconds=").to_float()
		elif arg.begins_with("--count="):
			_count = arg.trim_prefix("--count=").to_int()
		elif arg.begins_with("--scene="):
			_scene = arg.trim_prefix("--scene=")
		elif arg.begins_with("--window="):
			var sides: PackedStringArray = arg.trim_prefix("--window=").split("x")
			if sides.size() == 2:
				_window = Vector2i(sides[0].to_int(), sides[1].to_int())
		elif arg.begins_with("--fps="):
			_fps = arg.trim_prefix("--fps=").to_int()
		elif arg.begins_with("--start="):
			_start = arg.trim_prefix("--start=").to_float()
		elif arg.begins_with("--crop="):
			var parts: PackedStringArray = arg.trim_prefix("--crop=").split(",")
			if parts.size() == 4:
				_crop = Rect2i(
					parts[0].to_int(), parts[1].to_int(), parts[2].to_int(), parts[3].to_int()
				)
	if _out.is_empty():
		print("[shot] FAIL no --out given")
		quit(1)
		return
	if _scene.is_empty():
		_scene = ProjectSettings.get_setting("application/run/main_scene")
	var scene: PackedScene = load(_scene)
	if scene == null:
		print("[shot] FAIL could not load %s" % _scene)
		quit(1)
		return
	_frame = frame_for(_window)
	root.add_child(_frame)
	_frame.add_child(scene.instantiate())
	if _fps > 0:
		_take_frames()
	else:
		_take_shots()


## The viewport a shot of a [param window]-sized window runs the scene in: that size, stretching
## the world's 640x360 pixels over it by a whole number as the game's window does. (A test makes
## one to check the layers come out as in the game.)
static func frame_for(window: Vector2i) -> SubViewport:
	var frame := SubViewport.new()
	frame.name = "ShotWindow"
	frame.size = window
	frame.size_2d_override = UiRoot.WORLD_SIZE
	frame.size_2d_override_stretch = true
	frame.snap_2d_transforms_to_pixel = true
	frame.snap_2d_vertices_to_pixel = true
	frame.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	frame.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return frame


func _take_shots() -> void:
	for index: int in _count:
		await create_timer(_seconds).timeout
		await RenderingServer.frame_post_draw
		var path: String = _out + ".png" if _count == 1 else "%s_%02d.png" % [_out, index + 1]
		var error: Error = _composed().save_png(path)
		if error != OK:
			print("[shot] FAIL could not save %s (%s)" % [path, error_string(error)])
			quit(1)
			return
		print("[shot] saved %s" % path)
	quit(0)


## Saves every frame of --seconds of game time, after --start seconds of it.
func _take_frames() -> void:
	if _crop.size == Vector2i.ZERO:
		_crop = Rect2i(Vector2i.ZERO, _window)
	if not Rect2i(Vector2i.ZERO, _window).encloses(_crop):
		print("[shot] FAIL --crop=%s is not inside the %s window" % [_crop, _window])
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_take_over_drivers(_frame)
	process_frame.connect(_step_drivers)
	var skipped: int = roundi(_start * _fps)
	var wanted: int = roundi(_seconds * _fps)
	for index: int in skipped + wanted:
		await RenderingServer.frame_post_draw
		if index < skipped:
			continue
		var path: String = "%s_%05d.png" % [_out, index - skipped + 1]
		var error: Error = _composed().get_region(_crop).save_png(path)
		if error != OK:
			print("[shot] FAIL could not save %s (%s)" % [path, error_string(error)])
			quit(1)
			return
	print("[shot] saved %d frames" % wanted)
	quit(0)


## Stops every [SimDriver] under [param node] that steps by itself, and keeps it to be stepped.
func _take_over_drivers(node: Node) -> void:
	var driver: SimDriver = node as SimDriver
	if driver != null and driver.is_processing():
		driver.set_process(false)
		_drivers.append(driver)
	for child: Node in node.get_children():
		_take_over_drivers(child)


## A frame's game time for each driver taken over, and no frame limit: a window without focus
## is otherwise held to a few frames a second, which a recording has no use for.
func _step_drivers() -> void:
	Engine.max_fps = 0
	for driver: SimDriver in _drivers:
		if is_instance_valid(driver):
			driver.advance(roundi(1_000_000.0 / _fps))


## What the window shows now, at the window's size.
func _composed() -> Image:
	return _frame.get_texture().get_image()

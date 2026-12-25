class_name SimDriver
extends Node
## Turns real elapsed time into simulation ticks.
##
## Each frame it measures real time with the engine's monotonic clock (not the
## frame delta, which the engine may clamp) and steps the simulation once per
## whole tick of it. Because the tick count follows the clock, a throttled,
## hidden or minimised window loses no time. See docs/architecture.md, "Time".
##
## A second of real time is [constant GamePace.RATE] seconds of game time: a tick is stepped for
## each [constant Simulation.TICK_USEC] of game time, and the part of a tick left over is kept
## whole for the next frame, so no time is lost to rounding however the frames fall.

## Emitted after a frame in which at least one tick was stepped.
signal ticked(count: int)
## Emitted when backlog beyond MAX_BACKLOG_USEC was discarded, as after the machine slept. That
## frame steps nothing: what was kept is still in [method backlog_usec].
signal time_dropped(usec: int)

## The most ticks stepped in one frame, so a long stall cannot freeze the game.
const MAX_TICKS_PER_FRAME: int = 50
## The most real time kept waiting to be stepped (60 s). A longer gap is time away, which [Main]
## has replayed.
const MAX_BACKLOG_USEC: int = 60_000_000
## The rendering frame limit while the window does not have focus.
const BACKGROUND_MAX_FPS: int = 10

## The simulation being driven. Set before the node enters the tree.
var simulation: Simulation
## True when the window has already lost focus as the node enters the tree, which then heard
## nothing of it. Set before that.
var starts_in_background: bool = false

## Game time received but not yet stepped, in microseconds: real time times the pace. A float,
## so a part of a microsecond is carried too.
var _owed_usec: float = 0.0
## The monotonic clock reading at the last frame, or -1 before the first one.
var _last_clock_usec: int = -1
## The frame limit to restore on focus-in, or -1 while the window has focus.
var _focused_max_fps: int = -1


func _ready() -> void:
	_last_clock_usec = Time.get_ticks_usec()
	if starts_in_background:
		_limit_frames()


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	advance(now - _last_clock_usec)
	_last_clock_usec = now


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_limit_frames()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_EXIT_TREE:
			if _focused_max_fps >= 0:
				Engine.max_fps = _focused_max_fps
				_focused_max_fps = -1


## Holds rendering to [constant BACKGROUND_MAX_FPS] until the window has focus again.
func _limit_frames() -> void:
	if _focused_max_fps < 0:
		_focused_max_fps = Engine.max_fps
		Engine.max_fps = BACKGROUND_MAX_FPS


## Adds elapsed real time and steps the simulation for it. Returns the ticks stepped.
## Called once per frame with the measured time; tests call it directly.
func advance(elapsed_usec: int) -> int:
	_owed_usec += maxi(elapsed_usec, 0) * GamePace.RATE
	var most: float = MAX_BACKLOG_USEC * GamePace.RATE
	if _owed_usec > most:
		var dropped: int = roundi((_owed_usec - most) / GamePace.RATE)
		_owed_usec = most
		time_dropped.emit(dropped)
		return 0

	var count: int = mini(floori(_owed_usec / Simulation.TICK_USEC), MAX_TICKS_PER_FRAME)
	for i: int in count:
		simulation.step()
	_owed_usec -= count * Simulation.TICK_USEC
	if count > 0:
		ticked.emit(count)
	return count


## Stops stepping until [method resume]. Returns the real time received but not yet stepped, in
## microseconds, and forgets it.
func halt() -> int:
	set_process(false)
	var waiting: int = backlog_usec()
	_owed_usec = 0.0
	return waiting


## Goes on after [method halt]: the time between the two is not stepped.
func resume() -> void:
	_last_clock_usec = Time.get_ticks_usec()
	set_process(true)


## Real time received but not yet stepped, to the nearest microsecond.
func backlog_usec() -> int:
	return roundi(_owed_usec / GamePace.RATE)

class_name PlayFixture
extends HudFixture
## A test that watches the world play over a simulation of its own at 60 frames a second, a tick
## every [constant FRAMES_PER_TICK] frames (the game's pace): [method _show] makes the world (and,
## when asked, the CombatEffects), [method _play_frame] plays a frame and returns the events told
## in it. A hurried show plays the same game in fewer, longer frames: a tick in each.

## A tile's size in world pixels.
const TILE: float = 16.0

## What a test found wrong, a line each, for [method _nothing_wrong] to tell at once: a fault in
## every frame is one failure.
var _wrong: PackedStringArray = []
## Frames [method _play_frame] has played since [method _show].
var _frames_played: int = 0
## Frames between two ticks: [constant FRAMES_PER_TICK], or 1 when hurried.
var _tick_frames: int = FRAMES_PER_TICK


## A World over [param simulation], not processing by itself (and the CombatEffects on it, moved
## on with each frame, if [param with_effects]); every event it tells of goes into
## [member _events]. The count of frames played starts again. [param hurried], a frame is as long
## as a tick and each steps one: the same game, shown at fewer frames a second.
func _show(simulation: Simulation, with_effects: bool = false, hurried: bool = false) -> void:
	_sim = simulation
	_world = World.new()
	_world.simulation = simulation
	_pace_frames(hurried)
	add_child_autofree(_world)
	_world.set_process(false)
	_fx = null
	_hud = null
	_ui = null
	_frame_parts = []
	_frames_played = 0
	if with_effects:
		_fx = CombatEffects.new()
		add_child_autofree(_fx)
		_fx.set_process(false)
		_fx.setup(_world, simulation)
		_frame_parts = [_fx.advance]
	_hear_events()


## From here on a frame is as long as a tick and each steps one ([param hurried]), or frames are
## a sixtieth of a second and a tick comes every [constant FRAMES_PER_TICK].
func _pace_frames(hurried: bool) -> void:
	_tick_frames = 1 if hurried else FRAMES_PER_TICK
	_frame_seconds = STEP * (FRAMES_PER_TICK if hurried else 1)


## One frame of play: every [member _tick_frames] frames the simulation steps (unless not
## [param stepping]); then the world syncs and [member _frame_parts] move on by
## [member _frame_seconds]. Returns the events told in it.
func _play_frame(stepping: bool = true) -> Array[SimEvent]:
	var before: int = _events.size()
	if stepping and _frames_played % _tick_frames == 0:
		_sim.step()
	_frames_played += 1
	_world.sync(_frame_seconds)
	for part: Callable in _frame_parts:
		part.call(_frame_seconds)
	return _events.slice(before)


## Plays frames until an event of [param kind] is told: true, or false after [param ticks] ticks
## of them. [member _events] holds only what is told from here on.
func _play_until(kind: SimEvent.Kind, ticks: int = LIMIT_TICKS_5_MIN) -> bool:
	_events.clear()
	for i: int in ticks * FRAMES_PER_TICK:
		if _has(_play_frame(), kind):
			return true
	return false


## Tells the world of an event of [param kind] this tick, as if the simulation had.
func _tell_now(
	kind: SimEvent.Kind, source: int, target: int, amount: int = 0, crit: bool = false
) -> void:
	_world.sim_event.emit(SimEvent.new(kind, _sim.tick, source, target, amount, crit))


## The name of the [param index]th ability of hero [param id], as it uses it.
func _name_over(id: int, index: int = 0) -> void:
	var used := SimEvent.new(SimEvent.Kind.ABILITY_USED, _sim.tick, id, id, 0)
	used.ability_id = Content.hero_class(_sim.party.hero(id).class_id).abilities[index]
	_world.sim_event.emit(used)


## Whether [param events] hold one of [param kind].
static func _has(events: Array[SimEvent], kind: SimEvent.Kind) -> bool:
	for event: SimEvent in events:
		if event.kind == kind:
			return true
	return false


## Where hero [param hero_id]'s feet are in world pixels.
func _feet(hero_id: int) -> Vector2:
	var tiles: Vector2 = _sim.expedition.hero_position(hero_id)
	return Vector2(tiles.x * TILE, (tiles.y + 1.0) * TILE)


## Where the camera rests when it is sent to [param target]: kept inside the band.
func _rest(target: Vector2) -> Vector2:
	var half: float = _world.get_viewport_rect().size.x * 0.5 / _world.camera.zoom.x
	return Vector2(clampf(target.x, ceilf(half), floorf(WorldCamera.BAND_WIDTH - half)), target.y)


## Fails the test with the first dozen lines of [member _wrong], if it holds any, and empties it.
func _nothing_wrong(what: String) -> void:
	assert_eq(_wrong.size(), 0, "%s:\n%s" % [what, "\n".join(_wrong.slice(0, 12))])
	_wrong.clear()


## The party, brought to [param share] of its health, starts to rest where it stands.
func _begin_rest(share: float = 0.5) -> void:
	for hero: Hero in _sim.party.heroes:
		hero.health = maxi(1, floori(hero.max_health() * share))
	_sim.expedition._start_rest()
	# The step hands its REST_STARTED on, as the step a rest begins in does: the next frame tells it.
	_sim.step()
	assert_eq(_sim.expedition.state, Expedition.State.RESTING, "setup: the party rests")


## Every hero is whole: the rest ends on the next tick.
func _end_rest() -> void:
	for hero: Hero in _sim.party.heroes:
		hero.health = hero.max_health()
	assert_true(_play_until(SimEvent.Kind.REST_ENDED, 20), "the rest ends")

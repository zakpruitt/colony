class_name DraughtMotes
extends Node2D
## The draught running ([Draughts]) on the party in the world: at each hero going down,
## [constant PER_HERO] motes of the draught's colour ([method DraughtWords.colour_of]) rise from
## its feet, each a single pixel, hot as it starts, its own colour as it climbs and dim before it
## blinks out, then starts again. One node draws every mote; no node a mote.
##
## A child of the [World], above the dark as the effects are ([constant World.EFFECTS_Z]); its
## clock is its own, moved on by the frame's time in its own [method _process] after the world
## has placed the heroes. Nothing shows while no draught runs, while the world catches up after a
## stall, or at a hero whose sprite is not seen (its room unseen, or the hero fallen). The motes
## move in whole pixels, so it is drawn again only when one of them has moved.

## Motes at each hero, how far either side of its feet they start, and how high they climb, in
## the world's pixels.
const PER_HERO: int = 3
const SPREAD: float = 4.0
const RISE: float = 10.0
## Seconds a mote takes to climb.
const LIFE: float = 1.8
## Where each mote of a hero starts, across its feet, and the share of a climb it is ahead of
## the first.
const ACROSS: Array[float] = [-3.0, 1.0, 4.0]
const AHEAD: Array[float] = [0.0, 0.37, 0.71]
## The share of a hero's climb its motes are ahead of the hero before it.
const HERO_AHEAD: float = 0.23
## The shares of a climb at which a mote turns from hot to its colour, then to dim, and goes.
const HOT_UNTIL: float = 0.2
const DIM_FROM: float = 0.65
const GONE_FROM: float = 0.9
## After the World (1): the heroes are placed this frame.
const PROCESS_PRIORITY: int = 20
## The longest frame it moves by, in seconds.
const MAX_STEP: float = 0.1

## The motes as placed: the first [member count] of [member points], each in its colour in
## [member colours]. Both arrays are made once and kept; a frame writes into them.
var points: Array[Vector2] = []
var colours: Array[Color] = []
var count: int = 0
## How many motes the last draw painted, for tests.
var drawn_count: int = 0

var _world: World
var _clock: float = 0.0
## The draught whose colours [member _tones] are: hot, its own, dim.
var _running: StringName = &""
var _tones: Array[Color] = []
## The motes as placed this frame, before they are compared with those shown, made once too.
var _next: Array[Vector2] = []
var _next_colours: Array[Color] = []


## Call once: the motes rise at [param world]'s heroes.
func setup(world: World) -> void:
	_world = world
	name = "DraughtMotes"
	z_index = World.EFFECTS_Z
	z_as_relative = false
	process_priority = PROCESS_PRIORITY


func _process(delta: float) -> void:
	advance(delta)


## Moves the motes on by [param delta] seconds and draws them again when one has moved; clears
## them while no draught runs or the world catches up.
func advance(delta: float) -> void:
	if _world == null or _world.simulation == null:
		return
	var running: StringName = _world.simulation.draughts.running()
	if running == &"" or _world.catching_up():
		_clear()
		return
	if running != _running:
		_running = running
		var tone: StringName = DraughtWords.colour_of(running)
		_tones = [
			UiColours.colour(StringName(String(tone) + "_hot")),
			UiColours.colour(tone),
			UiColours.colour(StringName(String(tone) + "_dim")),
		]
	_clock = fmod(_clock + minf(delta, MAX_STEP), LIFE)
	var heroes: Array[Hero] = _world.simulation.party.heroes
	_room_for(heroes.size() * PER_HERO)
	var placed: int = 0
	var cast: Vector2 = _world.cast.position
	for h: int in heroes.size():
		var hero: Hero = heroes[h]
		var sprite: CharacterSprite = _world.character(hero.id)
		if sprite == null or not hero.is_alive() or not sprite.is_visible_in_tree():
			continue
		var feet: Vector2 = (_world.feet_position(hero.id) + cast).round()
		for i: int in PER_HERO:
			var share: float = fmod(_clock / LIFE + AHEAD[i] + h * HERO_AHEAD, 1.0)
			if share >= GONE_FROM:
				continue
			var sway: float = roundf(sin(share * TAU + i))
			_next[placed] = feet + Vector2(ACROSS[i] + sway, -1.0 - floorf(share * RISE))
			var step: int = 0 if share < HOT_UNTIL else (1 if share < DIM_FROM else 2)
			_next_colours[placed] = _tones[step]
			placed += 1
	var moved: bool = placed != count
	for i: int in placed:
		if moved:
			break
		moved = _next[i] != points[i] or _next_colours[i] != colours[i]
	if not moved:
		return
	for i: int in placed:
		points[i] = _next[i]
		colours[i] = _next_colours[i]
	count = placed
	queue_redraw()


## Grows the kept arrays to hold [param motes], when they are smaller: once, or as the party grows.
func _room_for(motes: int) -> void:
	if points.size() >= motes:
		return
	for kept: Array in [points, colours, _next, _next_colours]:
		kept.resize(motes)


func _clear() -> void:
	if count == 0:
		return
	count = 0
	queue_redraw()


func _draw() -> void:
	drawn_count = count
	for i: int in count:
		draw_rect(Rect2(points[i], Vector2.ONE), colours[i])

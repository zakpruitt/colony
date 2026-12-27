class_name AmbienceMotion
extends RefCounted
## What moves in one level of the [Ambience]: the area's dust, embers, drips and their splash,
## critters, glints, and what the party's passing throws up. [AmbienceLevel] says where each comes
## from as it places the level, then starts them, steps them each frame and draws them. Every roll
## is on the level's own random stream, so the same level always begins the same.

const TILE: int = LabyrinthView.TILE
## Motes alive at most on one level of [constant Labyrinth.LEVEL_HEIGHT] rows, so five built
## levels keep under 600 motes; a taller stage, built alone, has as many more as it is taller.
const MAX_MOTES: int = 120
const DUST_PER_TORCH: int = 4
## How far from its torch a dust mote drifts, in pixels, and how fast.
const DUST_RANGE: Vector2 = Vector2(46, 28)
const DUST_LIFE: Vector2 = Vector2(3.0, 7.0)
## Pixels a dust mote may stray from its home before it goes, and those a home keeps under a
## ceiling: more than that.
const DUST_STRAY: float = 4.0
const DUST_CLEAR: float = 5.0
## Seconds between embers from one torch, how long one lives and how fast it rises.
const EMBER_EVERY: Vector2 = Vector2(0.8, 3.2)
const CAMPFIRE_EMBER_EVERY: Vector2 = Vector2(0.15, 0.6)
const EMBER_LIFE: Vector2 = Vector2(0.7, 1.4)
const EMBER_RISE: Vector2 = Vector2(14.0, 26.0)
## Embers a torch throws as it catches, and how far aside.
const CATCH_EMBERS: int = 7
const CATCH_SPREAD: float = 26.0
## Seconds between drips from one spot, how long a drop swells before it falls, how fast things
## fall, and the splash.
const DRIP_EVERY: Vector2 = Vector2(2.5, 6.0)
const DRIP_SWELL: float = 0.8
const GRAVITY: float = 320.0
const SPLASH_DROPS: int = 3
const SPLASH_LIFE: float = 0.35
## Seconds before the first critter and between critters, and how many can be about at once.
const CRITTER_FIRST: Vector2 = Vector2(0.5, 3.0)
const CRITTER_EVERY: Vector2 = Vector2(4.0, 10.0)
const MAX_CRITTERS: int = 2
const BEETLE_SPEED: float = 9.0
## How near the party comes, in pixels, before a beetle runs, and how much faster it then goes.
const BEETLE_WARY: float = 30.0
const BEETLE_RUNS: float = 5.0
const MOTH_LIFE: Vector2 = Vector2(6.0, 10.0)
## The moth's circle round its torch: half its width and height, in pixels, and its speed.
const MOTH_ORBIT: Vector2 = Vector2(11, 6)
const MOTH_SPEED: float = 2.8
## Seconds between glints on buried ore, and on a vault's gold.
const GLINT_EVERY: Vector2 = Vector2(0.6, 2.0)
const GLEAM_EVERY: Vector2 = Vector2(0.3, 0.9)
const GLINT_LIFE: float = 0.45

## Everything small that moves.
var motes: Array[AmbienceMote] = []
## Those drawn over the darkness (embers and glints), in the same order.
var sparks: Array[AmbienceMote] = []
## What throws embers: torches and the campfire.
var emitters: Array[AmbienceProp] = []
## What glints now and then: ore in the earth, by tile, and a vault's gold.
var ores: Array[Vector2i] = []
var gleams: Array[AmbienceProp] = []

var _rng: RandomNumberGenerator
var _map: AmbienceOpenMap
## The level's rooms as drawn, or null where each is drawn as its rectangle.
var _shapes: StageShapes
var _band: int
## The route's torches, which moths circle.
var _torches: Array[AmbienceProp] = []
## Motes there may be at once.
var _cap: int = MAX_MOTES
## Dust homes: per torch, the open rectangle its chamber gives it, and its floor line. Then the
## rectangle a mote of it may be in, and 1 where that holds no earth: a mote inside it is then in
## the open without asking.
var _homes: Array[Rect2] = []
var _home_floors: PackedFloat32Array = []
var _strays: Array[Rect2] = []
var _strays_open: PackedByteArray = []
## Seconds to the next ember of each emitter.
var _ember_timers: PackedFloat32Array = []
## Where drips fall from, the floor line each falls to and how often, and seconds to the next
## drip of each.
var _drip_from: PackedVector2Array = []
var _drip_floors: PackedFloat32Array = []
var _drip_every: PackedFloat32Array = []
var _drip_timers: PackedFloat32Array = []
## Floor spans a beetle can cross, as (from x, to x) in world pixels, and each one's floor line.
var _spans: PackedVector2Array = []
var _span_floors: PackedFloat32Array = []
var _critter_timer: float
var _glint_timer: float
var _gleam_timer: float


## Before anything is placed: the level's random stream, its open tiles, its rooms' shapes (or null)
## and the look of its area.
func begin(
	rng: RandomNumberGenerator, map: AmbienceOpenMap, shapes: StageShapes, band: int
) -> void:
	_rng = rng
	_map = map
	_shapes = shapes
	_band = band
	_cap = MAX_MOTES * map.rows() / Labyrinth.LEVEL_HEIGHT


## Dust drifts in [param home] (world pixels), over the floor line [param floor_px].
func add_home(home: Rect2, floor_px: float) -> void:
	_homes.append(home)
	_home_floors.append(floor_px)
	var stray: Rect2 = home.grow(DUST_STRAY)
	_strays.append(stray)
	_strays_open.append(1 if _all_open(stray) else 0)


## Water drips from [param from] (world pixels) to the floor line [param floor_px].
func add_drip(from: Vector2, floor_px: float) -> void:
	_drip_from.append(from)
	_drip_floors.append(floor_px)
	var every: float = _rng.randf_range(DRIP_EVERY.x, DRIP_EVERY.y)
	_drip_every.append(every)
	_drip_timers.append(_rng.randf_range(0.2, every))


## A beetle can cross the floor line [param floor_px] between two columns (world pixels).
func add_span(from: float, to: float, floor_px: float) -> void:
	_spans.append(Vector2(from, to))
	_span_floors.append(floor_px)


## Where drips fall from, in world pixels.
func drip_points() -> PackedVector2Array:
	return _drip_from


## Everything is placed, and [param torches] are the route's: the first dust hangs in the air, and
## the clocks of the rest are set.
func start(torches: Array[AmbienceProp]) -> void:
	_torches = torches
	for emitter: int in emitters.size():
		_ember_timers.append(_rng.randf_range(0.0, EMBER_EVERY.y))
	for home: int in _homes.size():
		for i: int in DUST_PER_TORCH:
			var dust: AmbienceMote = _new_dust(home)
			dust.age = _rng.randf_range(0.0, dust.life * 0.8)
	_critter_timer = _rng.randf_range(CRITTER_FIRST.x, CRITTER_FIRST.y)
	_glint_timer = _rng.randf_range(GLINT_EVERY.x, GLINT_EVERY.y)
	_gleam_timer = _rng.randf_range(GLEAM_EVERY.x, GLEAM_EVERY.y)


## Moves everything by [param delta] seconds, and adds what is due.
func step(delta: float) -> void:
	_move(delta)
	_spawn_embers(delta)
	_spawn_drips(delta)
	_spawn_critters(delta)
	_spawn_glints(delta)


## Adds [param mote], unless there are as many as there may be.
func add(mote: AmbienceMote) -> void:
	if motes.size() >= _cap:
		return
	motes.append(mote)
	if mote.kind == &"ember" or mote.kind == &"glint":
		sparks.append(mote)


## The burst of embers [param torch] throws as it catches.
func throw_embers(torch: AmbienceProp) -> void:
	for i: int in CATCH_EMBERS:
		var life: float = _rng.randf_range(EMBER_LIFE.x, EMBER_LIFE.y)
		var ember := AmbienceMote.new(&"ember", torch.light.position + Vector2(0, -2), life)
		ember.velocity = Vector2(
			_rng.randf_range(-CATCH_SPREAD, CATCH_SPREAD),
			-_rng.randf_range(EMBER_RISE.x, EMBER_RISE.y * 2.0)
		)
		ember.phase = _rng.randf_range(0.0, TAU)
		add(ember)


## A beetle near [param at] (world pixels), where the party is, runs from it to the end of its
## floor.
func scare_from(at: Vector2) -> void:
	for mote: AmbienceMote in motes:
		if mote.kind != &"beetle" or mote.scared or mote.position.distance_to(at) > BEETLE_WARY:
			continue
		var span: Vector2 = _spans[mote.source]
		mote.scared = true
		mote.origin.x = span.y if mote.position.x > at.x else span.x
		mote.velocity.x = signf(mote.origin.x - mote.position.x) * BEETLE_SPEED * BEETLE_RUNS
		mote.life = mote.age + absf(mote.origin.x - mote.position.x) / absf(mote.velocity.x) + 1.0


## True if a mote at [param at] has drifted into the earth of a room cut to a shape.
func _in_earth(at: Vector2) -> bool:
	return _shapes != null and not _map.is_open(Vector2i((at / TILE).floor()))


## True when no point of [param area] (world pixels) can be in the earth: every tile it touches
## is open, or the rooms are not cut to shapes.
func _all_open(area: Rect2) -> bool:
	if _shapes == null:
		return true
	var from := Vector2i((area.position / TILE).floor())
	var to := Vector2i((area.end / TILE).floor())
	for y: int in range(from.y, to.y + 1):
		for x: int in range(from.x, to.x + 1):
			if not _map.is_open(Vector2i(x, y)):
				return false
	return true


func _new_dust(home: int) -> AmbienceMote:
	var area: Rect2 = _homes[home]
	var at := Vector2(
		_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y)
	)
	var dust := AmbienceMote.new(&"dust", at, _rng.randf_range(DUST_LIFE.x, DUST_LIFE.y))
	AmbienceAir.fill(dust, _band, area, _home_floors[home], _rng)
	dust.phase = _rng.randf_range(0.0, TAU)
	dust.source = home
	add(dust)
	return dust


func _move(delta: float) -> void:
	var landed: Array[AmbienceMote] = []
	var gone: Array[AmbienceMote] = []
	sparks.clear()
	for mote: AmbienceMote in motes:
		var kind: StringName = mote.kind
		var fell: bool = false
		var spark: bool = false
		mote.age += delta
		# Dust first: most motes are dust.
		if kind == &"dust":
			var at: Vector2 = mote.position + mote.velocity * delta
			at.x += sin(mote.age * 1.7 + mote.phase) * 2.0 * delta
			mote.position = at
			var home: int = mote.source
			if not _strays[home].has_point(at) or (_strays_open[home] == 0 and _in_earth(at)):
				mote.age = mote.life
		elif kind == &"ember":
			spark = true
			mote.velocity.x += sin(mote.age * 9.0 + mote.phase) * 30.0 * delta
			mote.position += mote.velocity * delta
			if _in_earth(mote.position):
				mote.age = mote.life
		elif kind == &"glint":
			spark = true
		elif kind == &"fleck":
			mote.velocity.y += mote.weight * delta
			mote.position += mote.velocity * delta
			if mote.position.y >= mote.origin.y - 1.0:
				mote.position.y = mote.origin.y - 1.0
				mote.velocity = Vector2.ZERO
		elif kind == &"drip":
			if mote.age > DRIP_SWELL:
				mote.velocity.y += GRAVITY * delta
				mote.position += mote.velocity * delta
				if mote.position.y >= mote.origin.y - 1:
					mote.position.y = mote.origin.y - 1
					landed.append(mote)
					fell = true
		elif kind == &"splash":
			mote.velocity.y += GRAVITY * delta
			mote.position += mote.velocity * delta
			mote.position.y = minf(mote.position.y, mote.origin.y - 1)
		elif kind == &"beetle":
			mote.position.x = move_toward(
				mote.position.x, mote.origin.x, absf(mote.velocity.x) * delta
			)
			if is_equal_approx(mote.position.x, mote.origin.x):
				mote.age = mote.life
		elif kind == &"moth":
			var angle: float = mote.phase + mote.age * MOTH_SPEED
			var wander: float = sin(mote.age * 1.3) * 2.0
			mote.position = (
				mote.origin
				+ Vector2(cos(angle) * (MOTH_ORBIT.x + wander), sin(angle) * MOTH_ORBIT.y)
			)
		if mote.age >= mote.life or fell:
			gone.append(mote)
		elif spark:
			sparks.append(mote)
	for mote: AmbienceMote in gone:
		motes.erase(mote)
		if mote.kind == &"dust":
			_new_dust(mote.source)
	for drop: AmbienceMote in landed:
		for i: int in SPLASH_DROPS:
			var splash := AmbienceMote.new(&"splash", drop.position, SPLASH_LIFE)
			splash.origin = drop.origin
			splash.velocity = Vector2(_rng.randf_range(-22.0, 22.0), _rng.randf_range(-45.0, -25.0))
			add(splash)


func _spawn_embers(delta: float) -> void:
	for i: int in emitters.size():
		_ember_timers[i] -= delta
		if _ember_timers[i] > 0.0 or not emitters[i].lit:
			continue
		var emitter: AmbienceProp = emitters[i]
		var every: Vector2 = CAMPFIRE_EMBER_EVERY if emitter.name == &"campfire" else EMBER_EVERY
		_ember_timers[i] = _rng.randf_range(every.x, every.y)
		var top: Vector2 = emitter.light.position + Vector2(_rng.randf_range(-2.0, 2.0), -3)
		if emitter.name == &"campfire":
			top = emitter.rect.position + Vector2(12 + _rng.randf_range(-5.0, 5.0), 8)
		var ember := AmbienceMote.new(&"ember", top, _rng.randf_range(EMBER_LIFE.x, EMBER_LIFE.y))
		ember.velocity = Vector2(
			_rng.randf_range(-5.0, 5.0), -_rng.randf_range(EMBER_RISE.x, EMBER_RISE.y)
		)
		ember.phase = _rng.randf_range(0.0, TAU)
		add(ember)


func _spawn_drips(delta: float) -> void:
	for i: int in _drip_from.size():
		_drip_timers[i] -= delta
		if _drip_timers[i] > 0.0:
			continue
		_drip_timers[i] = _drip_every[i]
		var drip := AmbienceMote.new(&"drip", _drip_from[i], 10.0)
		drip.origin = Vector2(_drip_from[i].x, _drip_floors[i])
		add(drip)


func _spawn_critters(delta: float) -> void:
	_critter_timer -= delta
	if _critter_timer > 0.0:
		return
	_critter_timer = _rng.randf_range(CRITTER_EVERY.x, CRITTER_EVERY.y)
	var about: int = 0
	for mote: AmbienceMote in motes:
		if mote.kind == &"beetle" or mote.kind == &"moth":
			about += 1
	if about >= MAX_CRITTERS:
		return
	var moth: bool = _rng.randf() < 0.5
	if moth and not _torches.is_empty():
		var torch: AmbienceProp = _torches[_rng.randi_range(0, _torches.size() - 1)]
		var flutter := AmbienceMote.new(
			&"moth", torch.light.position, _rng.randf_range(MOTH_LIFE.x, MOTH_LIFE.y)
		)
		flutter.phase = _rng.randf_range(0.0, TAU)
		flutter.position = (
			flutter.origin + Vector2(cos(flutter.phase), sin(flutter.phase)) * MOTH_ORBIT
		)
		add(flutter)
	elif not _spans.is_empty():
		var crossed: int = _rng.randi_range(0, _spans.size() - 1)
		var span: Vector2 = _spans[crossed]
		var floor_px: float = _span_floors[crossed]
		var rightward: bool = _rng.randf() < 0.5
		var from: float = span.x if rightward else span.y
		var to: float = span.y if rightward else span.x
		var beetle := AmbienceMote.new(
			&"beetle", Vector2(from, floor_px - 1), absf(to - from) / BEETLE_SPEED + 1.0
		)
		beetle.origin = Vector2(to, floor_px - 1)
		beetle.source = crossed
		beetle.velocity = Vector2(signf(to - from) * BEETLE_SPEED, 0)
		add(beetle)


func _spawn_glints(delta: float) -> void:
	_glint_timer -= delta
	if _glint_timer <= 0.0 and not ores.is_empty():
		_glint_timer = _rng.randf_range(GLINT_EVERY.x, GLINT_EVERY.y)
		var tile: Vector2i = ores[_rng.randi_range(0, ores.size() - 1)]
		var at := Vector2(tile * TILE) + Vector2(_rng.randi_range(5, 10), _rng.randi_range(5, 10))
		add(AmbienceMote.new(&"glint", at, GLINT_LIFE))
	_gleam_timer -= delta
	if _gleam_timer <= 0.0 and not gleams.is_empty():
		_gleam_timer = _rng.randf_range(GLEAM_EVERY.x, GLEAM_EVERY.y)
		var gleam: AmbienceProp = gleams[_rng.randi_range(0, gleams.size() - 1)]
		var area: Rect2 = gleam.rect
		var spark := Vector2(
			_rng.randf_range(area.position.x, area.end.x),
			_rng.randf_range(area.end.y - 12, area.end.y - 3)
		)
		add(AmbienceMote.new(&"glint", spark.round(), GLINT_LIFE))

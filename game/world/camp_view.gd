class_name CampView
extends Node2D
## The party's camp while it rests: a child of [World], made once in its setup beside QuestProps.
##
## While [member Expedition.state] is RESTING the world shows, on the floor the party rests on, a
## lit campfire at the middle of its line and a bedroll just past each end, drawn under the
## characters. The heroes on the fire's left face right and those on its right face left, each
## moved from where the simulation has it to stand clear of the fire, but never more than
## CAMP_REACH ([method goal_for], [method facing_of]); the world sits them down there. A hero
## off the camp's floor stays put, faces the fire and stands ([method sits]).
##
## A rest heard as it starts ([constant SimEvent.Kind.REST_STARTED], allowed by
## [method World.may_animate]) sets the camp up over CAMP_SETUP: the bedrolls unroll, the logs set
## down in a puff of dust, then the flames catch. A rest the world first sees any other way (late,
## catching up, after time away) is shown whole at once. When the rest ends the fire goes out in a
## puff of smoke and the bedrolls roll up over CAMP_PACK. Its sprites are made once and
## reused; each frame it only moves them and shows them. A hero who goes down in another's place
## while the party rests ([constant SimEvent.Kind.HERO_FIELDED]) takes that one's place by the fire.
## Its sheets are drawn in Mossy Hollow's light and shown in the shown area's ([PropLight]).
##
## Behind the fire, on the side away from the room's nearer wall and over that side's bedroll (past
## the heroes, so none sits in front of it), a dark tent rises from the floor
## over the first TENT_RISE of the setting up and comes down with the packing; this node draws its
## gold pennant over it ([method _draw]), and both are under the darkness and the heroes. While the
## fire burns it throws sparks into [member World.fx], none in a frame that catches up.

## Nothing shown; setting up; whole; being packed away.
enum Phase { NONE, SETTING, WHOLE, PACKING }

## No hero's feet stand nearer the fire's middle than this many pixels.
const CAMP_CLEARANCE: float = 10.0
## No hero is moved further than this from where the simulation has it, clear of the fire or not.
const CAMP_REACH: float = 12.0
## Seconds the camp takes to set up, and to pack.
const CAMP_SETUP: float = 0.5
const CAMP_PACK: float = 0.5
const SHEETS: String = "res://assets/sprites/ambience/"
## A name, not words a player reads: the help's check of window names reads every plain string.
const TENT_SHEET: StringName = &"res://assets/sprites/props/camp.png"
## Pixels between a bedroll's end and the outermost hero's feet: clear of the hero's back.
const BED_GAP: float = 10.0
## Within the setting-up (shares of it): the bedrolls unroll until UNROLLED, the logs drop from
## LOGS_FALL pixels up between LOGS_FROM and LOGS_DOWN, landing in their dust, and the flames
## catch at FLAMES_AT, growing to full over FLAMES_GROW.
const UNROLLED: float = 0.7
const LOGS_FROM: float = 0.2
const LOGS_DOWN: float = 0.45
const LOGS_FALL: float = 6.0
const FLAMES_AT: float = 0.6
const FLAMES_GROW: float = 0.25
## How far above the fire's feet its light sits, as the start room's campfire's does.
const LIGHT_RAISE: float = 11.0
## How many puffs the logs' dust and the fire's smoke throw.
const DUST_PUFFS: int = 5
const SMOKE_PUFFS: int = 6
## The share of the setting up over which the tent rises to its full height.
const TENT_RISE: float = 0.5
## The tent sheet's column the pole stands in: the right one of the peak's two.
const POLE_COLUMN: int = 13
## The pole's height and the flag's length, in pixels; the flag's rows, fewer at its free end.
const POLE_HEIGHT: int = 6
const FLAG_LENGTH: int = 7
const FLAG_ROWS: int = 3
const FLAG_END_ROWS: int = 2
## The flag waves on sin(time * WAVE_RATE + column * WAVE_STEP), by up to a pixel at its free end.
const WAVE_RATE: float = 4.0
const WAVE_STEP: float = 0.8
## Seconds between sparks from the fire (about nine a second), how long one lives, how it moves
## (pixels a second aside and up, and its lift), and the share of its life after which it burns
## ember_hot.
const SPARK_EVERY: Vector2 = Vector2(0.05, 0.17)
const SPARK_LIFE: Vector2 = Vector2(0.8, 1.4)
const SPARK_SIDE: float = 8.0
const SPARK_RISE: Vector2 = Vector2(18.0, 44.0)
const SPARK_LIFT: float = -16.0
const SPARK_HOT_AT: float = 0.5
## How far above the fire's feet a spark starts, and how far to either side.
const SPARK_FROM: float = 8.0
const SPARK_SPREAD: float = 3.0
## A long frame starts at most this many sparks.
const SPARKS_AT_ONCE: int = 3
const SPARK_SEED: int = 16701

var _world: World
var _simulation: Simulation
var _logs: Sprite2D
var _flame: Sprite2D
var _red: Sprite2D
var _green: Sprite2D
var _tent: Sprite2D
var _flames: Array[Texture2D] = []
var _phase: Phase = Phase.NONE
var _share: float = 0.0
## True while the camp knows the party rests; set when it lays the camp out.
var _resting: bool = false
## True once a REST_STARTED that may be animated has been heard, and a REST_ENDED, until the
## frame's animate.
var _fresh: bool = false
var _smoke: bool = false
## True once a REST_STARTED has been heard, until the frame's animate: the rest is a new one, even
## if the last frame saw the party rest.
var _begun: bool = false
var _fire: Vector2 = Vector2.ZERO
## Each hero's place by the fire and the way it faces there, for the rest laid out.
var _places: Dictionary[int, Vector2] = {}
var _facings: Dictionary[int, int] = {}
var _time: float = 0.0
var _flame_frame: int = -1
var _lit: bool = false
## The area whose light the camp is shown in.
var _area: StringName = PropLight.HOME
## The side of the fire the tent stands on (1 right, -1 left), and the pole's column in the world.
var _tent_side: int = 1
var _pole_x: float = 0.0
## The pennant as last drawn: the tent's top (INF while it is hidden) and each flag column's wave.
var _drawn_top: float = INF
var _drawn_waves: PackedInt32Array = []
var _waves: PackedInt32Array = []
var _rng := RandomNumberGenerator.new()
var _spark_in: float = 0.0
## The fire's sparks in flight.
var _sparks: Array[FxParticle] = []
var _ember: Color
var _ember_hot: Color
var _fill: Color
var _gold: Color
var _gold_hot: Color


func setup(world: World, simulation: Simulation) -> void:
	_world = world
	_simulation = simulation
	var fire: PixelSheet = PixelSheet.load_sheet(SHEETS + "campfire.png")
	var beds: PixelSheet = PixelSheet.load_sheet(SHEETS + "bedroll.png")
	_tent = _part(PixelSheet.load_sheet(String(TENT_SHEET)), &"tent", "Tent")
	_tent.region_enabled = true
	# Drawn before this node's own drawing (the pennant) and every other part: behind the fire.
	_tent.show_behind_parent = true
	_red = _part(beds, &"red", "BedrollRed")
	_green = _part(beds, &"green", "BedrollGreen")
	_red.region_enabled = true
	_green.region_enabled = true
	_logs = _part(fire, &"logs", "Logs")
	for frame: int in 4:
		_flames.append(fire.part(StringName("flame_%d" % frame)))
	_flame = _part(fire, &"flame_0", "Flame")
	_waves.resize(FLAG_LENGTH)
	_drawn_waves.resize(FLAG_LENGTH)
	_rng.seed = SPARK_SEED
	_ember = Deepglow.colour(&"ember")
	_ember_hot = Deepglow.colour(&"ember_hot")
	_fill = Deepglow.colour(&"fill")
	_gold = Deepglow.colour(&"gold")
	_gold_hot = Deepglow.colour(&"gold_hot")
	_show_parts()
	world.listeners.hear(
		_on_sim_event,
		[SimEvent.Kind.REST_STARTED, SimEvent.Kind.REST_ENDED, SimEvent.Kind.HERO_FIELDED]
	)


## Where hero [param id] stands this frame: its camp place while the party rests, [param goal]
## otherwise. World chains it as it chains QuestProps.goal_for.
func goal_for(id: int, goal: Vector2) -> Vector2:
	if _resting and _places.has(id):
		return _places[id]
	return goal


## True if hero [param id] has a place at the camp (its feet on the camp's floor): it sits there.
func sits(id: int) -> bool:
	return _resting and _places.has(id)


## The way hero [param id] faces while it rests (1 right, -1 left), or [param otherwise].
func facing_of(id: int, otherwise: int) -> int:
	if _resting and _facings.has(id):
		return _facings[id]
	return otherwise


## True while any part of the camp is shown (set up, burning or being packed).
func is_shown() -> bool:
	return _phase != Phase.NONE


## Where the fire's middle is on the floor, in world pixels. Valid while is_shown().
func fire_feet() -> Vector2:
	return _fire


## How far the camp is set up: 0 (nothing) to 1 (whole), rising while it sets up, falling while
## it packs.
func setup_share() -> float:
	return _share


## Follows the party's rest by [param delta] real seconds: lays the camp out as a rest begins,
## sets it up, burns its fire and packs it away. The world calls it each frame before it places
## the heroes.
func animate(delta: float) -> void:
	_time += delta
	if _world.labyrinth_view.area != _area:
		_area = _world.labyrinth_view.area
		var swap: ShaderMaterial = PropLight.material(_area)
		for sprite: Sprite2D in [_logs, _flame, _red, _green]:
			sprite.material = swap
	var resting: bool = _simulation.expedition.state == Expedition.State.RESTING
	if resting and (_begun or not _resting):
		if _resting:
			_strike()
		_lay_out()
		_phase = Phase.SETTING if _fresh else Phase.WHOLE
		_share = 0.0 if _phase == Phase.SETTING else 1.0
	elif _resting and not resting:
		_pack()
	_resting = resting
	_fresh = false
	_smoke = false
	_begun = false
	match _phase:
		Phase.SETTING:
			var was: float = _share
			_share = minf(_share + delta / CAMP_SETUP, 1.0)
			if was < LOGS_DOWN and _share >= LOGS_DOWN:
				_puffs(DUST_PUFFS, true, 3, 0.35, Vector2(14.0, -6.0))
			if _share >= 1.0:
				_phase = Phase.WHOLE
		Phase.PACKING:
			_share = maxf(_share - delta / CAMP_PACK, 0.0)
			if _share <= 0.0:
				_phase = Phase.NONE
	_spark(delta)
	_show_parts()


## The world caught up on a stall: whatever was setting up is whole and whatever was being packed
## is gone, at once, with no puff, and the sparks in flight are taken away. The world calls it
## after [method animate] in such a frame.
func catch_up() -> void:
	for i: int in _sparks.size():
		if is_instance_valid(_sparks[i]):
			_world.fx.remove(_sparks[i])
	_sparks.clear()
	match _phase:
		Phase.SETTING:
			_share = 1.0
			_phase = Phase.WHOLE
		Phase.PACKING:
			_share = 0.0
			_phase = Phase.NONE
	_show_parts()


func _on_sim_event(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.REST_STARTED:
		_begun = true
		_fresh = _world.may_animate(event)
	elif event.kind == SimEvent.Kind.REST_ENDED:
		_smoke = _world.may_animate(event)
	elif event.kind == SimEvent.Kind.HERO_FIELDED:
		_hand_place(event.target_id, event.source_id)


## Hero [param coming] takes [param leaving]'s place by the fire and the way it faced there: no
## place is left empty, and nobody else moves.
func _hand_place(leaving: int, coming: int) -> void:
	if _places.has(leaving):
		_places[coming] = _places[leaving]
		_places.erase(leaving)
	if _facings.has(leaving):
		_facings[coming] = _facings[leaving]
		_facings.erase(leaving)


## Works out the fire's place and each hero's place and facing by it, from where the simulation
## has the heroes standing as the rest begins. The camp stands on the front hero's floor; a hero
## off it (up a ladder, round a turn) keeps its place and only faces the fire.
func _lay_out() -> void:
	var run: Expedition = _simulation.expedition
	var heroes: Array[Hero] = _simulation.party.heroes
	_places.clear()
	_facings.clear()
	if heroes.is_empty():
		return
	var ahead: int = PartyPlaces.world_facing(run)
	var feet: Dictionary[int, Vector2] = {}
	var rank: Dictionary[int, int] = {}
	for i: int in heroes.size():
		feet[heroes[i].id] = WorldPlaces.feet(run.hero_position(heroes[i].id))
		rank[heroes[i].id] = i
	var floor_y: float = feet[heroes[0].id].y
	var order: Array[int] = []
	for hero: Hero in heroes:
		if absf(feet[hero.id].y - floor_y) < 1.0:
			order.append(hero.id)
	# Level in x, the hero nearer the front stands nearer the way ahead.
	order.sort_custom(
		func(a: int, b: int) -> bool:
			if feet[a].x != feet[b].x:
				return feet[a].x < feet[b].x
			return rank[a] > rank[b] if ahead > 0 else rank[a] < rank[b]
	)
	var low: float = feet[order[0]].x
	var high: float = feet[order[-1]].x
	_fire = Vector2(roundf((low + high) / 2.0), floor_y)
	# With an odd number, the middle hero goes to the side away from the way ahead.
	var left_count: int = order.size() / 2
	if order.size() % 2 == 1 and ahead > 0:
		left_count += 1
	for i: int in order.size():
		var at: Vector2 = feet[order[i]]
		var left: bool = i < left_count
		if left:
			at.x = maxf(minf(at.x, _fire.x - CAMP_CLEARANCE), at.x - CAMP_REACH)
		else:
			at.x = minf(maxf(at.x, _fire.x + CAMP_CLEARANCE), at.x + CAMP_REACH)
		_places[order[i]] = at
		_facings[order[i]] = 1 if left else -1
	for hero: Hero in heroes:
		if not _facings.has(hero.id):
			_facings[hero.id] = 1 if feet[hero.id].x < _fire.x else -1
	low = minf(low, _places[order[0]].x)
	high = maxf(high, _places[order[-1]].x)
	var bed: Vector2 = Vector2(_red.texture.get_size())
	_red.position = Vector2(low - BED_GAP - bed.x, _fire.y - bed.y)
	_green.position = Vector2(high + BED_GAP, _fire.y - bed.y)
	var logs: Vector2 = Vector2(_logs.texture.get_size())
	_logs.position = Vector2(_fire.x - logs.x / 2.0, _fire.y - logs.y)
	_flame.position = _logs.position
	_pitch(run, ahead)


## Stands the tent beside the fire, on the side away from the nearer wall of the room the party
## rests in (behind the party, in a tunnel), wholly inside that room's floor, with its pole over
## its peak.
func _pitch(run: Expedition, ahead: int) -> void:
	_tent_side = -ahead
	var here: LabyrinthChamber = run.chamber()
	var span: Vector2 = Vector2(-INF, INF)
	if here != null:
		span = QuestProps.floor_span(_world.labyrinth_view, run.depth, here.index)
		_tent_side = 1 if _fire.x - span.x <= span.y - _fire.x else -1
	var width: int = _tent.texture.get_width()
	# Over the bedroll on that side, past the heroes sitting there, so none of them stands in front.
	var bed: Sprite2D = _green if _tent_side > 0 else _red
	var middle: float = bed.position.x + bed.texture.get_width() / 2.0
	var left: float = roundf(middle - width / 2.0)
	# Never into the wall: against the far wall it stands as far out as the floor lets it.
	left = maxf(minf(left, span.y - width), span.x)
	_tent.position.x = left
	# The sheet is even about its peak: mirrored, the pole keeps to the column nearer the fire.
	var column: int = POLE_COLUMN if _tent_side > 0 else width - 1 - POLE_COLUMN
	_pole_x = left + column


## The rest is over: the fire goes out (in a puff of smoke for an end heard as it happens) and the
## bedrolls roll up from where they had got to.
func _pack() -> void:
	if _phase == Phase.NONE:
		return
	if _smoke and _share >= LOGS_DOWN:
		_puffs(SMOKE_PUFFS, false, 5, 0.6, Vector2(8.0, -20.0))
	_phase = Phase.PACKING


## The camp shown makes way at once for another, begun in the frame its rest ended: its light goes
## out and its pennant is due again, so both are the new camp's when it has them.
func _strike() -> void:
	_drawn_top = INF
	if _lit:
		_lit = false
		_world.ambience.set_camp_light(_fire - Vector2(0.0, LIGHT_RAISE), false)


## Shows the camp's parts as far as it is set up, the flames' frame of the moment, and its light.
func _show_parts() -> void:
	var setting: bool = _phase == Phase.SETTING or _phase == Phase.WHOLE
	var unrolled: float = clampf(_share / UNROLLED, 0.0, 1.0) if setting else _share
	_bed_width(_red, unrolled)
	_bed_width(_green, unrolled)
	var logs_in: float = clampf((_share - LOGS_FROM) / (LOGS_DOWN - LOGS_FROM), 0.0, 1.0)
	_logs.visible = setting and _share >= LOGS_FROM
	_logs.offset = Vector2(0.0, -roundf(LOGS_FALL * (1.0 - logs_in * logs_in)))
	var burning: bool = setting and _share >= FLAMES_AT
	_flame.visible = burning
	if burning:
		var grown: float = clampf((_share - FLAMES_AT) / FLAMES_GROW, 0.0, 1.0)
		_flame.modulate.a = grown
		var frame: int = floori(_time * AmbienceLevel.FLAME_RATE) % _flames.size()
		if frame != _flame_frame:
			_flame_frame = frame
			_flame.texture = _flames[frame]
	if burning != _lit:
		_lit = burning
		_world.ambience.set_camp_light(_fire - Vector2(0.0, LIGHT_RAISE), burning)
	_show_tent()


## Shows as much of the tent as has risen, standing on the floor, and redraws the pennant only when
## the tent's top or the flag's wave has moved.
func _show_tent() -> void:
	var risen: float = clampf(_share / TENT_RISE, 0.0, 1.0) if _phase != Phase.NONE else 0.0
	var full: Vector2 = Vector2(_tent.texture.get_size())
	var rows: float = roundf(full.y * risen)
	_tent.visible = rows > 0.0
	var top: float = _fire.y - rows if _tent.visible else INF
	if _tent.visible:
		var region := Rect2(Vector2.ZERO, Vector2(full.x, rows))
		if _tent.region_rect != region:
			_tent.region_rect = region
		_tent.position.y = top
		for column: int in FLAG_LENGTH:
			var reach: float = float(column) / (FLAG_LENGTH - 2)
			_waves[column] = roundi(sin(_time * WAVE_RATE + column * WAVE_STEP) * reach)
	if top != _drawn_top or (_tent.visible and _waves != _drawn_waves):
		_drawn_top = top
		for column: int in FLAG_LENGTH:
			_drawn_waves[column] = _waves[column]
		queue_redraw()


## The pennant: a pole of fill over the tent's peak and a gold flag flying from its top, away from
## the fire, its top edge gold_hot ([method pennant_pixels] says what it paints).
func _draw() -> void:
	if _drawn_top == INF:
		return
	draw_rect(_pole_rect(), _fill)
	for column: int in FLAG_LENGTH:
		var flag: Rect2 = _flag_rect(column)
		draw_rect(Rect2(flag.position, Vector2(1.0, 1.0)), _gold_hot)
		draw_rect(Rect2(flag.position + Vector2(0.0, 1.0), flag.size - Vector2(0.0, 1.0)), _gold)


## The pixels the pennant was last drawn with, world pixel to colour; empty while it is hidden.
## Worked out on asking from what [method _draw] drew by, for a test to read.
func pennant_pixels() -> Dictionary[Vector2i, Color]:
	var pixels: Dictionary[Vector2i, Color] = {}
	if _drawn_top == INF:
		return pixels
	var pole: Rect2 = _pole_rect()
	for y: int in int(pole.size.y):
		pixels[Vector2i(pole.position) + Vector2i(0, y)] = _fill
	for column: int in FLAG_LENGTH:
		var flag: Rect2 = _flag_rect(column)
		for y: int in int(flag.size.y):
			pixels[Vector2i(flag.position) + Vector2i(0, y)] = _gold_hot if y == 0 else _gold
	return pixels


## The pole as last drawn: a pixel wide, standing on the tent's top.
func _pole_rect() -> Rect2:
	return Rect2(_pole_x, _drawn_top - POLE_HEIGHT, 1.0, POLE_HEIGHT)


## Column [param column] of the flag as last drawn, counted from the pole: a pixel wide.
func _flag_rect(column: int) -> Rect2:
	var x: float = _pole_x + _tent_side * (column + 1)
	var y: float = _drawn_top - POLE_HEIGHT + _drawn_waves[column]
	var rows: int = FLAG_ROWS if column < FLAG_LENGTH - FLAG_END_ROWS else FLAG_END_ROWS
	return Rect2(x, y, 1.0, rows)


## Throws the fire's sparks while it burns (none in a frame that catches up on a stall), and turns
## each in flight ember_hot once SPARK_HOT_AT of its life has passed.
func _spark(delta: float) -> void:
	for i: int in range(_sparks.size() - 1, -1, -1):
		if not is_instance_valid(_sparks[i]) or not _world.fx.has(_sparks[i]):
			_sparks.remove_at(i)
		elif _sparks[i].age >= _sparks[i].life * SPARK_HOT_AT:
			_sparks[i].color = _ember_hot
	var burning: bool = (_phase == Phase.SETTING or _phase == Phase.WHOLE) and _share >= FLAMES_AT
	if not burning or _world.catching_up():
		return
	_spark_in -= delta
	var started: int = 0
	while _spark_in <= 0.0 and started < SPARKS_AT_ONCE:
		_spark_in += _rng.randf_range(SPARK_EVERY.x, SPARK_EVERY.y)
		started += 1
		var spark := FxParticle.new()
		spark.name = "Particle"
		spark.kind = &"camp_spark"
		spark.color = _ember
		spark.velocity = Vector2(
			_rng.randf_range(-SPARK_SIDE, SPARK_SIDE), -_rng.randf_range(SPARK_RISE.x, SPARK_RISE.y)
		)
		spark.gravity = SPARK_LIFT
		spark.life = _rng.randf_range(SPARK_LIFE.x, SPARK_LIFE.y)
		if not _world.fx.add(spark, &"combat"):
			break
		var aside: float = roundf(_rng.randf_range(-SPARK_SPREAD, SPARK_SPREAD))
		spark.start(_fire + Vector2(aside, -SPARK_FROM))
		_sparks.append(spark)
	_spark_in = maxf(_spark_in, 0.0)


## Shows [param bed] unrolled to [param share] of its width, from its pillow end.
static func _bed_width(bed: Sprite2D, share: float) -> void:
	var size: Vector2 = Vector2(bed.texture.get_size())
	var width: float = roundf(size.x * share)
	bed.visible = width > 0.0
	var region := Rect2(Vector2.ZERO, Vector2(width, size.y))
	if bed.region_rect != region:
		bed.region_rect = region


## [param count] puffs from the fire's middle, of size [param size] and life up to [param life],
## thrown out up to [param spread] (x either way, y up): passing effects. Dust is in the area's dim
## light; smoke is in mid and that by turns.
func _puffs(count: int, dust: bool, size: int, life: float, spread: Vector2) -> void:
	var dim: Color = Deepglow.of_area(_area).dim
	var mid: Color = Deepglow.colour(&"mid")
	for i: int in count:
		var puff := FxParticle.new()
		puff.name = "Particle"
		puff.kind = &"camp_puff"
		puff.shape = FxParticle.Shape.PUFF
		puff.color = dim if dust or i % 2 == 1 else mid
		puff.size = size + i % 2
		var side: float = (float(i) / maxf(count - 1, 1) - 0.5) * 2.0
		puff.velocity = Vector2(side * spread.x, spread.y * (0.6 + 0.4 * float(i % 3) / 2.0))
		puff.life = life * (0.7 + 0.3 * float(i % 2))
		if not _world.fx.add(puff, &"combat"):
			return
		puff.start(_fire + Vector2(side * 4.0, -2.0).round())


func _part(sheet: PixelSheet, part: StringName, node_name: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = node_name
	sprite.texture = sheet.part(part)
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.visible = false
	add_child(sprite)
	return sprite

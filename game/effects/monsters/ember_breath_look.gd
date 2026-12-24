class_name EmberBreathLook
extends GuardianLook
## Ember Breath: one band is marked along the floor under every hero it will reach, and at the
## blow a sweep of embers goes from the Maw's mouth down across them, bouncing off the floor.
## Each hero left burning keeps small embers rising off it for as long as it burns.

## Where its mouth is: the share of its half width forward of its middle, and of its height up
## from its feet.
const MOUTH: Vector2 = Vector2(0.55, 0.5)


## The band on the floor, from the monster's side to past its furthest hero.
class Band:
	extends FxTelling

	## Pixels it runs past the first and the last hero; its depth; the share of the wind-up it
	## takes to run its whole length.
	const PAST: float = 13.0
	const DEEP: int = 7
	const RUNS: float = 0.7

	## Its two ends now, in world pixels, the one nearer the monster first; its whole length and
	## how much of it is drawn.
	var ends: Vector2 = Vector2.ZERO
	var drawn_to: float = 0.0

	var _world: World
	var _source: int = -1
	var _ability: AbilityDef
	var _light: DeepglowTone

	func mark(
		world: World, source: int, ability: AbilityDef, light: DeepglowTone, seconds: float
	) -> void:
		_world = world
		_source = source
		_ability = ability
		_light = light
		lead = seconds
		lie_low()
		_follow()

	func _follow() -> bool:
		var monster: CharacterSprite = _world.character(_source)
		var battle: Battle = _world.simulation.expedition.battle
		if _ending >= 0.0 or battle == null:
			return true
		if monster == null:
			return false
		var low: float = INF
		var high: float = -INF
		for hero: Combatant in battle.heroes:
			var sprite: CharacterSprite = _world.character(hero.id)
			if sprite == null or MoveReach.on(battle, _source, hero.id, _ability) == 0:
				continue
			low = minf(low, sprite.position.x)
			high = maxf(high, sprite.position.x)
		visible = low <= high
		if visible:
			position = Vector2(0.0, monster.position.y)
			var forward: bool = monster.position.x <= (low + high) / 2.0
			ends = Vector2(low - PAST, high + PAST) if forward else Vector2(high + PAST, low - PAST)
		return true

	func _draw() -> void:
		_begin_draw()
		var much: float = strength()
		drawn_to = clampf(much / RUNS, 0.0, 1.0) if _ending < 0.0 else 1.0
		var to: float = lerpf(ends.x, ends.y, drawn_to)
		var from: float = minf(ends.x, to)
		var long: float = absf(to - ends.x)
		var top: float = -floorf(DEEP / 2.0)
		if is_landing():
			_block(Vector2(from, top), Vector2(long, DEEP), Color(Color.WHITE, much))
			return
		_block(Vector2(from, top), Vector2(long, DEEP), Color(_light.dim, 0.25 + 0.4 * much))
		var line := Color(_light.colour, much if is_lost() else 0.35 + 0.65 * much)
		_block(Vector2(from, top), Vector2(long, 1), line)
		_block(Vector2(from, top + DEEP - 1), Vector2(long, 1), line)
		# Dashes run along it away from the monster, faster and longer as the blow nears.
		var step: float = 12.0
		var way: float = signf(ends.y - ends.x)
		var slid: float = fposmod(age * (30.0 + 50.0 * much), step)
		var dash: float = roundf(2.0 + 5.0 * much)
		var x: float = slid
		while x + dash < long:
			var at: float = ends.x + way * x - (dash if way < 0.0 else 0.0)
			_block(Vector2(at, -1), Vector2(dash, 2), line)
			x += step


## The embers, each on a way of its own from the mouth to a place on the band.
class Sweep:
	extends FxMove

	const EMBERS: int = 90
	## Seconds the mouth pours, one ember flies, and one lies glowing where it fell.
	const POURS: float = 0.42
	const FLIES: float = 0.3
	const LIES: float = 0.35
	const FLASH: float = 0.14

	var mouth: Vector2 = Vector2.ZERO
	var _to: Vector2 = Vector2.ZERO
	var _colours: PackedColorArray = []

	## From [param from] down to the floor row [param floor_y] between [param ends], near end first.
	func pour(from: Vector2, ends: Vector2, floor_y: float, colours: PackedColorArray) -> void:
		position = Vector2(0.0, floor_y)
		mouth = from - position
		_to = ends
		_colours = colours

	## It pours as far as [param x], in world pixels, if it did not already.
	func reach_to(x: float) -> void:
		if _to.x <= _to.y:
			_to = Vector2(minf(_to.x, x), maxf(_to.y, x))
		else:
			_to = Vector2(maxf(_to.x, x), minf(_to.y, x))

	## The ends of the floor it falls on, near end first.
	func covers() -> Vector2:
		return _to

	func advance(delta: float) -> bool:
		age += delta
		queue_redraw()
		return age < POURS + FLIES + LIES

	func _draw() -> void:
		_begin_draw()
		if age < POURS + 0.06:
			var wide: float = 9.0 if age < FLASH else 5.0
			_block(mouth - Vector2(wide, wide) / 2.0, Vector2(wide, wide), _colours[1])
			_block(mouth - Vector2(wide, wide) / 4.0, Vector2(wide, wide) / 2.0, Color.WHITE)
		for i: int in EMBERS:
			var out: float = float(i) / EMBERS
			var since: float = age - out * POURS
			if since < 0.0 or since > FLIES + LIES:
				continue
			# The sweep goes from the near end to the far one, each ember a little off it.
			var stray: float = fposmod(i * 0.618034, 1.0) - 0.5
			var at_end: float = lerpf(_to.x, _to.y, clampf(out + stray * 0.35, 0.0, 1.0))
			var run: float = since / FLIES
			if run < 1.0:
				var at := Vector2(lerpf(mouth.x, at_end, run), lerpf(mouth.y, 0.0, run * run))
				at.y += stray * 16.0 * sin(run * PI)
				var size: float = 4.0 if i % 4 == 0 else (3.0 if i % 2 == 0 else 2.0)
				_block(at, Vector2(size, size), _colours[1] if run < 0.4 else _colours[0])
				if size > 2.0:
					_block(
						at + Vector2(1, 1),
						Vector2(size - 2.0, size - 2.0),
						Color.WHITE if run < 0.3 else _colours[1]
					)
				continue
			var lying: float = (since - FLIES) / LIES
			var hop: float = absf(sin(lying * PI)) * 7.0 * (0.5 + stray)
			var tone: Color = _colours[0] if lying < 0.5 else _colours[2]
			_block(
				Vector2(at_end + stray * 14.0 * lying, -hop),
				Vector2.ONE * (2.0 if lying < 0.5 else 1.0),
				tone
			)


var _band: Band
var _sweep: Sweep
var _embers: PackedColorArray = [
	Deepglow.colour(&"ember"), Deepglow.colour(&"ember_hot"), Deepglow.colour(&"ember_dim")
]


func _mark_floor(seconds: float) -> void:
	_band = Band.new()
	_band.name = "EmberBand"
	_band.mark(_world, _source, _ability, _light, seconds)
	_world.fx.add(_band, TELL)


func _land(sprite: CharacterSprite) -> void:
	var aimed: CharacterSprite = _world.character(_aim)
	var way: float = -1.0 if aimed != null and aimed.position.x < sprite.position.x else 1.0
	var ends := Vector2(24.0, 25.0) * way + Vector2.ONE * sprite.position.x
	if _world.fx.has(_band):
		ends = _band.ends
	var body: Rect2 = SpriteBounds.body_rect(sprite)
	var mouth := Vector2(
		body.get_center().x + way * body.size.x / 2.0 * MOUTH.x, body.end.y - body.size.y * MOUTH.y
	)
	_sweep = Sweep.new()
	_sweep.pour(mouth.round(), ends, sprite.position.y, _embers)
	_show_landing(_sweep, "EmberSweep")


func _leave(event: SimEvent) -> void:
	if event.status == AbilityEffect.Status.BURNING:
		var hero: CharacterSprite = _world.character(event.target_id)
		if hero != null and _world.fx.has(_sweep):
			_sweep.reach_to(hero.position.x)
		_hang(event, FxCling.Kind.EMBERS, _embers)

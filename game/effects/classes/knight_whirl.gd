class_name KnightWhirl
extends AbilityLook
## Whirl of Coals' look, drawn by the [KnightDrawer], which hands it Whirl of Coals' events, acts
## and the world's blows.
##
## From the use until its last spin has landed a ring of fire turns round the Knight: an outer
## crescent [constant OUTER_IN] to [constant OUTER_OUT] out, [constant OUTER_LONG] degrees long,
## and an inner one, dimmer, both turning [constant TURNS] times a second, with an ellipse of the
## same colour on the floor under it; sparks fly off it and bounce. Each spin's landing throws a
## few sparks from each fighter it strikes. The heavy blow throws a wave along the floor out to the
## radius, bursts the ring outward in pieces ([constant BURST_PIECES], out to
## [constant BURST_OUT]), and more sparks from each fighter struck. A fighter throws one burst a
## tick, however many of the Knight's landings strike it then.
##
## Second Wind: the ring turns on through its three more spins. Wave: the heavy blow's wave runs
## to that wider radius and is two pixels tall. Ring of Fire: the floor's ellipse is left burning,
## dim with hot flecks, out to its radius for [constant BURN_LIFE]. Last Ember: one more wave,
## hot, as it lands. Bloodheat: embers drift up from the Knight while the mending lasts.

const ID: StringName = &"whirl_of_coals"
## The ring: its centre's height over the floor; the outer crescent's radii and length in degrees;
## the inner one's; the turns a game second.
const RING_ABOVE: float = 14.0
const OUTER_IN: float = 17.0
const OUTER_OUT: float = 20.0
const OUTER_LONG: float = 230.0
const INNER_IN: float = 10.0
const INNER_OUT: float = 12.0
const INNER_LONG: float = 150.0
## How far round the inner crescent's lead trails the outer's, in degrees.
const INNER_BEHIND: float = 180.0
const TURNS: float = 4.0
## The ellipse on the floor: its radii, its height over the floor, its points and dashes.
const ELLIPSE: Vector2 = Vector2(21.0, 1.6)
const ELLIPSE_ABOVE: float = 2.0
const ELLIPSE_POINTS: int = 96
const ELLIPSE_DASHES: float = 6.0
## Sparks flying off the ring each game second.
const RING_SPARKS: float = 40.0
## Sparks from each fighter a spin strikes, and that the heavy blow strikes.
const SPIN_SPARKS: int = 4
const HEAVY_SPARKS: int = 14
## The ring as the heavy blow bursts it: its pieces, each one's length in degrees as it starts,
## the radius they fly out to and their seconds.
const BURST_PIECES: int = 6
const BURST_LONG: float = 46.0
const BURST_OUT: float = 38.0
const BURST_LIFE: float = 0.3
## Game seconds a wave takes to run out, and the floor burns after Ring of Fire lands; the share
## of the burning floor's pixels that are hot flecks.
const WAVE_LIFE: float = 0.4
const BURN_LIFE: float = 2.0
const BURN_FLECKS: float = 0.2

var _drawer: KnightDrawer
## Per Knight: whether it held Wave at its last use, so the plain heavy blow throws no wave.
var _wide: Dictionary[int, bool] = {}
var _spark_colours: Array[Color] = []
## The unit ellipse's points, made once.
var _ellipse := PackedVector2Array()


func _init(drawer: KnightDrawer) -> void:
	_drawer = drawer
	for i: int in ELLIPSE_POINTS:
		var angle: float = TAU * i / ELLIPSE_POINTS
		_ellipse.append(Vector2(cos(angle), sin(angle)))


## The coals spiral inward as the Knight coils for the first spin.
func started(event: SimEvent, ability: AbilityDef) -> void:
	if _drawer.standing(event.source_id):
		_drawer.begin(&"coil", event, ability.windup)


## Whirl of Coals is used, as [param ability] (its user's, augments and all).
func used(event: SimEvent, ability: AbilityDef) -> void:
	var user: CharacterSprite = _drawer._world.character(event.source_id)
	if user == null:
		return
	var last: int = 0
	var wide: bool = false
	for effect: AbilityEffect in ability.effects:
		if _is_spin(effect):
			var wait: int = Combatant.seconds_to_ticks(effect.delay) if effect.delay > 0.0 else 0
			var every: int = Combatant.seconds_to_ticks(effect.every)
			last = maxi(last, wait + (effect.repeats - 1) * every)
		elif effect.does == AbilityEffect.Does.STATUS:
			if effect.status == AbilityEffect.Status.MENDING:
				_drawer.begin_coals(event, effect.seconds)
		wide = wide or _drawer._augment_of(effect) == &"wave"
	_wide[event.source_id] = wide
	var ring: KnightDrawer.Look = _drawer.begin_look(
		&"ring", event, last / float(Simulation.TICKS_PER_SECOND)
	)
	ring.end_tick = event.tick + last
	ring.at = user.position
	var extra: AbilityEffect = DrawerEffects.added_by(ability, &"second_wind")
	if extra != null:
		ring.second_wind = (
			Combatant.seconds_to_ticks(extra.delay) / float(Simulation.TICKS_PER_SECOND)
		)


## A later landing of Whirl of Coals that reached someone, [param effect] as it lands: what
## the heavy blow throws, and sparks from each fighter its blows struck.
func landed(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	if not _is_spin(effect):
		_land_heavy(event, effect, augment)
	for i: int in _drawer.reached_count():
		var told: SimEvent = _drawer.reached_event(i)
		if told.kind == SimEvent.Kind.HIT:
			hit(told, effect)


## What a landing that is no spin throws: a wave along the floor, or Ring of Fire's burning
## floor.
func _land_heavy(event: SimEvent, effect: AbilityEffect, augment: StringName) -> void:
	var radius: float = maxf(event.radius, 0.5) * World.TILE
	var look: StringName = &""
	match augment:
		&"wave":
			look = &"wave_tall"
		&"last_ember":
			look = &"wave_hot"
		&"ring_of_fire":
			var burn: KnightDrawer.Look = _drawer.begin_look(&"burn", event, BURN_LIFE)
			burn.end_tick = event.tick + Combatant.seconds_to_ticks(BURN_LIFE)
			burn.at = Vector2(roundf(burn.at.x), _drawer._floor() - ELLIPSE_ABOVE)
			burn.reach = radius
			_shape_burn(burn)
			return
		&"", ID:
			if effect.does == AbilityEffect.Does.DAMAGE and not _wide.get(event.source_id, false):
				look = &"wave"
	if look == &"":
		return
	var wave: ClassDrawer.Act = _drawer.begin(look, event, WAVE_LIFE)
	wave.reach = radius


## A blow ([param event], a HIT) of a landing of Whirl of Coals, [param effect]: sparks fly from
## whoever it struck, unless they already have this tick.
func hit(event: SimEvent, effect: AbilityEffect) -> void:
	var foe: CharacterSprite = _drawer._world.character(event.target_id)
	if foe == null or not _drawer.first_burst(event):
		return
	var user: CharacterSprite = _drawer._world.character(event.source_id)
	var away: float = 0.0
	if user != null and user.position.x != foe.position.x:
		away = signf(foe.position.x - user.position.x)
	var impact: Vector2 = _drawer.impact_of(foe, event.target_id)
	if _spark_colours.is_empty():
		var worn: DeepglowTone = _drawer.tone()
		_spark_colours.assign([Color.WHITE, worn.hot, worn.colour, worn.colour])
	var count: int = SPIN_SPARKS if _is_spin(effect) else HEAVY_SPARKS
	var rng: RandomNumberGenerator = _drawer._rng
	for i: int in count:
		var angle: float = -PI * rng.randf_range(0.08, 0.92)
		var speed: float = rng.randf_range(60.0, 210.0)
		var velocity := Vector2(cos(angle) * speed + away * 40.0, sin(angle) * speed)
		var colour: Color = _spark_colours[i % _spark_colours.size()]
		_drawer.spark(
			impact, velocity, colour, rng.randf_range(0.4, 1.1), CombatEffects.SPARK_GRAVITY, 0.45
		)


## The sparks the ring sheds as it ages by [param delta].
func tick(act: ClassDrawer.Act, delta: float) -> void:
	if act.look != &"ring":
		return
	var rng: RandomNumberGenerator = _drawer._rng
	var count: int = floori(delta * RING_SPARKS + rng.randf())
	var centre: Vector2 = _centre(act)
	for i: int in count:
		var angle: float = rng.randf() * TAU
		var at: Vector2 = centre + Vector2(cos(angle) * 16.0, sin(angle) * 10.0)
		var velocity := Vector2(cos(angle) * 90.0, sin(angle) * 60.0 - 30.0)
		var colour: Color = _drawer.tone().hot if rng.randf() < 0.3 else _drawer.tone().colour
		_drawer.spark(at, velocity, colour, rng.randf_range(0.3, 0.8), 300.0, 0.45)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"coil":
			var t: float = act.age / act.life
			var centre: Vector2 = _centre(act)
			for i: int in 4:
				var axis: Vector2 = Vector2.RIGHT.rotated((t * t + i * 0.5) * PI * act.facing)
				var point: Vector2 = centre + axis * (23.0 - 12.0 * t) * Vector2(1.0, 0.5)
				var tail: Vector2 = axis.orthogonal() * act.facing * Vector2(8, 4)
				_drawer.px_line(point, point - tail, tone().dim)
				_drawer.px_line(point, point - tail * t, tone().colour)
				_drawer.px(point, tone().hot)
		&"ring":
			_draw_ring(act as KnightDrawer.Look)
		&"burn":
			_draw_burn(act as KnightDrawer.Look)
		&"wave", &"wave_tall":
			_draw_burst(act)


## True if [param effect] is one of the spins: blows that land again and again.
func _is_spin(effect: AbilityEffect) -> bool:
	return effect.does == AbilityEffect.Does.DAMAGE and effect.repeats > 1


## The ring's centre: over its Knight's feet as it moves, or where it began.
func _centre(act: ClassDrawer.Act) -> Vector2:
	var user: CharacterSprite = _drawer._world.character(act.source)
	var feet: Vector2 = user.position if user != null else act.at
	return Vector2(roundf(feet.x), _drawer._floor() - RING_ABOVE)


func _draw_ring(act: KnightDrawer.Look) -> void:
	var centre: Vector2 = _centre(act)
	var second: bool = act.age >= act.second_wind
	var time: float = act.age if not second else act.second_wind * 2.0 - act.age
	var turn: float = fposmod(time * TURNS * act.facing, 1.0)
	var worn: DeepglowTone = _drawer.tone()
	_draw_band(centre, Vector2(OUTER_IN, OUTER_OUT), turn, OUTER_LONG, worn.hot, worn.colour)
	var inner_turn: float = turn - (INNER_BEHIND + INNER_LONG) / 360.0
	_draw_band(centre, Vector2(INNER_IN, INNER_OUT), inner_turn, INNER_LONG, worn.colour, worn.dim)
	var y: float = _drawer._floor() - ELLIPSE_ABOVE
	_draw_ellipse(Vector2(centre.x, y), ELLIPSE, time * 3.0, true)
	var lead: Vector2 = KnightDrawer._towards(turn * 360 + OUTER_LONG)
	var at: Vector2 = centre + lead * 19.0
	if at.y < y:
		_drawer.px(at, Color.WHITE)
		_drawer.px(at - lead, worn.hot)
	if second:
		for side: int in [-1, 1]:
			var blade: Vector2 = lead * side
			var end: Vector2 = centre + blade * Vector2(27, 12)
			var hilt: Vector2 = centre + blade * Vector2(14, 7)
			_drawer.px_line(hilt, end, worn.hot)
			_drawer.px_line(end, hilt + blade.orthogonal() * 3.0, worn.colour)


## The ring flying apart at the heavy blow: its pieces go out from where it turned, shortening,
## white, then hot over the class colour, each with a black gap behind it as it starts.
func _draw_burst(act: ClassDrawer.Act) -> void:
	var share: float = act.age / BURST_LIFE
	if share >= 1.0:
		return
	var worn: DeepglowTone = tone()
	var centre: Vector2 = _centre(act)
	var out: float = lerpf(OUTER_OUT, BURST_OUT, DrawerMath.ease_out(share))
	var floor_y: float = _drawer._floor() - 1.0
	var long: float = BURST_LONG * (1.0 - share * 0.8)
	var lead: Color = Color.WHITE if share < 0.25 else worn.hot
	var step: float = rad_to_deg(1.0 / out)
	for i: int in BURST_PIECES:
		var from: float = (float(i) / BURST_PIECES * 360.0 + share * 50.0) * act.facing
		for k: int in ceili(long / step):
			var way: Vector2 = KnightDrawer._towards(from + k * step * act.facing)
			var at: Vector2 = centre + way * out
			if at.y >= floor_y:
				continue
			_drawer.px(at, lead)
			_drawer.px(at - way, worn.hot if share < 0.5 else worn.colour)
			if share < 0.7:
				_drawer.px(at - way * 2.0, worn.colour if share < 0.5 else worn.dim)
			if share < 0.35:
				_drawer.px(at - way * 4.0, _drawer.dark)


## A crescent of the ring about [param centre] between [param radii], [param long] degrees from
## its lead at [param turn] (a share of the circle), thin at its tail: [param outer] at its outer
## edge, [param inner] inside it; none on or below the floor. Read from the circle's shape,
## worked out once, so each frame asks no callable.
func _draw_band(
	centre: Vector2, radii: Vector2, turn: float, long: float, outer: Color, inner: Color
) -> void:
	var shape: Array = _drawer._crescent(radii.x, radii.y, 0.0, 360.0)
	var offsets: PackedVector2Array = shape[0]
	var shares: PackedVector2Array = shape[1]
	var x: int = roundi(centre.x)
	var y: int = roundi(centre.y)
	var floor_y: int = roundi(_drawer._floor())
	var length: float = long / 360.0
	for i: int in offsets.size():
		var at_y: int = y + int(offsets[i].y)
		if at_y >= floor_y:
			continue
		var share: Vector2 = shares[i]
		var along: float = fposmod(share.x - turn, 1.0) / length
		if along > 1.0 or share.y < (1.0 - along) * 0.8:
			continue
		var bright: bool = share.y > 0.55 and along > 0.55
		_drawer._put(x + int(offsets[i].x), at_y, outer if bright else inner)


## An ellipse about [param centre] of [param radii], above the floor only; [param dashed] leaves
## gaps that move round with [param phase].
func _draw_ellipse(centre: Vector2, radii: Vector2, phase: float, dashed: bool) -> void:
	var colour: Color = _drawer.tone().colour
	var floor_y: int = roundi(_drawer._floor())
	for i: int in ELLIPSE_POINTS:
		var share: float = float(i) / ELLIPSE_POINTS
		if dashed and fposmod(share * ELLIPSE_DASHES + phase, 1.0) < 0.45:
			continue
		var at: Vector2 = centre + _ellipse[i] * radii
		if roundi(at.y) < floor_y:
			_drawer.px(at, colour)


## Works out the burning floor's pixels once: the ellipse out to its reach, its near and far
## edges, each with the share of its life it blinks out at and a turn of its flicker.
func _shape_burn(burn: KnightDrawer.Look) -> void:
	var floor_y: int = roundi(_drawer._floor())
	var reach: int = floori(burn.reach)
	var centre: int = roundi(burn.at.x)
	for x: int in range(-reach, reach + 1):
		var depth: float = (
			ELLIPSE.y * sqrt(maxf(1.0 - float(x * x) / (burn.reach * burn.reach), 0.0))
		)
		for edge: int in 2:
			var side: int = edge * 2 - 1
			var y: int = roundi(burn.at.y + side * depth)
			if y >= floor_y:
				continue
			burn.pixels.append(Vector2(centre + x, y))
			burn.blinks.append(KnightDrawer._blink(burn.salt, x, side))
			burn.kinds.append(floori(KnightDrawer._blink(burn.salt, x * 2 + side, 5) * 255.0))


## The floor left burning: dim with hot flecks that flicker, its pixels blinking out one by one
## in its last part.
func _draw_burn(burn: KnightDrawer.Look) -> void:
	var worn: DeepglowTone = _drawer.tone()
	var share: float = burn.age / maxf(burn.life, 0.01)
	var going: float = clampf((share - 0.6) / 0.4, 0.0, 1.0)
	var flicker: float = floorf(burn.age * 8.0) * 0.618
	for i: int in burn.pixels.size():
		if burn.blinks[i] < going:
			continue
		var fleck: bool = fposmod(burn.kinds[i] / 255.0 + flicker, 1.0) < BURN_FLECKS
		var place: Vector2 = burn.pixels[i]
		_drawer._put(int(place.x), int(place.y), worn.hot if fleck else worn.dim)
	for i: int in 9:
		var tip_at := burn.at + Vector2(burn.reach * (i - 4) / 4, -1)
		var height: float = (6 + 3 * sin(i * 3.0 + burn.age * 12)) * (1 - going)
		_drawer.px_line(tip_at, tip_at + Vector2(2, -height), worn.colour)

class_name KnightGuard
extends AbilityLook
## Ember Guard's look, drawn by the [KnightDrawer], which hands it Ember Guard's events and acts.
##
## At the use a curved wall of heat stands in front of the Knight: an arc [constant WALL_RADIUS]
## in radius and [constant WALL_THICK] thick about the Knight's middle, from just behind straight
## up round to the floor ahead, its inner edge dithered, bright glints running along it, embers
## rising off it. It stands [constant WALL_LIFE], or until the fight ends. As the blow lands on the
## enemies it reached, the wall flares hot, its outer edge [constant FLARE_WIDER] further out, for
## [constant FLARE_LIFE], sparks fly from its face and a ring of the class colour opens there.
##
## One act draws all of a use: the wall, its flare and ring, Bash Back's sheet and Shared Wall's
## walls. Banked Coals' embers are a second.
##
## Bash Back: a sheet of flame, a filled crescent, sweeps forward from the wall out to its radius.
## Shared Wall: a wall [constant SHARED_SIZE] the size stands as long before each living ally.
## Banked Coals: embers drift up from the Knight while the mending lasts.

const ID: StringName = &"ember_guard"
## The wall: its radius and thickness in pixels; its centre's height over the floor and its
## distance ahead of the Knight; where it sweeps, in degrees (0 straight up, growing toward the
## Knight's facing); the game seconds it stands, and that it takes to sweep up.
const WALL_RADIUS: float = 19.0
const WALL_THICK: float = 2.0
const WALL_ABOVE: float = 12.0
const WALL_AHEAD: float = 2.0
const WALL_FROM: float = -15.0
const WALL_TO: float = 130.0
const WALL_LIFE: float = 1.5
const WALL_RISE: float = 0.15
## The share of the band, from its inner edge, that is dithered; how often a glint runs along it.
const WALL_DITHERED: float = 0.5
const WALL_GLINT: float = 0.6
## Embers rising off the wall each game second.
const WALL_EMBERS: float = 10.0
## The flare at the blow: its game seconds and how much wider the wall grows; the sparks from the
## wall's face; the ring that opens there, its game seconds and its radius from first to last.
const FLARE_LIFE: float = 0.25
const FLARE_WIDER: float = 2.0
const FACE_SPARKS: int = 16
const HALO_LIFE: float = 0.4
const HALO_FROM: float = 6.0
const HALO_TO: float = 18.0
## Bash Back's sheet: its game seconds, its band's thickness, and where it sweeps.
const SHEET_LIFE: float = 0.3
const SHEET_BAND: int = 4
const SHEET_FROM: float = 5.0
const SHEET_TO: float = 125.0
## Shared Wall's walls against the Knight's own.
const SHARED_SIZE: float = 0.6

var _drawer: KnightDrawer
## The tick each Knight's wall last flared on, so one blow on many flares it once.
var _flared: Dictionary[int, int] = {}
var _face_colours: Array[Color] = []
## The sheet being drawn, read by the colour callable made once.
var _paint_share: float = 0.0
var _paint_floor: int = 0
var _sheet_paint: Callable


func _init(drawer: KnightDrawer) -> void:
	_drawer = drawer
	_sheet_paint = _sheet_colour


## Three heated plates slide up to meet at the front of the brace.
func started(event: SimEvent, ability: AbilityDef) -> void:
	if _drawer.standing(event.source_id):
		var lift: ClassDrawer.Act = _drawer.begin(&"brace", event, ability.windup)
		lift.facing = _drawer.toward_foes(event.source_id, 1.0)
		lift.at = _wall_place(lift.from, lift.facing, 1.0)


## Ember Guard is used, as [param ability] (its user's, augments and all).
func used(event: SimEvent, ability: AbilityDef) -> void:
	var user: CharacterSprite = _drawer._world.character(event.source_id)
	if user == null:
		return
	var facing: float = _drawer.toward_foes(event.source_id, 1.0)
	var wall: KnightDrawer.Look = _drawer.begin_look(&"wall", event, WALL_LIFE)
	wall.end_tick = event.tick + Combatant.seconds_to_ticks(WALL_LIFE)
	wall.facing = facing
	wall.reach = WALL_RADIUS
	wall.at = _wall_place(user.position, facing, 1.0)
	for effect: AbilityEffect in ability.effects:
		var is_status: bool = effect.does == AbilityEffect.Does.STATUS
		if effect.does == AbilityEffect.Does.PUSH:
			wall.sheet = maxf(effect.radius * World.TILE, WALL_RADIUS + SHEET_BAND)
		elif is_status and effect.status == AbilityEffect.Status.MENDING:
			_drawer.begin_coals(event, effect.seconds)
		elif (
			is_status
			and effect.status == AbilityEffect.Status.SHIELDED
			and effect.lands == AbilityEffect.Lands.ALLIES
		):
			_stand_shared(event, wall)


## A blow of Ember Guard's landed ([param event], a HIT): the wall flares, once a use.
func struck(event: SimEvent) -> void:
	if _flared.get(event.source_id, -1) == event.tick:
		return
	var wall: KnightDrawer.Look = _wall_of(event.source_id)
	if wall == null:
		return
	_flared[event.source_id] = event.tick
	wall.flared = wall.age
	var face := Vector2(wall.at.x + wall.facing * wall.reach, wall.at.y)
	if _face_colours.is_empty():
		var worn: DeepglowTone = _drawer.tone()
		_face_colours.assign([Color.WHITE, worn.hot, worn.colour, worn.colour])
	var rng: RandomNumberGenerator = _drawer._rng
	for i: int in FACE_SPARKS:
		var angle: float = rng.randf_range(-0.9, 0.5)
		var speed: float = rng.randf_range(60.0, 200.0)
		var velocity := Vector2(cos(angle) * speed * wall.facing, sin(angle) * speed)
		var colour: Color = _face_colours[i % _face_colours.size()]
		_drawer.spark(
			face, velocity, colour, rng.randf_range(0.3, 0.9), CombatEffects.SPARK_GRAVITY, 0.45
		)


## The embers a wall sheds as it ages by [param delta].
func tick(act: ClassDrawer.Act, delta: float) -> void:
	if act.look != &"wall":
		return
	var wall: KnightDrawer.Look = act as KnightDrawer.Look
	if _drawer.standing(act.source):
		wall.at = _wall_place(_drawer.world().character(act.source).position, wall.facing, 1.0)
	_shed(wall.at, WALL_RADIUS, wall.facing, delta)
	for i: int in wall.allies.size():
		var ally: int = wall.allies[i]
		if not _drawer.standing(ally):
			continue
		var feet: Vector2 = _drawer.world().character(ally).position
		wall.ally_at[i] = _wall_place(feet, wall.ally_facing[i], SHARED_SIZE)
		_shed(wall.ally_at[i], WALL_RADIUS * SHARED_SIZE, wall.ally_facing[i], delta)


## Keep the targets even when the blow also pushes them away from the wall.
func status(event: SimEvent) -> void:
	var wall: KnightDrawer.Look = _wall_of(event.source_id)
	if wall == null:
		return
	match event.status:
		AbilityEffect.Status.BURNING:
			wall.burning.append(event.target_id)
		AbilityEffect.Status.WEAKENED:
			wall.hindered.append(event.target_id)


func draw(act: ClassDrawer.Act) -> void:
	if act.look == &"brace":
		var t: float = DrawerMath.ease_out(act.age / act.life)
		for i: int in 3:
			var offset: float = (11.0 + (2 - i) * 5.0) * t
			var foot := act.at + Vector2((10.0 + i * 3) * act.facing, 10)
			var high := foot - Vector2(0, offset)
			_drawer.px_line(foot, high, tone().dim)
			_drawer.px_line(high, high + Vector2(0, 4), tone().colour)
			_drawer.px(high, tone().hot)
		return
	if act.look != &"wall":
		return
	var wall: KnightDrawer.Look = act as KnightDrawer.Look
	var since: float = wall.age - wall.flared if wall.flared >= 0.0 else INF
	_draw_wall(wall.at, WALL_RADIUS, wall.facing, wall.age, since < FLARE_LIFE)
	for i: int in wall.allies.size():
		if not _drawer.standing(wall.allies[i]):
			continue
		var size: float = WALL_RADIUS * SHARED_SIZE
		_draw_wall(wall.ally_at[i], size, wall.ally_facing[i], wall.age, false)
	if since < HALO_LIFE:
		var share: float = since / HALO_LIFE
		var radius: float = lerpf(HALO_FROM, HALO_TO, 1.0 - (1.0 - share) * (1.0 - share))
		var face := Vector2(wall.at.x + wall.facing * wall.reach, wall.at.y)
		_drawer.px_ring(face, Vector2(radius, radius), _drawer.tone().colour)
	if wall.sheet > 0.0 and wall.age < SHEET_LIFE:
		_draw_sheet(wall)
	_drawer.draw_contacts(wall)


## The newest wall of fighter [param id], or null.
func _wall_of(id: int) -> KnightDrawer.Look:
	var found: KnightDrawer.Look = null
	for act: ClassDrawer.Act in _drawer._acts:
		if act.look == &"wall" and act.source == id:
			found = act as KnightDrawer.Look
	return found


## A wall's centre before a fighter whose feet are at [param feet], facing [param facing],
## [param size] the Knight's own.
func _wall_place(feet: Vector2, facing: float, size: float) -> Vector2:
	var floor_y: float = _drawer._floor()
	return Vector2(roundf(feet.x + facing * WALL_AHEAD * size), floor_y - WALL_ABOVE * size)


## A smaller wall in [param wall] before each living ally of the Knight, each facing its nearest
## enemy.
func _stand_shared(event: SimEvent, wall: KnightDrawer.Look) -> void:
	var battle: Battle = _drawer._world.simulation.expedition.battle
	var user: Combatant = battle.combatant(event.source_id) if battle != null else null
	if user == null:
		return
	for ally: Combatant in battle.aim.allies_of(user):
		var sprite: CharacterSprite = _drawer._world.character(ally.id)
		if ally == user or not ally.is_alive() or sprite == null:
			continue
		var facing: float = _drawer.toward_foes(ally.id, 1.0)
		wall.allies.append(ally.id)
		wall.ally_at.append(_wall_place(sprite.position, facing, SHARED_SIZE))
		wall.ally_facing.append(facing)


## Embers rising off a wall about [param at] of [param radius], as it ages by [param delta].
func _shed(at: Vector2, radius: float, facing: float, delta: float) -> void:
	var rng: RandomNumberGenerator = _drawer._rng
	if rng.randf() >= delta * WALL_EMBERS * radius / WALL_RADIUS:
		return
	var degrees: float = rng.randf_range(WALL_FROM, 90.0) * facing
	var from: Vector2 = at + KnightDrawer._towards(degrees) * radius
	var drift := Vector2(rng.randf_range(-4.0, 6.0) * facing, rng.randf_range(-32.0, -18.0))
	_drawer.spark(from, drift, _drawer._ember(), rng.randf_range(0.4, 0.6), -8.0)


## A wall about [param at] of [param radius], [param age] old, read from its shape (worked out
## once, so each frame asks no callable): none on or below the floor or past how far it has swept
## up; its inner half dithered but where a glint runs; hot where a glint is. Flaring, it is all
## hot and its outer edge [constant FLARE_WIDER] further out.
func _draw_wall(at: Vector2, radius: float, facing: float, age: float, flare: bool) -> void:
	var outer: float = radius + (FLARE_WIDER if flare else 0.0)
	var shape: Array = _drawer._crescent(
		radius - WALL_THICK, outer, WALL_FROM * facing, WALL_TO * facing
	)
	var offsets: PackedVector2Array = shape[0]
	var shares: PackedVector2Array = shape[1]
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	var floor_y: int = roundi(_drawer._floor())
	var risen: float = 1.0 if flare else clampf(age / WALL_RISE, 0.0, 1.0)
	var worn: DeepglowTone = _drawer.tone()
	for i: int in offsets.size():
		var share: Vector2 = shares[i]
		var place_y: int = y + int(offsets[i].y)
		if place_y >= floor_y or share.x > risen:
			continue
		var place_x: int = x + int(offsets[i].x)
		if flare:
			_drawer._put(place_x, place_y, worn.hot)
			continue
		var glint: bool = sin(share.x * 9.0 - age * 7.0) > WALL_GLINT
		if share.y < WALL_DITHERED and not glint and KnightDrawer.dither(place_x, place_y) > 0.5:
			continue
		_drawer._put(place_x, place_y, worn.hot if glint else worn.colour)
	if not flare:
		for i: int in 3:
			var angle: float = i * 37.0 + 12.0
			if (angle - WALL_FROM) / (WALL_TO - WALL_FROM) > risen:
				continue
			var axis: Vector2 = KnightDrawer._towards(angle * facing)
			var boss: Vector2 = at + axis * (radius - 4.0)
			_drawer.px_line(boss - axis * 2, boss + axis * 2, worn.dim)
			_drawer.px_line(boss - axis.orthogonal(), boss + axis.orthogonal(), worn.colour)
			_drawer.px(boss, worn.colour)
		if radius == WALL_RADIUS and risen > 0.8:
			var face := at + Vector2(facing * 12, -1)
			for side: int in [-1, 1]:
				var point := face + Vector2(0, side * 6)
				_drawer.px_line(face + Vector2(4 * facing, 0), point, worn.colour)
				_drawer.px_line(face - Vector2(3 * facing, 0), point, worn.dim)
			_drawer.px_line(face + Vector2.UP, face + Vector2.DOWN, worn.colour)


## Bash Back's sheet sweeps out from [param wall] to its reach over [constant SHEET_LIFE], its
## band filled, thinning from its tail as it goes.
func _draw_sheet(wall: KnightDrawer.Look) -> void:
	var share: float = clampf(wall.age / SHEET_LIFE, 0.0, 1.0)
	_paint_share = share
	_paint_floor = roundi(_drawer._floor())
	var start: float = WALL_RADIUS + SHEET_BAND
	var outer: float = roundf(lerpf(start, wall.sheet, 1.0 - (1.0 - share) * (1.0 - share)))
	var sweep: float = wall.facing
	_drawer.px_crescent(
		wall.at, outer - SHEET_BAND, outer, SHEET_FROM * sweep, SHEET_TO * sweep, _sheet_paint
	)


func _sheet_colour(along: float, across: float, place: Vector2i) -> Color:
	if place.y >= _paint_floor or KnightDrawer.dither(place.x, place.y) < _paint_share - along:
		return ClassDrawer.NONE
	return _drawer.tone().hot if across > 0.5 else _drawer.tone().colour

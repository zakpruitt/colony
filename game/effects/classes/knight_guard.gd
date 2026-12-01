class_name KnightGuard
extends RefCounted
## Ember Guard's look, drawn by the [KnightDrawer], which hands it Ember Guard's events and acts.
##
## At the use a curved wall of heat stands in front of the Knight: an arc [constant WALL_RADIUS]
## in radius and [constant WALL_THICK] thick about the Knight's middle, from just behind straight
## up round to the floor ahead, its inner edge dithered, bright glints running along it, embers
## rising off it. It stands [constant WALL_LIFE], or until the fight ends. As the blow lands on the
## enemies it reached, the wall flares hot and [constant FLARE_WIDER] wider for
## [constant FLARE_LIFE], sparks fly from its face and a ring of the class colour opens there.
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
## The wall or sheet being drawn, read by the colour callables made once.
var _paint_age: float = 0.0
var _paint_share: float = 0.0
var _paint_floor: int = 0
var _paint_hot: bool = false
var _wall_paint: Callable
var _sheet_paint: Callable


func _init(drawer: KnightDrawer) -> void:
	_drawer = drawer
	_wall_paint = _wall_colour
	_sheet_paint = _sheet_colour


## Ember Guard is used, as [param ability] (its user's, augments and all).
func used(event: SimEvent, ability: AbilityDef) -> void:
	var user: CharacterSprite = _drawer._world.character(event.source_id)
	if user == null:
		return
	var facing: float = _drawer.toward_foes(event.source_id, 1.0)
	var wall: ClassDrawer.Act = _stand_wall(event, &"wall", user.position, facing, 1.0)
	for effect: AbilityEffect in ability.effects:
		var status: bool = effect.does == AbilityEffect.Does.STATUS
		if effect.does == AbilityEffect.Does.PUSH:
			var sheet: ClassDrawer.Act = _drawer.begin(&"sheet", event, SHEET_LIFE)
			sheet.at = wall.at
			sheet.facing = facing
			sheet.reach = maxf(effect.radius * World.TILE, WALL_RADIUS + SHEET_BAND)
		elif status and effect.status == AbilityEffect.Status.MENDING:
			_drawer.begin_coals(event, effect.seconds)
		elif (
			status
			and effect.status == AbilityEffect.Status.SHIELDED
			and effect.lands == AbilityEffect.Lands.ALLIES
		):
			_stand_shared(event)


## A blow of Ember Guard's landed ([param event], a HIT): the wall flares, once a use.
func struck(event: SimEvent) -> void:
	if _flared.get(event.source_id, -1) == event.tick:
		return
	var wall: ClassDrawer.Act = _wall_of(event.source_id)
	if wall == null:
		return
	_flared[event.source_id] = event.tick
	var flare: ClassDrawer.Act = _drawer.begin(&"wall_flare", event, FLARE_LIFE)
	_copy(wall, flare)
	var face := Vector2(wall.at.x + wall.facing * wall.reach, wall.at.y)
	var halo: ClassDrawer.Act = _drawer.begin(&"halo", event, HALO_LIFE)
	halo.at = face
	if _face_colours.is_empty():
		var tone: DeepglowTone = _drawer.tone()
		_face_colours.assign([Color.WHITE, tone.hot, tone.colour, tone.colour])
	var rng: RandomNumberGenerator = _drawer._rng
	for i: int in FACE_SPARKS:
		var angle: float = rng.randf_range(-0.9, 0.5)
		var speed: float = rng.randf_range(60.0, 200.0)
		var velocity := Vector2(cos(angle) * speed * wall.facing, sin(angle) * speed)
		var colour: Color = _face_colours[i % _face_colours.size()]
		_drawer.spark(
			face, velocity, colour, rng.randf_range(0.3, 0.9), CombatEffects.SPARK_GRAVITY, 0.45
		)


## The embers [param act] sheds as it ages by [param delta]; false if it is not Ember Guard's.
func tick(act: ClassDrawer.Act, delta: float) -> bool:
	match act.look:
		&"wall", &"small_wall":
			pass
		&"wall_flare", &"halo", &"sheet":
			return true
		_:
			return false
	var rng: RandomNumberGenerator = _drawer._rng
	var share: float = act.reach / WALL_RADIUS
	if rng.randf() >= delta * WALL_EMBERS * share:
		return true
	var degrees: float = rng.randf_range(WALL_FROM, 90.0) * act.facing
	var at: Vector2 = act.at + KnightDrawer._towards(degrees) * act.reach
	var drift := Vector2(rng.randf_range(-4.0, 6.0) * act.facing, rng.randf_range(-32.0, -18.0))
	_drawer.spark(at, drift, _drawer._ember(), rng.randf_range(0.4, 0.6), -8.0)
	return true


## Draws [param act]; false if it is not Ember Guard's.
func draw(act: ClassDrawer.Act) -> bool:
	match act.look:
		&"wall", &"small_wall":
			_draw_wall(act, false)
		&"wall_flare":
			_draw_wall(act, true)
		&"halo":
			var share: float = act.age / act.life
			var radius: float = lerpf(HALO_FROM, HALO_TO, 1.0 - (1.0 - share) * (1.0 - share))
			_drawer.px_ring(act.at, Vector2(radius, radius), _drawer.tone().colour)
		&"sheet":
			_draw_sheet(act)
		_:
			return false
	return true


## The newest wall of fighter [param id], or null.
func _wall_of(id: int) -> ClassDrawer.Act:
	var found: ClassDrawer.Act = null
	for act: ClassDrawer.Act in _drawer._acts:
		if act.look == &"wall" and act.source == id:
			found = act
	return found


## Stands a wall named [param look] before a fighter whose feet are at [param feet], facing
## [param facing], [param size] the Knight's own.
func _stand_wall(
	event: SimEvent, look: StringName, feet: Vector2, facing: float, size: float
) -> ClassDrawer.Act:
	var wall: ClassDrawer.Act = _drawer.begin(look, event, WALL_LIFE)
	wall.end_tick = event.tick + Combatant.seconds_to_ticks(WALL_LIFE)
	wall.facing = facing
	wall.reach = WALL_RADIUS * size
	var floor_y: float = _drawer._floor()
	wall.at = Vector2(roundf(feet.x + facing * WALL_AHEAD * size), floor_y - WALL_ABOVE * size)
	return wall


## A smaller wall before each living ally of the Knight, each facing its nearest enemy.
func _stand_shared(event: SimEvent) -> void:
	var battle: Battle = _drawer._world.simulation.expedition.battle
	var user: Combatant = battle.combatant(event.source_id) if battle != null else null
	if user == null:
		return
	for ally: Combatant in battle.allies_of(user):
		var sprite: CharacterSprite = _drawer._world.character(ally.id)
		if ally == user or not ally.is_alive() or sprite == null:
			continue
		var facing: float = _drawer.toward_foes(ally.id, 1.0)
		var wall: ClassDrawer.Act = _stand_wall(
			event, &"small_wall", sprite.position, facing, SHARED_SIZE
		)
		wall.target = ally.id


func _copy(from: ClassDrawer.Act, to: ClassDrawer.Act) -> void:
	to.ability_id = from.ability_id
	to.at = from.at
	to.reach = from.reach
	to.facing = from.facing
	to.from = from.from


func _draw_wall(act: ClassDrawer.Act, flare: bool) -> void:
	_paint_age = act.age
	_paint_floor = roundi(_drawer._floor())
	_paint_hot = flare
	_paint_share = 1.0 if flare else clampf(act.age / WALL_RISE, 0.0, 1.0)
	var outer: float = act.reach + (FLARE_WIDER if flare else 0.0)
	var inner: float = act.reach - WALL_THICK - (FLARE_WIDER if flare else 0.0)
	var sweep: float = act.facing
	_drawer.px_crescent(act.at, inner, outer, WALL_FROM * sweep, WALL_TO * sweep, _wall_paint)


## A wall's pixel [param along] its sweep and [param across] its band at [param place]: none below
## the floor or past how far it has swept up; its inner half dithered but where a glint runs; hot
## where a glint is, and all hot as it flares.
func _wall_colour(along: float, across: float, place: Vector2i) -> Color:
	if place.y >= _paint_floor or along > _paint_share:
		return ClassDrawer.NONE
	if _paint_hot:
		return _drawer.tone().hot
	var glint: bool = sin(along * 9.0 - _paint_age * 7.0) > WALL_GLINT
	if across < WALL_DITHERED and not glint and KnightDrawer.dither(place.x, place.y) > 0.5:
		return ClassDrawer.NONE
	return _drawer.tone().hot if glint else _drawer.tone().colour


## The sheet sweeps out from the wall to its reach, its band filled, thinning from its tail as it
## goes.
func _draw_sheet(act: ClassDrawer.Act) -> void:
	var share: float = clampf(act.age / act.life, 0.0, 1.0)
	_paint_share = share
	_paint_floor = roundi(_drawer._floor())
	var start: float = WALL_RADIUS + SHEET_BAND
	var outer: float = roundf(lerpf(start, act.reach, 1.0 - (1.0 - share) * (1.0 - share)))
	var sweep: float = act.facing
	_drawer.px_crescent(
		act.at, outer - SHEET_BAND, outer, SHEET_FROM * sweep, SHEET_TO * sweep, _sheet_paint
	)


func _sheet_colour(along: float, across: float, place: Vector2i) -> Color:
	if place.y >= _paint_floor or KnightDrawer.dither(place.x, place.y) < _paint_share - along:
		return ClassDrawer.NONE
	return _drawer.tone().hot if across > 0.5 else _drawer.tone().colour

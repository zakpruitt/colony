class_name KnightDrawer
extends ClassDrawer
## The looks of the Knight's abilities: arcs and columns of heat. Cinder Cleave's is drawn here;
## Skyfall's, Ember Guard's and Whirl of Coals' each live in a class of their own beside it
## ([KnightSkyfall], [KnightGuard], [KnightWhirl]), which this drawer hands their events and acts
## to. A look of a later landing on a room where every enemy is dead is not drawn.
##
## Cinder Cleave: at the use a wide crescent is cut in front of the Knight, from behind its head
## down to the floor ahead, as far round as the ability's radius as the Knight holds it. It hangs
## for [constant CUT_LIFE], white-hot at its leading edge, cooling to the class colour and then
## its dim and thinning from the tail, embers lifting off it; sparks fly from whoever it struck,
## and the floor under it is scorched for [constant SCORCH_LIFE], or with Scorched Floor for as
## long as the patch lasts. Backswing and Third Cut each land as a crescent swept the other way,
## [constant BACK_SHARE] of the size; each landing of Scorched Floor flares the scorch hot with
## a few embers.
##
## Shared by the looks: a wave along the floor ([method draw_wave]), and embers drifting up from
## the Knight while a mending lasts (Banked Coals, Bloodheat).

const CLEAVE: StringName = &"cinder_cleave"
const SKYFALL: StringName = &"skyfall"
const GUARD: StringName = &"ember_guard"
const WHIRL: StringName = &"whirl_of_coals"
## Game seconds a cut hangs, and the floor under it stays scorched.
const CUT_LIFE: float = 0.8
const SCORCH_LIFE: float = 3.0
## Where a cut sweeps, in degrees (0 straight up, growing toward the Knight's facing): from
## behind its head to the floor ahead.
const CUT_FROM: float = -60.0
const CUT_TO: float = 130.0
## The cut's centre ahead of the Knight and above the floor, as shares of its reach; its band's
## width in pixels.
const CUT_AHEAD: float = 0.5
const CUT_ABOVE: float = 0.65
const CUT_BAND: float = 3.0
## A later cut's size against the use's, and its seconds.
const BACK_SHARE: float = 0.75
const BACK_LIFE: float = 0.6
## Embers lifting off a cut each game second.
const EMBERS: float = 16.0
## Sparks from each fighter a cut strikes.
const STRUCK_SPARKS: int = 16
## The scorch: its middle ahead of the Knight and its half width, as shares of the cut's reach;
## the share of its life when it starts blinking out.
const SCORCH_AHEAD: float = 0.85
const SCORCH_HALF: float = 0.6
const SCORCH_GOING: float = 0.6
## A landing of Scorched Floor: its seconds hot, and the embers it throws.
const FLARE_LIFE: float = 0.3
const FLARE_EMBERS: int = 5
## The pixels of a wave's running band as it starts, and of the tip at each end that is the
## class colour.
const WAVE_BAND: float = 14.0
const WAVE_TIP: int = 3
## Embers drifting up from the Knight each game second while a mending lasts, and where on its
## body they begin: between these heights over its feet, and this far to either side.
const COALS_EMBERS: float = 4.0
const COALS_UP: Vector2 = Vector2(4.0, 20.0)
const COALS_SIDE: float = 4.0
## A 4x4 ordered dither, for edges that thin out pixel by pixel.
const BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

## The augments of the Knight's abilities, by the effect they add.
var _later: Dictionary[AbilityEffect, StringName] = {}
var _skyfall: KnightSkyfall
var _guard: KnightGuard
var _whirl: KnightWhirl
## The colours of the sparks from a fighter struck, made once.
var _struck_colours: Array[Color] = []
## The cut being drawn: the share of its life gone and the floor's pixel row, read by the one
## colour callable [member _cut_paint].
var _cut_share: float = 0.0
var _cut_floor: int = 0
var _cut_paint: Callable


func _init() -> void:
	_cut_paint = _cut_colour
	_skyfall = KnightSkyfall.new(self)
	_guard = KnightGuard.new(self)
	_whirl = KnightWhirl.new(self)


## Also hears the world's blows itself: a later landing's are credited to no ability, and Whirl of
## Coals throws sparks from each fighter its spins strike.
func setup(world: World) -> void:
	super(world)
	if not world.sim_event.is_connected(_on_sim_event):
		world.sim_event.connect(_on_sim_event)


func class_id() -> StringName:
	return &"knight"


func abilities() -> Array[StringName]:
	return [CLEAVE, SKYFALL, GUARD, WHIRL]


## The id of the augment of one of the Knight's abilities that adds [param effect], or &"".
func augment_of(effect: AbilityEffect) -> StringName:
	if _later.is_empty():
		for ability_id: StringName in abilities():
			var ability: AbilityDef = Content.ability(ability_id)
			if ability == null:
				continue
			for augment: AugmentDef in ability.augments:
				for added: AbilityEffect in augment.adds:
					_later[added] = augment.id
	return _later.get(effect, &"")


## True if fighter [param id] is in the fight and one of its enemies still stands.
func foes_stand(id: int) -> bool:
	var battle: Battle = _world.simulation.expedition.battle
	var user: Combatant = battle.combatant(id) if battle != null else null
	if user == null:
		return false
	for foe: Combatant in battle.enemies_of(user):
		if foe.is_alive():
			return true
	return false


## 1 if the nearest standing enemy of fighter [param id] is to its right, -1 to its left, and
## [param otherwise] when there is none.
func toward_foes(id: int, otherwise: float) -> float:
	var battle: Battle = _world.simulation.expedition.battle
	var user: Combatant = battle.combatant(id) if battle != null else null
	if user == null:
		return otherwise
	var nearest: float = INF
	var toward: float = otherwise
	for foe: Combatant in battle.enemies_of(user):
		var gap: float = foe.x - user.x
		if foe.is_alive() and gap != 0.0 and absf(gap) < nearest:
			nearest = absf(gap)
			toward = signf(gap)
	return toward


## Begins embers drifting up from the user of [param event] for [param seconds], ending with the
## fight: a mending's.
func begin_coals(event: SimEvent, seconds: float) -> void:
	var coals: Act = begin(&"coals", event, seconds)
	coals.end_tick = event.tick + Combatant.seconds_to_ticks(seconds)


## Draws [param act], a wave: a band running along the floor both ways from its place out to its
## reach over its life, hot with tips of the class colour. A "wave_tall" is two pixels tall; a
## "wave_hot" is two tall and white at its tips.
func draw_wave(act: Act) -> void:
	var share: float = clampf(act.age / act.life, 0.0, 1.0)
	var out: float = act.reach * (1.0 - (1.0 - share) * (1.0 - share))
	var band: float = 2.0 + WAVE_BAND * (1.0 - share)
	var tall: bool = act.look != &"wave"
	var tip: Color = Color.WHITE if act.look == &"wave_hot" else tone().colour
	var top: int = roundi(act.at.y) - (2 if tall else 1)
	var height: int = 2 if tall else 1
	var centre: int = roundi(act.at.x)
	var last: int = floori(out)
	for gap: int in range(maxi(ceili(out - band), 0), last + 1):
		var colour: Color = tip if last - gap < WAVE_TIP else tone().hot
		px_rect(Rect2i(centre + gap, top, 1, height), colour)
		if gap > 0:
			px_rect(Rect2i(centre - gap, top, 1, height), colour)


## A steady share in [0, 1) for pixel ([param x], [param y]) in a 4x4 ordered dither.
static func dither(x: int, y: int) -> float:
	return (BAYER[(x & 3) + ((y & 3) << 2)] + 0.5) / 16.0


func _started(event: SimEvent, ability: AbilityDef) -> void:
	if ability.id == SKYFALL:
		_skyfall.started(event, ability)


func _used(event: SimEvent, ability: AbilityDef) -> void:
	match ability.id:
		SKYFALL:
			_skyfall.used(event, ability)
		GUARD:
			_guard.used(event, ability)
		WHIRL:
			_whirl.used(event, ability)
		CLEAVE:
			_cleave(event, ability)


func _cleave(event: SimEvent, ability: AbilityDef) -> void:
	var user: CharacterSprite = _world.character(event.source_id)
	if user == null or ability.effects.is_empty():
		return
	var cut: Act = begin(&"cleave", event, CUT_LIFE)
	cut.reach = maxf(ability.effects[0].radius, 0.5) * World.TILE
	_place_cut(cut, cut.facing)
	var scorch: Act = begin(&"scorch", event, SCORCH_LIFE)
	scorch.reach = cut.reach * SCORCH_HALF
	scorch.at = Vector2(cut.from.x + cut.facing * cut.reach * SCORCH_AHEAD, _floor())
	var patch: AbilityEffect = _patch_of(ability)
	if patch != null:
		var wait: int = Combatant.seconds_to_ticks(patch.delay)
		var every: int = Combatant.seconds_to_ticks(patch.every)
		scorch.end_tick = event.tick + wait + (maxi(patch.repeats, 1) - 1) * every


func _landed(event: SimEvent, effect: AbilityEffect) -> void:
	if event.ability_id != CLEAVE:
		if not foes_stand(event.source_id):
			return
		match event.ability_id:
			SKYFALL:
				_skyfall.landed(event, effect)
			WHIRL:
				_whirl.landed(event, effect)
		return
	match augment_of(effect):
		&"backswing", &"third_cut":
			var user: CharacterSprite = _world.character(event.source_id)
			if user == null:
				return
			var back: Act = begin(&"backswing", event, BACK_LIFE)
			var toward: float = back.facing
			back.reach = maxf(event.radius, 0.5) * World.TILE * BACK_SHARE
			_place_cut(back, toward)
			back.facing = -toward
		&"scorched_floor":
			var scorch: Act = _scorch_of(event.source_id)
			if scorch == null:
				return
			var flare: Act = begin(&"flare", event, FLARE_LIFE)
			flare.at = scorch.at
			flare.reach = scorch.reach
			for i: int in FLARE_EMBERS:
				var x: float = flare.at.x + _rng.randf_range(-flare.reach, flare.reach)
				var rise := Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-40.0, -20.0))
				spark(
					Vector2(x, flare.at.y - 2.0), rise, _ember(), _rng.randf_range(0.4, 0.7), 20.0
				)


func _struck(event: SimEvent, ability_id: StringName) -> void:
	if event.kind != SimEvent.Kind.HIT:
		return
	if ability_id == GUARD:
		_guard.struck(event)
	if ability_id != CLEAVE:
		return
	var struck: CharacterSprite = _world.character(event.target_id)
	var user: CharacterSprite = _world.character(event.source_id)
	if struck == null:
		return
	var away: float = 0.0
	if user != null and user.position.x != struck.position.x:
		away = signf(struck.position.x - user.position.x)
	var height: float = SpriteBounds.height_on(struck, CombatEffects.IMPACT_HEIGHT)
	var impact: Vector2 = struck.position - Vector2(0.0, roundf(height))
	if _struck_colours.is_empty():
		_struck_colours.assign([Color.WHITE, tone().hot, tone().colour, tone().colour])
	var colours: Array[Color] = _struck_colours
	for i: int in STRUCK_SPARKS:
		var angle: float = -PI * _rng.randf_range(0.08, 0.92)
		var speed: float = _rng.randf_range(60.0, 210.0)
		var velocity := Vector2(cos(angle) * speed + away * 40.0, sin(angle) * speed)
		var life: float = _rng.randf_range(0.4, 1.1)
		spark(
			impact, velocity, colours[i % colours.size()], life, CombatEffects.SPARK_GRAVITY, 0.45
		)


func _tick(act: Act, delta: float) -> void:
	if act.look == &"coals":
		_shed_coals(act, delta)
		return
	if _skyfall.tick(act, delta) or _guard.tick(act, delta) or _whirl.tick(act, delta):
		return
	if act.look != &"cleave" and act.look != &"backswing":
		return
	var share: float = act.age / act.life
	if share >= 1.0 or _rng.randf() >= delta * EMBERS:
		return
	var along: float = _rng.randf_range(share, 1.0)
	var degrees: float = lerpf(CUT_FROM, CUT_TO, along) * act.facing
	var at: Vector2 = act.at + _towards(degrees) * (act.reach - 1.0)
	if at.y >= act.from.y:
		return
	var drift := Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-28.0, -12.0))
	spark(at, drift, _ember(), _rng.randf_range(0.5, 0.9), -8.0)


func _draw_act(act: Act) -> void:
	match act.look:
		&"wave", &"wave_tall", &"wave_hot":
			draw_wave(act)
			return
	if _skyfall.draw(act) or _guard.draw(act) or _whirl.draw(act):
		return
	match act.look:
		&"cleave", &"backswing":
			var outer: float = act.reach
			var inner: float = maxf(outer - CUT_BAND, 1.0)
			_cut_share = clampf(act.age / act.life, 0.0, 1.0)
			_cut_floor = roundi(act.from.y)
			var sweep: float = act.facing
			px_crescent(act.at, inner, outer, CUT_FROM * sweep, CUT_TO * sweep, _cut_paint)
		&"scorch":
			_draw_scorch(act)
		&"flare":
			var left: int = roundi(act.at.x - act.reach)
			var width: int = roundi(act.reach * 2.0)
			px_rect(Rect2i(left, roundi(act.at.y) - 1, width, 2), tone().hot)


## The colour of a cut's pixel [param along] its sweep (0 its tail, 1 its leading edge) and
## [param across] its band (0 inside, 1 outside), at [param place], for the cut being drawn
## ([member _cut_share] of its life gone, over the floor at row [member _cut_floor]): white at its
## fresh lead, cooling to hot, the class colour and its dim as it ages, thin at the tail and
## eaten from it; none on the floor.
func _cut_colour(along: float, across: float, place: Vector2i) -> Color:
	var share: float = _cut_share
	if along < share or across < (1.0 - along) * 0.8 or place.y >= _cut_floor:
		return NONE
	var heat: float = along - share * 1.3
	if heat > 0.82 and across > 0.4:
		return Color.WHITE
	if heat > 0.62:
		return tone().hot
	if heat > 0.3:
		return tone().colour
	return tone().dim


## Puts [param act] (a cut) ahead of its user by [param toward]: its centre ahead and above the
## floor by shares of its reach.
func _place_cut(act: Act, toward: float) -> void:
	act.from = Vector2(act.from.x, _floor())
	act.at = (
		Vector2(act.from.x + toward * act.reach * CUT_AHEAD, act.from.y - act.reach * CUT_ABOVE)
		. round()
	)


## Draws a scorch: a dim two-pixel line on the floor, its pixels blinking out one by one as it
## goes. One that lasts as long as a patch stays whole until then.
func _draw_scorch(act: Act) -> void:
	var share: float = act.age / act.life if act.end_tick < 0 else 0.0
	var colour: Color = tone().dim
	var going: float = clampf((share - SCORCH_GOING) / (1.0 - SCORCH_GOING), 0.0, 1.0)
	var y: int = roundi(act.at.y)
	var left: int = roundi(act.at.x - act.reach)
	var right: int = roundi(act.at.x + act.reach)
	for x: int in range(left, right):
		if _blink(act.salt, x, y - 1) >= going:
			px(Vector2(x, y - 1), colour)
		if _blink(act.salt, x, y) >= going:
			px(Vector2(x, y), colour)


## A steady share in [0, 1) for pixel ([param x], [param y]) of an act of [param salt]: the order
## its pixels blink out in.
static func _blink(salt: int, x: int, y: int) -> float:
	return float(hash(Vector3i(salt, x, y)) & 0xffff) / 65536.0


## The unit step toward [param degrees] (0 straight up, growing clockwise).
static func _towards(degrees: float) -> Vector2:
	var radians: float = deg_to_rad(degrees)
	return Vector2(sin(radians), -cos(radians))


func _ember() -> Color:
	return tone().hot if _rng.randf() < 0.5 else tone().colour


## The newest scorch of fighter [param id] that lasts as long as a patch, or null.
func _scorch_of(id: int) -> Act:
	var found: Act = null
	for act: Act in _acts:
		if act.look == &"scorch" and act.source == id and act.end_tick >= 0:
			found = act
	return found


## The effect of Scorched Floor among [param ability]'s, as its user holds it, or null.
func _patch_of(ability: AbilityDef) -> AbilityEffect:
	for effect: AbilityEffect in ability.effects:
		if effect.repeats > 1 and effect.comes_later():
			return effect
	return null


## Embers drifting up from the Knight's body: [param act] is a mending's.
func _shed_coals(act: Act, delta: float) -> void:
	var user: CharacterSprite = _world.character(act.source)
	if user == null or _rng.randf() >= delta * COALS_EMBERS:
		return
	var rise: float = _rng.randf_range(COALS_UP.x, COALS_UP.y)
	var at: Vector2 = user.position + Vector2(_rng.randf_range(-COALS_SIDE, COALS_SIDE), -rise)
	var drift := Vector2(_rng.randf_range(-4.0, 4.0), _rng.randf_range(-28.0, -14.0))
	spark(at, drift, _ember(), _rng.randf_range(0.6, 0.9), -8.0)


## The Knight's blows as the world tells of them: a spin's or the heavy blow's of Whirl of Coals.
func _on_sim_event(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.HIT and _world.may_animate(event):
		_whirl.hit(event)

class_name KnightCleave
extends AbilityLook
## Cinder Cleave's look, drawn by the [KnightDrawer], which hands it Cinder Cleave's events and
## acts.
##
## At the use a wide crescent is cut in front of the Knight, from behind its head down to the
## floor ahead, as far round as the ability's radius as the Knight holds it. It hangs for
## [constant CUT_LIFE], white-hot at its leading edge, cooling to the class colour and then its
## dim and thinning from the tail, embers lifting off it; sparks fly from whoever it struck, and
## the floor under it is scorched for [constant SCORCH_LIFE], or with Scorched Floor for as long
## as the patch lasts. Backswing and Third Cut each land as a crescent swept the other way,
## [constant BACK_SHARE] of the size; each landing of Scorched Floor flares the scorch hot with a
## few embers. Its later landings are drawn as they are told, reached or not.

const ID: StringName = &"cinder_cleave"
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

var _drawer: KnightDrawer
## The colours of the sparks from a fighter struck, made once a tone, and the tone they are of.
var _struck_colours: Array[Color] = []
var _struck_tone: DeepglowTone
## The cut being drawn: the share of its life gone and the floor's pixel row, read by the one
## colour callable [member _cut_paint].
var _cut_share: float = 0.0
var _cut_floor: int = 0
var _cut_paint: Callable


func _init(drawer: KnightDrawer) -> void:
	_drawer = drawer
	_cut_paint = _cut_colour


## Cinder Cleave is used, as [param ability] (its user's, augments and all): the cut and the
## scorch under it.
func used(event: SimEvent, ability: AbilityDef) -> void:
	var user: CharacterSprite = _drawer._world.character(event.source_id)
	if user == null or ability.effects.is_empty():
		return
	var cut: ClassDrawer.Act = _drawer.begin(&"cleave", event, CUT_LIFE)
	cut.reach = maxf(ability.effects[0].radius, 0.5) * World.TILE
	_place_cut(cut, cut.facing)
	var scorch: ClassDrawer.Act = _drawer.begin(&"scorch", event, SCORCH_LIFE)
	scorch.reach = cut.reach * SCORCH_HALF
	scorch.at = Vector2(cut.from.x + cut.facing * cut.reach * SCORCH_AHEAD, _drawer._floor())
	var patch: AbilityEffect = _patch_of(ability)
	if patch != null:
		var wait: int = Combatant.seconds_to_ticks(patch.delay)
		var every: int = Combatant.seconds_to_ticks(patch.every)
		scorch.end_tick = event.tick + wait + (maxi(patch.repeats, 1) - 1) * every


## A later landing of Cinder Cleave's: a cut swept back, or the scorch flaring.
func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	match augment:
		&"backswing", &"third_cut":
			var user: CharacterSprite = _drawer._world.character(event.source_id)
			if user == null:
				return
			var back: ClassDrawer.Act = _drawer.begin(&"backswing", event, BACK_LIFE)
			var toward: float = back.facing
			back.reach = maxf(event.radius, 0.5) * World.TILE * BACK_SHARE
			_place_cut(back, toward)
			back.facing = -toward
		&"scorched_floor":
			var scorch: ClassDrawer.Act = _scorch_of(event.source_id)
			if scorch == null:
				return
			var flare: ClassDrawer.Act = _drawer.begin(&"flare", event, FLARE_LIFE)
			flare.at = scorch.at
			flare.reach = scorch.reach
			for i: int in FLARE_EMBERS:
				var x: float = flare.at.x + _drawer._rng.randf_range(-flare.reach, flare.reach)
				var rise := Vector2(
					_drawer._rng.randf_range(-6.0, 6.0), _drawer._rng.randf_range(-40.0, -20.0)
				)
				_drawer.spark(
					Vector2(x, flare.at.y - 2.0),
					rise,
					_cinder(),
					_drawer._rng.randf_range(0.4, 0.7),
					20.0
				)


## A blow of Cinder Cleave's landed ([param event], a HIT): sparks fly from whoever it struck.
func struck(event: SimEvent) -> void:
	var hit: CharacterSprite = _drawer._world.character(event.target_id)
	var user: CharacterSprite = _drawer._world.character(event.source_id)
	if hit == null:
		return
	var away: float = 0.0
	if user != null and user.position.x != hit.position.x:
		away = signf(hit.position.x - user.position.x)
	var impact: Vector2 = _drawer.impact_of(hit, event.target_id)
	if _struck_tone != tone():
		_struck_tone = tone()
		_struck_colours.assign(
			[Color.WHITE, _struck_tone.hot, _struck_tone.colour, _struck_tone.colour]
		)
	var colours: Array[Color] = _struck_colours
	for i: int in STRUCK_SPARKS:
		var angle: float = -PI * _drawer._rng.randf_range(0.08, 0.92)
		var speed: float = _drawer._rng.randf_range(60.0, 210.0)
		var velocity := Vector2(cos(angle) * speed + away * 40.0, sin(angle) * speed)
		var life: float = _drawer._rng.randf_range(0.4, 1.1)
		_drawer.spark(
			impact, velocity, colours[i % colours.size()], life, CombatEffects.SPARK_GRAVITY, 0.45
		)


## The embers a cut sheds as it ages by [param delta].
func tick(act: ClassDrawer.Act, delta: float) -> void:
	if act.look != &"cleave" and act.look != &"backswing":
		return
	var share: float = act.age / act.life
	if share >= 1.0 or _drawer._rng.randf() >= delta * EMBERS:
		return
	var along: float = _drawer._rng.randf_range(share, 1.0)
	var degrees: float = lerpf(CUT_FROM, CUT_TO, along) * act.facing
	var at: Vector2 = act.at + KnightDrawer._towards(degrees) * (act.reach - 1.0)
	if at.y >= act.from.y:
		return
	var drift := Vector2(
		_drawer._rng.randf_range(-6.0, 6.0), _drawer._rng.randf_range(-28.0, -12.0)
	)
	_drawer.spark(at, drift, _cinder(), _drawer._rng.randf_range(0.5, 0.9), -8.0)


## An ember's colour: the hot or the colour, at even odds.
func _cinder() -> Color:
	return tone().hot if _drawer._rng.randf() < 0.5 else tone().colour


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"cleave", &"backswing":
			var outer: float = act.reach
			var inner: float = maxf(outer - CUT_BAND, 1.0)
			_cut_share = clampf(act.age / act.life, 0.0, 1.0)
			_cut_floor = roundi(act.from.y)
			var sweep: float = act.facing
			_drawer.px_crescent(act.at, inner, outer, CUT_FROM * sweep, CUT_TO * sweep, _cut_paint)
		&"scorch":
			_draw_scorch(act)
		&"flare":
			var left: int = roundi(act.at.x - act.reach)
			var width: int = roundi(act.reach * 2.0)
			_drawer.px_rect(Rect2i(left, roundi(act.at.y) - 1, width, 2), tone().hot)


## The colour of a cut's pixel [param along] its sweep (0 its tail, 1 its leading edge) and
## [param across] its band (0 inside, 1 outside), at [param place], for the cut being drawn
## ([member _cut_share] of its life gone, over the floor at row [member _cut_floor]): white at its
## fresh lead, cooling to hot, the class colour and its dim as it ages, thin at the tail and
## eaten from it; none on the floor.
func _cut_colour(along: float, across: float, place: Vector2i) -> Color:
	var share: float = _cut_share
	if along < share or across < (1.0 - along) * 0.8 or place.y >= _cut_floor:
		return ClassDrawer.NONE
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
func _place_cut(act: ClassDrawer.Act, toward: float) -> void:
	act.from = Vector2(act.from.x, _drawer._floor())
	act.at = (
		Vector2(act.from.x + toward * act.reach * CUT_AHEAD, act.from.y - act.reach * CUT_ABOVE)
		. round()
	)


## Draws a scorch: a dim two-pixel line on the floor, its pixels blinking out one by one as it
## goes. One that lasts as long as a patch stays whole until then.
func _draw_scorch(act: ClassDrawer.Act) -> void:
	var share: float = act.age / act.life if act.end_tick < 0 else 0.0
	var colour: Color = tone().dim
	var going: float = clampf((share - SCORCH_GOING) / (1.0 - SCORCH_GOING), 0.0, 1.0)
	var y: int = roundi(act.at.y)
	var left: int = roundi(act.at.x - act.reach)
	var right: int = roundi(act.at.x + act.reach)
	for x: int in range(left, right):
		if KnightDrawer._blink(act.salt, x, y - 1) >= going:
			_drawer.px(Vector2(x, y - 1), colour)
		if KnightDrawer._blink(act.salt, x, y) >= going:
			_drawer.px(Vector2(x, y), colour)


## The newest scorch of fighter [param id] that lasts as long as a patch, or null.
func _scorch_of(id: int) -> ClassDrawer.Act:
	var found: ClassDrawer.Act = null
	for act: ClassDrawer.Act in _drawer._acts:
		if act.look == &"scorch" and act.source == id and act.end_tick >= 0:
			found = act
	return found


## The effect of Scorched Floor among [param ability]'s, as its user holds it, or null.
func _patch_of(ability: AbilityDef) -> AbilityEffect:
	for effect: AbilityEffect in ability.effects:
		if effect.repeats > 1 and effect.comes_later():
			return effect
	return null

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


func _init(drawer: KnightDrawer) -> void:
	_drawer = drawer


## The blade winds back along the start of the same arc it cuts on release.
func started(event: SimEvent, ability: AbilityDef) -> void:
	if _drawer.standing(event.source_id):
		var wind: ClassDrawer.Act = _drawer.begin(&"raise", event, ability.windup)
		wind.reach = ability.effects[0].radius * World.TILE
		_place_cut(wind, wind.facing)


## Cinder Cleave is used, as [param ability] (its user's, augments and all): the cut and the
## scorch under it.
func used(event: SimEvent, ability: AbilityDef) -> void:
	var user: CharacterSprite = _drawer._world.character(event.source_id)
	if user == null or ability.effects.is_empty():
		return
	var cut: KnightDrawer.Look = _drawer.begin_look(&"cleave", event, CUT_LIFE)
	cut.searing = DrawerEffects.added_by(ability, &"searing_edge") != null
	cut.reach = maxf(ability.effects[0].radius, 0.5) * World.TILE
	_place_cut(cut, cut.facing)
	var scorch: ClassDrawer.Act = _drawer.begin(&"scorch", event, SCORCH_LIFE)
	scorch.reach = cut.reach * SCORCH_HALF
	scorch.at = Vector2(cut.from.x + cut.facing * cut.reach * SCORCH_AHEAD, _drawer._floor())
	var patch: AbilityEffect = _patch_of(ability)
	if patch != null:
		var target: CharacterSprite = _drawer.world().character(event.target_id)
		if target != null:
			scorch.at.x = roundf(target.position.x)
		scorch.reach = patch.radius * World.TILE
		scorch.end_tick = DrawerEffects.last_landing(patch, event.tick)


## A later landing of Cinder Cleave's: a cut swept back, or the scorch flaring.
func landed(event: SimEvent, _effect: AbilityEffect, augment: StringName) -> void:
	match augment:
		&"backswing", &"third_cut":
			var user: CharacterSprite = _drawer._world.character(event.source_id)
			if user == null:
				return
			var back: KnightDrawer.Look = _drawer.begin_look(&"backswing", event, BACK_LIFE)
			back.finisher = augment == &"third_cut"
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


## Searing Edge lights the full blade and carries its fire to every new recipient.
func status(event: SimEvent) -> void:
	var cut: KnightDrawer.Look = _drawer.find(&"cleave", event.source_id) as KnightDrawer.Look
	if cut != null and not cut.burning.has(event.target_id):
		cut.burning.append(event.target_id)


func draw(act: ClassDrawer.Act) -> void:
	match act.look:
		&"raise":
			var t: float = DrawerMath.ease_out(act.age / act.life)
			var edge: Vector2 = KnightDrawer._towards((25 - 60 * t) * act.facing)
			var tip: Vector2 = act.at + edge * act.reach
			var hilt: Vector2 = act.from + Vector2(-6 * t * act.facing, -20)
			_drawer.px_line(hilt, tip, tone().dim)
			_drawer.px_line(hilt.lerp(tip, 1.0 - t), tip, tone().colour)
			_drawer.px_line(tip - Vector2(2, 0), tip + Vector2(2, 0), tone().hot)
		&"cleave", &"backswing":
			_draw_crescent(act)
			var cut: KnightDrawer.Look = act as KnightDrawer.Look
			if cut != null:
				_draw_edge(cut)
				_drawer.draw_contacts(cut)
		&"scorch":
			_draw_scorch(act)
		&"flare":
			var left: int = roundi(act.at.x - act.reach)
			var width: int = roundi(act.reach * 2.0)
			var t: float = act.age / act.life
			_drawer.px_rect(Rect2i(left, roundi(act.at.y) - 1, width, 2), tone().hot)
			for x: int in range(left + 3, left + width, 7):
				var at := Vector2(x, act.at.y - 2)
				var height: float = sin(t * PI) * (5 + posmod(x, 6))
				_drawer.px_line(at, at + Vector2(3 * act.facing, -height), tone().colour)
				_drawer.px_line(at, at + Vector2(1, -height * 0.6), tone().hot)


## A wide cleave and a backswing can overlap. Read the stored shape once
## and skip its cooled tail without invoking a callable for each pixel.
func _draw_crescent(act: ClassDrawer.Act) -> void:
	var inner: float = maxf(act.reach - CUT_BAND, 1.0)
	var shape: Array = _drawer._crescent(
		inner, act.reach, CUT_FROM * act.facing, CUT_TO * act.facing
	)
	var offsets: PackedVector2Array = shape[0]
	var shares: PackedVector2Array = shape[1]
	var start: float = clampf(act.age / act.life, 0.0, 1.0)
	var floor_y: int = roundi(act.from.y)
	var x: int = roundi(act.at.x)
	var y: int = roundi(act.at.y)
	var ink: DeepglowTone = tone()
	for i: int in offsets.size():
		var share: Vector2 = shares[i]
		if share.x < start or share.y < (1.0 - share.x) * 0.8:
			continue
		var row: int = y + int(offsets[i].y)
		if row >= floor_y:
			continue
		var heat: float = share.x - start * 1.3
		var edge: Color = ink.dim
		if heat > 0.82 and share.y > 0.4:
			edge = Color.WHITE
		elif heat > 0.62:
			edge = ink.hot
		elif heat > 0.3:
			edge = ink.colour
		_drawer._put(x + int(offsets[i].x), row, edge)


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


## The last stroke drives a second edge down through the backswing. The heated
## edge on a searing swing sheds tongues of fire as the blade cools.
func _draw_edge(cut: KnightDrawer.Look) -> void:
	var t: float = cut.age / cut.life
	if cut.finisher:
		var top := cut.at + Vector2(-cut.facing * 9, -cut.reach)
		var toe := Vector2(cut.at.x, cut.from.y - 1)
		_drawer.px_line(top.lerp(toe, t), toe, tone().hot if t < 0.45 else tone().colour)
		_drawer.px_line(top.lerp(toe, t) + Vector2.LEFT, toe + Vector2.LEFT, tone().dim)
		return
	var start: float = maxf(0.12, t)
	var point: Vector2 = cut.at + KnightDrawer._towards(CUT_TO * cut.facing) * (cut.reach - 4)
	for i: int in range(1, 11):
		var share: float = 1.0 - i * 0.08
		if share < start:
			break
		var degrees: float = lerpf(CUT_FROM, CUT_TO, share)
		var radial: Vector2 = KnightDrawer._towards(degrees * cut.facing)
		var next: Vector2 = cut.at + radial * (cut.reach - 5)
		if cut.searing and i % 2 == 1:
			var root: Vector2 = cut.at + radial * cut.reach
			var tip := root + Vector2(-6 * cut.facing, -9) * (1.0 - t)
			_drawer.px_line(root, tip, tone().colour)
			_drawer.px_line(root + Vector2.UP, root.lerp(tip, 0.6), tone().hot)
		_drawer.px_line(point, next, tone().colour if cut.searing else tone().dim)
		point = next

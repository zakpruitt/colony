class_name MageDrawer
extends ClassDrawer
## The looks of the Mage's abilities: starlight, thin lines, four-pointed stars and rings. Each
## ability's look is a [MageLook] of its own ([MageLance], [MageComet], [MageDarts], [MageRift]),
## which this hands the ability's events and acts to; here is what the four share: where the orb
## at the staff's tip and a fighter's middle are, and lines, rings and stars painted as runs of
## pixels rather than a call a pixel.
##
## A later landing is drawn only if it reached someone, and that is read from the events of its
## tick alone, never from the simulation now (whose fight may be over by the time they are
## heard). A battle lands what comes later before any fighter acts in a tick, and tells each
## landing's EFFECT_LANDED just before what it does; so a landing reached the fighters a blow,
## heal, absorbed blow or status (its own ability's) from its user names after it, before
## anything else begins: another landing, a use, a wind-up, a shot. A Mage's shot lands after
## the tick's landings, so its blow follows them too; it is known from the PROJECTILE_LAUNCHED
## that told of it, and it is the last blow on its target in the tick, or the only one unless
## that target died (a landing that killed it, the shot then missing, still counts).
## This listens to the world's events before [ClassDrawers] does (it connects in [method setup],
## which the world calls first), so a landing's EFFECT_LANDED closes the landing before it and
## [method _landed] then opens it.
## A landing waits until the sync's events are all heard ([method advance]) or the fight ends
## ([method fight_over]), whichever is first. A fight's end ends what waits on it, but what is
## under way plays out (a beam, a comet in the air, a dart in the air, a cross).

## A fighter's height while it has no picture, as [method SpriteBounds.canvas_height] has it.
const NO_PICTURE: float = 24.0
## Where the orb at the staff's tip is, from the feet, toward the Mage's facing.
const ORB: Vector2 = Vector2(5, -29)
## The events that begin something other than the landing before them.
const OTHER_THINGS: Array[SimEvent.Kind] = [
	SimEvent.Kind.EFFECT_LANDED,
	SimEvent.Kind.EFFECT_LAID,
	SimEvent.Kind.ABILITY_STARTED,
	SimEvent.Kind.ABILITY_USED,
	SimEvent.Kind.ATTACK_STARTED,
	SimEvent.Kind.PROJECTILE_LAUNCHED,
]
## Pixels a unit ring is worked out for, at most, round its edge.
const RING_POINTS: int = 96

## Each ability's look, by its id.
var _looks: Dictionary[StringName, MageLook] = {}
## The augment (or, for one of its own, the ability) of each of the four abilities' effects.
var _later: Dictionary[AbilityEffect, StringName] = {}
## Each fighter's picture height, read once a fight.
var _heights: Dictionary[int, float] = {}
## What each act's look worked out once as it began, by act.
var _shapes: Dictionary[Act, RefCounted] = {}
## The acts whose shapes are let go, gathered in a list kept for it.
var _gone: Array[Act] = []
## The later landings heard in this sync, waiting to be drawn, the first [member _waiting] of
## each list (kept, not cleared, from sync to sync): each event and its effect.
var _landings: Array[SimEvent] = []
var _landing_effects: Array[AbilityEffect] = []
## The fighters the waiting landings named, the first [member _reach_count], as told: each one's
## id, the index of the landing, and 1 if it was a blow on the user's shot's target as it lands.
var _reach_ids := PackedInt32Array()
var _reach_of := PackedInt32Array()
var _reach_due := PackedByteArray()
var _reach_count: int = 0
## The fighters the landings reached, once the shots are told from them: each id, the landings'
## in order ([method reached]).
var _reached := PackedInt32Array()
## The fighters that died in this sync, and the tick each did.
var _died: Dictionary[int, int] = {}
var _waiting: int = 0
## The waiting landing whose events are being told now, or -1 once something else has begun.
var _open: int = -1
## Per Mage: its shot falling due, as Vector2i(target id, the tick it lands on).
var _due: Dictionary[int, Vector2i] = {}
## A unit circle's points, worked out once.
var _unit := PackedVector2Array()


func _init() -> void:
	_looks[MageLance.ID] = MageLance.new(self)
	_looks[MageComet.ID] = MageComet.new(self)
	_looks[MageDarts.ID] = MageDarts.new(self)
	_looks[MageRift.ID] = MageRift.new(self)
	for i: int in RING_POINTS:
		var angle: float = TAU * i / RING_POINTS
		_unit.append(Vector2(cos(angle), sin(angle)))


func setup(stage: World) -> void:
	super(stage)
	if not stage.sim_event.is_connected(_on_sim_event):
		stage.sim_event.connect(_on_sim_event)


func class_id() -> StringName:
	return &"mage"


func abilities() -> Array[StringName]:
	return [MageLance.ID, MageComet.ID, MageDarts.ID, MageRift.ID]


## Draws the landings this sync heard that reached someone, then ages everything.
func advance(delta: float, catching_up: bool) -> void:
	if catching_up:
		_drop_landings()
	else:
		_settle()
	super(delta, catching_up)
	_let_go()


## Draws the landings heard before it (the one that ended the fight among them), lets what is
## under way play out, and ends what waits on the fight.
func fight_over() -> void:
	_settle()
	for act: Act in _acts:
		_looks[act.ability_id].ending(act)
	super()
	_let_go()
	_heights.clear()
	_due.clear()


func clear() -> void:
	_drop_landings()
	super()
	_shapes.clear()
	_heights.clear()
	_due.clear()


func _started(event: SimEvent, ability: AbilityDef) -> void:
	if _world.character(event.source_id) == null:
		return
	_looks[event.ability_id].started(event, ability)


func _used(event: SimEvent, ability: AbilityDef) -> void:
	if _world.character(event.source_id) == null:
		return
	_looks[event.ability_id].used(event, ability)


func _landed(event: SimEvent, effect: AbilityEffect) -> void:
	if _world.character(event.source_id) == null:
		return
	if _waiting == _landings.size():
		_landings.append(event)
		_landing_effects.append(effect)
	else:
		_landings[_waiting] = event
		_landing_effects[_waiting] = effect
	_open = _waiting
	_waiting += 1


func _struck(event: SimEvent, ability_id: StringName) -> void:
	_looks[ability_id].struck(event)


func _tick(act: Act, delta: float) -> void:
	_looks[act.ability_id].tick(act, delta)


func _draw_act(act: Act) -> void:
	_looks[act.ability_id].draw(act)


# --- For the looks ------------------------------------------------------------


## The world the drawer stands in.
func world() -> World:
	return _world


## The drawer's own randomness, for shapes worked out once.
func rng() -> RandomNumberGenerator:
	return _rng


## The pixel row of the fight's floor.
func floor_row() -> float:
	return _floor()


## The newest act of [param look] begun by fighter [param source], or null.
func find(look: StringName, source: int) -> Act:
	var found: Act = null
	for act: Act in _acts:
		if act.look == look and act.source == source:
			found = act
	return found


## Keeps [param shape] as what [param act]'s look worked out for it, until the act ends.
func keep(act: Act, shape: RefCounted) -> void:
	_shapes[act] = shape


## What [param act]'s look worked out for it as it began, or null.
func shape_of(act: Act) -> RefCounted:
	return _shapes.get(act, null)


## The id of the [param index]th fighter the landing being handed in reached ([method
## MageLook.landed] gives where its fighters begin and how many there are).
func reached(index: int) -> int:
	return _reached[index]


## The height of fighter [param id]'s picture, read once a fight; 0 when it is not shown.
func height_of(id: int) -> float:
	if _heights.has(id):
		return _heights[id]
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return 0.0
	var height: float = NO_PICTURE
	for part: Sprite2D in SpriteBounds.parts_of(sprite):
		if part.texture != null:
			height = float(part.texture.get_height())
			break
	_heights[id] = height
	return height


## Where a blow strikes fighter [param id]: its middle, over its feet, a floating monster's whole
## hover higher; the floor at x 0 when it is not shown.
func middle_of(id: int) -> Vector2:
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return Vector2(0.0, _floor())
	var up: float = height_of(id) * CombatEffects.IMPACT_HEIGHT + SpriteBounds.hover(sprite)
	return sprite.position - Vector2(0.0, roundf(up))


## True if fighter [param id] is shown and standing.
func standing(id: int) -> bool:
	var sprite: CharacterSprite = _world.character(id)
	return sprite != null and not sprite.is_dead()


## The orb at the staff's tip of a Mage standing at [param feet], facing [param facing].
static func orb(feet: Vector2, facing: float) -> Vector2:
	return feet + Vector2(ORB.x * facing, ORB.y)


## A line of whole pixels from [param from] to [param to] in [param colour], painted as runs
## along its longer way. With [param on] above 0 it is dashed: [param on] pixels lit, then
## [param off] dark, the pattern moved on by [param phase] pixels.
func line(
	from: Vector2, to: Vector2, colour: Color, on: int = 0, off: int = 0, phase: int = 0
) -> void:
	var x0: int = roundi(from.x)
	var y0: int = roundi(from.y)
	var x1: int = roundi(to.x)
	var y1: int = roundi(to.y)
	var wide: int = absi(x1 - x0)
	var tall: int = absi(y1 - y0)
	var steps: int = maxi(wide, tall)
	if steps == 0:
		_put(x0, y0, colour)
		return
	var across: bool = wide >= tall
	var main: Vector2i = Vector2i(x0, x1) if across else Vector2i(y0, y1)
	var minor: Vector2i = Vector2i(y0, y1) if across else Vector2i(x0, x1)
	var step: int = signi(main.y - main.x)
	var lanes: int = absi(minor.y - minor.x)
	var lane_step: int = signi(minor.y - minor.x)
	for j: int in lanes + 1:
		# Steps a to b sit on lane j: those whose share of the minor way rounds to it.
		var a: int = 0 if j == 0 else ceili((j - 0.5) * steps / float(lanes))
		var b: int = steps if j == lanes else ceili((j + 0.5) * steps / float(lanes)) - 1
		var lane: int = minor.x + lane_step * j
		if on <= 0:
			_run(across, lane, main.x + step * a, main.x + step * b, colour)
			continue
		var period: int = on + off
		var k: int = a
		while k <= b:
			var into: int = posmod(k + phase, period)
			if into >= on:
				k += period - into
				continue
			var end: int = mini(b, k + on - into - 1)
			_run(across, lane, main.x + step * k, main.x + step * end, colour)
			k = end + 1


## A ring about [param centre], [param radius] across and down, in [param colour], from a unit
## circle's points worked out once, painted as runs along its rows. With
## [param on] above 0 it is dashed: of every [param on] + [param off] points, [param on] lit,
## the pattern turned by [param turn] radians.
func ring(
	centre: Vector2, radius: Vector2, colour: Color, on: int = 0, off: int = 0, turn: float = 0.0
) -> void:
	var count: int = _unit.size()
	if count == 0 or radius.x < 0.5:
		return
	var step: int = maxi(1, count / maxi(8, ceili((radius.x + radius.y) * 4.0)))
	var period: int = on + off
	var shift: int = roundi(turn / TAU * count / step)
	var have: bool = false
	var row: int = 0
	var first: int = 0
	var last: int = 0
	var i: int = 0
	var n: int = 0
	while i < count:
		var lit: bool = on <= 0 or posmod(n + shift, period) < on
		var point: Vector2 = _unit[i]
		i += step
		n += 1
		if not lit:
			if have:
				_run(true, row, first, last, colour)
				have = false
			continue
		var x: int = roundi(centre.x + point.x * radius.x)
		var y: int = roundi(centre.y + point.y * radius.y)
		if have and y == row and (x == last + 1 or x == last or x == last - 1):
			last = x
			continue
		if have:
			_run(true, row, first, last, colour)
		have = true
		row = y
		first = x
		last = x
	if have:
		_run(true, row, first, last, colour)


## A small star at [param at]: a white middle and arms of [param arm] pixels in [param colour]
## (0 for the middle alone).
func star(at: Vector2, arm: int, colour: Color) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	if arm > 0:
		px_rect(Rect2i(x - arm, y, arm * 2 + 1, 1), colour)
		px_rect(Rect2i(x, y - arm, 1, arm * 2 + 1), colour)
	_put(x, y, Color.WHITE)


## A four-pointed flash at [param at]: white arms [param long] pixels out level and upright (the
## lower one stopping above the floor), arms of [param colour] [param short] out on the slants,
## [param thick] rows wide (1 or 3).
func flash(at: Vector2, long: float, short: float, colour: Color, thick: int = 1) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	var arm: int = roundi(long)
	if arm <= 0:
		return
	var low: int = mini(y + arm, roundi(_floor()) - 1)
	var half: int = 1 if thick >= 3 else 0
	px_rect(Rect2i(x - arm, y - half, arm * 2 + 1, half * 2 + 1), Color.WHITE)
	px_rect(Rect2i(x - half, y - arm, half * 2 + 1, maxi(low - (y - arm) + 1, 1)), Color.WHITE)
	var slant: int = roundi(short)
	for i: int in range(1, slant + 1):
		_put(x - i, y - i, colour)
		_put(x + i, y - i, colour)
		if y + i < low:
			_put(x - i, y + i, colour)
			_put(x + i, y + i, colour)


# --- Inside -------------------------------------------------------------------


## One run of a line: across (a row, [param lane] its y) or upright (a column), from
## [param first] to [param last] along it.
func _run(across: bool, lane: int, first: int, last: int, colour: Color) -> void:
	var low: int = mini(first, last)
	var long: int = absi(last - first) + 1
	if across:
		px_rect(Rect2i(low, lane, long, 1), colour)
	else:
		px_rect(Rect2i(lane, low, 1, long), colour)


## Notes the fighters the landing being told reached: a blow, heal, absorbed blow or status of
## its own from its user, before anything else begins. Notes each fighter's shot or strike
## falling due, which is never a landing's. A status of one of the four outside a landing, and
## its end, is its look's.
func _on_sim_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.PROJECTILE_LAUNCHED:
			if _is_mage(event.source_id):
				_due[event.source_id] = Vector2i(event.target_id, event.tick + event.amount)
		SimEvent.Kind.DIED:
			_died[event.source_id] = event.tick
		SimEvent.Kind.EFFECT_LAID:
			var by: MageLook = _looks.get(event.ability_id)
			if by != null and _world.character(event.source_id) != null:
				by.laid(event)
		SimEvent.Kind.STATUS_ENDED:
			if _looks.has(event.ability_id):
				_looks[event.ability_id].status_ended(event)
	if event.kind in OTHER_THINGS:
		_open = -1  # a landing of the four is opened again as it is handed in, after this
		return
	if _open < 0:
		if event.kind == SimEvent.Kind.STATUS_BEGAN and _looks.has(event.ability_id):
			if _world.character(event.source_id) != null and _world.may_animate(event):
				_looks[event.ability_id].status(event)
		return
	match event.kind:
		SimEvent.Kind.HIT, SimEvent.Kind.HEALED:
			_reach(event)
		SimEvent.Kind.STATUS_BEGAN:
			if event.ability_id == _landings[_open].ability_id:
				_reach(event)
		SimEvent.Kind.MISSED:
			if event.flag:
				_reach(event)


func _reach(event: SimEvent) -> void:
	var landing: SimEvent = _landings[_open]
	if landing.source_id != event.source_id or landing.tick != event.tick:
		return
	var due: Vector2i = _due.get(event.source_id, Vector2i(-1, -1))
	var shot: bool = event.kind == SimEvent.Kind.HIT or event.kind == SimEvent.Kind.MISSED
	shot = shot and due.x == event.target_id and due.y == event.tick
	if _reach_count == _reach_ids.size():
		_reach_ids.append(event.target_id)
		_reach_of.append(_open)
		_reach_due.append(1 if shot else 0)
	else:
		_reach_ids[_reach_count] = event.target_id
		_reach_of[_reach_count] = _open
		_reach_due[_reach_count] = 1 if shot else 0
	_reach_count += 1


## Hands each waiting landing that reached someone to its look, and forgets them all. Of the
## blows named on a Mage's shot's target as it lands, the last is the shot's, or the only one
## unless that target died in its tick.
func _settle() -> void:
	for i: int in _reach_count:
		if _reach_due[i] == 0:
			continue
		var source: int = _landings[_reach_of[i]].source_id
		var last: int = i
		var named: int = 0
		for k: int in range(i, _reach_count):
			if _reach_due[k] == 1 and _landings[_reach_of[k]].source_id == source:
				last = k
				named += 1
		var target: int = _reach_ids[i]
		var died: bool = _died.get(target, -1) == _landings[_reach_of[i]].tick
		if named > 1 or not died:
			_reach_due[last] = 2  # the shot's own blow
		for k: int in range(i, _reach_count):
			if _reach_due[k] == 1 and _landings[_reach_of[k]].source_id == source:
				_reach_due[k] = 0
	for i: int in _waiting:
		var first: int = _reached.size()
		for k: int in _reach_count:
			if _reach_of[k] != i or _reach_due[k] == 2:
				continue
			var id: int = _reach_ids[k]
			var seen: bool = false
			for m: int in range(first, _reached.size()):
				seen = seen or _reached[m] == id
			if not seen:
				_reached.append(id)
		var count: int = _reached.size() - first
		if count > 0:
			var landing: SimEvent = _landings[i]
			var effect: AbilityEffect = _landing_effects[i]
			var look: MageLook = _looks[landing.ability_id]
			look.landed(landing, effect, _augment_of(effect), first, count)
	_drop_landings()


## True when fighter [param id] is a hero of the Mage's class.
func _is_mage(id: int) -> bool:
	for hero: Hero in _world.simulation.party.heroes:
		if hero.id == id:
			return hero.class_id == class_id()
	return false


func _drop_landings() -> void:
	_waiting = 0
	_open = -1
	_reach_count = 0
	_reached.resize(0)
	_died.clear()


## Lets go of the shapes of acts that have ended.
func _let_go() -> void:
	if _shapes.is_empty():
		return
	_gone.clear()
	for act: Act in _shapes:
		if not _acts.has(act):
			_gone.append(act)
	for act: Act in _gone:
		_shapes.erase(act)


## The id of the augment of one of the four abilities that adds [param effect], or the
## ability's own id for one of its own.
func _augment_of(effect: AbilityEffect) -> StringName:
	if _later.is_empty():
		for ability_id: StringName in abilities():
			var ability: AbilityDef = Content.ability(ability_id)
			if ability == null:
				continue
			for own: AbilityEffect in ability.effects:
				_later[own] = ability_id
			for augment: AugmentDef in ability.augments:
				for added: AbilityEffect in augment.adds:
					_later[added] = augment.id
	return _later.get(effect, &"")

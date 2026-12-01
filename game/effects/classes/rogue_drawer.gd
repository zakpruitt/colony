class_name RogueDrawer
extends ClassDrawer
## The looks of the Rogue's abilities: straight cuts and drops, quick, close and red. Each
## ability's look is a [RogueLook] of its own ([RogueFangs], [RogueKnives], [RogueStep],
## [RogueThread]), which this hands the ability's events and acts to; here is what the four share:
## where a fighter's hand and middle are, each act's shape, drops that fall and lie on the floor a
## moment, and puffs of smoke.
##
## A later landing is drawn only if it reached someone, and that is read from the events, not
## the simulation now (whose fight may be over by the time they are heard). A battle lands what
## comes later before any fighter acts in a tick, and tells each landing's EFFECT_LANDED just
## before what it does; so a landing reached someone if a blow, heal, absorbed blow or status
## (its own ability's) from its user follows it before anything else begins: another landing, a
## use, a wind-up, a shot. A blow is not credited to the landing's ability ([AbilityCredit] credits
## blows only after an ABILITY_USED, which comes later in the tick), so a blow's ability cannot be
## matched; what cannot be told apart is the user's own blow landing just after a landing that
## reached no one, on a fighter within the landing's reach. A landing waits until the sync's
## events are all heard ([method advance]) or the fight ends ([method fight_over]), whichever is
## first. A fight's end ends what waits on it, but what is under way plays out (a knife in the
## air, a stab, a thread whipping back).

## Where the hand is held, from the feet, toward the Rogue's facing.
const HAND: Vector2 = Vector2(6, -14)
## A drop: its seconds (its fall and a moment lying on the floor), and its fall.
const DROP_LIFE: float = 1.1
const DROP_GRAVITY: float = 360.0
## What a landing's [member _reached] holds while no one is known to be reached.
const UNREACHED: int = -1
## Tiles a fighter reached by a landing may stand past its reach: it moved while the sync's ticks
## ran, and stands where it is now.
const REACH_SLACK: float = 1.0
## How an effect lands that, with no radius, reaches its whole side.
const WHOLE_SIDE: Array[AbilityEffect.Lands] = [
	AbilityEffect.Lands.ALLIES, AbilityEffect.Lands.ENEMIES
]
## The events that begin something other than the landing before them.
const OTHER_THINGS: Array[SimEvent.Kind] = [
	SimEvent.Kind.EFFECT_LANDED,
	SimEvent.Kind.EFFECT_LAID,
	SimEvent.Kind.ABILITY_STARTED,
	SimEvent.Kind.ABILITY_USED,
	SimEvent.Kind.ATTACK_STARTED,
	SimEvent.Kind.PROJECTILE_LAUNCHED,
]

## Each ability's look, by its id.
var _looks: Dictionary[StringName, RogueLook] = {}
## The augment (or, for one of its own, the ability) of each of the four abilities' effects.
var _later: Dictionary[AbilityEffect, StringName] = {}
## Each fighter's picture height, read once a fight.
var _heights: Dictionary[int, float] = {}
## What each act's look worked out once as it began, by act.
var _shapes: Dictionary[Act, RefCounted] = {}
## The acts whose shapes are let go, gathered in a list kept for it.
var _gone: Array[Act] = []
## The later landings heard in this sync, waiting to be drawn, the first [member _waiting] of
## each list (kept, not cleared, from sync to sync): each event, its effect, the first fighter
## its events say it reached ([constant UNREACHED] for none yet), and whether they tell of that
## fighter dying (1) or not (0).
var _landings: Array[SimEvent] = []
var _landing_effects: Array[AbilityEffect] = []
var _reached := PackedInt32Array()
var _felled := PackedByteArray()
var _waiting: int = 0
## The waiting landing whose events are being told now, or -1 once something else has begun.
var _open: int = -1


func _init() -> void:
	_looks[RogueFangs.ID] = RogueFangs.new(self)
	_looks[RogueKnives.ID] = RogueKnives.new(self)
	_looks[RogueStep.ID] = RogueStep.new(self)
	_looks[RogueThread.ID] = RogueThread.new(self)


func setup(stage: World) -> void:
	super(stage)
	if not stage.sim_event.is_connected(_on_sim_event):
		stage.sim_event.connect(_on_sim_event)


func class_id() -> StringName:
	return &"rogue"


func abilities() -> Array[StringName]:
	return [RogueFangs.ID, RogueKnives.ID, RogueStep.ID, RogueThread.ID]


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


func clear() -> void:
	_drop_landings()
	super()
	_shapes.clear()
	_heights.clear()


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
		_reached.append(UNREACHED)
		_felled.append(0)
	else:
		_landings[_waiting] = event
		_landing_effects[_waiting] = effect
		_reached[_waiting] = UNREACHED
		_felled[_waiting] = 0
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


## Ends [param act] now.
func end(act: Act) -> void:
	_acts.erase(act)
	_shapes.erase(act)
	_redraw()


## Keeps [param shape] as what [param act]'s look worked out for it, until the act ends.
func keep(act: Act, shape: RefCounted) -> void:
	_shapes[act] = shape


## What [param act]'s look worked out for it as it began, or null.
func shape_of(act: Act) -> RefCounted:
	return _shapes.get(act, null)


## The height of fighter [param id]'s picture, read once a fight once it has one; 0 when it is
## not shown.
func height_of(id: int) -> float:
	if _heights.has(id):
		return _heights[id]
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return 0.0
	for part: Sprite2D in SpriteBounds.parts_of(sprite):
		if part.texture != null:
			_heights[id] = float(part.texture.get_height())
			return _heights[id]
	return SpriteBounds.canvas_height(sprite)  # not kept: asked again once it has its picture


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


## The hand of a fighter standing at [param feet], facing [param facing].
static func hand(feet: Vector2, facing: float) -> Vector2:
	return feet + Vector2(HAND.x * facing, HAND.y)


## A drop from [param at] at [param velocity] (pixels a second), falling to the floor and lying
## there a moment; a third of them dim.
func drop(at: Vector2, velocity: Vector2) -> void:
	var colour: Color = tone().dim if _rng.randi() % 3 == 0 else tone().colour
	spark(at, velocity, colour, DROP_LIFE * _rng.randf_range(0.8, 1.0), DROP_GRAVITY, 0.0)


## [param count] drops sprayed from [param at] toward [param away] (1 right, -1 left), up and
## out.
func spray(at: Vector2, count: int, away: float) -> void:
	for i: int in count:
		var out: float = _rng.randf_range(20.0, 110.0) * away
		drop(at, Vector2(out, -_rng.randf_range(20.0, 90.0)))


## A puff of smoke at [param at], [param size] pixels out from its middle (0 for one pixel), in
## [param colour].
func puff(at: Vector2, size: int, colour: Color) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	if size <= 0:
		_put(x, y, colour)
		return
	px_rect(Rect2i(x - size + 1, y - size, size * 2 - 1, size * 2 + 1), colour)
	px_rect(Rect2i(x - size, y - size + 1, 1, size * 2 - 1), colour)
	px_rect(Rect2i(x + size, y - size + 1, 1, size * 2 - 1), colour)


## True on the frames that a thing blinking out at [param age] is not drawn.
static func blinked(age: float) -> bool:
	return int(age * 16.0) % 2 == 1


## True for the pixels at [param x], [param y] gone from a thing [param share] of the way through
## going out, pixel by pixel in a steady order.
static func gone_at(x: int, y: int, share: float) -> bool:
	return float(posmod(x * 7 + y * 13, 16)) / 16.0 < share


# --- Inside -------------------------------------------------------------------


## Notes the fighter the landing being told reached: a blow, heal, absorbed blow or status of
## its own from its user, before anything else begins; and whether it died. A status of one of
## the four outside a landing is its look's.
func _on_sim_event(event: SimEvent) -> void:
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
		SimEvent.Kind.DIED:
			if event.source_id == _reached[_open]:
				_felled[_open] = 1


func _reach(event: SimEvent) -> void:
	var landing: SimEvent = _landings[_open]
	if landing.source_id != event.source_id or landing.tick != event.tick:
		return
	if _reached[_open] == UNREACHED and _within(_open, event.target_id):
		_reached[_open] = event.target_id


## True if fighter [param id] stands within the reach of waiting landing [param index], as far as
## the fight now tells (a fight over tells nothing, and anyone is within); one that lands on a
## whole side reaches anywhere.
func _within(index: int, id: int) -> bool:
	var landing: SimEvent = _landings[index]
	var lands: AbilityEffect.Lands = _landing_effects[index].lands
	if landing.radius <= 0.0 and lands in WHOLE_SIDE:
		return true
	var battle: Battle = _world.simulation.expedition.battle
	var fighter: Combatant = battle.combatant(id) if battle != null else null
	if fighter == null:
		return true
	return absf(fighter.x - landing.x) <= landing.radius + REACH_SLACK


## Hands each waiting landing that reached someone to its look, and forgets them all.
func _settle() -> void:
	for i: int in _waiting:
		if _reached[i] == UNREACHED:
			continue
		var landing: SimEvent = _landings[i]
		var effect: AbilityEffect = _landing_effects[i]
		var look: RogueLook = _looks[landing.ability_id]
		look.landed(landing, effect, _augment_of(effect), _reached[i], _felled[i] == 1)
	_drop_landings()


func _drop_landings() -> void:
	_waiting = 0
	_open = -1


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

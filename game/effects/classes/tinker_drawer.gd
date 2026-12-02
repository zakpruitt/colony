class_name TinkerDrawer
extends ClassDrawer
## The looks of the Tinker's abilities: hard lines, squares, brackets, bars and ones and zeros,
## never a ring. Each ability's look is a [TinkerLook] of its own ([TinkerLob], [TinkerSentry],
## [TinkerScan], [TinkerWelder]), which this hands the ability's events and acts to; here is what
## the four share: where a fighter's hand, torch, drone and middle are, each act's shape, the
## fighters a landing reached, and showers of sparks. The shapes are painted by [TinkerPaint].
##
## A later landing is drawn only if it reached someone, and that is read from the events of its
## tick, never the simulation now (whose fight may be over by the time they are heard). A battle
## lands what comes later before any fighter acts in a tick, and tells each landing's
## EFFECT_LANDED just before what it does; so a landing reached a fighter if a blow, heal,
## absorbed blow or status (its own ability's) from its user follows it before anything else
## begins: another landing, a use, a wind-up, a shot. The Tinker's own shot lands after the
## tick's landings with nothing between, so its blow follows them too: it is known from the
## PROJECTILE_LAUNCHED that told of it, and it is the last blow on its target in the tick, or the
## only one unless that target died (a landing that killed it, the shot then missing, still
## counts). A blow on the floor or round the user is also taken only where its fighter's picture
## stands within the landing's reach. A landing waits until the sync's events are all heard
## ([method advance]) or the fight ends ([method fight_over]), whichever is first. A fight's end
## ends what waits on it, but what is under way plays out (a gadget in the air, a streak, a
## burst), and a fighter that died is drawn to where it last stood ([method middle_of]).

## A fighter's height while it has no picture, as [method SpriteBounds.canvas_height] has it.
const NO_PICTURE: float = 24.0
## Where the hand, the wrench's tip (its torch) and the drone's eye are, from the feet, toward
## the Tinker's facing: the figure's sheet has them there.
const HAND: Vector2 = Vector2(4, -11)
const TORCH: Vector2 = Vector2(5, -23)
const DRONE: Vector2 = Vector2(-11, -26)
## The blows, heals and statuses noted at first for a sync's landings; more are made room for.
const NOTED: int = 32
## What a noted blow is: one a landing gave, one that may be its user's shot, the shot's own.
const GIVEN: int = 0
const MAY_BE_SHOT: int = 1
const SHOT: int = 2
## Tiles a fighter reached by a landing may stand past its reach: its picture moves on to where
## the fight has it a little after.
const REACH_SLACK: float = 1.0
## How an effect lands that may find no one where it lands.
const MAY_MISS: Array[AbilityEffect.Lands] = [
	AbilityEffect.Lands.GROUND, AbilityEffect.Lands.ENEMIES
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
## A shower's sparks: speeds (pixels a second) out and up, the fall, what a bounce keeps, lives.
const SHOWER_OUT: Vector2 = Vector2(20, 110)
const SHOWER_UP: Vector2 = Vector2(40, 110)
const SHOWER_FALL: float = 420.0
const SHOWER_BOUNCE: float = 0.45
const SHOWER_LIFE: Vector2 = Vector2(0.3, 0.8)

## The tick the last fight ended on.
var ended_on: int = -1
## Each ability's look, by its id.
var _looks: Dictionary[StringName, TinkerLook] = {}
## The augment (or, for one of its own, the ability) of each of the four abilities' effects.
var _later: Dictionary[AbilityEffect, StringName] = {}
## Each fighter's picture height, read once a fight; where its middle last was while it stood.
var _heights: Dictionary[int, float] = {}
var _middles: Dictionary[int, Vector2] = {}
## For each fighter whose shot is on its way, its target and the tick it lands on.
var _due: Dictionary[int, Vector2i] = {}
## The tick each fighter died on, in this sync.
var _died: Dictionary[int, int] = {}
## What each act's look worked out once as it began, by act.
var _shapes: Dictionary[Act, RefCounted] = {}
## The acts whose shapes are let go, gathered in a list kept for it.
var _gone: Array[Act] = []
## The later landings heard in this sync, waiting to be drawn, the first [member _waiting] of
## each list (kept, not cleared, from sync to sync): each event and its effect.
var _landings: Array[SimEvent] = []
var _landing_effects: Array[AbilityEffect] = []
var _waiting: int = 0
## Every blow, heal or status noted for the waiting landings, the first [member _noted] of them:
## the fighter, the index of its landing, and what it is ([constant GIVEN] and on).
var _reached_ids := PackedInt32Array()
var _reached_by := PackedInt32Array()
var _reached_as := PackedByteArray()
var _noted: int = 0
## The waiting landing whose events are being told now, or -1 once something else has begun.
var _open: int = -1
## The fighters the landing being drawn reached, its first first: the first [member _count].
var _this := PackedInt32Array()
var _count: int = 0


func _init() -> void:
	_looks[TinkerLob.ID] = TinkerLob.new(self)
	_looks[TinkerSentry.ID] = TinkerSentry.new(self)
	_looks[TinkerScan.ID] = TinkerScan.new(self)
	_looks[TinkerWelder.ID] = TinkerWelder.new(self)
	_reached_ids.resize(NOTED)
	_reached_by.resize(NOTED)
	_reached_as.resize(NOTED)
	_this.resize(NOTED)


func setup(stage: World) -> void:
	super(stage)
	if not stage.sim_event.is_connected(_on_sim_event):
		stage.sim_event.connect(_on_sim_event)
	for ability_id: StringName in abilities():
		var ability: AbilityDef = Content.ability(ability_id)
		if ability == null:
			continue
		for own: AbilityEffect in ability.effects:
			_later[own] = ability_id
		for augment: AugmentDef in ability.augments:
			for added: AbilityEffect in augment.adds:
				_later[added] = augment.id


func class_id() -> StringName:
	return &"tinker"


func abilities() -> Array[StringName]:
	return [TinkerLob.ID, TinkerSentry.ID, TinkerScan.ID, TinkerWelder.ID]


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
		if act.look == &"lob" and act.life > act.age:
			used_by(act.source)  # a gadget in the air is no wind-up the fight's end takes
	super()
	_let_go()
	_due.clear()


func clear() -> void:
	_drop_landings()
	super()
	_shapes.clear()
	_heights.clear()
	_middles.clear()
	_due.clear()


func _started(event: SimEvent, ability: AbilityDef) -> void:
	if _world.character(event.source_id) != null:
		_looks[event.ability_id].started(event, ability)


func _used(event: SimEvent, ability: AbilityDef) -> void:
	if _world.character(event.source_id) != null:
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


## The newest act of [param look] begun by fighter [param source] for [param ability_id] (any,
## when empty), or null.
func find(look: StringName, source: int, ability_id: StringName = &"") -> Act:
	var found: Act = null
	for act: Act in _acts:
		if act.look == look and act.source == source:
			if ability_id.is_empty() or act.ability_id == ability_id:
				found = act
	return found


## Keeps [param shape] as what [param act]'s look worked out for it, until the act ends.
func keep(act: Act, shape: RefCounted) -> void:
	_shapes[act] = shape


## What [param act]'s look worked out for it as it began, or null.
func shape_of(act: Act) -> RefCounted:
	return _shapes.get(act, null)


## How many fighters the landing being drawn reached: read it as it is handed in.
func reached_count() -> int:
	return _count


## The [param i]th fighter the landing being drawn reached, its first first.
func reached_id(i: int) -> int:
	return _this[i]


## The height of fighter [param id]'s picture, kept once a fight; 0 when it is not shown.
func height_of(id: int) -> float:
	if _heights.has(id):
		return _heights[id]
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return 0.0
	var tall: float = NO_PICTURE
	for part: Sprite2D in SpriteBounds.parts_of(sprite):
		if part.texture != null:
			tall = float(part.texture.get_height())
			break
	_heights[id] = tall
	return tall


## Where a blow strikes fighter [param id]: its middle, over its feet, a floating monster's whole
## hover higher. Once it has died, where its middle last was while it stood (where it lies, if it
## was never drawn standing); the floor at x 0 when it was never shown.
func middle_of(id: int) -> Vector2:
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null or sprite.is_dead():
		if _middles.has(id):
			return _middles[id]
		if sprite == null:
			return Vector2(0.0, _floor())
	var up: float = height_of(id) * CombatEffects.IMPACT_HEIGHT + SpriteBounds.hover(sprite)
	var middle: Vector2 = sprite.position - Vector2(0.0, roundf(up))
	if not sprite.is_dead():
		_middles[id] = middle
	return middle


## True if fighter [param id] is shown or was seen standing: [method middle_of] knows where it is.
func knows(id: int) -> bool:
	return _middles.has(id) or _world.character(id) != null


## The box of fighter [param id]'s picture where it is, [param wide] pixels to either side of its
## middle, from a pixel over its head to a pixel under its lowest row (a floating monster's whole
## hover over the floor).
func box_of(id: int, wide: int) -> Rect2i:
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return Rect2i()
	var feet: Vector2i = Vector2i(sprite.position.round())
	var low: int = feet.y - roundi(SpriteBounds.hover(sprite)) + 1
	var top: int = low - roundi(height_of(id)) - 2
	return Rect2i(feet.x - wide, top, wide * 2 + 1, low - top + 1)


## True if fighter [param id] is shown and standing.
func standing(id: int) -> bool:
	var sprite: CharacterSprite = _world.character(id)
	return sprite != null and not sprite.is_dead()


## The point [param offset] from feet at [param feet], turned to [param facing].
static func on_figure(feet: Vector2, offset: Vector2, facing: float) -> Vector2:
	return feet + Vector2(offset.x * facing, offset.y)


## [param count] sparks showered from [param at], out toward [param away] (1 right, -1 left; 0
## either way), up, falling and bouncing; a third of them hot.
func shower(at: Vector2, count: int, away: float) -> void:
	for i: int in count:
		var side: float = away if away != 0.0 else (1.0 if _rng.randi() % 2 == 0 else -1.0)
		var velocity := Vector2(
			_rng.randf_range(SHOWER_OUT.x, SHOWER_OUT.y) * side,
			-_rng.randf_range(SHOWER_UP.x, SHOWER_UP.y)
		)
		var colour: Color = tone().hot if _rng.randi() % 3 == 0 else tone().colour
		var life: float = _rng.randf_range(SHOWER_LIFE.x, SHOWER_LIFE.y)
		spark(at, velocity, colour, life, SHOWER_FALL, SHOWER_BOUNCE)


# --- Inside -------------------------------------------------------------------


## Notes the fighters the landing being told reached: a blow, heal, absorbed blow or status of
## its own from its user, before anything else begins. Notes each fighter's shot falling due and
## each death, and the fight's start and end. A status of one of the four outside a landing is
## its look's.
func _on_sim_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.PROJECTILE_LAUNCHED:
			_due[event.source_id] = Vector2i(event.target_id, event.tick + event.amount)
		SimEvent.Kind.DIED:
			_died[event.source_id] = event.tick
		SimEvent.Kind.ENCOUNTER_STARTED:
			_heights.clear()
			_middles.clear()
		SimEvent.Kind.ENCOUNTER_ENDED:
			ended_on = event.tick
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
	if not _within(_open, event.target_id):
		return
	var due: Vector2i = _due.get(event.source_id, Vector2i(-1, -1))
	var shot: bool = event.kind == SimEvent.Kind.HIT or event.kind == SimEvent.Kind.MISSED
	shot = shot and due.x == event.target_id and due.y == event.tick
	if _noted == _reached_ids.size():
		_reached_ids.resize(_noted * 2)
		_reached_by.resize(_noted * 2)
		_reached_as.resize(_noted * 2)
	_reached_ids[_noted] = event.target_id
	_reached_by[_noted] = _open
	_reached_as[_noted] = MAY_BE_SHOT if shot else GIVEN
	_noted += 1


## True if fighter [param id]'s picture stands within the reach of waiting landing [param index].
## Only a landing on the floor or on enemies about its user can find no one: one aimed at a
## fighter is not told once that fighter is dead, and one on a side finds its user or the nearest.
## A fighter not shown is taken as within.
func _within(index: int, id: int) -> bool:
	var landing: SimEvent = _landings[index]
	if landing.radius <= 0.0 or not _landing_effects[index].lands in MAY_MISS:
		return true
	var sprite: CharacterSprite = _world.character(id)
	if sprite == null:
		return true
	return absf(sprite.position.x / World.TILE - landing.x) <= landing.radius + REACH_SLACK


## Hands each waiting landing that reached someone to its look, and forgets them all. Of the
## blows named on a fighter's shot's target as it lands, the last is the shot's, or the only one
## unless that target died in its tick.
func _settle() -> void:
	_find_shots()
	for i: int in _waiting:
		_count = 0
		for k: int in _noted:
			if _reached_by[k] != i or _reached_as[k] == SHOT:
				continue
			var id: int = _reached_ids[k]
			var seen: bool = false
			for m: int in _count:
				seen = seen or _this[m] == id
			if seen:
				continue
			if _count == _this.size():
				_this.resize(_count * 2)
			_this[_count] = id
			_count += 1
		if _count == 0:
			continue
		var landing: SimEvent = _landings[i]
		var effect: AbilityEffect = _landing_effects[i]
		var augment: StringName = _later.get(effect, &"")
		_looks[landing.ability_id].landed(landing, effect, augment, _this[0])
	_drop_landings()


## Marks which of the noted blows that may be a shot is the shot's own.
func _find_shots() -> void:
	for i: int in _noted:
		if _reached_as[i] != MAY_BE_SHOT:
			continue
		var source: int = _landings[_reached_by[i]].source_id
		var last: int = i
		var named: int = 0
		for k: int in range(i, _noted):
			if _reached_as[k] == MAY_BE_SHOT and _landings[_reached_by[k]].source_id == source:
				last = k
				named += 1
		var died: bool = _died.get(_reached_ids[i], -1) == _landings[_reached_by[i]].tick
		if named > 1 or not died:
			_reached_as[last] = SHOT
		for k: int in range(i, _noted):
			if _reached_as[k] == MAY_BE_SHOT and _landings[_reached_by[k]].source_id == source:
				_reached_as[k] = GIVEN


func _drop_landings() -> void:
	_waiting = 0
	_open = -1
	_noted = 0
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

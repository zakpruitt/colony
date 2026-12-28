class_name LandingBook
extends RefCounted
## What a class drawer knows of its abilities' later landings: those heard in a sync and still
## waiting to be drawn, the fighters each reached, the class's heroes' own shots falling due, and
## who died. It has no node and draws nothing: [method settle] hands each landing that reached
## someone to the drawer.
##
## A later landing is drawn only if it reached someone, and that is read from the events of its
## tick alone, never from the simulation now (whose fight may be over by the time they are
## heard). A battle lands what comes later before any fighter acts in a tick, and tells each
## landing's EFFECT_LANDED just before what it does; so a landing reached the fighters a blow,
## heal, absorbed blow or status (its own ability's) from its user names after it, before
## anything else begins ([constant OTHER_THINGS]). A blow on one who is stopped counts as it comes
## (BLOW_WAITS), for a landing and for a shot alike; as it lands at last it is something else
## ([method SimEvent.has_waited]). A hero's own shot (a bolt, or for a hero that strikes without
## one its blow) lands after the tick's landings, so its blow or heal may follow one with nothing
## between: it is known from the PROJECTILE_LAUNCHED (or the ATTACK_STARTED of a blow) that told of
## it, and of the hero's blows and heals on its target in the tick it is due, the last is the
## shot's, or the only one unless that target died (a landing that killed it, the shot then
## missing, still counts). A ground or area landing reaches only fighters whose picture stands
## within its radius and the drawer's slack, unless it lands on a whole side.
## The drawer hears every event first ([method hear], from a connection made before
## [ClassDrawers] listens), so a landing's EFFECT_LANDED closes the one before it, and [method
## open] then opens it as the drawer is handed it.

## The events that begin something other than the landing before them.
const OTHER_THINGS: Array[SimEvent.Kind] = [
	SimEvent.Kind.EFFECT_LANDED,
	SimEvent.Kind.EFFECT_LAID,
	SimEvent.Kind.ABILITY_STARTED,
	SimEvent.Kind.ABILITY_USED,
	SimEvent.Kind.ATTACK_STARTED,
	SimEvent.Kind.PROJECTILE_LAUNCHED,
]
## The slack of a drawer none of whose landings misses by distance.
const ANYWHERE: float = INF
## Room made at first in each list; a list grows (doubling) only when a fight outgrows it.
const ROOM: int = 32
const DUE_ROOM: int = 8
## What a noted blow, heal or status is: one a landing gave, or the shot's own.
const GIVEN: int = 0
const SHOT: int = 1

## How the drawer finds where a blow strikes fighter id (a Callable taking the id and returning
## a Vector2); kept for each reached fighter as told. Left unset, its feet are kept.
var middle_of: Callable

var _world: World
var _hero_class: StringName
var _slack: float
var _whole_side: Array[AbilityEffect.Lands] = []
## True for a class whose heroes strike without a bolt: their blow is due from its wind-up.
var _melee: bool = false
## The landings heard in this sync, waiting, the first [member _waiting]: each event and effect.
var _landings: Array[SimEvent] = []
var _effects: Array[AbilityEffect] = []
var _waiting: int = 0
## The waiting landing whose events are being told now, or -1 once something else has begun.
var _open: int = -1
## Every blow, heal or status noted for the waiting landings, the first [member _noted]: the
## fighter, the index of its landing, what it is ([constant GIVEN] or [constant SHOT]), the
## event, 1 if the fighter's death was told while the landing was, and where its feet and
## middle stood when told (a fighter the landing kills is marked dead before its look draws).
var _ids := PackedInt32Array()
var _of := PackedInt32Array()
var _as := PackedByteArray()
var _told: Array[SimEvent] = []
var _felled := PackedByteArray()
var _feet := PackedVector2Array()
var _middles := PackedVector2Array()
var _noted: int = 0
## The fighters the landing being handed on reached, each as the index of its first noted
## event, its first first: the first [member _count].
var _this := PackedInt32Array()
var _count: int = 0
## Each shot due from a hero of the class, the first [member _dues]: the hero's id, the shot's
## target and the tick it lands on, how many of its blows and heals on that target that tick were
## heard, and the noted event the last of them is (-1 for none noted).
var _due_ids := PackedInt32Array()
var _due_targets := PackedInt32Array()
var _due_ticks := PackedInt32Array()
var _due_named := PackedInt32Array()
var _due_last := PackedInt32Array()
var _dues: int = 0
## The tick of the last event heard.
var _last_tick: int = -1
## The fighters that died in this sync and the tick each did, the first [member _deaths].
var _died_ids := PackedInt32Array()
var _died_ticks := PackedInt32Array()
var _deaths: int = 0


## [param hero_class] is the class whose heroes' shots are told apart; [param slack] the tiles
## added to a ground or area landing's radius ([constant ANYWHERE] for none that misses);
## [param whole_side] the landings that cannot miss by distance.
func _init(
	world: World, hero_class: StringName, slack: float, whole_side: Array[AbilityEffect.Lands]
) -> void:
	_world = world
	_hero_class = hero_class
	_slack = slack
	_whole_side.assign(whole_side)
	var def: HeroClassDef = Content.hero_class(hero_class)
	_melee = def != null and def.attack_range <= Battle.MELEE_REACH
	_landings.resize(ROOM)
	_effects.resize(ROOM)
	_ids.resize(ROOM)
	_of.resize(ROOM)
	_as.resize(ROOM)
	_told.resize(ROOM)
	_felled.resize(ROOM)
	_feet.resize(ROOM)
	_middles.resize(ROOM)
	_this.resize(ROOM)
	_died_ids.resize(ROOM)
	_died_ticks.resize(ROOM)
	_due_ids.resize(DUE_ROOM)
	_due_targets.resize(DUE_ROOM)
	_due_ticks.resize(DUE_ROOM)
	_due_named.resize(DUE_ROOM)
	_due_last.resize(DUE_ROOM)


## Every simulation event, in order. Call from the drawer's own `sim_event` connection, which
## must be made before [ClassDrawers] listens.
func hear(event: SimEvent) -> void:
	_last_tick = event.tick
	match event.kind:
		SimEvent.Kind.PROJECTILE_LAUNCHED:
			if _is_ours(event.source_id):
				_set_due(event.source_id, event.target_id, event.tick + event.amount, false)
		SimEvent.Kind.ATTACK_STARTED:
			if _melee and _is_ours(event.source_id):
				_set_due(event.source_id, event.target_id, event.tick + event.amount, true)
		SimEvent.Kind.ABILITY_STARTED, SimEvent.Kind.ABILITY_USED:
			if _melee:
				_action_begun(event)
		SimEvent.Kind.DIED:
			_note_death(event)
	if event.kind in OTHER_THINGS or event.has_waited():
		_open = -1  # a landing is opened again as the drawer is handed it, after this
		return
	var slot: int = _due_slot(event)
	var noted: int = -1
	if _open >= 0:
		match event.kind:
			SimEvent.Kind.HIT, SimEvent.Kind.HEALED, SimEvent.Kind.BLOW_WAITS:
				noted = _reach(event)
			SimEvent.Kind.STATUS_BEGAN:
				if event.ability_id == _landings[_open].ability_id:
					noted = _reach(event)
			SimEvent.Kind.MISSED:
				if event.flag:  # a blow a shield absorbed
					noted = _reach(event)
	if slot >= 0:
		_due_named[slot] += 1
		_due_last[slot] = noted


## A landing the drawer was handed and means to draw.
func open(event: SimEvent, effect: AbilityEffect) -> void:
	if _waiting == _landings.size():
		_landings.resize(_waiting * 2)
		_effects.resize(_waiting * 2)
	_landings[_waiting] = event
	_effects[_waiting] = effect
	_open = _waiting
	_waiting += 1


## True while a landing's events are being told: what is heard now may be its reach.
func telling() -> bool:
	return _open >= 0


## Settles what the sync heard and calls [param draw] once for each landing that reached
## someone, with the landing's event and effect; the reach is read through the methods below
## while it runs. Then forgets the landings.
func settle(draw: Callable) -> void:
	var kept: int = 0
	for slot: int in _dues:
		_find_shot(slot)
		if _due_ticks[slot] > _last_tick:  # one whose tick is all heard is settled for good
			_move_due(slot, kept)
			kept += 1
	_dues = kept
	for i: int in _waiting:
		_count = 0
		for k: int in _noted:
			if _of[k] != i or _as[k] == SHOT:
				continue
			var id: int = _ids[k]
			var seen: bool = false
			for m: int in _count:
				seen = seen or _ids[_this[m]] == id
			if seen:
				continue
			if _count == _this.size():
				_this.resize(_count * 2)
			_this[_count] = k
			_count += 1
		if _count > 0:
			draw.call(_landings[i], _effects[i])
	_count = 0
	clear()


## How many fighters the landing being handed on reached.
func reached_count() -> int:
	return _count


## The id of the [param index]th fighter the landing being handed on reached, its first first.
func reached_id(index: int) -> int:
	return _ids[_this[index]]


## Where the [param index]th fighter the landing being handed on reached stood as the landing
## was told: its feet, or with [param middle] where a blow strikes it.
func reached_at(index: int, middle: bool = false) -> Vector2:
	return _middles[_this[index]] if middle else _feet[_this[index]]


## The first event that told of the [param index]th fighter the landing being handed on reached.
func reached_event(index: int) -> SimEvent:
	return _told[_this[index]]


## True if the [param index]th fighter the landing being handed on reached was told dying while
## the landing was being told.
func reached_felled(index: int) -> bool:
	return _felled[_this[index]] == 1


## Forgets the shots due: a fight's end ends them.
func fight_over() -> void:
	_dues = 0


## Forgets the landings waiting, unsettled, and what this sync heard of them.
func clear() -> void:
	_waiting = 0
	_open = -1
	_noted = 0
	_deaths = 0
	for slot: int in _dues:
		_due_named[slot] = 0
		_due_last[slot] = -1


# --- Inside -------------------------------------------------------------------


## Notes the fighter [param event] names as the open landing's, if the landing's user gave it in
## the landing's tick and it stands within the landing's reach. Returns its index, or -1.
func _reach(event: SimEvent) -> int:
	var landing: SimEvent = _landings[_open]
	if landing.source_id != event.source_id or landing.tick != event.tick:
		return -1
	var sprite: CharacterSprite = _world.character(event.target_id)
	if sprite != null and not _within(_open, sprite.position.x):
		return -1
	if _noted == _ids.size():
		var room: int = _noted * 2
		_ids.resize(room)
		_of.resize(room)
		_as.resize(room)
		_told.resize(room)
		_felled.resize(room)
		_feet.resize(room)
		_middles.resize(room)
	var feet: Vector2 = Vector2(0.0, _floor()) if sprite == null else sprite.position
	_ids[_noted] = event.target_id
	_of[_noted] = _open
	_as[_noted] = GIVEN
	_told[_noted] = event
	_felled[_noted] = 0
	_feet[_noted] = feet
	_middles[_noted] = middle_of.call(event.target_id) if middle_of.is_valid() else feet
	_noted += 1
	return _noted - 1


## True if a fighter whose picture stands at pixel [param x] is within the reach of waiting
## landing [param index]. A landing aimed at a fighter is not told once that fighter is dead, so
## only one with a radius can miss, and not one on a whole side.
func _within(index: int, x: float) -> bool:
	if is_inf(_slack):
		return true
	var landing: SimEvent = _landings[index]
	if landing.radius <= 0.0 or _effects[index].lands in _whole_side:
		return true
	return absf(x / World.TILE - landing.x) <= landing.radius + _slack


## Marks the last blow or heal of the shot due in [param slot] as the shot's, if a landing named
## it: the last of the hero's on the shot's target as it lands, or the only one unless that
## target died in its tick. Then starts its count again.
func _find_shot(slot: int) -> void:
	var named: int = _due_named[slot]
	var last: int = _due_last[slot]
	if named > 0 and last >= 0:
		if named > 1 or not _died_on(_due_targets[slot], _due_ticks[slot]):
			_as[last] = SHOT
	_due_named[slot] = 0
	_due_last[slot] = -1


## The slot of the shot due that [param event] is a blow or heal of, on its target as it lands;
## -1 for none.
func _due_slot(event: SimEvent) -> int:
	match event.kind:
		SimEvent.Kind.HIT, SimEvent.Kind.MISSED, SimEvent.Kind.HEALED, SimEvent.Kind.BLOW_WAITS:
			pass
		_:
			return -1
	for slot: int in _dues:
		var same: bool = _due_ids[slot] == event.source_id and _due_ticks[slot] == event.tick
		if same and _due_targets[slot] == event.target_id:
			return slot
	return -1


## Notes hero [param id]'s shot due on fighter [param target] at tick [param tick], beside any
## other of its shots still in the air; with [param alone] in place of the one it had due (a
## blow's wind-up), settling which blow was that one's.
func _set_due(id: int, target: int, tick: int, alone: bool) -> void:
	var slot: int = _dues
	for i: int in _dues:
		var same: bool = _due_targets[i] == target and _due_ticks[i] == tick
		if _due_ids[i] == id and (alone or same):
			slot = i
			_find_shot(i)
			break
	if slot == _dues:
		if _dues == _due_ids.size():
			var room: int = _dues * 2
			_due_ids.resize(room)
			_due_targets.resize(room)
			_due_ticks.resize(room)
			_due_named.resize(room)
			_due_last.resize(room)
		_dues += 1
	_due_ids[slot] = id
	_due_targets[slot] = target
	_due_ticks[slot] = tick
	_due_named[slot] = 0
	_due_last[slot] = -1


## Moves the shot due in slot [param from] to slot [param to].
func _move_due(from: int, to: int) -> void:
	if from == to:
		return
	_due_ids[to] = _due_ids[from]
	_due_targets[to] = _due_targets[from]
	_due_ticks[to] = _due_ticks[from]
	_due_named[to] = _due_named[from]
	_due_last[to] = _due_last[from]


## An action of a hero that strikes without a bolt ends the blow it was winding up.
func _action_begun(event: SimEvent) -> void:
	for slot: int in _dues:
		if _due_ids[slot] != event.source_id:
			continue
		var used: AbilityDef = Content.ability(event.ability_id)
		if used == null or used.is_action():
			_find_shot(slot)
			_due_ticks[slot] = -1
		return


## Notes [param event]'s fighter dying, and marks it felled in the landing being told.
func _note_death(event: SimEvent) -> void:
	if _deaths == _died_ids.size():
		_died_ids.resize(_deaths * 2)
		_died_ticks.resize(_deaths * 2)
	_died_ids[_deaths] = event.source_id
	_died_ticks[_deaths] = event.tick
	_deaths += 1
	if _open < 0:
		return
	for k: int in _noted:
		if _of[k] == _open and _ids[k] == event.source_id:
			_felled[k] = 1


## True if fighter [param id] died in tick [param tick] of this sync.
func _died_on(id: int, tick: int) -> bool:
	for i: int in _deaths:
		if _died_ids[i] == id and _died_ticks[i] == tick:
			return true
	return false


## True when fighter [param id] is a hero of the book's class.
func _is_ours(id: int) -> bool:
	for hero: Hero in _world.simulation.party.heroes:
		if hero.id == id:
			return hero.class_id == _hero_class
	return false


func _floor() -> float:
	return WorldPlaces.fight_line(_world.simulation.expedition)

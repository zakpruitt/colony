class_name Draughts
extends RefCounted
## The draught running ([DraughtDef]): a boon to the whole party, poured from the works' store,
## that raises one stat's multiplier ([method Upgrades.set_boon]) for its length in ticks and then
## runs out. A field of [Simulation] with its own queue, as [Works] is: a pour waits for the next
## step, which applies it.
##
## One runs at a time, on ticks whatever the party does. Pouring another ends it at once, with
## nothing given back, and starts the new one whole; pouring the same one starts it whole again and
## moves nobody's health.

var _party: Party
var _expedition: Expedition
var _works: Works
## The draught running; &"" for none.
var _running: StringName = &""
## Ticks until it is spent; 0 with none.
var _ticks_left: int = 0
## Pours asked for and not yet applied, in order.
var _asked: Array[StringName] = []
## What [method apply] returns on the many steps with nothing to do: shared and read-only, so a
## quiet step allocates nothing.
var _none: Array[SimEvent] = []


func _init(party: Party, expedition: Expedition, works: Works) -> void:
	_party = party
	_expedition = expedition
	_works = works
	_none.make_read_only()


## Asks to pour draught [param id] on the next step, paid from the works' store then, with
## [constant SimEvent.Kind.DRAUGHT_POURED]; nothing happens unless [method can_pour] then.
func pour(id: StringName) -> void:
	_asked.append(id)


## True when a pour asked now would take effect: the draught exists and the store holds its price
## in its material.
func can_pour(id: StringName) -> bool:
	var def: DraughtDef = Content.draught(id)
	return def != null and _works.material(def.material) >= def.price


## The draught running; &"" for none.
func running() -> StringName:
	return _running


## Ticks until the draught running is spent; 0 with none.
func ticks_left() -> int:
	return _ticks_left


## Gives the draught a save holds ([DraughtSave]), already checked: [param id] running with
## [param left] ticks to go, its boon set. Its health is not added again: the heroes stand up full
## after a load.
func restore(id: StringName, left: int) -> void:
	_end(false)
	var def: DraughtDef = Content.draught(id)
	if def == null or left <= 0:
		return
	_running = id
	_ticks_left = left
	_party.upgrades.set_boon(def.stat, def.amount)


## Called by [method Simulation.step] after [method Works.apply]: a tick off the draught running
## (spent on the tick its length ends, with [constant SimEvent.Kind.DRAUGHT_SPENT]), then the pours
## asked for, in order. Returns the events, stamped [param tick]; on a step with nothing done, a
## shared read-only empty list.
func apply(tick: int) -> Array[SimEvent]:
	var spent: bool = false
	if _running != &"":
		_ticks_left -= 1
		spent = _ticks_left <= 0
	if not spent and _asked.is_empty():
		return _none
	var events: Array[SimEvent] = []
	if spent:
		var place: int = Content.draught_ids().find(_running)
		_end(true)
		events.append(SimEvent.new(SimEvent.Kind.DRAUGHT_SPENT, tick, place, -1, 0))
	var asked: Array[StringName] = _asked
	_asked = []
	for id: StringName in asked:
		_pour(id, tick, events)
	return events if not events.is_empty() else _none


## The draught running and its ticks left, as plain values, for the state hash.
func hash_parts() -> Array:
	return ["draught", _running, _ticks_left]


func _pour(id: StringName, tick: int, events: Array[SimEvent]) -> void:
	if not can_pour(id):
		return
	var def: DraughtDef = Content.draught(id)
	_works.restore_material(def.material, _works.material(def.material) - def.price)
	# The boon of the one running stays as it is: ended and set again, a stout draught would heal.
	if id != _running:
		_end(true)
		var before: Dictionary[int, int] = _maxima()
		_running = id
		_party.upgrades.set_boon(def.stat, def.amount)
		_raise_health(before)
	_ticks_left = def.ticks()
	var place: int = Content.draught_ids().find(id)
	events.append(SimEvent.new(SimEvent.Kind.DRAUGHT_POURED, tick, place, -1, _ticks_left))


## Ends the draught running, if one is: its boon cleared and, when [param hold], every hero's
## health (and its fighter's, mid-battle) held to its maximum again.
func _end(hold: bool) -> void:
	if _running == &"":
		return
	var def: DraughtDef = Content.draught(_running)
	_running = &""
	_ticks_left = 0
	if def == null:
		return
	var before: Dictionary[int, int] = _maxima()
	_party.upgrades.set_boon(def.stat, 0.0)
	if hold:
		_hold_health(before)


## Every hero's maximum health now, going down and benched, by hero id.
func _maxima() -> Dictionary[int, int]:
	var maxima: Dictionary[int, int] = {}
	for hero: Hero in _party.roster():
		maxima[hero.id] = hero.max_health()
	return maxima


## Heals every standing hero going down (and its fighter, mid-battle) by the maximum health it
## gained since [param before], as a rank of an upgrade raising [code]HEALTH[/code] does.
func _raise_health(before: Dictionary[int, int]) -> void:
	for hero: Hero in _party.heroes:
		var gain: int = hero.max_health() - before[hero.id]
		if gain == 0:
			continue
		if hero.is_alive():
			hero.health += gain
		var fighter: Combatant = _fighter(hero.id)
		if fighter != null:
			fighter.max_health += gain
			if fighter.is_alive():
				fighter.health += gain


## Holds every hero's health (and its fighter's, mid-battle) to the maximum it lost since
## [param before].
func _hold_health(before: Dictionary[int, int]) -> void:
	for hero: Hero in _party.roster():
		var loss: int = before[hero.id] - hero.max_health()
		if loss == 0:
			continue
		hero.health = mini(hero.health, hero.max_health())
		var fighter: Combatant = _fighter(hero.id)
		if fighter != null:
			fighter.max_health -= loss
			fighter.health = mini(fighter.health, fighter.max_health)


func _fighter(hero_id: int) -> Combatant:
	var fight: Battle = _expedition.battle
	return fight.combatant(hero_id) if fight != null else null

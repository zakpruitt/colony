class_name AbilityCredit
extends RefCounted
## What each blow and heal was: an ordinary strike or heal, an ability, or a status
## working, worked out from the simulation's events alone and in their order, for the effects
## (a heavy blow's spark, a status's coloured number) and the tally's lines by ability.
##
## A HIT, HEALED or MISSED event does not name its ability, so [method observe] reads the events
## around it. Within one tick a battle lets statuses work first, then lands shots, then lets each
## fighter act, and every ability's effects follow its ABILITY_USED. So a blow is, in this order:
## [br]- a status working: its bearer has burning, bleeding or chilled (mending for a heal) of its
## fighter's that works on this tick and has not yet worked in it;
## [br]- an ordinary strike or heal: its fighter's wind-up on that target (ATTACK_STARTED) or
## shot at it (PROJECTILE_LAUNCHED) is due; a passive that multiplies the strike (it is used just
## before the strike lands) takes the credit then;
## [br]- the ability its fighter used latest in this tick that does that (deals damage for a
## blow, heals for a heal): a passive that only puts on a status never takes an action's blows,
## and one that lands on one fighter takes one blow only, so an action fired part-way through
## (Meteor, then Ignite on its first receiver) keeps the rest;
## [br]- otherwise an ordinary strike or heal (one begun before the events were heard).
##
## The blows of an ability's later landing (EFFECT_LANDED) go by the name of ordinary strikes too,
## but [member strike] tells them apart: they are the first of the fighter's on each target after
## its landing in that tick, unless what landed was a heal or a status. A strike on one the landing
## did not reach, on the tick it landed, is taken for the landing's.
##
## A wind-up that is lost (an action begun instead, a stun, or a death on either side) is
## forgotten, so it never takes a later blow.

## The names of ordinary blows and heals, as the tally shows them.
const STRIKES: String = "Strikes"
const HEALS: String = "Heals"
## The name, and the key, of what a hero's buffs added to the blows of others ([BuffCredit]).
const BUFFS: String = "Buffs"
## The statuses that work each second, by what they do.
const HURTING: Array[AbilityEffect.Status] = [
	AbilityEffect.Status.BURNING, AbilityEffect.Status.BLEEDING, AbilityEffect.Status.CHILLED
]

## The statuses on every fighter, kept from the same events.
var statuses: StatusBook = StatusBook.new()
## What the last HIT, HEALED or MISSED observed was: the ability credited ([code]&""[/code] for
## none), and the status credited (-1 for none). Neither: an ordinary strike or heal.
var ability_id: StringName = &""
var status: int = -1
## Whether it was an ordinary strike, one that a passive multiplied among them: no heal is, nor a
## blow of an ability's later landing.
var strike: bool = false
## For a status credited: the ability of the blow's fighter that put it on last;
## [code]&""[/code] otherwise.
var status_ability: StringName = &""

## The tick the events now being read are on.
var _tick: int = -1
## Per fighter: the abilities it used in this tick, oldest first, each [ability id, the blows or
## heals it may still take (-1 for any number)].
var _used: Dictionary[int, Array] = {}
## Per fighter: its wind-up, as Vector2i(target id, the tick it strikes on).
var _windups: Dictionary[int, Vector2i] = {}
## Per fighter: its shots in flight, each Vector2i(target id, the tick it lands on).
var _shots: Dictionary[int, Array] = {}
## The statuses that have worked in this tick, as "bearer:kind:source".
var _worked: Dictionary[String, bool] = {}
## The later landing whose blows are being told (null for none), and whom they have struck.
var _landing: SimEvent
var _landed_on: Array[int] = []


## Reads [param event]: notes what it says of statuses, wind-ups, shots and abilities, and for a
## blow, a heal or a miss works out what it was ([member ability_id], [member status]).
func observe(event: SimEvent) -> void:
	if event.tick != _tick:
		_tick = event.tick
		_used.clear()
		_worked.clear()
		_landing = null
	statuses.observe(event)
	match event.kind:
		SimEvent.Kind.ATTACK_STARTED:
			_windups[event.source_id] = Vector2i(event.target_id, event.tick + event.amount)
		SimEvent.Kind.ABILITY_STARTED:
			_windups.erase(event.source_id)  # an action instead of the strike
		SimEvent.Kind.STATUS_BEGAN:
			if event.status == AbilityEffect.Status.STUNNED:
				_windups.erase(event.target_id)  # a stunned fighter loses its wind-up
			_gives_no_blow(event)
		SimEvent.Kind.DIED:
			_lose(event.source_id)
		SimEvent.Kind.PROJECTILE_LAUNCHED:
			_windups.erase(event.source_id)
			var shots: Array = _shots.get(event.source_id, [])
			shots.append(Vector2i(event.target_id, event.tick + event.amount))
			_shots[event.source_id] = shots
		SimEvent.Kind.ABILITY_USED:
			var ability: AbilityDef = ability_of(event.ability_id)
			if ability != null:
				var mine: Array = _used.get(event.source_id, [])
				mine.append([event.ability_id, -1 if ability.is_action() else _takes(ability)])
				_used[event.source_id] = mine
		SimEvent.Kind.EFFECT_LANDED:
			_landing = event
			_landed_on.clear()
		SimEvent.Kind.HIT:
			_credit(event, HURTING, false)
		SimEvent.Kind.HEALED:
			_gives_no_blow(event)
			_credit(event, [AbilityEffect.Status.MENDING], true)
		SimEvent.Kind.MISSED:
			ability_id = &""
			status = -1
			strike = true
			if event.flag:
				_credit(event, HURTING, false)  # a blow a shield absorbed: still that blow
			else:
				_take_strike(event.source_id, event.target_id)  # a strike that did not land
		SimEvent.Kind.ENCOUNTER_STARTED, SimEvent.Kind.ENCOUNTER_ENDED:
			_windups.clear()
			_shots.clear()
			_used.clear()


## The name of what the last blow or heal was: an ability's ("Whirlwind"), a status's
## ("Bleeding"), or "Strikes" or "Heals".
func label(healing: bool = false) -> String:
	return name_of(key(), healing)


## A key for what the last blow or heal was, the same for every blow of that kind: an ability's
## id, "status:<kind>", or "" for an ordinary strike or heal.
func key() -> String:
	if status >= 0:
		return "status:%d" % status
	return String(ability_id)


## The name the screen gives [param credit_key] (see [method key]); [param healing] chooses the
## name of an ordinary heal over a strike's.
static func name_of(credit_key: String, healing: bool) -> String:
	if credit_key.is_empty():
		return HEALS if healing else STRIKES
	if credit_key == BUFFS:
		return BUFFS
	if credit_key.begins_with("status:"):
		return ShownStatus.status_name(int(credit_key.get_slice(":", 1)))
	var ability: AbilityDef = ability_of(StringName(credit_key))
	return ability.display_name if ability != null else credit_key


## The ability [param id] names in the data; null for none.
static func ability_of(id: StringName) -> AbilityDef:
	return Content.ability(id)


## True if [param ability] deals damage: one of its effects is a DAMAGE.
static func damages(ability: AbilityDef) -> bool:
	for effect: AbilityEffect in ability.effects:
		if effect.does == AbilityEffect.Does.DAMAGE:
			return true
	return false


## True if [param ability] heals: one of its effects is a HEAL, or damage that heals its fighter
## for part of it (life steal).
static func heals(ability: AbilityDef) -> bool:
	for effect: AbilityEffect in ability.effects:
		if effect.does == AbilityEffect.Does.HEAL:
			return true
		if effect.does == AbilityEffect.Does.DAMAGE and effect.life_steal > 0.0:
			return true
	return false


## The blows or heals a passive [param ability] may take: one if what it does lands on one
## fighter, any number (-1) if on many.
static func _takes(ability: AbilityDef) -> int:
	for effect: AbilityEffect in ability.effects:
		var one: bool = (
			effect.lands
			in [
				AbilityEffect.Lands.TARGET,
				AbilityEffect.Lands.SELF,
				AbilityEffect.Lands.NEAREST_ENEMY
			]
		)
		if not one:
			return -1
	return 1


func _credit(event: SimEvent, working: Array, healing: bool) -> void:
	ability_id = &""
	status = -1
	status_ability = &""
	strike = false
	var worked: int = _worked_status(event, working)
	if worked >= 0:
		status = worked
		return
	var landing: bool = not healing and _is_landing(event)
	var mine: Array = _used.get(event.source_id, [])
	if not landing and _take_strike(event.source_id, event.target_id):
		strike = not healing
		# A passive that multiplies the strike was used just before it lands.
		var last: Array = mine[mine.size() - 1] if not mine.is_empty() else [&"", 0]
		var last_id: StringName = last[0]
		var boost: AbilityDef = ability_of(last_id) if last_id != &"" else null
		if boost != null and boost.boosts_strike():
			ability_id = last_id
		return
	for i: int in range(mine.size() - 1, -1, -1):
		var used: Array = mine[i]
		var used_id: StringName = used[0]
		var takes: int = used[1]
		var ability: AbilityDef = ability_of(used_id)
		var does: bool = heals(ability) if healing else damages(ability)
		if not does or takes == 0:
			continue
		if takes > 0:
			used[1] = takes - 1
		ability_id = used_id
		return
	strike = not healing and not landing


## Whether [param event] is a blow of the later landing now being told. A blow a shield absorbs a
## part of is told twice, by its MISSED and then its HIT.
func _is_landing(event: SimEvent) -> bool:
	if _landing == null or _landing.source_id != event.source_id:
		return false
	if _landed_on.has(event.target_id):
		return false
	if event.kind == SimEvent.Kind.HIT:
		_landed_on.append(event.target_id)
	return true


## Has the landing being told strike no one, as [param event] (a heal, or a status beginning) is
## what it did, or comes after a landing that reached nobody.
func _gives_no_blow(event: SimEvent) -> void:
	if _landing != null and _landing.source_id == event.source_id and _landed_on.is_empty():
		_landing = null


## Forgets every wind-up and shot of fighter [param id], who fell, and those aimed at it.
func _lose(id: int) -> void:
	_windups.erase(id)
	_shots.erase(id)
	for source: int in _windups.keys():
		if _windups[source].x == id:
			_windups.erase(source)
	for source: int in _shots:
		var kept: Array = []
		for shot: Vector2i in _shots[source]:
			if shot.x != id:
				kept.append(shot)
		_shots[source] = kept


## The status of [param event]'s target, one of [param working], that works in this tick for the
## event's fighter and has not yet, now marked as worked; -1 if there is none.
func _worked_status(event: SimEvent, working: Array) -> int:
	for kind: int in working:
		var on: ShownStatus = statuses.find(event.target_id, kind)
		if on == null or not on.works_for(event.source_id, event.tick):
			continue
		var mark: String = "%d:%d:%d" % [event.target_id, kind, event.source_id]
		if _worked.has(mark):
			continue
		_worked[mark] = true
		status_ability = on.ability_from(event.source_id)
		return kind
	return -1


## Takes off the wind-up or shot of [param source] at [param target] that is due now; false if
## it has none.
func _take_strike(source: int, target: int) -> bool:
	if _windups.has(source):
		var windup: Vector2i = _windups[source]
		if windup.x == target and windup.y == _tick:
			_windups.erase(source)
			return true
	var shots: Array = _shots.get(source, [])
	for i: int in shots.size():
		var shot: Vector2i = shots[i]
		if shot.x == target and shot.y == _tick:
			shots.remove_at(i)
			return true
	return false

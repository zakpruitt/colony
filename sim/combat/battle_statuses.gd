class_name BattleStatuses
extends RefCounted
## The rules of statuses in a battle: putting one on, its work each second, and its
## end. Stateless: everything lives on the [Combatant]s and the [Battle] passed in.

## How long after a stun has ended a guardian shakes off the next ones.
const SHAKES_OFF_SECONDS: float = 5.0


## Puts the status of [param effect], from [param source]'s ability [param ability_id], on
## [param receiver] ([method CombatStatus.put_on]); one already on keeps its once-a-second clock.
## A status in points worth nothing (a shield measured by a healing power of 0, say) is not put
## on, nothing lands on the dead or, from an enemy, on the untouchable, and a guardian may shake a
## stun off ([method _shakes_off]). [param kept] is the damage the ability spent
## ([method BattleAbilities.measure]).
static func apply(
	battle: Battle,
	source: Combatant,
	receiver: Combatant,
	effect: AbilityEffect,
	ability_id: StringName,
	kept: int = 0
) -> void:
	var shut_out: bool = not effect.is_helpful() and battle.aim.untouchable(source, receiver)
	var ticks: int = Combatant.seconds_to_ticks(effect.seconds)
	if shut_out or not receiver.is_alive() or _shakes_off(battle, receiver, effect.status, ticks):
		return
	var amount: float = effect.amount
	if effect.status in AbilityEffect.IN_POINTS:
		amount *= BattleAbilities.measure(effect.scale, source, receiver, kept)
		if effect.status == AbilityEffect.Status.SHIELDED:
			amount = roundi(amount)
		if amount <= 0.0:
			return
	var on: CombatStatus = receiver.status(effect.status)
	if on == null:
		on = CombatStatus.new(effect.status, source.id, ability_id, amount, battle.tick, ticks)
		receiver.statuses[effect.status] = on
	on.put_on(source.id, ability_id, effect, amount, battle.tick + ticks)
	var began: SimEvent = battle.record(SimEvent.Kind.STATUS_BEGAN, source.id, receiver.id, ticks)
	began.ability_id = ability_id
	began.status = effect.status
	began.strength = amount


## Lets every status in the battle work and end, on its tick: damage or healing each whole
## second after it began, then its end once its time is up.
static func pulse(battle: Battle) -> void:
	for c: Combatant in battle.fighters():
		if c.statuses.is_empty():
			continue
		for kind: int in c.statuses.keys():
			var status: CombatStatus = c.statuses.get(kind, null)
			if status == null or not c.is_alive():
				continue
			if kind in AbilityEffect.EACH_SECOND and battle.tick >= status.pulse_tick:
				if status.pulse_tick <= status.end_tick:
					status.pulse_tick += Simulation.TICKS_PER_SECOND
					_work(battle, c, status)
			if c.is_alive() and battle.tick >= status.end_tick and c.statuses.get(kind) == status:
				end(battle, c, kind)


## Takes the status [param kind] off [param c], with a STATUS_ENDED event. As it stops being
## stopped, the blows that waited on it land; from the end of a stun a guardian shakes off the next.
static func end(battle: Battle, c: Combatant, kind: int) -> void:
	var status: CombatStatus = c.statuses.get(kind, null)
	if status == null:
		return
	c.statuses.erase(kind)
	var ended: SimEvent = battle.record(SimEvent.Kind.STATUS_ENDED, status.source_id, c.id)
	ended.ability_id = status.ability_id
	ended.status = kind
	if kind == AbilityEffect.Status.STUNNED:
		c.memory.steady_until = battle.tick + Combatant.seconds_to_ticks(SHAKES_OFF_SECONDS)
	elif kind == AbilityEffect.Status.STOPPED:
		_land_waiting(battle, c, status.amount)


## Takes every status off [param c], and drops the blows that wait on it.
static func clear(battle: Battle, c: Combatant) -> void:
	c.memory.waiting.clear()
	for kind: int in c.statuses.keys():
		end(battle, c, kind)


## True if the status [param kind] would not take hold of [param c] now, for [param ticks]: a stun
## on a guardian that is stunned, or was less than [constant SHAKES_OFF_SECONDS] ago. Those that
## land on one tick are one stun, as long as the longest. A stopped clock is no stun.
static func _shakes_off(battle: Battle, c: Combatant, kind: int, ticks: int) -> bool:
	if kind != AbilityEffect.Status.STUNNED or not c.is_guardian():
		return false
	var on: CombatStatus = c.status(kind)
	if on == null:
		return battle.tick < c.memory.steady_until
	return battle.tick > on.begin_tick or battle.tick + ticks <= on.end_tick


## Lands each blow that waited on [param c], in the order they came, [param times] as hard, until
## one kills it ([method clear] drops the rest) or a passive one of them set off has stopped it
## anew.
static func _land_waiting(battle: Battle, c: Combatant, times: float) -> void:
	var waiting: Array[Blow] = c.memory.waiting
	while not waiting.is_empty() and not c.has_status(AbilityEffect.Status.STOPPED):
		var blow: Blow = waiting.pop_front()
		blow.amount = roundi(blow.amount * times)
		battle.land_blow(battle.combatant(blow.source_id), c, blow)


## One second of [param status] on [param bearer]: a blow, or for a mending a heal, from each
## fighter who put some of it there.
static func _work(battle: Battle, bearer: Combatant, status: CombatStatus) -> void:
	var points: Dictionary[int, float] = status.each_second(battle.tick)
	for source_id: int in points:
		if not bearer.is_alive():
			return
		var source: Combatant = battle.combatant(source_id)
		var by: StringName = status.ability_from(source_id)
		if status.kind == AbilityEffect.Status.MENDING:
			battle.heal(source, bearer, roundi(points[source_id]), by, status.kind)
			continue
		var dealt: int = maxi(1, roundi(points[source_id] * bearer.taken_multiplier()))
		battle.deal(source, bearer, dealt, false, Battle.Via.STATUS, 0, by, status.kind)

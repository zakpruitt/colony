class_name BattleAbilities
extends RefCounted
## The rules of abilities in a battle: which action a fighter is ready to use and
## at whom, what sets passives off, and what each effect does to whom. Stateless: everything
## lives on the [Combatant]s and the [Battle] passed in.

## How deep passives may set off passives within one moment, a guard against endless chains.
const MAX_CHAIN: int = 4
## What an effect does with a blow that has been: nothing, where there was none.
const OF_A_BLOW: Array[AbilityEffect.Does] = [AbilityEffect.Does.REPEAT, AbilityEffect.Does.UNDO]


## An action chosen and whom it is aimed at.
class Choice:
	extends RefCounted
	var action: AbilityDef
	var target: Combatant

	func _init(chosen: AbilityDef, aimed_at: Combatant) -> void:
		action = chosen
		target = aimed_at


## A blow that never happened, which the ally it struck has forgotten, and the enemy that feels it
## instead, or null.
class Undone:
	extends RefCounted
	var blow: Blow
	var felt_by: Combatant


## What a use goes by of its target's past, settled before anything of it lands: whoever falls to
## what lands has nobody in its place, for the rest of it.
class Past:
	extends RefCounted
	## Whom its effects on the target's striker land on, or null.
	var striker: Combatant
	## For each of its effects that undoes blows, the list each of its landings undoes, in turn.
	var undone: Dictionary[AbilityEffect, Array] = {}


## The action [param c] would use now and its target, or null: of its actions off cooldown, whose
## condition holds and which have someone to aim at, the one ready the longest; a tie goes to the
## one used least recently ([member Combatant.used], never used first), then to the earlier in
## [member Combatant.abilities]. None until [param c] has swung once since its last action. With
## [param heal_first] (its strikes mend, and an ally is hurt) it uses none aimed at an enemy.
static func choose(battle: Battle, c: Combatant, heal_first: bool) -> Choice:
	if not c.swung_since_action:
		return null
	var chosen: Choice = null
	var since: int = 0
	var last: int = 0
	for ability: AbilityDef in c.abilities:
		var ready: int = c.action_ready_tick.get(ability.id, 0)
		var place: int = c.used.find(ability.id)
		if chosen != null and (ready > since or (ready == since and place >= last)):
			continue
		var target: Combatant = ready_target(battle, c, ability, heal_first)
		if target != null:
			chosen = Choice.new(ability, target)
			since = ready
			last = place
	return chosen


## Whom [param c] would use [param ability] on now, or null unless it is an action off cooldown
## with someone to aim at and its condition holds. With [param heal_first] (its strikes mend, and
## an ally is hurt) an action aimed at an enemy is not ready. Nor is one that has a blow of its
## target's happen again, or undoes one, while that one has none.
static func ready_target(
	battle: Battle, c: Combatant, ability: AbilityDef, heal_first: bool
) -> Combatant:
	if not ability.is_action() or battle.tick < c.action_ready_tick.get(ability.id, 0):
		return null
	if heal_first and not ability.aims_at_ally():
		return null
	var target: Combatant = aim(battle, c, ability)
	if target == null or not _condition_holds(battle, c, ability, target):
		return null
	return target if _has_its_blow(battle, c, ability, target) else null


## False if [param c]'s [param ability] does something with a blow of [param target]'s own or on it
## ([constant OF_A_BLOW]) and there is none.
static func _has_its_blow(
	battle: Battle, c: Combatant, ability: AbilityDef, target: Combatant
) -> bool:
	for effect: AbilityEffect in ability.effects:
		if effect.does in OF_A_BLOW and effect.lands == AbilityEffect.Lands.TARGET:
			if not lands_on(battle, c, effect, target, target, target.x):
				return false
	return true


## Whom [param c]'s action [param ability] aims at now, or null. One it is walking up to someone to
## use keeps that target, but a monster's for the nearest is the tank's whenever the tank stands: it
## turns back to one that has been stood up again.
static func aim(battle: Battle, c: Combatant, ability: AbilityDef) -> Combatant:
	if ability.aim == AbilityDef.Aim.NEAREST_ENEMY:
		var tank: Combatant = battle.aim.tank_against(c)
		if tank != null:
			return tank
	if c.chasing == ability.id:
		var kept: Combatant = battle.combatant(c.target_id)
		if kept != null and kept.is_alive():
			return kept
	match ability.aim:
		AbilityDef.Aim.SELF:
			return c
		AbilityDef.Aim.WEAKEST_ALLY:
			return battle.aim.weakest_ally(c)
		AbilityDef.Aim.DAMAGE_ALLY:
			return battle.aim.damage_ally(c)
		AbilityDef.Aim.WEAKEST_ENEMY, AbilityDef.Aim.FURTHEST_ENEMY, AbilityDef.Aim.STRONGEST_ENEMY:
			return battle.aim.best_enemy(c, ability.aim)
	return battle.aim.nearest_enemy(c)


## [param c] uses [param ability] on [param target]: an ABILITY_USED event (unless
## [param report] is false), then each effect in order on everyone it lands on, but a push after
## every other, so it throws nobody out of reach of what lands with it. An effect that
## multiplies a strike belongs to the strike and is not done here; one that comes later
## ([method AbilityEffect.comes_later]) is laid with [method BattleEchoes.lay] in its place.
## Returns false, with no event, if no effect would land on anyone now. [param chain] is how many
## passives deep the use is. One with an effect measured by it spends what [param c] has kept
## ([method FightMemory.spend]), for all its effects, those that come later too, as all of them go
## by the target's past as it stood before the first ([Past]).
static func use(
	battle: Battle,
	c: Combatant,
	ability: AbilityDef,
	target: Combatant,
	report: bool = true,
	chain: int = 0
) -> bool:
	if not lands_any(battle, c, ability, target):
		return false
	if report:
		battle.record_use(c, target, ability)
	var kept: int = c.memory.spend() if _spends(ability) else 0
	var past: Past = _settle(battle, c, ability, target) if _looks_back(ability) else null
	_land_each(battle, c, ability, target, past, chain, kept, false)
	_land_each(battle, c, ability, target, past, chain, kept, true)
	return true


## True if an effect of [param ability] is measured by the damage its user has kept.
static func _spends(ability: AbilityDef) -> bool:
	for effect: AbilityEffect in ability.effects:
		if effect.is_measured_by(AbilityEffect.Scale.KEPT):
			return true
	return false


## True if an effect of [param ability] goes by its target's past ([Past]).
static func _looks_back(ability: AbilityDef) -> bool:
	for effect: AbilityEffect in ability.effects:
		var undoes: bool = effect.does == AbilityEffect.Does.UNDO
		if undoes or effect.lands == AbilityEffect.Lands.ITS_STRIKER:
			return true
	return false


## What [param c]'s [param ability], used on [param target] now, goes by. Whoever suffered a blow it
## undoes forgets it here, one further back for each landing. The striker of [param target] is who
## feels the first of its blows undone, though another's has come at its shield since.
static func _settle(battle: Battle, c: Combatant, ability: AbilityDef, target: Combatant) -> Past:
	var past := Past.new()
	for effect: AbilityEffect in ability.effects:
		if effect.does != AbilityEffect.Does.UNDO:
			continue
		var landings: Array[Array] = []
		for landing: int in maxi(effect.repeats, 1):
			var blows: Array[Undone] = []
			for ally: Combatant in _receivers(battle, c, effect, target, target.x):
				var undone := Undone.new()
				undone.blow = ally.memory.take_back()
				undone.felt_by = battle.aim.striker_of(c, ally)
				blows.append(undone)
				if ally == target and past.striker == null:
					past.striker = undone.felt_by
			landings.append(blows)
		past.undone[effect] = landings
	if past.striker == null:
		past.striker = battle.aim.striker_of(c, target)
	return past


## Lands or lays, in order, the effects of [param ability] that are pushes, or with
## [param pushes] false those that are not. Effects due on one tick land in the order they were
## laid, so a push that comes later lands last too. [param past] is null for one that does not look
## back.
static func _land_each(
	battle: Battle,
	c: Combatant,
	ability: AbilityDef,
	target: Combatant,
	past: Past,
	chain: int,
	kept: int,
	pushes: bool
) -> void:
	for i: int in ability.effects.size():
		var effect: AbilityEffect = ability.effects[i]
		if effect.on_strike or (effect.does == AbilityEffect.Does.PUSH) != pushes:
			continue
		var on: Combatant = target
		if effect.lands == AbilityEffect.Lands.ITS_STRIKER:
			on = past.striker
		if on == null:
			continue
		if effect.comes_later():
			BattleEchoes.lay(battle, c, ability, i, on, chain, kept, past)
		elif effect.does == AbilityEffect.Does.UNDO:
			undo(battle, c, ability, effect, past.undone[effect][0] as Array[Undone], chain)
		else:
			land(battle, c, ability, effect, on, chain, 0.0, kept)


## True if an effect of [param c]'s [param ability], used on [param target] now, would land on
## anyone: what [method use] asks before it reports anything.
static func lands_any(battle: Battle, c: Combatant, ability: AbilityDef, target: Combatant) -> bool:
	for effect: AbilityEffect in ability.effects:
		if not effect.on_strike and not _receivers(battle, c, effect, target, target.x).is_empty():
			return true
	return false


## [param effect] of [param c]'s [param ability], used on [param target], lands now on everyone
## it finds; one that lands on the floor finds them around [param place]. [param kept] is the kept
## damage the use spent. One that undoes blows lands by [method undo] instead.
static func land(
	battle: Battle,
	c: Combatant,
	ability: AbilityDef,
	effect: AbilityEffect,
	target: Combatant,
	chain: int,
	place: float = 0.0,
	kept: int = 0
) -> void:
	var reviving: bool = effect.does == AbilityEffect.Does.REVIVE
	var receivers: Array[Combatant] = _receivers(battle, c, effect, target, place)
	if effect.does == AbilityEffect.Does.PUSH:
		# At a wall each takes the first free place: so they keep their order.
		receivers.sort_custom(_is_farther.bind(c.x))
	for receiver: Combatant in receivers:
		# Worked out before any of them, so one that a passive set off by an earlier receiver
		# has killed is passed over: nothing but a revive lands on the dead.
		if receiver.is_alive() != reviving:
			_apply(battle, c, ability, effect, receiver, chain, kept)


## Whether [param one] stands farther from [param place] than [param other] does; of two as far off
## it is the one with the lower id.
static func _is_farther(one: Combatant, other: Combatant, place: float) -> bool:
	var apart: float = absf(one.x - place) - absf(other.x - place)
	return apart > 0.0 if apart != 0.0 else one.id < other.id


## The passives of [param c] that multiply the ordinary strike it is landing on [param target]
## now (see [method AbilityDef.boosts_strike]), each counted and rolled as [method fire] does; none
## for a strike that waits on the stopped.
static func strike_boosts(battle: Battle, c: Combatant, target: Combatant) -> Array[AbilityDef]:
	var boosts: Array[AbilityDef] = []
	if c.abilities.is_empty() or not target.is_alive():
		return boosts
	if target.has_status(AbilityEffect.Status.STOPPED):
		return boosts
	for ability: AbilityDef in c.abilities:
		if not ability.boosts_strike():
			continue
		var counts: bool = ability.trigger == AbilityDef.Trigger.LANDS_HIT
		counts = counts or ability.trigger == AbilityDef.Trigger.EVERY_NTH_STRIKE
		if counts and _answers(battle, c, ability, ability.trigger, 0.0):
			if ability.once_per_fight:
				c.spent[ability.id] = true
			boosts.append(ability)
	return boosts


## Rolls whether [param blow] of [param source]'s that is not critical becomes so, if a keen status
## is on [param source], and notes how much of the chance that made it critical is that status's:
## its own chance was [param own].
static func sharpen(battle: Battle, source: Combatant, blow: Blow, own: float) -> void:
	var keen: CombatStatus = source.status(AbilityEffect.Status.KEEN)
	if keen == null:
		return
	if not blow.critical:
		blow.critical = battle.roll_chance(keen.amount)
	if blow.critical:
		var added: float = maxf(1.0 - own, 0.0) * keen.amount
		blow.keen = added / (own + added)


## Every fighter's passives that answer to the fight starting.
static func fight_starts(battle: Battle) -> void:
	for c: Combatant in battle.fighters():
		fire(battle, c, AbilityDef.Trigger.FIGHT_STARTS, c)


## The passives set off by [param blow] of [param source]'s on [param target], whose share of
## health was [param before] and is [param left] by this damage alone: what a passive set off here
## does to it after is answered as that passive's own damage. Landing a hit or a crit, and being
## hit, answer ordinary strikes and actions only; falling below a share, a kill and an ally's
## death answer any damage, a passive's or a status's too, so passives can set off passives:
## [constant MAX_CHAIN] limits how deep, [member Blow.chain] being how deep the damage already is.
static func after_damage(
	battle: Battle, source: Combatant, target: Combatant, before: float, left: float, blow: Blow
) -> void:
	var chain: int = blow.chain
	if blow.is_struck():
		fire(battle, source, AbilityDef.Trigger.LANDS_HIT, target, 0.0, chain)
		if blow.critical:
			fire(battle, source, AbilityDef.Trigger.LANDS_CRIT, target, 0.0, chain)
		fire(battle, target, AbilityDef.Trigger.IS_HIT, source, 0.0, chain)
	if left > 0.0:
		fire(battle, target, AbilityDef.Trigger.FALLS_BELOW, target, before, chain, left)
		return
	fire(battle, source, AbilityDef.Trigger.KILLS, target, 0.0, chain)
	for ally: Combatant in battle.aim.allies_of(target):
		if ally != target:
			fire(battle, ally, AbilityDef.Trigger.ALLY_DIES, target, 0.0, chain)


## Uses each of [param owner]'s passives that answer to [param trigger], on [param target].
## [param before] and [param left] are the owner's share of health before and after the damage, for
## FALLS_BELOW. A passive
## that lands on nobody is not used, and a once-a-fight one is not spent by it. [param chain] is
## how many passives deep the moment already is: each passive used goes one deeper, and none is
## used [constant MAX_CHAIN] deep.
static func fire(
	battle: Battle,
	owner: Combatant,
	trigger: AbilityDef.Trigger,
	target: Combatant,
	before: float = 0.0,
	chain: int = 0,
	left: float = 0.0
) -> void:
	if owner.abilities.is_empty() or not owner.is_alive() or chain >= MAX_CHAIN:
		return
	for ability: AbilityDef in owner.abilities:
		if ability.boosts_strike() or not _answers(battle, owner, ability, trigger, before, left):
			continue
		if use(battle, owner, ability, target, true, chain + 1) and ability.once_per_fight:
			owner.spent[ability.id] = true


## True if [param owner]'s passive [param ability] answers [param trigger] now: its count of
## strikes or share of health is right, it is not spent, and its chance came up.
static func _answers(
	battle: Battle,
	owner: Combatant,
	ability: AbilityDef,
	trigger: AbilityDef.Trigger,
	before: float,
	left: float = 0.0
) -> bool:
	if ability.is_action() or ability.trigger != trigger:
		return false
	if trigger == AbilityDef.Trigger.EVERY_NTH_STRIKE:
		if owner.strikes % maxi(ability.trigger_every, 1) != 0:
			return false
	if trigger == AbilityDef.Trigger.FALLS_BELOW:
		var share: float = ability.trigger_share
		if before < share or left >= share or owner.health_fraction() >= share:
			return false
	if ability.once_per_fight and owner.spent.has(ability.id):
		return false
	return ability.chance >= 1.0 or battle.roll_chance(ability.chance)


static func _condition_holds(
	battle: Battle, c: Combatant, ability: AbilityDef, target: Combatant
) -> bool:
	match ability.condition:
		AbilityDef.Condition.ALLY_BELOW, AbilityDef.Condition.OTHER_ALLY_BELOW:
			var others: bool = ability.condition == AbilityDef.Condition.OTHER_ALLY_BELOW
			for ally: Combatant in battle.aim.allies_of(c):
				if others and ally == c:
					continue
				if ally.is_alive() and ally.health_fraction() < ability.condition_share:
					return true
			return false
		AbilityDef.Condition.SELF_BELOW:
			return c.health_fraction() < ability.condition_share
		AbilityDef.Condition.ENEMIES_AT_LEAST:
			var alive: int = 0
			for enemy: Combatant in battle.aim.enemies_of(c):
				if enemy.is_alive():
					alive += 1
			return alive >= ability.condition_count
		AbilityDef.Condition.ENEMY_WITHIN:
			for enemy: Combatant in battle.aim.enemies_of(c):
				var near: bool = absf(enemy.x - c.x) <= ability.condition_tiles + Battle.EPSILON
				if near and enemy.is_alive() and not battle.aim.untouchable(c, enemy):
					return true
			return false
		AbilityDef.Condition.TARGET_BELOW:
			return target.health_fraction() < ability.condition_share
		AbilityDef.Condition.KEPT_AT_LEAST:
			var enough: float = ability.condition_share * c.max_health
			return c.memory.kept >= enough - Battle.EPSILON
	return true


## The one fighter [param effect] of [param c]'s, used on [param target], would find now: its
## target, the fighter itself, or the one its [member AbilityEffect.lands] names; null when there
## is none, and for an effect that finds everyone of a side or a place. One on its target's striker
## has that enemy for its target once it is settled who that is ([Past]).
static func one_found(
	battle: Battle, c: Combatant, effect: AbilityEffect, target: Combatant
) -> Combatant:
	match effect.lands:
		AbilityEffect.Lands.TARGET:
			return target
		AbilityEffect.Lands.SELF:
			return c
		AbilityEffect.Lands.NEAREST_ENEMY:
			return battle.aim.nearest_enemy(c)
		AbilityEffect.Lands.STRONGEST_ENEMY:
			return battle.aim.best_enemy(c, AbilityDef.Aim.STRONGEST_ENEMY)
		AbilityEffect.Lands.ANOTHER:
			return battle.aim.another(c, target)
		AbilityEffect.Lands.ITS_STRIKER:
			return target if target.team != c.team else battle.aim.striker_of(c, target)
	return null


## True if [param effect] of [param c]'s, used on [param target], would land on [param receiver]
## now: on the living, or for a revive on the fallen of the fighter's own side who has not been
## stood up in this fight; never, if it hurts, on an enemy that is untouchable, nor for a blow that
## happens again or is undone on one who remembers none. One that lands on the floor lands around
## [param place]. It changes nothing and builds nothing.
static func lands_on(
	battle: Battle,
	c: Combatant,
	effect: AbilityEffect,
	target: Combatant,
	receiver: Combatant,
	place: float
) -> bool:
	var by_place: bool = false
	var center: float = c.x
	match effect.lands:
		AbilityEffect.Lands.AROUND_TARGET, AbilityEffect.Lands.GROUND:
			if receiver.team != target.team:
				return false
			by_place = true
			center = place if effect.lands == AbilityEffect.Lands.GROUND else target.x
		AbilityEffect.Lands.ALLIES:
			if receiver.team != c.team:
				return false
			by_place = effect.radius > 0.0
		AbilityEffect.Lands.ENEMIES:
			if receiver.team == c.team:
				return false
			by_place = effect.radius > 0.0
		_:
			if receiver != one_found(battle, c, effect, target):
				return false
	if by_place and absf(receiver.x - center) > effect.radius + Battle.EPSILON:
		return false
	if effect.does == AbilityEffect.Does.REVIVE:
		if receiver.is_alive() or receiver.team != c.team or receiver.memory.stood_up:
			return false
	elif not receiver.is_alive():
		return false
	match effect.does:
		AbilityEffect.Does.REPEAT:
			return receiver.memory.to_repeat(effect.best) != null
		AbilityEffect.Does.UNDO:
			return not receiver.memory.hurts.is_empty()
	return effect.is_helpful() or not battle.aim.untouchable(c, receiver)


## Whom [param effect] lands on ([method lands_on]), in the order of their side.
static func _receivers(
	battle: Battle, c: Combatant, effect: AbilityEffect, target: Combatant, place: float
) -> Array[Combatant]:
	var pool: Array[Combatant] = []
	match effect.lands:
		AbilityEffect.Lands.AROUND_TARGET, AbilityEffect.Lands.GROUND:
			pool = battle.aim.allies_of(target)
		AbilityEffect.Lands.ALLIES:
			pool = battle.aim.allies_of(c)
		AbilityEffect.Lands.ENEMIES:
			pool = battle.aim.enemies_of(c)
		_:
			var one: Combatant = one_found(battle, c, effect, target)
			if one != null:
				pool = [one]
	var found: Array[Combatant] = []
	for receiver: Combatant in pool:
		if lands_on(battle, c, effect, target, receiver, place):
			found.append(receiver)
	return found


## What the size of an effect of [param user]'s on [param receiver] is a multiple of: [param scale],
## [param kept] being the kept damage its ability spent.
static func measure(
	scale: AbilityEffect.Scale, user: Combatant, receiver: Combatant, kept: int
) -> float:
	match scale:
		AbilityEffect.Scale.FIGHTER_DAMAGE:
			return user.damage
		AbilityEffect.Scale.FIGHTER_HEALING:
			return user.heal_power
		AbilityEffect.Scale.KEPT:
			return kept
	return receiver.max_health


static func _apply(
	battle: Battle,
	c: Combatant,
	ability: AbilityDef,
	effect: AbilityEffect,
	receiver: Combatant,
	chain: int,
	kept: int
) -> void:
	match effect.does:
		AbilityEffect.Does.DAMAGE:
			var blow: Blow = _blow_of(c, ability, effect, receiver, chain)
			_strike_with(battle, c, effect, receiver, blow, kept)
		AbilityEffect.Does.HEAL:
			var base: float = measure(effect.scale, c, receiver, kept)
			var healed: int = roundi(base * effect.multiplier)
			battle.heal(c, receiver, healed, ability.id, -1, effect.comes_later())
		AbilityEffect.Does.PUSH:
			battle.push(c, receiver, effect.push_tiles)
		AbilityEffect.Does.REVIVE:
			battle.revive(c, receiver, effect.revive_share)
		AbilityEffect.Does.STATUS:
			BattleStatuses.apply(battle, c, receiver, effect, ability.id, kept)
		AbilityEffect.Does.REPEAT:
			var first: Blow = receiver.memory.to_repeat(effect.best)
			if first == null:
				return
			var struck: Combatant = battle.combatant(first.target_id)
			if not struck.is_alive():
				struck = battle.aim.nearest_enemy(receiver)
			if struck != null:
				var blow: Blow = _blow_of(c, ability, effect, struck, chain)
				blow.critical = first.critical
				_strike_again(battle, c, struck, blow, first.amount * effect.multiplier)


## [param undone], one landing's blows, never happened, by [param effect] of [param c]'s
## [param ability]: each ally of them that still stands is healed by what its blow took, and whoever
## feels that instead takes as much, times the effect's multiplier.
static func undo(
	battle: Battle,
	c: Combatant,
	ability: AbilityDef,
	effect: AbilityEffect,
	undone: Array[Undone],
	chain: int
) -> void:
	for each: Undone in undone:
		var ally: Combatant = battle.combatant(each.blow.target_id)
		if not ally.is_alive():
			continue
		battle.heal(c, ally, each.blow.took, ability.id, -1, effect.comes_later())
		if each.felt_by != null:
			var blow: Blow = _blow_of(c, ability, effect, each.felt_by, chain)
			_strike_again(battle, c, each.felt_by, blow, each.blow.took * effect.multiplier)


## A blow of [param effect] of [param c]'s [param ability] for [param receiver], its damage still to
## say.
static func _blow_of(
	c: Combatant, ability: AbilityDef, effect: AbilityEffect, receiver: Combatant, chain: int
) -> Blow:
	var via: Battle.Via = Battle.Via.ACTION if ability.is_action() else Battle.Via.PASSIVE
	var blow := Blow.new(c, receiver, via)
	blow.by = ability.id
	blow.chain = chain
	blow.later = effect.comes_later()
	return blow


## [param blow] of a DAMAGE [param effect] of [param c]'s strikes [param receiver].
static func _strike_with(
	battle: Battle, c: Combatant, effect: AbilityEffect, receiver: Combatant, blow: Blow, kept: int
) -> void:
	blow.critical = effect.critical
	if not effect.critical:
		sharpen(battle, c, blow, 0.0)
	var amount: float = measure(effect.damage_from, c, receiver, kept) * effect.multiplier
	if receiver.health_fraction() < effect.low_health_below:
		amount *= effect.low_multiplier
	amount *= c.dealt_multiplier()
	if blow.critical:
		amount *= Blow.CRITICAL
	if not effect.ignores_armor:
		amount -= receiver.armor
	amount *= receiver.taken_multiplier()
	blow.amount = maxi(1, roundi(amount))
	var dealt: int = battle.land_blow(c, receiver, blow)
	if effect.life_steal > 0.0 and dealt > 0 and c.is_alive():
		battle.heal(c, c, roundi(dealt * effect.life_steal), blow.by, -1, blow.later)


## [param blow] of [param c]'s strikes [param struck] for [param amount] and no more or less: it is
## one that has happened, so nothing on either of them changes it.
static func _strike_again(
	battle: Battle, c: Combatant, struck: Combatant, blow: Blow, amount: float
) -> void:
	blow.again = true
	blow.amount = maxi(1, roundi(amount))
	battle.land_blow(c, struck, blow)

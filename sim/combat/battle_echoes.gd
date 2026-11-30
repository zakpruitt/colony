class_name BattleEchoes
extends RefCounted
## The rules of effects that come later ([method AbilityEffect.comes_later]): an effect that waits,
## repeats or lands on the floor is laid as its ability lands and kept in [member Battle.echoes]
## until its last landing. Each landing is worked out as it happens, as an action's effect is:
## the user's damage and statuses then, the receivers standing then, the passives it sets off.
## Stateless: what waits lives on the [Battle].


## One effect laid and still to land.
class Echo:
	extends RefCounted
	## The fighter who used the ability; it lands even if this one has fallen since.
	var user: Combatant
	var ability: AbilityDef
	## The effect's place in [member AbilityDef.effects] of [member ability].
	var index: int
	var target: Combatant
	## For a floor effect: where the target stood as the ability landed, in tiles.
	var place: float
	var chain: int
	## The tick of the next landing.
	var due: int
	## Landings still to come.
	var left: int
	## Ticks between one landing and the next.
	var every: int


## [param c]'s [param ability] has landed on [param target]: its effect at [param index] is laid
## (EFFECT_LAID, its life the ticks to its last landing) and lands first after its delay; with
## no delay, at once. [param chain] is how many passives deep the use was.
static func lay(
	battle: Battle, c: Combatant, ability: AbilityDef, index: int, target: Combatant, chain: int
) -> void:
	var effect: AbilityEffect = ability.effects[index]
	var echo := Echo.new()
	echo.user = c
	echo.ability = ability
	echo.index = index
	echo.target = target
	echo.place = target.x
	echo.chain = chain
	var wait: int = Combatant.seconds_to_ticks(effect.delay) if effect.delay > 0.0 else 0
	echo.every = Combatant.seconds_to_ticks(effect.every)
	echo.left = maxi(effect.repeats, 1)
	echo.due = battle.tick + wait
	var laid: SimEvent = battle.record(
		SimEvent.Kind.EFFECT_LAID, c.id, index, wait + (echo.left - 1) * echo.every
	)
	laid.ability_id = ability.id
	laid.x = _centre(battle, echo, effect)
	laid.radius = _size(effect)
	if wait == 0:
		_land(battle, echo)
	if echo.left > 0:
		battle.echoes.append(echo)


## Lands every effect due this tick, in the order they were laid, and keeps those with landings
## still to come in that order.
static func pulse(battle: Battle) -> void:
	var waiting: Array[Echo] = battle.echoes
	var count: int = waiting.size()
	var kept: int = 0
	for i: int in count:
		var echo: Echo = waiting[i]
		if echo.due <= battle.tick:
			_land(battle, echo)
		if echo.left > 0:
			waiting[kept] = echo
			kept += 1
	# Any laid while these landed follow them.
	for i: int in range(count, waiting.size()):
		waiting[kept] = waiting[i]
		kept += 1
	waiting.resize(kept)


## Drops everything still waiting, with no event: it lands on no one.
static func clear(battle: Battle) -> void:
	battle.echoes.clear()


## One landing of [param echo]: EFFECT_LANDED, then the effect on everyone it finds now. One
## aimed at its target lands on nobody, and is not told, once the target is dead or gone.
static func _land(battle: Battle, echo: Echo) -> void:
	var effect: AbilityEffect = echo.ability.effects[echo.index]
	echo.left -= 1
	echo.due += echo.every
	var aimed: bool = effect.lands == AbilityEffect.Lands.TARGET
	aimed = aimed or effect.lands == AbilityEffect.Lands.AROUND_TARGET
	if aimed and not _standing(battle, echo.target):
		return
	var landed: SimEvent = battle.record(SimEvent.Kind.EFFECT_LANDED, echo.user.id, echo.index)
	landed.ability_id = echo.ability.id
	landed.x = _centre(battle, echo, effect)
	landed.radius = _size(effect)
	BattleAbilities.land(
		battle, echo.user, echo.ability, effect, echo.target, echo.chain, echo.place
	)


## Where [param effect] is centred now: the floor's place, its target, the nearest enemy, or the
## user.
static func _centre(battle: Battle, echo: Echo, effect: AbilityEffect) -> float:
	match effect.lands:
		AbilityEffect.Lands.GROUND:
			return echo.place
		AbilityEffect.Lands.TARGET, AbilityEffect.Lands.AROUND_TARGET:
			return echo.target.x
		AbilityEffect.Lands.NEAREST_ENEMY:
			var nearest: Combatant = battle.nearest_enemy(echo.user)
			if nearest != null:
				return nearest.x
	return echo.user.x


## How far [param effect] reaches from its centre, in tiles: 0 for one that lands on a single
## fighter.
static func _size(effect: AbilityEffect) -> float:
	match effect.lands:
		AbilityEffect.Lands.TARGET, AbilityEffect.Lands.SELF, AbilityEffect.Lands.NEAREST_ENEMY:
			return 0.0
	return effect.radius


## True if [param c] is alive and still in the fight.
static func _standing(battle: Battle, c: Combatant) -> bool:
	return c.is_alive() and battle.combatant(c.id) == c

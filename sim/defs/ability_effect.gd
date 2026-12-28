class_name AbilityEffect
extends Resource
## One thing an ability does: where it lands and what it does there.
## Kept as a sub-resource of its [AbilityDef], so one ability is one .tres file.

## Where the effect lands.
enum Lands {
	TARGET,  ## the ability's target
	AROUND_TARGET,  ## everyone of the target's side within [member radius] of it, the target too
	SELF,  ## the fighter itself
	ALLIES,  ## every ally, the fighter too; within [member radius] of the fighter if above 0
	ENEMIES,  ## every enemy; within [member radius] of the fighter if above 0
	NEAREST_ENEMY,  ## the enemy nearest the fighter, as an ordinary strike would choose it
	## everyone of the target's side within [member radius] of where the target stood when the
	## ability landed, found anew at each landing; the place stays where it was
	GROUND,
	STRONGEST_ENEMY,  ## the enemy with the most health left, the target or not
	## one more of the target's side, never the target: of the fighter's enemies the one nearest to
	## the target, of its own side the one with the lowest share of its health
	ANOTHER,
	## the enemy whose blow on the target, an ally, the ability undoes, else the one whose strike or
	## action last took health or shield from it; the nearest enemy when that one has fallen or there
	## was none. Who that is is settled before any of the ability lands: if it falls after that, this
	## lands on nobody
	ITS_STRIKER,
}

## What the effect does to each receiver.
enum Does {
	DAMAGE,
	HEAL,
	PUSH,
	REVIVE,  ## a fighter is stood up at most once in a fight
	STATUS,
	## The last blow the receiver, an ally, dealt in this fight ([member best]: the hardest) happens
	## again, from the fighter: as much damage, times [member multiplier], on the same enemy, or on
	## the one nearest the receiver when that one has fallen.
	REPEAT,
	## The last strike or action's blow that took health from the receiver, an ally, never happened:
	## it is healed by what the blow took, and the enemy who dealt it, or the nearest one when that
	## one has fallen, takes as much, times [member multiplier], from the fighter. Which blow and
	## which enemy are settled before any of the ability lands, for a later landing too: an enemy
	## that falls after that has nobody in its place.
	UNDO,
}

## What the size of an effect is a multiple of: a blow's by [member damage_from], a heal's or a
## status's in points (shield, burning, bleeding, mending) by [member scale].
enum Scale {
	FIGHTER_DAMAGE,  ## the fighter's damage
	FIGHTER_HEALING,  ## the fighter's healing power
	RECEIVER_MAX_HEALTH,  ## the receiver's maximum health
	## the damage the fighter, a hero, has kept ([member FightMemory.kept]): the ability spends it
	## all as it lands, for every effect it measures
	KEPT,
}

## The lasting effects an ability can leave on a fighter. Each status's [member amount] means:
## [br]- STUNNED: nothing.
## [br]- SHIELDED: damage absorbed, times [member scale].
## [br]- BURNING, BLEEDING: damage each second (ignoring armor), times [member scale].
## [br]- MENDING: healing each second, times [member scale].
## [br]- HASTED (below 1), SLOWED (above 1): the wait after a strike before the next wind-up is
## multiplied by it; the wind-up is not.
## [br]- MIGHTY (above 1), WEAKENED (below 1): damage dealt by strikes, actions and passives is
## multiplied by it; what burning and bleeding deal is not.
## [br]- MARKED (above 1): damage taken, from statuses too, is multiplied by it.
## [br]- NIMBLE (0 to 1): the chance an ordinary strike misses.
## [br]- UNTOUCHABLE: nothing. No strike, action, passive or status damage from an enemy lands
## on it, and enemies aim at someone else while anyone else on its side stands; the party's tank
## draws the monsters all the same ([method BattleAim.nearest_enemy]).
## [br]- KEEN (0 to 1): the chance that a blow of its own (a strike's, an action's or a passive's)
## that is not critical becomes so.
## [br]- BLINDED (0 to 1): the chance its ordinary strike at an enemy misses.
## [br]- STOPPED (1 or more): the bearer does nothing, and every blow that would land on it, a
## status's too, waits; as the status ends they land in turn, each this many times as hard.
enum Status {
	STUNNED,
	SHIELDED,
	BURNING,
	BLEEDING,
	MENDING,
	HASTED,
	SLOWED,
	MIGHTY,
	WEAKENED,
	MARKED,
	NIMBLE,
	UNTOUCHABLE,
	KEEN,
	BLINDED,
	STOPPED,
}

## Statuses that help their bearer; the others hurt it.
const _HELPFUL: Array[Status] = [
	Status.SHIELDED,
	Status.MENDING,
	Status.HASTED,
	Status.MIGHTY,
	Status.NIMBLE,
	Status.UNTOUCHABLE,
	Status.KEEN,
]
## Statuses whose amount is a number of points, measured by [member scale].
const IN_POINTS: Array[Status] = [Status.SHIELDED, Status.BURNING, Status.BLEEDING, Status.MENDING]
## Statuses that hurt or mend each second, and so add up ([CombatStatus.Dose]).
const EACH_SECOND: Array[Status] = [Status.BURNING, Status.BLEEDING, Status.MENDING]
## Statuses whose bearer does nothing, and loses the wind-up it was in.
const HOLDING: Array[Status] = [Status.STUNNED, Status.STOPPED]
## Where an effect may land that reaches as far as [member radius]; the others land on one fighter.
const BY_RADIUS: Array[Lands] = [Lands.AROUND_TARGET, Lands.ALLIES, Lands.ENEMIES, Lands.GROUND]

@export var lands: Lands = Lands.TARGET
## Tiles. For AROUND_TARGET, ALLIES and ENEMIES; 0 means only the target, or everyone.
@export var radius: float = 0.0
@export var does: Does = Does.DAMAGE
## DAMAGE: the multiple of [member damage_from]. HEAL: the multiple of [member scale]. REPEAT and
## UNDO: the multiple of the blow.
@export var multiplier: float = 1.0
## DAMAGE: armor does not reduce it.
@export var ignores_armor: bool = false
## DAMAGE: what [member multiplier] multiplies; never the receiver's maximum health.
@export var damage_from: Scale = Scale.FIGHTER_DAMAGE
## DAMAGE, an action's only: every blow of it is critical.
@export var critical: bool = false
## DAMAGE: below this share of health (0 for never) the target takes [member low_multiplier] more.
@export var low_health_below: float = 0.0
@export var low_multiplier: float = 1.0
## DAMAGE: the fighter heals this share of what was dealt.
@export var life_steal: float = 0.0
## DAMAGE, on an EVERY_NTH_STRIKE or LANDS_HIT passive only: rather than a hit of its own, the
## ordinary strike that set it off is [member multiplier] times as strong, and
## [member life_steal] is a share of that whole strike. Then it never fires on a miss.
@export var on_strike: bool = false
## HEAL and the statuses in points: what [member multiplier] or [member amount] multiplies.
@export var scale: Scale = Scale.FIGHTER_HEALING
## PUSH: tiles away from the fighter.
@export var push_tiles: float = 0.0
## REVIVE: the share of maximum health the ally stands up with.
@export var revive_share: float = 0.0
## REPEAT: the hardest blow the receiver has dealt in this fight, not its last.
@export var best: bool = false
## STATUS: which one, for how long, and how strong (see [enum Status]).
@export var status: Status = Status.STUNNED
@export var seconds: float = 0.0
@export var amount: float = 0.0
## Seconds after its ability lands that the effect first lands. An action's only.
@export var delay: float = 0.0
## How many times the effect lands in all, the first at [member delay]. An action's only.
@export var repeats: int = 1
## Seconds between one landing and the next, when [member repeats] is above 1.
@export var every: float = 0.0


## True if this effect does not simply land once on fighters as its ability lands: it waits,
## repeats or lands on the floor ([BattleEchoes] lands it).
func comes_later() -> bool:
	return delay > 0.0 or repeats > 1 or lands == Lands.GROUND


## True if this effect helps whoever it lands on; false if it hurts them.
func is_helpful() -> bool:
	match does:
		Does.HEAL, Does.REVIVE, Does.REPEAT, Does.UNDO:
			return true
		Does.STATUS:
			return status in _HELPFUL
	return false


## True if the size of what this effect does is a multiple of [param by].
func is_measured_by(by: Scale) -> bool:
	match does:
		Does.DAMAGE:
			return damage_from == by
		Does.HEAL:
			return scale == by
		Does.STATUS:
			return scale == by and status in IN_POINTS
	return false


## One line per problem; empty when the effect can do something. [param heros] says that it is a
## hero's: nobody else keeps the damage it takes.
func validate(heros: bool = false) -> PackedStringArray:
	var problems := PackedStringArray()
	if radius < 0.0:
		problems.append("radius %s is negative" % radius)
	if is_measured_by(Scale.KEPT) and not heros:
		problems.append("an effect measured by kept damage is a hero's alone")
	problems.append_array(_timing_problems())
	problems.append_array(_misplaced())
	match does:
		Does.DAMAGE:
			if damage_from == Scale.RECEIVER_MAX_HEALTH:
				problems.append("damage_from is never the receiver's maximum health")
			if multiplier <= 0.0:
				problems.append("damage multiplier %s is not positive" % multiplier)
			if low_health_below < 0.0 or low_health_below >= 1.0:
				problems.append("low_health_below %s is outside 0 to 1" % low_health_below)
			if low_health_below > 0.0 and low_multiplier <= 1.0:
				problems.append("low_multiplier %s adds nothing" % low_multiplier)
			if life_steal < 0.0 or life_steal > 1.0:
				problems.append("life_steal %s is outside 0 to 1" % life_steal)
			if on_strike and (low_health_below > 0.0 or ignores_armor or lands != Lands.TARGET):
				problems.append("a multiplied strike lands on its target, with no other bonus")
			if on_strike and damage_from != Scale.FIGHTER_DAMAGE:
				problems.append("a multiplied strike comes from the fighter's damage alone")
		Does.HEAL:
			if multiplier <= 0.0:
				problems.append("heal multiplier %s is not positive" % multiplier)
			if scale == Scale.FIGHTER_DAMAGE:
				problems.append("a heal is a multiple of healing power or maximum health")
		Does.PUSH:
			if push_tiles <= 0.0:
				problems.append("push_tiles %s is not positive" % push_tiles)
		Does.REVIVE:
			if revive_share <= 0.0 or revive_share > 1.0:
				problems.append("revive_share %s is outside 0 to 1" % revive_share)
		Does.STATUS:
			problems.append_array(_status_problems())
		Does.REPEAT, Does.UNDO:
			if multiplier <= 0.0:
				problems.append("a blow's multiplier %s is not positive" % multiplier)
	return problems


## The problems of when and where the effect lands: its delay, its repeats and the floor.
func _timing_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	if delay < 0.0:
		problems.append("delay %s is negative" % delay)
	if repeats < 1:
		problems.append("repeats %d is below 1" % repeats)
	if repeats > 1 and every <= 0.0:
		problems.append("it repeats, but every %s is not above 0" % every)
	if lands == Lands.GROUND and radius <= 0.0:
		problems.append("it lands on the floor, but radius %s is not above 0" % radius)
	if comes_later() and does == Does.REVIVE:
		problems.append("a revive lands at once, never later or on the floor")
	if comes_later() and on_strike:
		problems.append("a multiplied strike lands with the strike, never later or on the floor")
	return problems


## The fields that are set and mean nothing for what the effect does.
func _misplaced() -> PackedStringArray:
	var problems := PackedStringArray()
	if does != Does.DAMAGE and damage_from != Scale.FIGHTER_DAMAGE:
		problems.append("damage_from is set on an effect that is not DAMAGE")
	if does != Does.DAMAGE and critical:
		problems.append("critical is set on an effect that is not DAMAGE")
	if does != Does.REPEAT and best:
		problems.append("best is set on an effect that is not REPEAT")
	return problems


func _status_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	var label: String = str(Status.keys()[status]).to_lower()
	if seconds <= 0.0:
		problems.append("%s lasts %s seconds" % [label, seconds])
	var fine: bool = true
	match status:
		Status.SHIELDED, Status.BURNING, Status.BLEEDING, Status.MENDING:
			fine = amount > 0.0
		Status.MIGHTY:
			fine = amount > 1.0
		Status.SLOWED, Status.MARKED:
			fine = amount > 1.0
		Status.HASTED, Status.WEAKENED:
			fine = amount > 0.0 and amount < 1.0
		Status.NIMBLE, Status.KEEN, Status.BLINDED:
			fine = amount > 0.0 and amount <= 1.0
		Status.STOPPED:
			fine = amount >= 1.0
	if not fine:
		problems.append("%s amount %s does nothing" % [label, amount])
	return problems

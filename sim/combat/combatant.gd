class_name Combatant
extends RefCounted
## One fighter in a battle, made from a hero class or a monster definition.
##
## Durations from the data are turned into ticks once, here, so the battle
## only ever counts ticks. The wait between strikes may be a part of a tick longer than a whole
## number of them, which [method take_wait] makes good over the strikes that follow.

enum Team { HEROES, MONSTERS }
enum State { IDLE, MOVING, WINDUP, DEAD }

## How much a monster's health and damage grow per level above its base_level (compounding). A
## guardian's damage grows by [constant GUARDIAN_DAMAGE_GROWTH] in its place.
const DEPTH_GROWTH: float = 1.12
## What a guardian's damage grows by for each level above the one it first stands at.
const GUARDIAN_DAMAGE_GROWTH: float = 1.08

var id: int
var team: Team
## The id of the HeroClassDef or MonsterDef this was made from.
var def_id: StringName
## A hero's, from its class. A monster has none, and nothing asks for it.
var role: HeroClassDef.Role
var level: int  # the hero's level, or the monster's
var x: float
var health: int
var max_health: int
var state: State = State.IDLE
## A monster crowned a champion ([Champions]): tougher, and worth more killed.
var champion: bool = false
## Id of the current target, or -1.
var target_id: int = -1

## Damage before the roll, crit and the target's armour.
var damage: int
var armor: int
var crit_chance: float
## Healing before the roll; 0 for those who do not heal.
var heal_power: int
## Whether its ordinary strike goes to a hurt ally first ([member HeroClassDef.strikes_mend]).
var strikes_mend: bool = false
## Tiles.
var attack_range: float
## Tiles per second.
var move_speed: float
var windup_ticks: int
## Ticks from a blow to the next wind-up, with no status on the fighter; not rounded.
var attack_interval: float

## Set by the battle: the tick the current wind-up strikes on.
var strike_tick: int = -1
## Set by the battle: the first tick a new attack may start on.
var ready_tick: int = 0

## What this fighter does beyond its strike, in the order that breaks a tie between actions ready
## as long as each other: a hero's loadout, in its class's order; for a monster its
## [member MonsterDef.abilities], none for most.
var abilities: Array[AbilityDef] = []
## Set by the battle: the action being wound up, or null for an ordinary strike.
var pending_action: AbilityDef = null
## Set by the battle: the id of the action this fighter walks up to someone to use, whose target
## it keeps until the action starts; empty if none, and for an action that reaches anywhere.
var chasing: StringName = &""
## Set by the battle: the statuses on this fighter, by [enum AbilityEffect.Status].
var statuses: Dictionary[int, CombatStatus] = {}
## Set by the battle: the tick each action is next ready on, by ability id.
var action_ready_tick: Dictionary[StringName, int] = {}
## Set by the battle: the once-a-fight passives that have fired.
var spent: Dictionary[StringName, bool] = {}
## The hero's own [member Hero.used], shared: its actions, least recently used first. The
## battle moves an action to its end when it is used.
var used: Array[StringName] = []
## Set by the battle: how many times this fighter was the source of an ABILITY_USED event this
## fight, by ability id.
var uses: Dictionary[StringName, int] = {}
## Set by the battle: ordinary strikes made this fight.
var strikes: int = 0
## Set by the battle: what the fighter remembers of this fight's blows.
var memory := FightMemory.new()
## Set by the battle: false from an action until the next swing lands (a strike or a heal), so
## an action is always followed by a plain swing.
var swung_since_action: bool = true
## The share of its first damage it gains each time its fury rises ([member MonsterDef.fury]).
var fury: float = 0.0
## Set by the battle: how many times its fury has risen in this fight ([method enrage]).
var rises: int = 0

## The part of a tick, at most half of one, that the waits so far fell short by; below 0 they went
## over.
var _tick_owed: float = 0.0
## The [member damage] it came into the fight with; of no meaning until its fury has risen.
var _calm_damage: int = 0


## A hero of class [param def] at [param hero_level] (1 or more).
static func from_hero(def: HeroClassDef, hero_level: int, combatant_id: int) -> Combatant:
	var c := Combatant.new()
	var growth: int = maxi(hero_level, 1) - 1
	c.id = combatant_id
	c.team = Team.HEROES
	c.def_id = def.id
	c.role = def.role
	c.level = hero_level
	c.max_health = def.max_health + def.health_per_level * growth
	c.damage = def.damage + def.damage_per_level * growth
	c.heal_power = def.heal_power + def.heal_per_level * growth
	c.strikes_mend = def.strikes_mend
	c._set_common(
		def.armor,
		def.crit_chance,
		def.attack_range,
		def.move_speed,
		def.windup,
		def.attack_interval
	)
	return c


## A monster [param def] at [param monster_level], a stage's level (see
## [method AreaDef.level_at]).
static func from_monster(def: MonsterDef, monster_level: int, combatant_id: int) -> Combatant:
	var c := Combatant.new()
	var above: int = maxi(monster_level - def.base_level, 0)
	c.id = combatant_id
	c.team = Team.MONSTERS
	c.def_id = def.id
	c.level = monster_level
	c.fury = def.fury
	var growth: float = GUARDIAN_DAMAGE_GROWTH if c.is_guardian() else DEPTH_GROWTH
	c.max_health = roundi(def.max_health * pow(DEPTH_GROWTH, above))
	c.damage = roundi(def.damage * pow(growth, above))
	c.heal_power = 0
	for ability_id: StringName in def.abilities:
		var ability: AbilityDef = Content.ability(ability_id)
		if ability != null:
			c.abilities.append(ability)
	c._set_common(
		def.armor,
		def.crit_chance,
		def.attack_range,
		def.move_speed,
		def.windup,
		def.attack_interval
	)
	return c


## Seconds of game time as the nearest whole number of ticks, at least [param least].
static func seconds_to_ticks(seconds: float, least: int = 1) -> int:
	return maxi(least, roundi(seconds * Simulation.TICKS_PER_SECOND))


## True until health reaches 0.
func is_alive() -> bool:
	return state != State.DEAD and health > 0


## True for a guardian: a monster with a fury.
func is_guardian() -> bool:
	return fury > 0.0


## Health as a fraction of the maximum, 0 to 1.
func health_fraction() -> float:
	if max_health <= 0:
		return 0.0
	return float(health) / max_health


## True if this fighter has the status [param kind] (an [enum AbilityEffect.Status]).
func has_status(kind: AbilityEffect.Status) -> bool:
	return statuses.has(kind)


## True if a status holds this fighter ([constant AbilityEffect.HOLDING]). Asked of everyone every
## tick, and most have none.
func is_held() -> bool:
	if statuses.is_empty():
		return false
	for kind: AbilityEffect.Status in AbilityEffect.HOLDING:
		if statuses.has(kind):
			return true
	return false


## The status [param kind] on this fighter, or null.
func status(kind: AbilityEffect.Status) -> CombatStatus:
	return statuses.get(kind, null)


## Makes this fighter strike [param times] as often: a wind-up and the wait after it take that much
## less time together, the wind-up in whole ticks and the wait what is left.
func quicken(times: float) -> void:
	var swing: float = plain_strike_ticks() / times
	windup_ticks = maxi(1, roundi(windup_ticks / times))
	attack_interval = maxf(1.0, swing - windup_ticks)


## The ticks to wait from a blow landing now to the next wind-up, after haste and slow: at least 1.
## Asked once a blow, as what rounding leaves over is put on the next wait.
func take_wait() -> int:
	var wait: float = attack_interval
	if not statuses.is_empty():
		wait *= _status_amount(AbilityEffect.Status.HASTED, 1.0)
		wait *= _status_amount(AbilityEffect.Status.SLOWED, 1.0)
	wait += _tick_owed
	var whole: int = maxi(1, roundi(wait))
	_tick_owed = clampf(wait - whole, -0.5, 0.5)
	return whole


## Ticks from one blow of a plain strike to the next, on average, with no status on the fighter and
## no action used: the interval is waited out from the blow, and the next wind-up starts after it.
func plain_strike_ticks() -> float:
	return windup_ticks + attack_interval


## Fights on with the numbers of [param now], the same hero as it would enter a fight now: its
## level, damage, healing, most health and speed. While it stands it is healed by the most health it
## gained if [param heals]; health over the new most is lost.
func grow_into(now: Combatant, heals: bool) -> void:
	if heals and is_alive():
		health += maxi(now.max_health - max_health, 0)
	level = now.level
	max_health = now.max_health
	health = mini(health, max_health)
	damage = now.damage
	heal_power = now.heal_power
	windup_ticks = now.windup_ticks
	attack_interval = now.attack_interval


## What the damage this fighter deals is multiplied by (mighty, weakened).
func dealt_multiplier() -> float:
	if statuses.is_empty():
		return 1.0
	var times: float = _status_amount(AbilityEffect.Status.MIGHTY, 1.0)
	return times * _status_amount(AbilityEffect.Status.WEAKENED, 1.0)


## Its fury has risen [param times] times in this fight: its [member damage], and so all it does by
## it from now on, is that much above what it came with ([method harder]).
func enrage(times: int) -> void:
	if rises == 0:
		_calm_damage = damage
	rises = times
	damage = roundi(_calm_damage * (1.0 + harder()))


## How much harder it hits than as the fight began, as a share: 0 until its fury rises.
func harder() -> float:
	return fury * rises


## What the damage this fighter takes is multiplied by (marked).
func taken_multiplier() -> float:
	return _status_amount(AbilityEffect.Status.MARKED, 1.0)


## Clears what one fight leaves on the fighter: statuses, the action in hand, cooldowns
## (each action ready at the start, or one cooldown in), once-a-fight passives, the uses counted,
## the strike count, what it remembers of the blows, the part of a tick its waits owe and what its
## fury added to its damage.
func reset_abilities() -> void:
	if rises > 0:
		damage = _calm_damage
		rises = 0
	pending_action = null
	uses.clear()
	chasing = &""
	statuses.clear()
	spent.clear()
	strikes = 0
	memory = FightMemory.new()
	swung_since_action = true
	_tick_owed = 0.0
	action_ready_tick.clear()
	for ability: AbilityDef in abilities:
		if ability.is_action():
			var wait: int = seconds_to_ticks(ability.cooldown, 0)
			action_ready_tick[ability.id] = 0 if ability.ready_at_start else wait


func _status_amount(kind: AbilityEffect.Status, otherwise: float) -> float:
	var found: CombatStatus = statuses.get(kind, null)
	return otherwise if found == null else found.amount


func _set_common(
	armor_in: int,
	crit_in: float,
	range_in: float,
	speed_in: float,
	windup_seconds: float,
	interval_seconds: float
) -> void:
	health = max_health
	armor = armor_in
	crit_chance = crit_in
	attack_range = range_in
	move_speed = speed_in
	windup_ticks = seconds_to_ticks(windup_seconds)
	attack_interval = seconds_to_ticks(interval_seconds)

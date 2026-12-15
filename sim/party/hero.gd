class_name Hero
extends RefCounted
## One member of the party: its class, level, XP, the health it carries between
## fights, its talents and its paragon points. Its fighting numbers come from its
## [HeroClassDef], times the party's camp upgrades, times its paragon points; it fights with
## the abilities of its talents: it takes its class's nodes ([member HeroClassDef.abilities]) and
## earns its points by [AbilityTree], and fights with its loadout.

## XP per level step: reaching level n takes (n - 1) * (_XP_STEP * n - _XP_DISCOUNT) in total.
const _XP_STEP: int = 25
## XP taken off each level step: the first levels come quickly, and the late ones cost nearly
## the full step.
const _XP_DISCOUNT: int = 30
## The last level a hero reaches.
const LEVEL_CAP: int = 100

var id: int
var class_id: StringName
var level: int = 1
var xp: int = 0
var health: int
## The party's camp upgrades, or null for none. Set by the [Party].
var upgrades: Upgrades
## This hero's actions in the order it last used them, least recent first; one never used is not
## in it. Each [method combatant] shares this very list, so a use in a fight is remembered after
## it (a tie between ready actions goes to the least recent). Change it in place, never replace it.
var used: Array[StringName] = []
## Counts every change to the nodes taken, so a view can tell its words are stale without copying
## [method talents] each frame.
var talents_changed: int = 0
## This hero's paragon points.
var paragon: Paragon

var _def: HeroClassDef
## The nodes this hero has taken, in the order taken.
var _talents: Array[StringName] = []
## What this hero fights with ([method AbilityTree.loadout]), worked out again only when
## [member talents_changed] moves past [member _loadout_at]: an augmented ability is a new resource
## each time it is built.
var _loadout: Array[AbilityDef] = []
var _loadout_at: int = -1


## A level-1 hero of class [param class_def] at full health.
func _init(hero_id: int, class_def: HeroClassDef) -> void:
	id = hero_id
	_def = class_def
	class_id = class_def.id
	paragon = Paragon.new(self)
	health = max_health()


## The class this hero was made from.
func def() -> HeroClassDef:
	return _def


## Health when full, at the hero's level.
func max_health() -> int:
	var base: int = _def.max_health + _def.health_per_level * (level - 1)
	var bonus: float = (
		_multiplier(UpgradeDef.Stat.HEALTH) * paragon.multiplier(TrainingDef.Stat.TOUGHNESS)
	)
	return roundi(base * bonus)


## True while health is above 0.
func is_alive() -> bool:
	return health > 0


## Total XP needed to be this level: (level - 1) * (_XP_STEP * level - _XP_DISCOUNT).
static func xp_for_level(level_number: int) -> int:
	return (level_number - 1) * (_XP_STEP * level_number - _XP_DISCOUNT)


## True once this hero is at [constant LEVEL_CAP].
func at_cap() -> bool:
	return false


## Adds XP and takes every level it pays for, healing by the health each level
## adds. Returns how many levels were gained.
func gain_xp(amount: int) -> int:
	xp += maxi(amount, 0)
	var gained: int = 0
	while xp >= xp_for_level(level + 1):
		var before: int = max_health()
		level += 1
		gained += 1
		health += max_health() - before
	return gained


## The microskills this hero has now: those of its class learned at or below its level,
## in the class's order.
func microskills() -> Array[StringName]:
	var learned: Array[StringName] = []
	for i: int in mini(_def.microskills.size(), _def.microskill_levels.size()):
		if level >= _def.microskill_levels[i]:
			learned.append(_def.microskills[i])
	return learned


## True if this hero has the microskill [param skill_id] at its level.
func has_microskill(skill_id: StringName) -> bool:
	return microskills().has(skill_id)


## A battle combatant for this hero, with the hero's id and current health, the party's
## upgrades and the hero's paragon points in its damage, healing power, maximum health and
## attack speed, fighting with its loadout.
func combatant() -> Combatant:
	var c: Combatant = Combatant.from_hero(_def, level, id)
	var power: float = (
		_multiplier(UpgradeDef.Stat.DAMAGE) * paragon.multiplier(TrainingDef.Stat.POWER)
	)
	c.damage = roundi(c.damage * power)
	c.heal_power = roundi(c.heal_power * power)
	c.max_health = max_health()
	c.health = clampi(health, 0, c.max_health)
	var quickness: float = paragon.multiplier(TrainingDef.Stat.QUICKNESS)
	if quickness != 1.0:
		c.attack_interval_ticks = Combatant.seconds_to_ticks(_def.attack_interval / quickness)
	c.abilities.append_array(_held_loadout())
	c.used = used
	return c


# --- Talents -------------------------------------------------------------------


## The nodes this hero has taken, in the order taken.
func talents() -> Array[StringName]:
	return _talents.duplicate()


## The talent points this hero has earned and not spent.
func talent_points() -> int:
	return maxi(TalentRules.points_at(_def, level) - _talents.size(), 0)


## True if this hero has an unspent talent point and [param ability_id] is in
## [method AbilityTree.open].
func can_take(ability_id: StringName) -> bool:
	return talent_points() > 0 and AbilityTree.open(_def, _talents).has(ability_id)


## Takes node [param ability_id] if [method can_take] allows it. Returns true if it did.
func take_talent(ability_id: StringName) -> bool:
	if not can_take(ability_id):
		return false
	_talents.append(ability_id)
	talents_changed += 1
	return true


## Sets this hero's nodes directly (loading a save, tests), with no checks.
func set_talents(taken: Array[StringName]) -> void:
	_talents = taken.duplicate()
	talents_changed += 1
	used.assign(used.filter(func(ability_id: StringName) -> bool: return _holds(ability_id)))


## Gives back every node: each talent point is unspent.
func reset_talents() -> void:
	_talents.clear()
	talents_changed += 1
	used.clear()


## True when this hero has taken a node or spent a paragon point.
func has_grown() -> bool:
	return not _talents.is_empty() or not paragon.is_empty()


## True if this hero may have used action [param ability_id]: one of its nodes, or its class's
## first ability.
func _holds(ability_id: StringName) -> bool:
	return (
		_talents.has(ability_id)
		or (not _def.abilities.is_empty() and _def.abilities[0] == ability_id)
	)


## The loadout of the nodes held now, worked out again only after they changed.
func _held_loadout() -> Array[AbilityDef]:
	if _loadout_at != talents_changed:
		_loadout = AbilityTree.loadout(_def, _talents)
		_loadout_at = talents_changed
	return _loadout


func _multiplier(stat: UpgradeDef.Stat) -> float:
	return upgrades.multiplier(stat) if upgrades != null else 1.0

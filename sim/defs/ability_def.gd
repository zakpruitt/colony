class_name AbilityDef
extends ContentDef
## Something a fighter does in battle beyond its ordinary strike: an action with a
## cooldown, or a passive that answers to what happens in the fight. Either has one or more
## [AbilityEffect]s, applied in order, a push after the others. One .tres file per ability, a
## hero's under res://data/abilities and a monster's under res://data/monster_abilities.

enum Kind { ACTION, PASSIVE }

## Whom an action aims at.
enum Aim {
	NEAREST_ENEMY,
	WEAKEST_ENEMY,
	FURTHEST_ENEMY,
	WEAKEST_ALLY,
	SELF,
	STRONGEST_ENEMY,  ## the enemy with the most health left
	## the hero of the damage role while it stands, then the ally other than the fighter with the
	## most damage, then the fighter
	DAMAGE_ALLY,
}

## What must hold for an action to be used.
enum Condition {
	NONE,
	ALLY_BELOW,  ## a living ally (the fighter too) below [member condition_share] of health
	SELF_BELOW,  ## the fighter below [member condition_share] of health
	ENEMIES_AT_LEAST,  ## at least [member condition_count] enemies alive
	## an enemy within [member condition_tiles] of the fighter; it does not walk to make it true
	ENEMY_WITHIN,
	TARGET_BELOW,  ## the one it aims at below [member condition_share] of health
	## a living ally other than the fighter below [member condition_share] of health
	OTHER_ALLY_BELOW,
	## the fighter has kept at least [member condition_share] of its maximum health in damage
	## ([member FightMemory.kept])
	KEPT_AT_LEAST,
}

## What sets a passive off, and what its target is.
enum Trigger {
	FIGHT_STARTS,  ## target: the fighter (an effect may land on the nearest enemy instead)
	LANDS_HIT,  ## an ordinary strike or an action's damage; target: the one struck
	LANDS_CRIT,  ## an ordinary strike or an action's damage that crits; target: the one struck
	KILLS,  ## target: the one killed
	IS_HIT,  ## by an ordinary strike or an action's damage; target: the striker
	FALLS_BELOW,  ## below [member trigger_share] of health; target: the fighter
	ALLY_DIES,  ## target: the fallen ally
	EVERY_NTH_STRIKE,  ## every [member trigger_every]th ordinary strike; target: the one struck
}

## The moves a fighter's body can perform for an ability, the one set that the data check and
## the view both read. Each is acted out in game/entities/character_moves.gd.
const MOVES: Array[StringName] = [
	&"leap",  ## jumps in an arc and comes down on the blow
	&"spin",  ## turns round with the weapon out
	&"dash",  ## a quick streak to the target and back
	&"heavy_swing",  ## a long draw back and a big follow-through
	&"throw",  ## the arm back over the shoulder, then a whip forward
	&"brace",  ## crouches behind the shield
	&"shout",  ## rears back and puffs up
	&"cast",  ## staff raised, lifting off the floor, then a thrust as it lands
	&"channel",  ## arms up and held, for the big spells
	&"prayer",  ## head bowed, then arms raised
	&"flourish",  ## a short hop and flick that does not stop what the fighter is doing
]
## The conditions that ask for a share of health, [member condition_share].
const OF_A_SHARE: Array[Condition] = [
	Condition.ALLY_BELOW,
	Condition.SELF_BELOW,
	Condition.TARGET_BELOW,
	Condition.OTHER_ALLY_BELOW,
	Condition.KEPT_AT_LEAST,
]
## How many augments an ability with a tree holds.
const AUGMENTS: int = 5
@export var id: StringName
@export var display_name: String
@export var description: String  # one line
## How the fighter's body acts it out, one of [constant MOVES]; a monster's may name none. A view
## hint only: no rule reads it and the state hash does not include it.
@export var move: StringName
@export var kind: Kind = Kind.ACTION
@export var effects: Array[AbilityEffect] = []
## The ability's tree: none (always so for a monster's), or exactly [constant AUGMENTS]. Their
## order is the order their effects are added in.
@export var augments: Array[AugmentDef] = []

@export_group("Action")
@export var cooldown: float = 0.0  # seconds, from when it lands
@export var windup: float = 0.3  # seconds
@export var ready_at_start: bool = false
@export var aim: Aim = Aim.NEAREST_ENEMY
## Tiles; the fighter walks into it, as for a strike. Ignored if [member anywhere] or aimed at SELF.
@export var reach: float = 1.0
@export var anywhere: bool = false
@export var condition: Condition = Condition.NONE
@export var condition_share: float = 0.0
@export var condition_count: int = 0
@export var condition_tiles: float = 0.0

@export_group("Passive")
@export var trigger: Trigger = Trigger.FIGHT_STARTS
@export var trigger_share: float = 0.0
@export var trigger_every: int = 0
@export var chance: float = 1.0
@export var once_per_fight: bool = false


## The augment of this ability with id [param augment_id], or null.
func augment(augment_id: StringName) -> AugmentDef:
	for each: AugmentDef in augments:
		if each != null and each.id == augment_id:
			return each
	return null


## This ability with the augments in [param taken] applied: its own effects changed as each says
## ([member AugmentDef.strengthens], [member AugmentDef.crits]), theirs after them, in the order the
## augments stand, and every effect with a radius above 0 wider by what they widen. An id that is
## not one of its augments is ignored; with none taken, the ability itself. The copy carries no
## augments, so augmenting it again changes nothing. The stored ability and its effects are never
## changed.
func augmented(taken: Array[StringName]) -> AbilityDef:
	var added: Array[AbilityEffect] = []
	var widen: float = 0.0
	var stronger: float = 1.0
	var crits: bool = false
	var any: bool = false
	for each: AugmentDef in augments:
		if each == null or not taken.has(each.id):
			continue
		any = true
		added.append_array(each.adds)
		widen += each.widens
		stronger *= 1.0 + each.strengthens
		crits = crits or each.crits
	if not any:
		return self
	var copy: AbilityDef = duplicate()
	var all: Array[AbilityEffect] = _own_changed(stronger, crits)
	all.append_array(added)
	if widen != 0.0:
		for i: int in all.size():
			if all[i] != null and all[i].radius > 0.0:
				var wider: AbilityEffect = all[i].duplicate()
				wider.radius += widen
				all[i] = wider
	copy.effects = all
	copy.augments = []
	return copy


## The ability's own effects, those that damage, heal or repeat a blow [param stronger] times as
## strong, and with [param crits] the last blow of them critical; copies of those it changes.
func _own_changed(stronger: float, crits: bool) -> Array[AbilityEffect]:
	var own: Array[AbilityEffect] = effects.duplicate()
	var last: int = _last_blow() if crits else -1
	for i: int in own.size():
		var stronger_too: bool = stronger != 1.0 and _strengthened(own[i])
		if i != last and not stronger_too:
			continue
		own[i] = own[i].duplicate()
		if stronger_too:
			own[i].multiplier *= stronger
		own[i].critical = own[i].critical or i == last
	return own


## True if an augment that strengthens the ability changes [param effect], one of its own.
static func _strengthened(effect: AbilityEffect) -> bool:
	if effect == null:
		return false
	return (
		effect.does
		in [AbilityEffect.Does.DAMAGE, AbilityEffect.Does.HEAL, AbilityEffect.Does.REPEAT]
	)


## The place in [member effects] of the one that deals the ability's last blow, by when it lands for
## the last time and then by their order; -1 when none deals damage.
func _last_blow() -> int:
	var last: int = -1
	var lands_at: float = 0.0
	for i: int in effects.size():
		var effect: AbilityEffect = effects[i]
		if effect == null or effect.does != AbilityEffect.Does.DAMAGE:
			continue
		var at: float = effect.delay + effect.every * (effect.repeats - 1)
		if last < 0 or at >= lands_at:
			last = i
			lands_at = at
	return last


## True if this ability is an action.
func is_action() -> bool:
	return kind == Kind.ACTION


## True if this passive multiplies the ordinary strike that sets it off (see
## [member AbilityEffect.on_strike]) rather than landing a hit of its own.
func boosts_strike() -> bool:
	if is_action():
		return false
	for effect: AbilityEffect in effects:
		if effect != null and effect.does == AbilityEffect.Does.DAMAGE and effect.on_strike:
			return true
	return false


## True if this ability's target is on the fighter's own side: an action aimed at an ally or
## itself, or a passive whose target is the fighter or a fallen ally.
func aims_at_ally() -> bool:
	if is_action():
		return aim in [Aim.WEAKEST_ALLY, Aim.SELF, Aim.DAMAGE_ALLY]
	return trigger in [Trigger.FIGHT_STARTS, Trigger.FALLS_BELOW, Trigger.ALLY_DIES]


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## One line per problem; empty when the ability can do something.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = DefChecks.naming_problems(
		id, display_name, description, "description"
	)
	var monsters: bool = Content.monster_ability_ids().has(id)
	if String(move).is_empty():
		if not monsters:
			problems.append("move is empty")
	elif not MOVES.has(move):
		problems.append("move %s is not one of %s" % [move, MOVES])
	problems.append_array(_action_problems() if is_action() else _passive_problems())
	if effects.is_empty():
		problems.append("it has no effects")
	for i: int in effects.size():
		problems.append_array(_effect_problems(effects[i], "effects[%d]" % i))
	if monsters and not augments.is_empty():
		problems.append("a monster's ability has no augments")
	problems.append_array(_augment_problems())
	return problems


## The problems of [param effect], each starting with [param where].
func _effect_problems(effect: AbilityEffect, where: String) -> PackedStringArray:
	var problems := PackedStringArray()
	if effect == null:
		problems.append("%s is empty" % where)
		return problems
	var heros: bool = not Content.monster_ability_ids().has(id)
	for problem: String in effect.validate(heros):
		problems.append("%s: %s" % [where, problem])
	if effect.on_strike and not _strikes():
		problems.append("%s: only a passive on a strike can multiply it" % where)
	if effect.critical and not is_action():
		problems.append("%s: only an action's blow is always critical" % where)
	if effect.comes_later() and not is_action():
		problems.append("%s: only an action's effect waits, repeats or lands on the floor" % where)
	var side: String = _side_problem(effect)
	if not side.is_empty():
		problems.append("%s: %s" % [where, side])
	return problems


## The problems of the ability's tree, each naming the ability and the augment
## ([code]<ability id>.<augment id>[/code]).
func _augment_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	if augments.is_empty():
		return problems
	if augments.size() != AUGMENTS:
		problems.append("%s has %d augments, not %d" % [id, augments.size(), AUGMENTS])
	var seen: Dictionary[StringName, bool] = {}
	for i: int in augments.size():
		var each: AugmentDef = augments[i]
		if each == null:
			problems.append("augments[%d] of %s is empty" % [i, id])
			continue
		var where: String = "augment %s.%s" % [id, each.id]
		for problem: String in DefChecks.naming_problems(
			each.id, each.display_name, each.description, "description"
		):
			problems.append("%s: %s" % [where, problem])
		if seen.has(each.id):
			problems.append("%s: the id is in the tree twice" % where)
		seen[each.id] = true
		problems.append_array(_needs_problems(each, where))
		problems.append_array(_change_problems(each, where))
		for j: int in each.adds.size():
			problems.append_array(_effect_problems(each.adds[j], "%s: adds[%d]" % [where, j]))
	return problems


## Why [param each] changes nothing of the ability, or not what it says, or nothing.
func _change_problems(each: AugmentDef, where: String) -> PackedStringArray:
	var problems := PackedStringArray()
	var changes: bool = each.widens != 0.0 or each.strengthens != 0.0 or each.crits
	if each.adds.is_empty() and not changes:
		problems.append("%s: it changes nothing" % where)
	if each.widens < 0.0:
		problems.append("%s: widens %s is negative" % [where, each.widens])
	if each.strengthens < 0.0:
		problems.append("%s: strengthens %s is negative" % [where, each.strengthens])
	elif each.strengthens > 0.0 and not effects.any(_strengthened):
		problems.append("%s: it strengthens, but no effect of the ability's own" % where)
	if each.crits:
		var last: int = _last_blow()
		if not is_action() or last < 0 or effects[last].critical:
			problems.append("%s: it crits, but no blow of the ability's own" % where)
	return problems


## Why what [param each] needs could never be taken before it, or nothing.
func _needs_problems(each: AugmentDef, where: String) -> PackedStringArray:
	var problems := PackedStringArray()
	if each.needs == &"":
		return problems
	if each.needs == each.id:
		problems.append("%s: it needs itself" % where)
		return problems
	if augment(each.needs) == null:
		problems.append("%s: it needs %s, which is not an augment of %s" % [where, each.needs, id])
		return problems
	var step: AugmentDef = augment(each.needs)
	for i: int in augments.size():
		if step == null or step.needs == &"":
			return problems
		if step.needs == each.id:
			problems.append("%s: its needs form a loop" % where)
			return problems
		step = augment(step.needs)
	return problems


func _action_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	if cooldown < 0.0:
		problems.append("cooldown %s is negative" % cooldown)
	if windup < 0.0:
		problems.append("windup %s is negative" % windup)
	if not anywhere and aim != Aim.SELF and reach <= 0.0:
		problems.append("reach %s is not positive" % reach)
	if condition in OF_A_SHARE and (condition_share <= 0.0 or condition_share > 1.0):
		problems.append("condition_share %s is outside 0 to 1" % condition_share)
	match condition:
		Condition.ENEMIES_AT_LEAST:
			if condition_count < 1:
				problems.append("condition_count %d is below 1" % condition_count)
		Condition.ENEMY_WITHIN:
			if condition_tiles <= 0.0:
				problems.append("condition_tiles %s is not positive" % condition_tiles)
	return problems


func _passive_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	if chance <= 0.0 or chance > 1.0:
		problems.append("chance %s is outside 0 to 1" % chance)
	if trigger == Trigger.FALLS_BELOW and (trigger_share <= 0.0 or trigger_share >= 1.0):
		problems.append("trigger_share %s is outside 0 to 1" % trigger_share)
	if trigger == Trigger.EVERY_NTH_STRIKE and trigger_every < 1:
		problems.append("trigger_every %d is below 1" % trigger_every)
	return problems


## Why [param effect] could never land on anyone it would make sense on, or "".
func _side_problem(effect: AbilityEffect) -> String:
	# A floor effect lands on the target's side, where the target stood.
	var on_target: bool = (
		effect.lands
		in [
			AbilityEffect.Lands.TARGET,
			AbilityEffect.Lands.AROUND_TARGET,
			AbilityEffect.Lands.GROUND
		]
	)
	var target_is_dead: bool = not is_action() and trigger in [Trigger.KILLS, Trigger.ALLY_DIES]
	if effect.does == AbilityEffect.Does.REVIVE:
		var fallen_ally: bool = (
			effect.lands == AbilityEffect.Lands.ALLIES
			or (on_target and not is_action() and trigger == Trigger.ALLY_DIES)
			or (effect.lands == AbilityEffect.Lands.AROUND_TARGET and aims_at_ally())
		)
		return "" if fallen_ally else "a revive that can never find a fallen ally"
	if effect.lands == AbilityEffect.Lands.TARGET and target_is_dead:
		return "it lands on a target that is already dead"
	var of_an_ally: bool = is_action() and aims_at_ally()
	if effect.lands == AbilityEffect.Lands.ITS_STRIKER and not of_an_ally:
		return "it lands on who struck its target, so it is an action's aimed at an ally"
	var on_allies: bool = effect.lands in [AbilityEffect.Lands.SELF, AbilityEffect.Lands.ALLIES]
	if on_target or effect.lands == AbilityEffect.Lands.ANOTHER:
		on_allies = aims_at_ally()
	if effect.is_helpful() and not on_allies:
		return "it helps the enemy"
	if not effect.is_helpful() and on_allies:
		return "it hurts the fighter's own side"
	return ""


func _strikes() -> bool:
	return not is_action() and trigger in [Trigger.EVERY_NTH_STRIKE, Trigger.LANDS_HIT]

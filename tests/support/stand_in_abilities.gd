class_name StandInAbilities
extends RefCounted
## Abilities no class has, built in the test for the tests that use one as their example: a
## passive, a strike boost, a revive or a plain action whose numbers a test reads. Each is put
## into [Content] by [method install] and taken out again by [method remove]; nothing under
## [code]data/[/code] holds them. Each row is an ability's properties and its effects' properties,
## by name.

const ROWS: Dictionary = {
	&"ambush":
	{
		"move": &"flourish",
		"kind": AbilityDef.Kind.PASSIVE,
		"trigger": AbilityDef.Trigger.FIGHT_STARTS,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.NEAREST_ENEMY,
				"does": AbilityEffect.Does.STATUS,
				"status": AbilityEffect.Status.STUNNED,
				"seconds": 2.0,
				"amount": 0.0
			}
		],
	},
	&"backstab":
	{
		"move": &"dash",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 8.0,
		"windup": 0.3,
		"ready_at_start": true,
		"aim": AbilityDef.Aim.FURTHEST_ENEMY,
		"reach": 1.2,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.TARGET,
				"does": AbilityEffect.Does.DAMAGE,
				"multiplier": 3.0
			},
			{
				"lands": AbilityEffect.Lands.TARGET,
				"does": AbilityEffect.Does.STATUS,
				"scale": AbilityEffect.Scale.FIGHTER_DAMAGE,
				"status": AbilityEffect.Status.BLEEDING,
				"seconds": 4.0,
				"amount": 0.3
			},
		],
	},
	&"battle_hymn":
	{
		"move": &"shout",
		"kind": AbilityDef.Kind.PASSIVE,
		"trigger": AbilityDef.Trigger.FIGHT_STARTS,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.ALLIES,
				"does": AbilityEffect.Does.STATUS,
				"status": AbilityEffect.Status.HASTED,
				"seconds": 12.0,
				"amount": 0.8
			}
		],
	},
	&"blessing":
	{
		"move": &"prayer",
		"kind": AbilityDef.Kind.PASSIVE,
		"trigger": AbilityDef.Trigger.FIGHT_STARTS,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.ALLIES,
				"does": AbilityEffect.Does.STATUS,
				"scale": AbilityEffect.Scale.FIGHTER_HEALING,
				"status": AbilityEffect.Status.MENDING,
				"seconds": 6.0,
				"amount": 0.25
			}
		],
	},
	&"blizzard":
	{
		"move": &"channel",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 25.0,
		"windup": 0.8,
		"ready_at_start": true,
		"aim": AbilityDef.Aim.SELF,
		"condition": AbilityDef.Condition.ENEMY_WITHIN,
		"condition_tiles": 8.0,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.ENEMIES,
				"does": AbilityEffect.Does.STATUS,
				"status": AbilityEffect.Status.SLOWED,
				"seconds": 6.0,
				"amount": 1.5
			},
			{
				"lands": AbilityEffect.Lands.ENEMIES,
				"does": AbilityEffect.Does.STATUS,
				"scale": AbilityEffect.Scale.FIGHTER_DAMAGE,
				"status": AbilityEffect.Status.BLEEDING,
				"seconds": 6.0,
				"amount": 0.25
			},
		],
	},
	&"bloodthirst":
	{
		"move": &"flourish",
		"kind": AbilityDef.Kind.PASSIVE,
		"trigger": AbilityDef.Trigger.IS_HIT,
		"chance": 0.25,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.SELF,
				"does": AbilityEffect.Does.STATUS,
				"status": AbilityEffect.Status.HASTED,
				"seconds": 4.0,
				"amount": 0.7
			}
		],
	},
	&"bulwark":
	{
		"move": &"brace",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 15.0,
		"windup": 0.2,
		"ready_at_start": true,
		"aim": AbilityDef.Aim.SELF,
		"condition": AbilityDef.Condition.OTHER_ALLY_BELOW,
		"condition_share": 0.8,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.SELF,
				"does": AbilityEffect.Does.STATUS,
				"scale": AbilityEffect.Scale.RECEIVER_MAX_HEALTH,
				"status": AbilityEffect.Status.SHIELDED,
				"seconds": 6.0,
				"amount": 0.15
			},
		],
	},
	&"chain_spark":
	{
		"move": &"flourish",
		"kind": AbilityDef.Kind.PASSIVE,
		"trigger": AbilityDef.Trigger.LANDS_CRIT,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.ENEMIES,
				"does": AbilityEffect.Does.DAMAGE,
				"multiplier": 0.3
			}
		],
	},
	&"echo":
	{
		"move": &"flourish",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 8.0,
		"windup": 0.3,
		"ready_at_start": true,
		"aim": AbilityDef.Aim.DAMAGE_ALLY,
		"anywhere": true,
		"effects": [{"lands": AbilityEffect.Lands.TARGET, "does": AbilityEffect.Does.REPEAT}],
	},
	&"fireball":
	{
		"move": &"cast",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 8.0,
		"windup": 0.6,
		"ready_at_start": true,
		"reach": 7.0,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.AROUND_TARGET,
				"radius": 1.0,
				"does": AbilityEffect.Does.DAMAGE,
				"multiplier": 1.2
			},
			{
				"lands": AbilityEffect.Lands.AROUND_TARGET,
				"radius": 1.0,
				"does": AbilityEffect.Does.STATUS,
				"scale": AbilityEffect.Scale.FIGHTER_DAMAGE,
				"status": AbilityEffect.Status.BURNING,
				"seconds": 3.0,
				"amount": 0.2
			},
		],
	},
	&"frost_nova":
	{
		"move": &"cast",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 12.0,
		"windup": 0.3,
		"ready_at_start": true,
		"anywhere": true,
		"condition": AbilityDef.Condition.ENEMIES_AT_LEAST,
		"condition_count": 2,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.AROUND_TARGET,
				"radius": 1.5,
				"does": AbilityEffect.Does.STATUS,
				"status": AbilityEffect.Status.SLOWED,
				"seconds": 3.0,
				"amount": 1.5
			},
			{
				"lands": AbilityEffect.Lands.AROUND_TARGET,
				"radius": 1.5,
				"does": AbilityEffect.Does.PUSH,
				"push_tiles": 1.5
			},
		],
	},
	&"guardian_angel":
	{
		"move": &"prayer",
		"kind": AbilityDef.Kind.PASSIVE,
		"trigger": AbilityDef.Trigger.ALLY_DIES,
		"once_per_fight": true,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.TARGET,
				"does": AbilityEffect.Does.REVIVE,
				"revive_share": 0.4
			}
		],
	},
	&"ice_lance":
	{
		"move": &"cast",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 9.0,
		"windup": 0.5,
		"ready_at_start": true,
		"aim": AbilityDef.Aim.WEAKEST_ENEMY,
		"reach": 7.0,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.TARGET,
				"does": AbilityEffect.Does.DAMAGE,
				"multiplier": 2.0
			},
			{
				"lands": AbilityEffect.Lands.TARGET,
				"does": AbilityEffect.Does.STATUS,
				"status": AbilityEffect.Status.STUNNED,
				"seconds": 1.0,
				"amount": 0.0
			},
		],
	},
	&"ignite":
	{
		"move": &"flourish",
		"kind": AbilityDef.Kind.PASSIVE,
		"trigger": AbilityDef.Trigger.LANDS_HIT,
		"chance": 0.5,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.TARGET,
				"does": AbilityEffect.Does.STATUS,
				"scale": AbilityEffect.Scale.FIGHTER_DAMAGE,
				"status": AbilityEffect.Status.BURNING,
				"seconds": 3.0,
				"amount": 0.3
			}
		],
	},
	&"inferno":
	{
		"move": &"channel",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 25.0,
		"windup": 0.6,
		"ready_at_start": true,
		"aim": AbilityDef.Aim.SELF,
		"condition": AbilityDef.Condition.ENEMIES_AT_LEAST,
		"condition_count": 2,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.ENEMIES,
				"does": AbilityEffect.Does.STATUS,
				"scale": AbilityEffect.Scale.FIGHTER_DAMAGE,
				"status": AbilityEffect.Status.BURNING,
				"seconds": 5.0,
				"amount": 0.2
			},
			{
				"lands": AbilityEffect.Lands.ENEMIES,
				"does": AbilityEffect.Does.STATUS,
				"status": AbilityEffect.Status.MARKED,
				"seconds": 5.0,
				"amount": 1.25
			},
		],
	},
	&"last_stand":
	{
		"move": &"brace",
		"kind": AbilityDef.Kind.PASSIVE,
		"trigger": AbilityDef.Trigger.FALLS_BELOW,
		"trigger_share": 0.3,
		"once_per_fight": true,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.SELF,
				"does": AbilityEffect.Does.STATUS,
				"scale": AbilityEffect.Scale.RECEIVER_MAX_HEALTH,
				"status": AbilityEffect.Status.SHIELDED,
				"seconds": 6.0,
				"amount": 0.3
			},
			{
				"lands": AbilityEffect.Lands.SELF,
				"does": AbilityEffect.Does.STATUS,
				"scale": AbilityEffect.Scale.RECEIVER_MAX_HEALTH,
				"status": AbilityEffect.Status.MENDING,
				"seconds": 6.0,
				"amount": 0.04
			},
		],
	},
	&"mark_for_death":
	{
		"move": &"throw",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 12.0,
		"windup": 0.2,
		"ready_at_start": true,
		"aim": AbilityDef.Aim.WEAKEST_ENEMY,
		"anywhere": true,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.TARGET,
				"does": AbilityEffect.Does.STATUS,
				"status": AbilityEffect.Status.MARKED,
				"seconds": 6.0,
				"amount": 1.3
			}
		],
	},
	&"meteor":
	{
		"move": &"channel",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 15.0,
		"windup": 1.0,
		"ready_at_start": true,
		"aim": AbilityDef.Aim.FURTHEST_ENEMY,
		"anywhere": true,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.AROUND_TARGET,
				"radius": 1.5,
				"does": AbilityEffect.Does.DAMAGE,
				"multiplier": 3.0
			}
		],
	},
	&"prayer":
	{
		"move": &"prayer",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 12.0,
		"windup": 0.5,
		"ready_at_start": true,
		"aim": AbilityDef.Aim.WEAKEST_ALLY,
		"anywhere": true,
		"condition": AbilityDef.Condition.ALLY_BELOW,
		"condition_share": 0.8,
		"effects":
		[{"lands": AbilityEffect.Lands.ALLIES, "does": AbilityEffect.Does.HEAL, "multiplier": 1.0}],
	},
	&"reckless_swing":
	{
		"move": &"heavy_swing",
		"kind": AbilityDef.Kind.PASSIVE,
		"trigger": AbilityDef.Trigger.EVERY_NTH_STRIKE,
		"trigger_every": 2,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.TARGET,
				"does": AbilityEffect.Does.DAMAGE,
				"multiplier": 2.0,
				"life_steal": 0.5,
				"on_strike": true
			}
		],
	},
	&"rewind":
	{
		"move": &"flourish",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 8.0,
		"windup": 0.3,
		"ready_at_start": true,
		"aim": AbilityDef.Aim.WEAKEST_ALLY,
		"anywhere": true,
		"condition": AbilityDef.Condition.ALLY_BELOW,
		"condition_share": 0.8,
		"effects": [{"lands": AbilityEffect.Lands.TARGET, "does": AbilityEffect.Does.UNDO}],
	},
	&"shield_bash":
	{
		"move": &"leap",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 8.0,
		"windup": 0.4,
		"ready_at_start": true,
		"reach": 1.2,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.TARGET,
				"does": AbilityEffect.Does.DAMAGE,
				"multiplier": 1.5
			},
			{
				"lands": AbilityEffect.Lands.TARGET,
				"does": AbilityEffect.Does.STATUS,
				"status": AbilityEffect.Status.STUNNED,
				"seconds": 1.5,
				"amount": 0.0
			},
		],
	},
	&"shell":
	{
		"move": &"brace",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 8.0,
		"windup": 0.3,
		"ready_at_start": true,
		"aim": AbilityDef.Aim.SELF,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.SELF,
				"does": AbilityEffect.Does.STATUS,
				"scale": AbilityEffect.Scale.KEPT,
				"status": AbilityEffect.Status.SHIELDED,
				"seconds": 5.0,
				"amount": 1.0
			},
			{
				"lands": AbilityEffect.Lands.SELF,
				"does": AbilityEffect.Does.HEAL,
				"scale": AbilityEffect.Scale.KEPT,
				"multiplier": 0.5,
				"delay": 1.0
			},
			{
				"lands": AbilityEffect.Lands.NEAREST_ENEMY,
				"does": AbilityEffect.Does.DAMAGE,
				"damage_from": AbilityEffect.Scale.KEPT
			},
		],
	},
	&"smite":
	{
		"move": &"heavy_swing",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 8.0,
		"windup": 0.4,
		"ready_at_start": true,
		"reach": 6.0,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.TARGET,
				"does": AbilityEffect.Does.DAMAGE,
				"multiplier": 1.2,
				"damage_from": AbilityEffect.Scale.FIGHTER_HEALING
			},
			{
				"lands": AbilityEffect.Lands.TARGET,
				"does": AbilityEffect.Does.STATUS,
				"status": AbilityEffect.Status.WEAKENED,
				"seconds": 4.0,
				"amount": 0.7
			},
		],
	},
	&"smoke_step":
	{
		"move": &"flourish",
		"kind": AbilityDef.Kind.PASSIVE,
		"trigger": AbilityDef.Trigger.IS_HIT,
		"chance": 0.25,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.SELF,
				"does": AbilityEffect.Does.STATUS,
				"status": AbilityEffect.Status.NIMBLE,
				"seconds": 3.0,
				"amount": 0.5
			}
		],
	},
	&"whirlwind":
	{
		"move": &"spin",
		"kind": AbilityDef.Kind.ACTION,
		"cooldown": 6.0,
		"windup": 0.4,
		"ready_at_start": true,
		"reach": 1.2,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.ENEMIES,
				"radius": 2.0,
				"does": AbilityEffect.Does.DAMAGE,
				"multiplier": 1.2
			}
		],
	},
	&"wildfire":
	{
		"move": &"flourish",
		"kind": AbilityDef.Kind.PASSIVE,
		"trigger": AbilityDef.Trigger.KILLS,
		"effects":
		[
			{
				"lands": AbilityEffect.Lands.ENEMIES,
				"does": AbilityEffect.Does.STATUS,
				"scale": AbilityEffect.Scale.FIGHTER_DAMAGE,
				"status": AbilityEffect.Status.BURNING,
				"seconds": 3.0,
				"amount": 0.15
			}
		],
	},
}


## The stand-in [param id] of [constant ROWS], built new.
static func build(id: StringName) -> AbilityDef:
	var row: Dictionary = ROWS[id]
	var ability := AbilityDef.new()
	ability.id = id
	ability.display_name = String(id).capitalize()
	ability.description = "A stand-in a test builds."
	for key: String in row:
		if key == "effects":
			continue
		ability.set(key, row[key])
	var effects: Array[AbilityEffect] = []
	for props: Dictionary in row["effects"]:
		var effect := AbilityEffect.new()
		for key: String in props:
			effect.set(key, props[key])
		effects.append(effect)
	ability.effects = effects
	return ability


## Puts each stand-in of [param ids] into [Content] as an ability.
static func install(ids: Array[StringName]) -> void:
	for id: StringName in ids:
		ColonyTest._put_content(Content.Kind.ABILITIES, id, build(id))


## Takes each stand-in of [param ids] out of [Content] again.
static func remove(ids: Array[StringName]) -> void:
	for id: StringName in ids:
		ColonyTest._put_content(Content.Kind.ABILITIES, id, null)

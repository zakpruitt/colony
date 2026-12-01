class_name StandInAbilities
## Abilities no class has, built in the test for the tests that use one as their example: a
## passive, a strike boost, a revive or a plain action whose numbers a test reads. Each is put
## into [Content] by [method install] and taken out again by [method remove]; nothing under
## [code]data/[/code] holds them. Each row is an ability's properties and its effects' properties,
## by name.

const ROWS: Dictionary = {
	&"ambush":
	{
		"move": &"flourish",
		"kind": 1,
		"trigger": 0,
		"effects": [{"lands": 5, "does": 4, "status": 0, "seconds": 2.0, "amount": 0.0}],
	},
	&"backstab":
	{
		"move": &"dash",
		"kind": 0,
		"cooldown": 8.0,
		"windup": 0.3,
		"ready_at_start": true,
		"aim": 2,
		"reach": 1.2,
		"effects":
		[
			{"lands": 0, "does": 0, "multiplier": 3.0},
			{"lands": 0, "does": 4, "scale": 0, "status": 4, "seconds": 4.0, "amount": 0.3},
		],
	},
	&"battle_hymn":
	{
		"move": &"shout",
		"kind": 1,
		"trigger": 0,
		"effects": [{"lands": 3, "does": 4, "status": 6, "seconds": 12.0, "amount": 0.8}],
	},
	&"blessing":
	{
		"move": &"prayer",
		"kind": 1,
		"trigger": 0,
		"effects":
		[{"lands": 3, "does": 4, "scale": 1, "status": 5, "seconds": 6.0, "amount": 0.25}],
	},
	&"blizzard":
	{
		"move": &"channel",
		"kind": 0,
		"cooldown": 25.0,
		"windup": 0.8,
		"ready_at_start": true,
		"aim": 4,
		"condition": 4,
		"condition_tiles": 8.0,
		"effects":
		[
			{"lands": 4, "does": 4, "status": 7, "seconds": 6.0, "amount": 1.5},
			{"lands": 4, "does": 4, "scale": 0, "status": 13, "seconds": 6.0, "amount": 0.25},
		],
	},
	&"bloodthirst":
	{
		"move": &"flourish",
		"kind": 1,
		"trigger": 4,
		"chance": 0.25,
		"effects": [{"lands": 2, "does": 4, "status": 6, "seconds": 4.0, "amount": 0.7}],
	},
	&"bulwark":
	{
		"move": &"brace",
		"kind": 0,
		"cooldown": 15.0,
		"windup": 0.2,
		"ready_at_start": true,
		"aim": 4,
		"condition": 6,
		"condition_share": 0.8,
		"effects":
		[
			{"lands": 2, "does": 4, "status": 1, "seconds": 4.0, "amount": 0.0},
			{"lands": 2, "does": 4, "scale": 2, "status": 2, "seconds": 6.0, "amount": 0.15},
		],
	},
	&"chain_spark":
	{
		"move": &"flourish",
		"kind": 1,
		"trigger": 2,
		"effects": [{"lands": 4, "does": 0, "multiplier": 0.3}],
	},
	&"fireball":
	{
		"move": &"cast",
		"kind": 0,
		"cooldown": 8.0,
		"windup": 0.6,
		"ready_at_start": true,
		"reach": 7.0,
		"effects":
		[
			{"lands": 1, "radius": 1.0, "does": 0, "multiplier": 1.2},
			{
				"lands": 1,
				"radius": 1.0,
				"does": 4,
				"scale": 0,
				"status": 3,
				"seconds": 3.0,
				"amount": 0.2
			},
		],
	},
	&"frost_nova":
	{
		"move": &"cast",
		"kind": 0,
		"cooldown": 12.0,
		"windup": 0.3,
		"ready_at_start": true,
		"anywhere": true,
		"condition": 3,
		"condition_count": 2,
		"effects":
		[
			{"lands": 1, "radius": 1.5, "does": 4, "status": 7, "seconds": 3.0, "amount": 1.5},
			{"lands": 1, "radius": 1.5, "does": 2, "push_tiles": 1.5},
		],
	},
	&"guardian_angel":
	{
		"move": &"prayer",
		"kind": 1,
		"trigger": 6,
		"once_per_fight": true,
		"effects": [{"lands": 0, "does": 3, "revive_share": 0.4}],
	},
	&"ice_lance":
	{
		"move": &"cast",
		"kind": 0,
		"cooldown": 9.0,
		"windup": 0.5,
		"ready_at_start": true,
		"aim": 1,
		"reach": 7.0,
		"effects":
		[
			{"lands": 0, "does": 0, "multiplier": 2.0},
			{"lands": 0, "does": 4, "status": 0, "seconds": 1.0, "amount": 0.0},
		],
	},
	&"ignite":
	{
		"move": &"flourish",
		"kind": 1,
		"trigger": 1,
		"chance": 0.5,
		"effects":
		[{"lands": 0, "does": 4, "scale": 0, "status": 3, "seconds": 3.0, "amount": 0.3}],
	},
	&"inferno":
	{
		"move": &"channel",
		"kind": 0,
		"cooldown": 25.0,
		"windup": 0.6,
		"ready_at_start": true,
		"aim": 4,
		"condition": 3,
		"condition_count": 2,
		"effects":
		[
			{"lands": 4, "does": 4, "scale": 0, "status": 3, "seconds": 5.0, "amount": 0.2},
			{"lands": 4, "does": 4, "status": 10, "seconds": 5.0, "amount": 1.25},
		],
	},
	&"last_stand":
	{
		"move": &"brace",
		"kind": 1,
		"trigger": 5,
		"trigger_share": 0.3,
		"once_per_fight": true,
		"effects":
		[
			{"lands": 2, "does": 4, "scale": 2, "status": 2, "seconds": 6.0, "amount": 0.3},
			{"lands": 2, "does": 4, "scale": 2, "status": 5, "seconds": 6.0, "amount": 0.04},
		],
	},
	&"mark_for_death":
	{
		"move": &"throw",
		"kind": 0,
		"cooldown": 12.0,
		"windup": 0.2,
		"ready_at_start": true,
		"aim": 1,
		"anywhere": true,
		"effects": [{"lands": 0, "does": 4, "status": 10, "seconds": 6.0, "amount": 1.3}],
	},
	&"meteor":
	{
		"move": &"channel",
		"kind": 0,
		"cooldown": 15.0,
		"windup": 1.0,
		"ready_at_start": true,
		"aim": 2,
		"anywhere": true,
		"effects": [{"lands": 1, "radius": 1.5, "does": 0, "multiplier": 3.0}],
	},
	&"prayer":
	{
		"move": &"prayer",
		"kind": 0,
		"cooldown": 12.0,
		"windup": 0.5,
		"ready_at_start": true,
		"aim": 3,
		"anywhere": true,
		"condition": 1,
		"condition_share": 0.8,
		"effects": [{"lands": 3, "does": 1, "multiplier": 1.0}],
	},
	&"reckless_swing":
	{
		"move": &"heavy_swing",
		"kind": 1,
		"trigger": 7,
		"trigger_every": 2,
		"effects":
		[{"lands": 0, "does": 0, "multiplier": 2.0, "life_steal": 0.5, "on_strike": true}],
	},
	&"shield_bash":
	{
		"move": &"leap",
		"kind": 0,
		"cooldown": 8.0,
		"windup": 0.4,
		"ready_at_start": true,
		"reach": 1.2,
		"effects":
		[
			{"lands": 0, "does": 0, "multiplier": 1.5},
			{"lands": 0, "does": 4, "status": 0, "seconds": 1.5, "amount": 0.0},
		],
	},
	&"smite":
	{
		"move": &"heavy_swing",
		"kind": 0,
		"cooldown": 8.0,
		"windup": 0.4,
		"ready_at_start": true,
		"reach": 6.0,
		"effects":
		[
			{"lands": 0, "does": 0, "multiplier": 1.2, "damage_from_healing": true},
			{"lands": 0, "does": 4, "status": 9, "seconds": 4.0, "amount": 0.7},
		],
	},
	&"smoke_step":
	{
		"move": &"flourish",
		"kind": 1,
		"trigger": 4,
		"chance": 0.25,
		"effects": [{"lands": 2, "does": 4, "status": 11, "seconds": 3.0, "amount": 0.5}],
	},
	&"taunt":
	{
		"move": &"shout",
		"kind": 0,
		"cooldown": 12.0,
		"windup": 0.2,
		"ready_at_start": true,
		"aim": 4,
		"condition": 3,
		"condition_count": 2,
		"effects": [{"lands": 2, "does": 4, "status": 1, "seconds": 4.0, "amount": 0.0}],
	},
	&"whirlwind":
	{
		"move": &"spin",
		"kind": 0,
		"cooldown": 6.0,
		"windup": 0.4,
		"ready_at_start": true,
		"reach": 1.2,
		"effects": [{"lands": 4, "radius": 2.0, "does": 0, "multiplier": 1.2}],
	},
	&"wildfire":
	{
		"move": &"flourish",
		"kind": 1,
		"trigger": 3,
		"effects":
		[{"lands": 4, "does": 4, "scale": 0, "status": 3, "seconds": 3.0, "amount": 0.15}],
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

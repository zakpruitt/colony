extends ClassTable
## The Cleric's numbers.


func fields() -> Dictionary:
	return {
		"display_name": "Cleric",
		"role": ROLE.HEALER,
		"max_health": 70,
		"damage": 3,
		"armor": 1,
		"attack_interval": 1.2,
		"windup": 0.4,
		"attack_range": 6.0,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"heal_power": 22,
		"strikes_mend": true,
		"health_per_level": 10,
		"damage_per_level": 1,
		"heal_per_level": 1,
		"microskills": [&"mender"],
		"microskill_levels": [3],
		"knack": &"mossy_hollow",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"judgment": [AIM.NEAREST_ENEMY, ANYWHERE, 7.0, 0.5, &"cast", [_holy(L.TARGET, 0.5)]],
		&"mend":
		[
			AIM.WEAKEST_ALLY,
			ANYWHERE,
			6.0,
			0.4,
			&"prayer",
			[_heal(L.TARGET, 1.5)],
			{"condition": AbilityDef.Condition.ALLY_BELOW, "condition_share": 0.7}
		],
		&"consecrate":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			10.0,
			0.6,
			&"channel",
			[_holy(L.GROUND, 0.3, 2.0, 0.5, 4, 1.0)]
		],
		&"sunburst":
		[
			AIM.SELF,
			ANYWHERE,
			14.0,
			0.8,
			&"channel",
			[_holy(L.ENEMIES, 1.0, 0.0, 0.5), _heal(L.ALLIES, 0.5, 0.5)]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"judgment":
		[
			[&"halo", &"", 0.0, [_status_on(L.ALLIES, S.MENDING, 3.0, 0.1)]],
			[&"wider_light", &"", 0.0, [_holy(L.AROUND_TARGET, 0.5, 1.5)]],
			[&"verdict", &"", 0.0, [_status_on(L.TARGET, S.WEAKENED, 4.0, 0.8)]],
			[&"second_column", &"wider_light", 0.0, [_holy(L.AROUND_TARGET, 0.8, 1.5, 0.8)]],
			[&"sentence", &"verdict", 0.0, [_status_on(L.TARGET, S.MARKED, 4.0, 1.2)]],
		],
		&"mend":
		[
			[&"second_ring", &"", 0.0, [_heal(L.TARGET, 0.8, 0.8)]],
			[&"lasting_mend", &"", 0.0, [_status_on(L.TARGET, S.MENDING, 4.0, 0.2)]],
			[&"ward", &"", 0.0, [_status_on(L.TARGET, S.SHIELDED, 4.0, 0.8)]],
			[&"overflow", &"second_ring", 0.0, [_heal(L.ALLIES, 0.4, 0.8)]],
			[&"stand_firm", &"ward", 0.0, [_status_on(L.TARGET, S.MIGHTY, 4.0, 1.15)]],
		],
		&"consecrate":
		[
			[&"wider_ground", &"", 1.0, []],
			[&"longer_rite", &"", 0.0, [_holy(L.GROUND, 0.3, 2.0, 4.5, 3, 1.0)]],
			[&"blessed_floor", &"", 0.0, [_status_on(L.ALLIES, S.MENDING, 4.0, 0.1)]],
			[&"pyre", &"longer_rite", 0.0, [_holy(L.GROUND, 1.0, 2.0, 7.5)]],
			[&"sanctified", &"blessed_floor", 0.0, [_status_on(L.ALLIES, S.SHIELDED, 4.0, 0.4)]],
		],
		&"sunburst":
		[
			[&"blinding_rays", &"", 0.0, [_status_on(L.ENEMIES, S.WEAKENED, 4.0, 0.8, 0.0, 0.5)]],
			[&"warm_light", &"", 0.0, [_status_on(L.ALLIES, S.MENDING, 4.0, 0.15)]],
			[&"second_dawn", &"", 0.0, [_holy(L.ENEMIES, 0.8, 0.0, 1.5)]],
			[
				&"high_noon",
				&"second_dawn",
				0.0,
				[_status_on(L.ENEMIES, S.STUNNED, 1.0, 0.0, 0.0, 1.5)]
			],
			[&"rise", &"warm_light", 0.0, [_status_on(L.ALLIES, S.SHIELDED, 4.0, 0.5)]],
		],
	}


func colourways() -> Dictionary[StringName, String]:
	return {&"cleric_moonlit": "Moonlit", &"cleric_rosewater": "Rosewater"}


func extras() -> Dictionary[StringName, Array]:
	return {&"sun_spark": [&"kept", 4.0], &"mote": [&"rate", 3.0], &"robe_glint": [&"rate", 1.1]}

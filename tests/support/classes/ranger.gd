extends ClassTable
## The Ranger's numbers.


func fields() -> Dictionary:
	return {
		"display_name": "Ranger",
		"role": ROLE.RANGED,
		"max_health": 55,
		"health_per_level": 7,
		"damage": 7,
		"damage_per_level": 2,
		"attack_interval": 1.1,
		"windup": 0.3,
		"attack_range": 6.0,
		"move_speed": 3.0,
		"crit_chance": 0.1,
		"armor": 1,
		"microskills": [&"trapspotter"],
		"microskill_levels": [4],
		"artifact_name": "Ranger's Whistle",
		"artifact_picture": &"rangers_whistle",
		"artifact_chance": 0.08,
		"recruit_gold": 300,
		"recruit_resource": &"glowcaps",
		"recruit_resource_count": 40,
		"knack": &"mossy_hollow",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"longshot":
		[AIM.FURTHEST_ENEMY, ANYWHERE, 6.0, 0.8, &"heavy_swing", [_damage(L.TARGET, 2.2)]],
		&"skyward_volley":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			10.0,
			0.5,
			&"channel",
			[_damage(L.GROUND, 0.5, 3.0, 0.6, 3, 0.25)],
			{"condition": AbilityDef.Condition.ENEMIES_AT_LEAST, "condition_count": 2}
		],
		&"pounce":
		[
			AIM.WEAKEST_ENEMY,
			ANYWHERE,
			7.0,
			0.3,
			&"dash",
			[_damage(L.TARGET, 1.3), _damage(L.TARGET, 1.3, 0.0, 0.25)]
		],
		&"thornsnare":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			12.0,
			0.5,
			&"throw",
			[
				_status_on(L.AROUND_TARGET, S.STUNNED, 2.0, 0.0, 1.0),
				_damage(L.GROUND, 1.5, 1.0, 1.5)
			]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"longshot":
		[
			[&"split_shaft", &"", 0.0, [_damage(L.TARGET, 0.8, 0.0, 0.3)]],
			[&"pierce", &"", 0.0, [_damage(L.AROUND_TARGET, 0.8, 1.5)]],
			[&"pinning_arrow", &"", 0.0, [_status_on(L.TARGET, S.STUNNED, 1.0)]],
			[&"thorn_burst", &"split_shaft", 0.0, [_damage(L.GROUND, 1.0, 2.0, 1.0)]],
			[&"leaf_whirl", &"pierce", 0.0, [_damage(L.GROUND, 0.3, 2.0, 0.5, 3, 0.5)]],
		],
		&"skyward_volley":
		[
			[&"second_flight", &"", 0.0, [_damage(L.GROUND, 0.5, 3.0, 1.6, 3, 0.25)]],
			[&"wide_sky", &"", 1.5, []],
			[&"barbed_heads", &"", 0.0, [_by_damage(L.GROUND, S.BLEEDING, 4.0, 0.3, 3.0, 0.6)]],
			[&"last_arrow", &"second_flight", 0.0, [_damage(L.GROUND, 2.0, 1.5, 2.6)]],
			[
				&"pinned_down",
				&"barbed_heads",
				0.0,
				[_status_on(L.GROUND, S.SLOWED, 3.0, 1.5, 3.0, 0.6)]
			],
		],
		&"pounce":
		[
			[&"third_claw", &"", 0.0, [_damage(L.TARGET, 1.3, 0.0, 0.5)]],
			[&"rend", &"", 0.0, [_by_damage(L.TARGET, S.BLEEDING, 4.0, 0.4)]],
			[&"maul", &"", 0.0, [_status_on(L.TARGET, S.WEAKENED, 4.0, 0.75)]],
			[
				&"second_beast",
				&"third_claw",
				0.0,
				[_damage(L.NEAREST_ENEMY, 1.3, 0.0, 0.3, 2, 0.25)]
			],
			[&"howl", &"rend", 0.0, [_status_on(L.ALLIES, S.MIGHTY, 4.0, 1.2, 0.0, 0.8)]],
		],
		&"thornsnare":
		[
			[&"spreading_roots", &"", 1.5, []],
			[&"second_bloom", &"", 0.0, [_damage(L.GROUND, 1.0, 1.0, 2.5)]],
			[&"open_wounds", &"", 0.0, [_status_on(L.AROUND_TARGET, S.MARKED, 5.0, 1.25, 1.0)]],
			[&"briar_patch", &"spreading_roots", 0.0, [_damage(L.GROUND, 0.3, 2.0, 1.0, 5, 1.0)]],
			[
				&"healing_blossom",
				&"second_bloom",
				0.0,
				[_by_damage(L.ALLIES, S.MENDING, 4.0, 0.3, 0.0, 2.5)]
			],
		],
	}

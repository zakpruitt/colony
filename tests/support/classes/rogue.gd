extends ClassTable
## The Rogue's numbers.


func fields() -> Dictionary:
	return {
		"display_name": "Rogue",
		"role": ROLE.DAMAGE,
		"max_health": 60,
		"damage": 6,
		"armor": 1,
		"attack_interval": 0.5,
		"windup": 0.2,
		"attack_range": 1.2,
		"move_speed": 3.5,
		"crit_chance": 0.2,
		"health_per_level": 8,
		"damage_per_level": 2,
		"microskills": [&"lockpicker"],
		"microskill_levels": [2],
		"knack": &"old_crypt",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"crossed_fangs":
		[
			AIM.NEAREST_ENEMY,
			MELEE,
			5.0,
			0.2,
			&"dash",
			[_damage(L.TARGET, 1.5, 0.0, 0.0, 2, 0.2), _by_damage(L.TARGET, S.BLEEDING, 3.0, 0.2)]
		],
		&"fan_of_knives":
		[AIM.NEAREST_ENEMY, ANYWHERE, 8.0, 0.3, &"throw", [_damage(L.AROUND_TARGET, 1.5, 2.0)]],
		&"shadowstep":
		[
			AIM.WEAKEST_ENEMY,
			ANYWHERE,
			10.0,
			0.3,
			&"dash",
			[_status_on(L.SELF, S.UNTOUCHABLE, 1.5, 0.0), _damage(L.TARGET, 4.0, 0.0, 0.5)]
		],
		&"red_thread":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			9.0,
			0.3,
			&"throw",
			[_by_damage(L.TARGET, S.BLEEDING, 3.0, 0.3), _damage(L.TARGET, 3.5, 0.0, 1.5)]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"crossed_fangs":
		[
			[&"third_fang", &"", 0.0, [_damage(L.TARGET, 2.0, 0.0, 0.6)]],
			[&"deep_cuts", &"", 0.0, [_by_damage(L.TARGET, S.BLEEDING, 5.0, 0.3)]],
			[&"opening", &"", 0.0, [_status_on(L.TARGET, S.MARKED, 4.0, 1.2)]],
			[&"flurry", &"third_fang", 0.0, [_damage(L.TARGET, 1.0, 0.0, 0.9, 4, 0.15)]],
			[&"exposed", &"opening", 0.0, [_status_on(L.TARGET, S.WEAKENED, 4.0, 0.8)]],
		],
		&"fan_of_knives":
		[
			[&"more_knives", &"", 0.0, [_damage(L.AROUND_TARGET, 1.0, 2.0, 0.4)]],
			[&"barbed_tips", &"", 0.0, [_by_damage(L.AROUND_TARGET, S.BLEEDING, 4.0, 0.3, 2.0)]],
			[&"pinning", &"", 0.0, [_status_on(L.AROUND_TARGET, S.SLOWED, 4.0, 1.4, 2.0)]],
			[
				&"knives_in_the_floor",
				&"more_knives",
				0.0,
				[_damage(L.GROUND, 0.6, 2.0, 1.0, 3, 1.0)]
			],
			[
				&"hamstring",
				&"pinning",
				0.0,
				[_status_on(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 2.0)]
			],
		],
		&"shadowstep":
		[
			[&"slip_away", &"", 0.0, [_status_on(L.SELF, S.NIMBLE, 4.0, 0.5)]],
			[&"throat_cut", &"", 0.0, [_by_damage(L.TARGET, S.BLEEDING, 4.0, 0.4, 0.0, 0.5)]],
			[
				&"cull",
				&"",
				0.0,
				[
					_damage(L.TARGET, 2.0, 0.0, 0.5).merged(
						{"low_health_below": 0.3, "low_multiplier": 3.0}
					)
				]
			],
			[&"twist_the_knife", &"throat_cut", 0.0, [_damage(L.TARGET, 2.5, 0.0, 1.0)]],
			[
				&"smoke_bomb",
				&"slip_away",
				0.0,
				[_status_on(L.AROUND_TARGET, S.WEAKENED, 4.0, 0.8, 2.0, 0.5)]
			],
		],
		&"red_thread":
		[
			[&"longer_thread", &"", 0.0, [_by_damage(L.TARGET, S.BLEEDING, 3.0, 0.4, 0.0, 1.5)]],
			[&"barbed", &"", 0.0, [_damage(L.TARGET, 1.0, 0.0, 0.3, 3, 0.5)]],
			[&"snare", &"", 0.0, [_status_on(L.TARGET, S.SLOWED, 3.0, 1.5)]],
			[
				&"rip",
				&"barbed",
				0.0,
				[_damage(L.TARGET, 3.0, 0.0, 1.8).merged({"ignores_armor": true})]
			],
			[&"tangle", &"snare", 0.0, [_status_on(L.AROUND_TARGET, S.SLOWED, 3.0, 1.5, 1.5)]],
		],
	}


func colourways() -> Dictionary[StringName, String]:
	return {&"rogue_nightshade": "Nightshade", &"rogue_viper": "Viper"}


func extras() -> Dictionary[StringName, Array]:
	return {&"glint": [&"every", 3.1], &"drop": [&"rate", 1.3], &"shard": [&"rate", 4.0]}

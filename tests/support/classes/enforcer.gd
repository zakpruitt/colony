extends ClassTable
## The Enforcer's numbers. No cache holds its artifact yet.


func fields() -> Dictionary:
	return {
		"display_name": "Enforcer",
		"role": ROLE.DAMAGE,
		"max_health": 70,
		"health_per_level": 9,
		"damage": 13,
		"damage_per_level": 3,
		"attack_interval": 1.2,
		"windup": 0.3,
		"attack_range": 5.0,
		"move_speed": 2.5,
		"crit_chance": 0.15,
		"armor": 2,
		"microskills": [&"lockpicker"],
		"microskill_levels": [2],
		"artifact_name": "Enforcer's Puck",
		"artifact_picture": &"enforcers_puck",
		"artifact_chance": 0.0,
		"recruit_gold": 600,
		"recruit_resource": &"clay",
		"recruit_resource_count": 30,
		"knack": &"claypits",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"slap_shot":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			7.0,
			0.4,
			&"heavy_swing",
			[
				_damage(L.ENEMIES, 0.6, 0.0, 0.3),
				_damage(L.ENEMIES, 0.6, 0.0, 0.7),
				_damage(L.ENEMIES, 1.2, 0.0, 1.2)
			]
		],
		&"into_the_boards":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			11.0,
			0.3,
			&"dash",
			[
				_damage(L.ENEMIES, 0.8),
				_push(L.ENEMIES, 24.0, 0.0),
				_damage(L.ENEMIES, 1.5, 0.0, 0.6),
				_status_on(L.ENEMIES, S.STUNNED, 1.0, 0.0, 0.0, 0.6)
			]
		],
		&"drop_the_gloves":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			8.0,
			0.3,
			&"flourish",
			[_damage(L.TARGET, 0.6, 0.0, 0.2, 5, 0.2), _damage(L.TARGET, 2.0, 0.0, 1.3)]
		],
		&"hat_trick":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			14.0,
			0.4,
			&"throw",
			[
				_damage(L.TARGET, 0.8, 0.0, 0.3),
				_damage(L.NEAREST_ENEMY, 1.1, 0.0, 0.8),
				_damage(L.NEAREST_ENEMY, 1.6, 0.0, 1.3),
				_damage(L.ENEMIES, 0.25, 0.0, 1.9, 4, 0.3)
			]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"slap_shot":
		[
			[&"one_timer", &"", 0.0, [_damage(L.ENEMIES, 0.9, 0.0, 1.6)]],
			[&"frozen_puck", &"", 0.0, [_status_on(L.ENEMIES, S.SLOWED, 4.0, 1.4, 0.0, 0.3)]],
			[&"top_corner", &"", 0.0, [], {"crits": true}],
			[&"deflection", &"one_timer", 0.0, [_damage(L.AROUND_TARGET, 0.7, 2.0, 0.5)]],
			[
				&"broken_stick",
				&"top_corner",
				0.0,
				[_by_damage(L.ENEMIES, S.BLEEDING, 4.0, 0.25, 0.0, 1.6)]
			],
		],
		&"into_the_boards":
		[
			[&"full_speed", &"", 0.0, [], {"strengthens": 0.5}],
			[&"pinned", &"", 0.0, [_status_on(L.ENEMIES, S.STUNNED, 2.0, 0.0, 0.0, 0.6)]],
			[&"broken_pane", &"", 0.0, [_damage(L.ENEMIES, 0.5, 0.0, 1.0, 3, 0.3)]],
			[&"finish_your_check", &"full_speed", 0.0, [_damage(L.NEAREST_ENEMY, 2.0, 0.0, 1.6)]],
			[&"big_hit", &"pinned", 0.0, [_status_on(L.ALLIES, S.MIGHTY, 5.0, 1.15, 0.0, 0.6)]],
		],
		&"drop_the_gloves":
		[
			[&"five_for_fighting", &"", 0.0, [_damage(L.TARGET, 0.6, 0.0, 1.5, 5, 0.2)]],
			[&"over_the_head", &"", 0.0, [_status_on(L.TARGET, S.STUNNED, 1.5)]],
			[&"helmet_off", &"", 0.0, [_status_on(L.TARGET, S.MARKED, 5.0, 1.2)]],
			[
				&"missing_tooth",
				&"five_for_fighting",
				0.0,
				[
					_damage(L.TARGET, 1.2, 0.0, 2.6).merged(
						{"low_health_below": 0.5, "low_multiplier": 2.0}
					)
				]
			],
			[&"whos_next", &"over_the_head", 0.0, [_damage(L.ANOTHER, 0.6, 0.0, 1.6, 3, 0.2)]],
		],
		&"hat_trick":
		[
			[&"overtime", &"", 0.0, [_damage(L.NEAREST_ENEMY, 2.2, 0.0, 1.8)]],
			[&"more_hats", &"", 0.0, [_damage(L.ENEMIES, 0.25, 0.0, 3.1, 4, 0.3)]],
			[&"spare_hat", &"", 0.0, [_of_health(L.ALLIES, S.SHIELDED, 5.0, 0.08, 0.0, 1.9)]],
			[
				&"goal_horn",
				&"overtime",
				0.0,
				[_status_on(L.ENEMIES, S.STUNNED, 1.0, 0.0, 0.0, 1.8)]
			],
			[
				&"nice_assist",
				&"spare_hat",
				0.0,
				[_status_on(L.ALLIES, S.MIGHTY, 4.0, 1.2, 0.0, 1.3)]
			],
		],
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"chip": [&"rate", 5.0], &"breath": [&"rate", 5.0 / 4.1]}

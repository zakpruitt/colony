extends ClassTable
## The Tinker's numbers.


func fields() -> Dictionary:
	return {
		"display_name": "Tinker",
		"role": ROLE.SUPPORT,
		"max_health": 50,
		"health_per_level": 7,
		"damage": 6,
		"damage_per_level": 2,
		"attack_interval": 1.2,
		"windup": 0.4,
		"attack_range": 5.0,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"armor": 2,
		"microskills": [&"trapspotter"],
		"microskill_levels": [3],
		"artifact_name": "Tinker's Wrench",
		"artifact_picture": &"tinkers_wrench",
		"artifact_chance": 0.05,
		"recruit_gold": 800,
		"recruit_resource": &"old_bones",
		"recruit_resource_count": 30,
		"knack": &"ember_deep",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"gadget_lob":
		[AIM.NEAREST_ENEMY, ANYWHERE, 6.0, 0.6, &"throw", [_damage(L.AROUND_TARGET, 1.5, 1.5)]],
		&"sentry":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			11.0,
			0.5,
			&"brace",
			[_damage(L.TARGET, 0.4, 0.0, 0.6, 5, 0.4)]
		],
		&"scan_beam":
		[
			AIM.FURTHEST_ENEMY,
			ANYWHERE,
			9.0,
			0.4,
			&"cast",
			[_status_on(L.TARGET, S.MARKED, 5.0, 1.25), _damage(L.TARGET, 1.6, 0.0, 0.9)]
		],
		&"arc_welder":
		[
			AIM.WEAKEST_ENEMY,
			ANYWHERE,
			8.0,
			0.3,
			&"channel",
			[_damage(L.TARGET, 0.25, 0.0, 0.2, 4, 0.2), _damage(L.TARGET, 1.2, 0.0, 1.0)]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"gadget_lob":
		[
			[&"cluster", &"", 0.0, [_damage(L.GROUND, 0.4, 1.5, 0.4, 3, 0.2)]],
			[&"shock_coil", &"", 0.0, [_status_on(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 1.5)]],
			[&"big_bang", &"", 1.5, []],
			[&"second_lob", &"cluster", 0.0, [_damage(L.AROUND_TARGET, 1.0, 1.5, 0.8)]],
			[&"live_wire", &"shock_coil", 0.0, [_damage(L.GROUND, 0.3, 1.5, 0.5, 4, 0.5)]],
		],
		&"sentry":
		[
			[&"long_belt", &"", 0.0, [_damage(L.TARGET, 0.4, 0.0, 2.6, 5, 0.4)]],
			[&"twin_barrels", &"", 0.0, [_damage(L.NEAREST_ENEMY, 0.4, 0.0, 0.8, 5, 0.4)]],
			[&"tracer", &"", 0.0, [_status_on(L.TARGET, S.MARKED, 4.0, 1.2, 0.0, 0.6)]],
			[&"last_round", &"long_belt", 0.0, [_damage(L.AROUND_TARGET, 1.5, 1.5, 4.8)]],
			[
				&"suppress",
				&"twin_barrels",
				0.0,
				[_status_on(L.AROUND_TARGET, S.SLOWED, 3.0, 1.5, 1.5, 0.6)]
			],
		],
		&"scan_beam":
		[
			[&"lock_on", &"", 0.0, [_damage(L.TARGET, 1.0, 0.0, 1.4)]],
			[&"weak_point", &"", 0.0, [_status_on(L.TARGET, S.WEAKENED, 4.0, 0.75)]],
			[&"wide_scan", &"", 0.0, [_status_on(L.AROUND_TARGET, S.MARKED, 5.0, 1.25, 2.0)]],
			[&"overload", &"lock_on", 0.0, [_damage(L.AROUND_TARGET, 1.2, 1.5, 1.9)]],
			[&"readout", &"weak_point", 0.0, [_status_on(L.ALLIES, S.MIGHTY, 6.0, 1.25, 0.0, 0.9)]],
		],
		&"arc_welder":
		[
			[&"long_arc", &"", 0.0, [_damage(L.TARGET, 0.25, 0.0, 1.2, 4, 0.2)]],
			[&"slag", &"", 0.0, [_by_damage(L.TARGET, S.BLEEDING, 4.0, 0.4, 0.0, 1.0)]],
			[&"flash", &"", 0.0, [_status_on(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 1.0, 1.0)]],
			[&"chain_arc", &"long_arc", 0.0, [_damage(L.NEAREST_ENEMY, 0.8, 0.0, 1.2, 2, 0.3)]],
			[&"tune_up", &"slag", 0.0, [_status_on(L.ALLIES, S.HASTED, 5.0, 0.85, 0.0, 1.0)]],
		],
	}


func colourways() -> Dictionary[StringName, String]:
	return {&"tinker_brasswork": "Brasswork", &"tinker_redline": "Redline"}


func extras() -> Dictionary[StringName, Array]:
	return {&"pack_spark": [&"rate", 3.6]}

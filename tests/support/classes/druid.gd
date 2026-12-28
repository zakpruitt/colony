extends ClassTable
## The Druid's numbers. No cache holds its artifact yet.


func fields() -> Dictionary:
	return {
		"display_name": "Druid",
		"role": ROLE.HEALER,
		"max_health": 75,
		"health_per_level": 10,
		"damage": 4,
		"damage_per_level": 1,
		"heal_power": 18,
		"heal_per_level": 1,
		"strikes_mend": true,
		"attack_interval": 1.4,
		"windup": 0.4,
		"attack_range": 1.8,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"armor": 2,
		"microskills": [&"mender"],
		"microskill_levels": [3],
		"artifact_name": "Druid's Acorn",
		"artifact_picture": &"druids_acorn",
		"artifact_chance": 0.0,
		"recruit_gold": 700,
		"recruit_resource": &"glowcaps",
		"recruit_resource_count": 40,
		"knack": &"old_crypt",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"seedling":
		[
			AIM.WEAKEST_ALLY,
			ANYWHERE,
			6.0,
			0.3,
			&"cast",
			[_status_on(L.TARGET, S.MENDING, 3.0, 0.12), _heal(L.TARGET, 1.4, 3.0)],
			{"condition": AbilityDef.Condition.ALLY_BELOW, "condition_share": 0.75}
		],
		&"barkskin":
		[
			AIM.WEAKEST_ALLY,
			ANYWHERE,
			9.0,
			0.3,
			&"prayer",
			[_status_on(L.TARGET, S.SHIELDED, 5.0, 1.2), _heal(L.TARGET, 0.6, 5.0)]
		],
		&"old_oak":
		[AIM.SELF, ANYWHERE, 13.0, 0.6, &"channel", [_heal(L.ALLIES, 0.2, 0.8, 4, 1.0)]],
		&"great_stag":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			14.0,
			0.6,
			&"channel",
			[_heal(L.ALLIES, 0.5, 0.4), _holy(L.ENEMIES, 1.0, 0.0, 1.0)]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"seedling":
		[
			[
				&"two_seeds",
				&"",
				0.0,
				[_status_on(L.ANOTHER, S.MENDING, 3.0, 0.12), _heal(L.ANOTHER, 0.9, 3.0)]
			],
			[&"dandelion", &"", 0.0, [_heal(L.ALLIES, 0.3, 3.4)]],
			[&"pollen", &"", 0.0, [_status_on(L.ENEMIES, S.BLINDED, 3.0, 0.35, 0.0, 3.0)]],
			[&"blooms_twice", &"dandelion", 0.0, [_heal(L.TARGET, 0.9, 4.5)]],
			[&"snapdragon", &"pollen", 0.0, [_holy(L.NEAREST_ENEMY, 0.5, 0.0, 1.0, 3, 1.0)]],
		],
		&"barkskin":
		[
			[&"sap", &"", 0.0, [_status_on(L.TARGET, S.MENDING, 5.0, 0.1)]],
			[&"splinters", &"", 0.0, [_holy(L.ENEMIES, 0.8, 0.0, 5.0)]],
			[&"shelter", &"", 0.0, [_status_on(L.ALLIES, S.SHIELDED, 5.0, 0.4)]],
			[&"evergreen", &"shelter", 0.0, [_status_on(L.TARGET, S.SHIELDED, 5.0, 0.9, 0.0, 5.2)]],
			[&"heartwood", &"sap", 0.0, [_status_on(L.TARGET, S.MIGHTY, 5.0, 1.2)]],
		],
		&"old_oak":
		[
			[&"squirrel", &"", 0.0, [_holy(L.NEAREST_ENEMY, 0.25, 0.0, 1.2, 5, 0.7)]],
			[&"falling_leaves", &"", 0.0, [_status_on(L.ALLIES, S.SHIELDED, 5.0, 0.35, 0.0, 1.5)]],
			[&"another_ring", &"", 0.0, [_heal(L.ALLIES, 0.3, 4.8, 2, 1.0)]],
			[
				&"cool_shade",
				&"falling_leaves",
				0.0,
				[_status_on(L.ENEMIES, S.WEAKENED, 5.0, 0.8, 0.0, 0.8)]
			],
			[&"ripe_acorns", &"another_ring", 0.0, [_heal(L.ALLIES, 0.4, 6.4)]],
		],
		&"great_stag":
		[
			[
				&"the_herd",
				&"",
				0.0,
				[_holy(L.ENEMIES, 0.4, 0.0, 1.3, 2, 0.3), _heal(L.ALLIES, 0.2, 1.0)]
			],
			[&"trample", &"", 0.0, [_status_on(L.ENEMIES, S.STUNNED, 1.0, 0.0, 0.0, 1.0)]],
			[&"fresh_grass", &"", 0.0, [_status_on(L.ALLIES, S.MENDING, 5.0, 0.1, 0.0, 0.4)]],
			[
				&"round_again",
				&"the_herd",
				0.0,
				[_holy(L.ENEMIES, 0.7, 0.0, 2.0), _heal(L.ALLIES, 0.3, 2.6)]
			],
			[&"on_the_horns", &"trample", 0.0, [_holy(L.STRONGEST_ENEMY, 1.5, 0.0, 1.1)]],
		],
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"antler": [&"kept", 6.0], &"leaf": [&"rate", 0.9]}

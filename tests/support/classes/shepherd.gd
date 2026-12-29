extends ClassTable
## The Shepherd's numbers. No cache holds its artifact yet.


func fields() -> Dictionary:
	return {
		"display_name": "Shepherd",
		"role": ROLE.HEALER,
		"max_health": 72,
		"health_per_level": 10,
		"damage": 4,
		"damage_per_level": 1,
		"heal_power": 18,
		"heal_per_level": 1,
		"attack_interval": 1.4,
		"windup": 0.4,
		"attack_range": 4.0,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"armor": 1,
		"microskills": [&"mender"],
		"microskill_levels": [3],
		"artifact_name": "Shepherd's Bell",
		"artifact_picture": &"shepherds_bell",
		"artifact_chance": 0.0,
		"recruit_gold": 900,
		"recruit_resource": &"clay",
		"recruit_resource_count": 30,
		"knack": &"claypits",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"fleece":
		[
			AIM.WEAKEST_ALLY,
			ANYWHERE,
			7.0,
			0.3,
			&"cast",
			[_status_on(L.TARGET, S.SHIELDED, 4.0, 1.4), _heal(L.TARGET, 0.4, 4.0)]
		],
		&"warm_milk":
		[
			AIM.WEAKEST_ALLY,
			ANYWHERE,
			6.0,
			0.3,
			&"cast",
			[_heal(L.TARGET, 1.6, 0.8)],
			{"condition": AbilityDef.Condition.ALLY_BELOW, "condition_share": 0.7}
		],
		&"counting_sheep":
		[
			AIM.SELF,
			ANYWHERE,
			14.0,
			0.6,
			&"channel",
			[
				_heal(L.ALLIES, 0.3, 0.4, 3, 0.5),
				_status_on(L.ENEMIES, S.STUNNED, 1.2, 0.0, 0.0, 1.6)
			]
		],
		&"whole_flock":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			14.0,
			0.6,
			&"channel",
			[_heal(L.ALLIES, 0.6, 0.5), _holy(L.ENEMIES, 0.4, 0.0, 1.0, 3, 0.3)]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"fleece":
		[
			[&"winter_coat", &"", 0.0, [_status_on(L.TARGET, S.SHIELDED, 4.0, 2.2)]],
			[&"woolly_jumpers", &"", 0.0, [_status_on(L.ALLIES, S.SHIELDED, 4.0, 0.5)]],
			[&"static", &"", 0.0, [_holy(L.NEAREST_ENEMY, 0.4, 0.0, 1.0, 4, 0.9)]],
			[&"warm_in_there", &"winter_coat", 0.0, [_status_on(L.TARGET, S.MENDING, 4.0, 0.18)]],
			[&"springy", &"static", 0.0, [_push(L.NEAREST_ENEMY, 1.5, 0.0).merged({"delay": 1.0})]],
		],
		&"warm_milk":
		[
			[&"honey_in_it", &"", 0.0, [_status_on(L.TARGET, S.MENDING, 5.0, 0.2, 0.0, 0.8)]],
			[&"seconds", &"", 0.0, [_heal(L.ANOTHER, 0.9, 1.6)]],
			[&"strong_bones", &"", 0.0, [_status_on(L.TARGET, S.SHIELDED, 5.0, 0.6, 0.0, 0.8)]],
			[
				&"full_cream",
				&"honey_in_it",
				0.0,
				[_status_on(L.TARGET, S.MIGHTY, 5.0, 1.2, 0.0, 0.8)]
			],
			[&"spilt_milk", &"seconds", 0.0, [_status_on(L.ENEMIES, S.SLOWED, 4.0, 1.4, 0.0, 1.6)]],
		],
		&"counting_sheep":
		[
			[&"four_five", &"", 0.0, [_heal(L.ALLIES, 0.3, 1.9, 2, 0.5)]],
			[&"heavy_eyelids", &"", 0.0, [_status_on(L.ENEMIES, S.MARKED, 4.0, 1.2, 0.0, 1.6)]],
			[&"sweet_dreams", &"", 0.0, [_status_on(L.ALLIES, S.MENDING, 5.0, 0.1, 0.0, 1.6)]],
			[&"black_sheep", &"four_five", 0.0, [_holy(L.NEAREST_ENEMY, 1.5, 0.0, 2.9)]],
			[&"lost_count", &"heavy_eyelids", 0.0, [_holy(L.ENEMIES, 0.5, 0.0, 2.9)]],
		],
		&"whole_flock":
		[
			[&"the_dog", &"", 0.0, [_status_on(L.ENEMIES, S.SLOWED, 4.0, 1.5, 0.0, 1.0)]],
			[&"the_ram", &"", 0.0, [_status_on(L.ENEMIES, S.STUNNED, 1.0, 0.0, 0.0, 0.8)]],
			[&"wool_everywhere", &"", 0.0, [_status_on(L.ALLIES, S.SHIELDED, 5.0, 0.4, 0.0, 1.2)]],
			[&"stragglers", &"the_dog", 0.0, [_holy(L.ENEMIES, 0.5, 0.0, 2.4, 2, 0.4)]],
			[
				&"wheres_the_lamb",
				&"the_ram",
				0.0,
				[
					_holy(L.STRONGEST_ENEMY, 1.2, 0.0, 2.0),
					_status_on(L.STRONGEST_ENEMY, S.STUNNED, 1.0, 0.0, 0.0, 2.0)
				]
			],
		],
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"tuft": [&"rate", 0.7]}


## The lines of its wool and of its sheep, which the glow lightens to the colour itself.
func mixed_colours(tone: DeepglowTone) -> Array[Color]:
	return [tone.dim.lerp(tone.colour, 0.6)]

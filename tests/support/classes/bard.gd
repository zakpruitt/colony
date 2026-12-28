extends ClassTable
## The Bard's numbers.


func fields() -> Dictionary:
	return {
		"display_name": "Bard",
		"role": ROLE.SUPPORT,
		"max_health": 65,
		"health_per_level": 8,
		"damage": 4,
		"damage_per_level": 1,
		"attack_interval": 1.0,
		"windup": 0.3,
		"attack_range": 5.0,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"armor": 1,
		"microskills": [&"runereader"],
		"microskill_levels": [4],
		"knack": &"claypits",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"ballad":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			6.0,
			0.5,
			&"cast",
			[_damage(L.TARGET, 1.0, 0.0, 0.5, 2, 0.4), _status_on(L.ALLIES, S.HASTED, 5.0, 0.85)]
		],
		&"crescendo":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			9.0,
			0.6,
			&"shout",
			[
				_damage(L.TARGET, 0.8, 0.0, 0.3),
				_damage(L.TARGET, 1.0, 0.0, 0.7),
				_damage(L.TARGET, 2.0, 0.0, 1.1),
				_status_on(L.ALLIES, S.MIGHTY, 5.0, 1.1, 0.0, 1.1)
			]
		],
		&"earworm":
		[
			AIM.FURTHEST_ENEMY,
			ANYWHERE,
			8.0,
			0.4,
			&"channel",
			[_damage(L.TARGET, 0.6, 0.0, 0.5, 3, 0.4), _status_on(L.TARGET, S.WEAKENED, 4.0, 0.8)]
		],
		&"bassline":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			11.0,
			0.6,
			&"heavy_swing",
			[_damage(L.AROUND_TARGET, 2.0, 1.5, 0.5)]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"ballad":
		[
			[&"third_verse", &"", 0.0, [_damage(L.TARGET, 1.0, 0.0, 1.3)]],
			[&"marching_beat", &"", 0.0, [_status_on(L.ALLIES, S.HASTED, 5.0, 0.75)]],
			[&"held_note", &"", 0.0, [_status_on(L.ALLIES, S.HASTED, 8.0, 0.85)]],
			[&"encore", &"third_verse", 0.0, [_damage(L.TARGET, 0.7, 0.0, 1.8, 3, 0.3)]],
			[&"rousing_chorus", &"marching_beat", 0.0, [_status_on(L.ALLIES, S.MIGHTY, 5.0, 1.15)]],
		],
		&"crescendo":
		[
			[&"fortissimo", &"", 0.0, [_damage(L.TARGET, 2.5, 0.0, 1.5)]],
			[&"resonance", &"", 0.0, [_damage(L.AROUND_TARGET, 1.5, 1.5, 1.1)]],
			[&"deafen", &"", 0.0, [_status_on(L.TARGET, S.STUNNED, 1.0, 0.0, 0.0, 1.1)]],
			[
				&"standing_ovation",
				&"fortissimo",
				0.0,
				[_status_on(L.ALLIES, S.MIGHTY, 5.0, 1.2, 0.0, 1.5)]
			],
			[&"echo", &"resonance", 0.0, [_damage(L.AROUND_TARGET, 1.0, 2.0, 1.6)]],
		],
		&"earworm":
		[
			[&"stuck_in_the_head", &"", 0.0, [_damage(L.TARGET, 0.6, 0.0, 1.7, 3, 0.4)]],
			[&"catchy", &"", 0.0, [_status_on(L.AROUND_TARGET, S.WEAKENED, 4.0, 0.8, 1.5)]],
			[&"off_beat", &"", 0.0, [_status_on(L.TARGET, S.SLOWED, 4.0, 1.4)]],
			[&"singalong", &"catchy", 0.0, [_damage(L.AROUND_TARGET, 0.6, 1.5, 0.5, 3, 0.4)]],
			[&"dizzy", &"off_beat", 0.0, [_status_on(L.TARGET, S.STUNNED, 1.0, 0.0, 0.0, 1.7)]],
		],
		&"bassline":
		[
			[&"the_drop", &"", 0.0, [_status_on(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 1.5, 0.5)]],
			[&"sub_bass", &"", 1.0, []],
			[&"groove", &"", 0.0, [_status_on(L.ALLIES, S.HASTED, 5.0, 0.85, 0.0, 0.5)]],
			[&"reverb", &"sub_bass", 0.0, [_damage(L.GROUND, 1.2, 2.0, 1.1)]],
			[
				&"feel_the_beat",
				&"groove",
				0.0,
				[_status_on(L.ALLIES, S.MIGHTY, 5.0, 1.15, 0.0, 0.5)]
			],
		],
	}


func colourways() -> Dictionary[StringName, String]:
	return {&"bard_goldenvoice": "Goldenvoice", &"bard_seafoam": "Seafoam"}


func extras() -> Dictionary[StringName, Array]:
	return {&"note": [&"every", 0.55]}

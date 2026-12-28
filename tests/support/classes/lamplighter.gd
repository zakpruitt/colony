extends ClassTable
## The Lamplighter's numbers. No cache holds its artifact yet.


func fields() -> Dictionary:
	return {
		"display_name": "Lamplighter",
		"role": ROLE.SUPPORT,
		"max_health": 60,
		"health_per_level": 8,
		"damage": 4,
		"damage_per_level": 1,
		"attack_interval": 1.2,
		"windup": 0.4,
		"attack_range": 5.0,
		"move_speed": 2.5,
		"crit_chance": 0.1,
		"armor": 1,
		"microskills": [&"trapspotter"],
		"microskill_levels": [3],
		"artifact_name": "Lamplighter's Matchbox",
		"artifact_picture": &"lamplighters_matchbox",
		"artifact_chance": 0.0,
		"recruit_gold": 800,
		"recruit_resource": &"old_bones",
		"recruit_resource_count": 30,
		"knack": &"old_crypt",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"lit_ground":
		[AIM.DAMAGE_ALLY, ANYWHERE, 10.0, 0.4, &"cast", [_status_on(L.TARGET, S.KEEN, 4.0, 1.0)]],
		&"moths":
		[
			AIM.STRONGEST_ENEMY,
			ANYWHERE,
			11.0,
			0.4,
			&"cast",
			[_status_on(L.TARGET, S.MARKED, 5.0, 1.3)]
		],
		&"dazzle":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			12.0,
			0.5,
			&"cast",
			[_status_on(L.ENEMIES, S.BLINDED, 2.5, 1.0)]
		],
		&"pass_the_flame":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			12.0,
			0.5,
			&"cast",
			[_status_on(L.ALLIES, S.KEEN, 6.0, 0.25), _by_damage(L.TARGET, S.BURNING, 4.0, 0.8)]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"lit_ground":
		[
			[&"room_for_everyone", &"", 0.0, [_status_on(L.ALLIES, S.KEEN, 4.0, 0.5)]],
			[&"come_along", &"", 0.0, [_status_on(L.TARGET, S.KEEN, 6.0, 1.0)]],
			[&"night_light", &"", 0.0, [_of_health(L.TARGET, S.MENDING, 4.0, 0.03)]],
			[
				&"flying_sparks",
				&"come_along",
				0.0,
				[_damage(L.NEAREST_ENEMY, 0.6, 0.0, 0.5, 4, 1.0)]
			],
			[
				&"last_flare",
				&"room_for_everyone",
				0.0,
				[_by_damage(L.ENEMIES, S.BURNING, 4.0, 0.6, 0.0, 4.0)]
			],
		],
		&"moths":
		[
			[&"second_cloud", &"", 0.0, [_status_on(L.ANOTHER, S.MARKED, 5.0, 1.3)]],
			[&"wing_dust", &"", 0.0, [_status_on(L.TARGET, S.BLINDED, 5.0, 0.4)]],
			[&"the_big_moth", &"", 0.0, [_damage(L.TARGET, 1.5, 0.0, 1.0, 3, 1.2)]],
			[&"moth_eaten", &"wing_dust", 0.0, [_status_on(L.TARGET, S.WEAKENED, 5.0, 0.8)]],
			[
				&"to_the_next_light",
				&"second_cloud",
				0.0,
				[_status_on(L.ANOTHER, S.MARKED, 5.0, 1.3, 0.0, 5.0)]
			],
		],
		&"dazzle":
		[
			[&"double_flash", &"", 0.0, [_status_on(L.ENEMIES, S.BLINDED, 2.0, 1.0, 0.0, 2.5)]],
			[&"wrong_one", &"", 0.0, [_damage(L.ENEMIES, 1.5, 0.0, 1.2)]],
			[&"behind_the_light", &"", 0.0, [_of_health(L.ALLIES, S.SHIELDED, 5.0, 0.08)]],
			[&"white_hot", &"wrong_one", 0.0, [_by_damage(L.ENEMIES, S.BURNING, 4.0, 0.5)]],
			[&"long_shadows", &"double_flash", 0.0, [_status_on(L.ENEMIES, S.STUNNED, 1.0)]],
		],
		&"pass_the_flame":
		[
			[&"hotter_and_hotter", &"", 0.0, [_status_on(L.ALLIES, S.KEEN, 6.0, 0.4)]],
			[&"keep_it_going", &"", 0.0, [_status_on(L.ALLIES, S.KEEN, 10.0, 0.25)]],
			[&"warm_hands", &"", 0.0, [_of_health(L.ALLIES, S.MENDING, 6.0, 0.015)]],
			[
				&"jumping_flame",
				&"hotter_and_hotter",
				0.0,
				[_by_damage(L.AROUND_TARGET, S.BURNING, 4.0, 0.6, 2.0)]
			],
			[
				&"last_throw",
				&"keep_it_going",
				0.0,
				[_damage(L.NEAREST_ENEMY, 0.8, 0.0, 6.0, 4, 0.1)]
			],
		],
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"mote": [&"rate", 2.0]}

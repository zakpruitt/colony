extends ClassTable
## The Shellback's numbers. No cache holds its artifact yet.

## Each of its moves waits for an enemy close by, and the last for something to give back.
const WAITS: Dictionary = {"condition": AbilityDef.Condition.ENEMY_WITHIN, "condition_tiles": 2.0}
const KEEPS: Dictionary = {"condition": AbilityDef.Condition.KEPT_AT_LEAST, "condition_share": 0.15}


func fields() -> Dictionary:
	return {
		"display_name": "Shellback",
		"role": ROLE.TANK,
		"max_health": 140,
		"health_per_level": 17,
		"damage": 6,
		"damage_per_level": 1,
		"attack_interval": 1.4,
		"windup": 0.4,
		"attack_range": 1.8,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"armor": 5,
		"microskills": [&"strongarm"],
		"microskill_levels": [3],
		"artifact_name": "Shellback's Old Shell",
		"artifact_picture": &"shellbacks_old_shell",
		"artifact_chance": 0.0,
		"recruit_gold": 500,
		"recruit_resource": &"glowcaps",
		"recruit_resource_count": 40,
		"knack": &"mossy_hollow",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"duck_in":
		[
			AIM.SELF,
			ANYWHERE,
			11.0,
			0.3,
			&"brace",
			[_of_health(L.SELF, S.SHIELDED, 3.0, 0.3), _damage(L.ENEMIES, 2.5, 2.0, 3.0)],
			WAITS
		],
		&"rollout":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			9.0,
			0.4,
			&"dash",
			[_damage(L.ENEMIES, 1.5, 0.0, 0.4, 2, 0.7)],
			WAITS
		],
		&"slick":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			10.0,
			0.4,
			&"cast",
			[
				_status_on(L.ENEMIES, S.SLOWED, 4.0, 1.4, 4.0),
				_damage(L.ENEMIES, 2.5, 4.0, 1.0),
				_push(L.ENEMIES, 1.5, 4.0).merged({"delay": 1.0})
			],
			WAITS
		],
		&"give_it_back":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			12.0,
			0.5,
			&"channel",
			[_kept_damage(L.ENEMIES, 0.8, 0.0, 0.3)],
			KEEPS
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"duck_in":
		[
			[&"room_for_one_more", &"", 0.0, [_of_health(L.ANOTHER, S.SHIELDED, 3.0, 0.2)]],
			[&"hard_edge", &"", 0.0, [_damage(L.ENEMIES, 0.6, 2.0, 0.5, 3, 1.0)]],
			[&"sleep_it_off", &"", 0.0, [_of_health(L.SELF, S.MENDING, 3.0, 0.04)]],
			[
				&"spring_back",
				&"hard_edge",
				0.0,
				[_push(L.ENEMIES, 1.5, 2.0).merged({"delay": 3.0})]
			],
			[
				&"twice_shy",
				&"sleep_it_off",
				0.0,
				[_of_health(L.SELF, S.SHIELDED, 3.0, 0.2, 0.0, 3.2)]
			],
		],
		&"rollout":
		[
			[&"slime_trail", &"", 0.0, [_status_on(L.ENEMIES, S.SLOWED, 4.0, 1.4, 0.0, 0.4)]],
			[&"bowled_over", &"", 0.0, [_status_on(L.ENEMIES, S.STUNNED, 1.0, 0.0, 0.0, 0.4)]],
			[&"rolling_faster", &"", 0.0, [], {"strengthens": 0.4}],
			[&"off_the_wall", &"rolling_faster", 0.0, [_damage(L.ENEMIES, 2.0, 0.0, 1.8)]],
			[
				&"flattened",
				&"bowled_over",
				0.0,
				[_status_on(L.ENEMIES, S.MARKED, 4.0, 1.15, 0.0, 1.1)]
			],
		],
		&"slick":
		[
			[&"stuck_fast", &"", 0.0, [_status_on(L.NEAREST_ENEMY, S.STUNNED, 1.5)]],
			[&"bubbles", &"", 0.0, [_damage(L.ENEMIES, 0.8, 4.0, 1.5, 3, 0.8)]],
			[&"slippery", &"", 0.0, [_status_on(L.ENEMIES, S.BLINDED, 4.0, 0.3, 4.0)]],
			[
				&"second_coat",
				&"bubbles",
				0.0,
				[
					_status_on(L.ENEMIES, S.SLOWED, 4.0, 1.4, 4.0, 4.0),
					_damage(L.ENEMIES, 1.5, 4.0, 4.5)
				]
			],
			[&"cool_slime", &"slippery", 0.0, [_of_health(L.ALLIES, S.MENDING, 5.0, 0.015)]],
		],
		&"give_it_back":
		[
			[&"for_the_others", &"", 0.0, [_kept_heal(L.ALLIES, 0.08, 0.3)]],
			[&"twice_round", &"", 0.0, [_kept_damage(L.ENEMIES, 0.4, 0.0, 0.9)]],
			[&"too_bright", &"", 0.0, [_status_on(L.ENEMIES, S.BLINDED, 3.0, 0.5, 0.0, 0.3)]],
			[
				&"bill_for_the_boss",
				&"twice_round",
				0.0,
				[_kept_damage(L.STRONGEST_ENEMY, 0.8, 0.0, 0.5)]
			],
			[
				&"small_change",
				&"for_the_others",
				0.0,
				[_by_kept(L.ALLIES, S.SHIELDED, 5.0, 0.08, 0.0, 0.5)]
			],
		],
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"spiral": [&"every", 3.6], &"back_light": [&"every", 4.1], &"drip": [&"rate", 0.55]}

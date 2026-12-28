extends ClassTable
## The Shellback's numbers. No cache holds its artifact yet.

## Each of its moves waits for an enemy close by, and the last for something to give back.
const WAITS: Dictionary = {"condition": AbilityDef.Condition.ENEMY_WITHIN, "condition_tiles": 2.0}
const KEEPS: Dictionary = {"condition": AbilityDef.Condition.KEPT_AT_LEAST, "condition_share": 0.15}
## What each ability does in a fight, second by second, bare and with its five augments: what its
## card and theirs say. The Shellback deals 10, each hero has 1,000 health, and the enemies stand 1,
## 3 and 6 tiles from it, the last the strongest.
const SEEN: Dictionary[StringName, Array] = {
	&"duck_in":
	[
		[
			"0.0 shellback shielded 300.00",
			"1.0 enemy 1 hits shellback's shield for 100",
			"1.0 shellback shielded 200.00",
			"3.0 shellback hits enemy 1 for 25",
			"3.0 shellback shielded no more",
		],
		[
			"0.0 rogue shielded 200.00",
			"0.0 shellback mending 40.00",
			"0.0 shellback shielded 300.00",
			"0.5 shellback hits enemy 1 for 6",
			"1.0 enemy 1 hits shellback's shield for 100",
			"1.0 shellback heals shellback by 40",
			"1.0 shellback shielded 200.00",
			"1.5 shellback hits enemy 1 for 6",
			"2.0 shellback heals shellback by 40",
			"2.5 shellback hits enemy 1 for 6",
			"3.0 shellback heals shellback by 40",
			"3.0 shellback hits enemy 1 for 25",
			"3.0 enemy 1 is moved +1.5",
			"3.0 rogue shielded no more",
			"3.0 shellback mending no more",
			"3.0 shellback shielded no more",
			"3.2 shellback shielded 200.00",
			"6.2 shellback shielded no more",
		],
	],
	&"rollout":
	[
		[
			"0.4 shellback hits enemy 1 for 15",
			"0.4 shellback hits enemy 2 for 15",
			"0.4 shellback hits enemy 3 for 15",
			"1.1 shellback hits enemy 1 for 15",
			"1.1 shellback hits enemy 2 for 15",
			"1.1 shellback hits enemy 3 for 15",
		],
		[
			"0.4 shellback hits enemy 1 for 21",
			"0.4 shellback hits enemy 2 for 21",
			"0.4 shellback hits enemy 3 for 21",
			"0.4 enemy 1 slowed 1.40",
			"0.4 enemy 1 stunned",
			"0.4 enemy 2 slowed 1.40",
			"0.4 enemy 2 stunned",
			"0.4 enemy 3 slowed 1.40",
			"0.4 enemy 3 stunned",
			"1.1 shellback hits enemy 1 for 21",
			"1.1 shellback hits enemy 2 for 21",
			"1.1 shellback hits enemy 3 for 21",
			"1.1 enemy 1 marked 1.15",
			"1.1 enemy 2 marked 1.15",
			"1.1 enemy 3 marked 1.15",
			"1.4 enemy 1 stunned no more",
			"1.4 enemy 2 stunned no more",
			"1.4 enemy 3 stunned no more",
			"1.8 shellback hits enemy 1 for 23",
			"1.8 shellback hits enemy 2 for 23",
			"1.8 shellback hits enemy 3 for 23",
			"4.4 enemy 1 slowed no more",
			"4.4 enemy 2 slowed no more",
			"4.4 enemy 3 slowed no more",
			"5.1 enemy 1 marked no more",
			"5.1 enemy 2 marked no more",
			"5.1 enemy 3 marked no more",
		],
	],
	&"slick":
	[
		[
			"0.0 enemy 1 slowed 1.40",
			"0.0 enemy 2 slowed 1.40",
			"1.0 shellback hits enemy 1 for 25",
			"1.0 shellback hits enemy 2 for 25",
			"1.0 enemy 1 is moved +1.5",
			"1.0 enemy 2 is moved +1.5",
			"4.0 enemy 1 slowed no more",
			"4.0 enemy 2 slowed no more",
		],
		[
			"0.0 bard mending 15.00",
			"0.0 cleric mending 15.00",
			"0.0 enemy 1 blinded 0.30",
			"0.0 enemy 1 slowed 1.40",
			"0.0 enemy 1 stunned",
			"0.0 enemy 2 blinded 0.30",
			"0.0 enemy 2 slowed 1.40",
			"0.0 rogue mending 15.00",
			"0.0 shellback mending 15.00",
			"1.0 shellback heals shellback by 15",
			"1.0 shellback heals rogue by 15",
			"1.0 shellback heals bard by 15",
			"1.0 shellback heals cleric by 15",
			"1.0 shellback hits enemy 1 for 25",
			"1.0 shellback hits enemy 2 for 25",
			"1.0 enemy 1 is moved +1.5",
			"1.0 enemy 2 is moved +1.5",
			"1.5 shellback hits enemy 1 for 8",
			"1.5 enemy 1 stunned no more",
			"2.0 shellback heals shellback by 15",
			"2.0 shellback heals rogue by 15",
			"2.0 shellback heals bard by 15",
			"2.0 shellback heals cleric by 15",
			"2.3 shellback hits enemy 1 for 8",
			"3.0 shellback heals shellback by 15",
			"3.0 shellback heals rogue by 15",
			"3.0 shellback heals bard by 15",
			"3.0 shellback heals cleric by 15",
			"3.1 shellback hits enemy 1 for 8",
			"4.0 shellback heals shellback by 15",
			"4.0 shellback heals rogue by 15",
			"4.0 shellback heals bard by 15",
			"4.0 shellback heals cleric by 15",
			"4.0 enemy 1 blinded no more",
			"4.0 enemy 2 blinded no more",
			"4.0 enemy 2 slowed no more",
			"4.5 shellback hits enemy 1 for 15",
			"5.0 shellback heals shellback by 15",
			"5.0 shellback heals rogue by 15",
			"5.0 shellback heals bard by 15",
			"5.0 shellback heals cleric by 15",
			"5.0 bard mending no more",
			"5.0 cleric mending no more",
			"5.0 rogue mending no more",
			"5.0 shellback mending no more",
			"8.0 enemy 1 slowed no more",
		],
	],
	&"give_it_back":
	[
		[
			"0.3 shellback hits enemy 1 for 160",
			"0.3 shellback hits enemy 2 for 160",
			"0.3 shellback hits enemy 3 for 160",
		],
		[
			"0.3 shellback hits enemy 1 for 160",
			"0.3 shellback hits enemy 2 for 160",
			"0.3 shellback hits enemy 3 for 160",
			"0.3 shellback heals shellback by 16",
			"0.3 shellback heals rogue by 16",
			"0.3 shellback heals bard by 16",
			"0.3 shellback heals cleric by 16",
			"0.3 enemy 1 blinded 0.50",
			"0.3 enemy 2 blinded 0.50",
			"0.3 enemy 3 blinded 0.50",
			"0.5 shellback hits enemy 3 for 160",
			"0.5 bard shielded 16.00",
			"0.5 cleric shielded 16.00",
			"0.5 rogue shielded 16.00",
			"0.5 shellback shielded 16.00",
			"0.9 shellback hits enemy 1 for 80",
			"0.9 shellback hits enemy 2 for 80",
			"0.9 shellback hits enemy 3 for 80",
			"3.3 enemy 1 blinded no more",
			"3.3 enemy 2 blinded no more",
			"3.3 enemy 3 blinded no more",
			"5.5 bard shielded no more",
			"5.5 cleric shielded no more",
			"5.5 rogue shielded no more",
			"5.5 shellback shielded no more",
		],
	],
}


func fields() -> Dictionary:
	return {
		"display_name": "Shellback",
		"role": ROLE.TANK,
		"max_health": 140,
		"health_per_level": 16,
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

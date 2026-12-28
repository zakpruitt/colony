extends ClassTable
## The Reaper's numbers. No cache holds its artifact yet.

## What each ability does in a fight, second by second, bare and with its five augments: what its
## card and theirs say. The Reaper deals 20 and each hero has 1,000 health; enemy 1 is the nearest,
## enemy 2 the weakest and near its end, enemy 3 stands beside that one and is the strongest. Enemy
## 1 strikes the Reaper for 100 a second after it has used Out of the Mist, and again a second and a
## half later.
const SEEN: Dictionary[StringName, Array] = {
	&"out_of_the_mist":
	[
		[
			"0.0 reaper untouchable 0.00",
			"0.5 reaper hits every enemy for 14",
			"1.0 reaper hits every enemy for 14",
			"1.5 reaper hits every enemy for 14",
			"1.5 every enemy bleeding 4.00",
			"2.0 reaper untouchable no more",
			"2.5 enemy 1 hits reaper for 100",
			"2.5 reaper hits every enemy for 4",
			"3.5 reaper hits every enemy for 4",
			"4.5 reaper hits every enemy for 4",
			"5.5 reaper hits every enemy for 4",
			"5.5 every enemy bleeding no more",
		],
		[
			"0.0 every enemy blinded 0.50",
			"0.0 reaper untouchable 0.00",
			"0.5 reaper hits every enemy for 21",
			"0.5 every enemy slowed 1.40",
			"1.0 reaper hits every enemy for 21",
			"1.5 reaper hits every enemy for 21",
			"1.5 every enemy bleeding 6.00",
			"2.0 reaper hits every enemy for 14",
			"2.5 reaper hits every enemy for 10",
			"3.0 every enemy blinded no more",
			"3.0 reaper untouchable no more",
			"3.5 reaper hits every enemy for 10",
			"4.5 reaper hits every enemy for 10",
			"4.5 every enemy slowed no more",
			"5.5 reaper hits every enemy for 10",
			"6.5 reaper hits every enemy for 6",
			"7.5 reaper hits every enemy for 6",
			"7.5 every enemy bleeding no more",
		],
	],
	&"sow_and_reap":
	[
		[
			"2.0 reaper hits every enemy for 56",
		],
		[
			"0.0 every enemy blinded 0.50",
			"0.0 every enemy stunned",
			"0.5 reaper hits every enemy for 6",
			"1.0 reaper hits every enemy for 6",
			"1.0 every enemy stunned no more",
			"1.5 reaper hits every enemy for 6",
			"2.0 reaper hits every enemy for 78",
			"3.0 every enemy blinded no more",
			"3.6 reaper hits every enemy for 36",
		],
	],
	&"last_straw":
	[
		[
			"0.0 reaper hits enemy 2 for 110",
			"0.8 reaper hits enemy 1 for 40",
		],
		[
			"0.0 reaper hits enemy 2 for 154",
			"0.0 reaper heals reaper by 100",
			"0.3 reaper hits enemy 3 for 36",
			"0.4 every enemy stunned",
			"0.8 reaper hits enemy 1 for 56",
			"0.8 bard mighty 1.15",
			"0.8 cleric mighty 1.15",
			"0.8 knight mighty 1.15",
			"0.8 reaper mighty 1.15",
			"1.4 every enemy stunned no more",
			"4.8 bard mighty no more",
			"4.8 cleric mighty no more",
			"4.8 knight mighty no more",
			"4.8 reaper mighty no more",
		],
	],
	&"harvest_moon":
	[
		[
			"1.2 reaper hits every enemy for 70",
		],
		[
			"0.0 bard mighty 1.15",
			"0.0 cleric mighty 1.15",
			"0.0 every enemy stunned",
			"0.0 knight mighty 1.15",
			"0.0 reaper mighty 1.15",
			"1.2 reaper hits every enemy for 81",
			"1.2 every enemy slowed 1.40",
			"1.2 every enemy stunned no more",
			"1.8 reaper hits enemy 3 for 57",
			"2.2 reaper hits every enemy for 57",
			"5.0 bard mighty no more",
			"5.0 cleric mighty no more",
			"5.0 knight mighty no more",
			"5.0 reaper mighty no more",
			"5.2 every enemy slowed no more",
		],
	],
}


func fields() -> Dictionary:
	return {
		"display_name": "Reaper",
		"role": ROLE.DAMAGE,
		"max_health": 62,
		"health_per_level": 9,
		"damage": 14,
		"damage_per_level": 4,
		"attack_interval": 1.4,
		"windup": 0.4,
		"attack_range": 1.4,
		"move_speed": 2.5,
		"crit_chance": 0.15,
		"armor": 1,
		"microskills": [&"lockpicker"],
		"microskill_levels": [2],
		"artifact_name": "Reaper's Hourglass",
		"artifact_picture": &"reapers_hourglass",
		"artifact_chance": 0.0,
		"recruit_gold": 1000,
		"recruit_resource": &"old_bones",
		"recruit_resource_count": 30,
		"knack": &"mossy_hollow",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"out_of_the_mist":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			10.0,
			0.3,
			&"dash",
			[
				_status_on(L.SELF, S.UNTOUCHABLE, 2.0),
				_damage(L.ENEMIES, 0.7, 0.0, 0.5, 3, 0.5),
				_by_damage(L.ENEMIES, S.BLEEDING, 4.0, 0.2, 0.0, 1.5)
			]
		],
		&"sow_and_reap":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			11.0,
			0.4,
			&"heavy_swing",
			[_damage(L.ENEMIES, 2.8, 0.0, 2.0)]
		],
		&"last_straw":
		[
			AIM.WEAKEST_ENEMY,
			ANYWHERE,
			8.0,
			0.3,
			&"heavy_swing",
			[_far_harder(_damage(L.TARGET, 2.2)), _damage(L.NEAREST_ENEMY, 2.0, 0.0, 0.8)]
		],
		&"harvest_moon":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			14.0,
			0.8,
			&"heavy_swing",
			[_damage(L.ENEMIES, 3.5, 0.0, 1.2)]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	var of_health: Dictionary = {"scale": AbilityEffect.Scale.RECEIVER_MAX_HEALTH}
	return {
		&"out_of_the_mist":
		[
			[
				&"thick_as_soup",
				&"",
				0.0,
				[_status_on(L.SELF, S.UNTOUCHABLE, 3.0), _damage(L.ENEMIES, 0.7, 0.0, 2.0)]
			],
			[&"at_the_ankles", &"", 0.0, [_status_on(L.ENEMIES, S.SLOWED, 4.0, 1.4, 0.0, 0.5)]],
			[&"whetstone", &"", 0.0, [], {"strengthens": 0.5}],
			[&"lost_in_it", &"thick_as_soup", 0.0, [_status_on(L.ENEMIES, S.BLINDED, 3.0, 0.5)]],
			[
				&"old_wounds",
				&"whetstone",
				0.0,
				[_by_damage(L.ENEMIES, S.BLEEDING, 6.0, 0.3, 0.0, 1.5)]
			],
		],
		&"sow_and_reap":
		[
			[&"good_year", &"", 0.0, [], {"strengthens": 0.4}],
			[&"crows", &"", 0.0, [_damage(L.ENEMIES, 0.3, 0.0, 0.5, 3, 0.5)]],
			[&"deep_roots", &"", 0.0, [_status_on(L.ENEMIES, S.STUNNED, 1.0)]],
			[&"second_crop", &"good_year", 0.0, [_damage(L.ENEMIES, 1.8, 0.0, 3.6)]],
			[&"scarecrow", &"crows", 0.0, [_status_on(L.ENEMIES, S.BLINDED, 3.0, 0.5)]],
		],
		&"last_straw":
		[
			[&"straw_by_straw", &"", 0.0, [], {"strengthens": 0.4}],
			[&"waste_nothing", &"", 0.0, [_heal(L.SELF, 0.1).merged(of_health)]],
			[&"pick_of_the_crop", &"", 0.0, [_far_harder(_damage(L.ANOTHER, 1.8, 0.0, 0.3))]],
			[
				&"passed_round",
				&"waste_nothing",
				0.0,
				[_status_on(L.ALLIES, S.MIGHTY, 4.0, 1.15, 0.0, 0.8)]
			],
			[
				&"cold_feet",
				&"pick_of_the_crop",
				0.0,
				[_status_on(L.ENEMIES, S.STUNNED, 1.0, 0.0, 0.0, 0.4)]
			],
		],
		&"harvest_moon":
		[
			[&"new_moon", &"", 0.0, [_damage(L.ENEMIES, 2.5, 0.0, 2.2)]],
			[&"moonstruck", &"", 0.0, [_status_on(L.ENEMIES, S.STUNNED, 1.2)]],
			[&"by_moonlight", &"", 0.0, [_status_on(L.ALLIES, S.MIGHTY, 5.0, 1.15)]],
			[&"lone_wolf", &"new_moon", 0.0, [_damage(L.STRONGEST_ENEMY, 2.5, 0.0, 1.8)]],
			[
				&"cold_light",
				&"moonstruck",
				0.0,
				[_status_on(L.ENEMIES, S.SLOWED, 4.0, 1.4, 0.0, 1.2)]
			],
		],
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"glint": [&"every", 3.1], &"cold_air": [&"rate", 2.1]}


## Its cuts on one that bleeds, once they are no longer fresh.
func mixed_colours(tone: DeepglowTone) -> Array[Color]:
	return [tone.colour.darkened(0.45)]


## The blow of [param row], 2.5 times as hard on one below 35% of its health.
static func _far_harder(row: Dictionary) -> Dictionary:
	return row.merged({"low_health_below": 0.35, "low_multiplier": 2.5})

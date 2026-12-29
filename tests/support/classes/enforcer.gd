extends ClassTable
## The Enforcer's numbers. No cache holds its artifact yet.

## What each ability does in a fight, second by second, bare and with its five augments: what its
## card and theirs say. The Enforcer deals 200, each hero has 1,000 health, enemy 1 is the nearest,
## and all three stand within 2 tiles of it ([method _calm]).
const SEEN: Dictionary[StringName, Array] = {
	&"slap_shot":
	[
		[
			"0.3 enforcer hits enemy 1 for 120",
			"0.3 enforcer hits enemy 2 for 120",
			"0.3 enforcer hits enemy 3 for 120",
			"0.7 enforcer hits enemy 1 for 120",
			"0.7 enforcer hits enemy 2 for 120",
			"0.7 enforcer hits enemy 3 for 120",
			"1.2 enforcer hits enemy 1 for 240",
			"1.2 enforcer hits enemy 2 for 240",
			"1.2 enforcer hits enemy 3 for 240",
		],
		[
			"0.3 enforcer hits enemy 1 for 120",
			"0.3 enforcer hits enemy 2 for 120",
			"0.3 enforcer hits enemy 3 for 120",
			"0.3 enemy 1 slowed 1.40",
			"0.3 enemy 2 slowed 1.40",
			"0.3 enemy 3 slowed 1.40",
			"0.5 enforcer hits enemy 1 for 140",
			"0.5 enforcer hits enemy 2 for 140",
			"0.5 enforcer hits enemy 3 for 140",
			"0.7 enforcer hits enemy 1 for 120",
			"0.7 enforcer hits enemy 2 for 120",
			"0.7 enforcer hits enemy 3 for 120",
			"1.2 enforcer hits enemy 1 for 480",
			"1.2 enforcer hits enemy 2 for 480",
			"1.2 enforcer hits enemy 3 for 480",
			"1.6 enforcer hits enemy 1 for 240",
			"1.6 enforcer hits enemy 2 for 240",
			"1.6 enforcer hits enemy 3 for 240",
			"1.6 enemy 1 bleeding 50.00",
			"1.6 enemy 2 bleeding 50.00",
			"1.6 enemy 3 bleeding 50.00",
			"2.6 enforcer hits enemy 1 for 50",
			"2.6 enforcer hits enemy 2 for 50",
			"2.6 enforcer hits enemy 3 for 50",
			"3.6 enforcer hits enemy 1 for 50",
			"3.6 enforcer hits enemy 2 for 50",
			"3.6 enforcer hits enemy 3 for 50",
			"4.3 enemy 1 slowed no more",
			"4.3 enemy 2 slowed no more",
			"4.3 enemy 3 slowed no more",
			"4.6 enforcer hits enemy 1 for 50",
			"4.6 enforcer hits enemy 2 for 50",
			"4.6 enforcer hits enemy 3 for 50",
			"5.6 enforcer hits enemy 1 for 50",
			"5.6 enforcer hits enemy 2 for 50",
			"5.6 enforcer hits enemy 3 for 50",
			"5.6 enemy 1 bleeding no more",
			"5.6 enemy 2 bleeding no more",
			"5.6 enemy 3 bleeding no more",
		],
	],
	&"into_the_boards":
	[
		[
			"0.0 enforcer hits enemy 1 for 160",
			"0.0 enforcer hits enemy 2 for 160",
			"0.0 enforcer hits enemy 3 for 160",
			"0.0 enemy 1 is moved to 1.2 off the wall",
			"0.0 enemy 2 is moved to 0.6 off the wall",
			"0.0 enemy 3 is moved to the wall",
			"0.6 enforcer hits enemy 1 for 300",
			"0.6 enforcer hits enemy 2 for 300",
			"0.6 enforcer hits enemy 3 for 300",
			"0.6 enemy 1 stunned",
			"0.6 enemy 2 stunned",
			"0.6 enemy 3 stunned",
			"1.6 enemy 1 stunned no more",
			"1.6 enemy 2 stunned no more",
			"1.6 enemy 3 stunned no more",
		],
		[
			"0.0 enforcer hits enemy 1 for 240",
			"0.0 enforcer hits enemy 2 for 240",
			"0.0 enforcer hits enemy 3 for 240",
			"0.0 enemy 1 is moved to 1.2 off the wall",
			"0.0 enemy 2 is moved to 0.6 off the wall",
			"0.0 enemy 3 is moved to the wall",
			"0.6 enforcer hits enemy 1 for 450",
			"0.6 enforcer hits enemy 2 for 450",
			"0.6 enforcer hits enemy 3 for 450",
			"0.6 bard mighty 1.15",
			"0.6 cleric mighty 1.15",
			"0.6 enemy 1 stunned",
			"0.6 enemy 2 stunned",
			"0.6 enemy 3 stunned",
			"0.6 enforcer mighty 1.15",
			"0.6 knight mighty 1.15",
			"1.0 enforcer hits enemy 1 for 115",
			"1.0 enforcer hits enemy 2 for 115",
			"1.0 enforcer hits enemy 3 for 115",
			"1.3 enforcer hits enemy 1 for 115",
			"1.3 enforcer hits enemy 2 for 115",
			"1.3 enforcer hits enemy 3 for 115",
			"1.6 enforcer hits enemy 1 for 115",
			"1.6 enforcer hits enemy 2 for 115",
			"1.6 enforcer hits enemy 3 for 115",
			"1.6 enforcer hits enemy 1 for 598",
			"2.6 enemy 1 stunned no more",
			"2.6 enemy 2 stunned no more",
			"2.6 enemy 3 stunned no more",
			"5.6 bard mighty no more",
			"5.6 cleric mighty no more",
			"5.6 enforcer mighty no more",
			"5.6 knight mighty no more",
		],
	],
	&"drop_the_gloves":
	[
		[
			"0.2 enforcer hits enemy 1 for 80",
			"0.4 enforcer hits enemy 1 for 80",
			"0.6 enforcer hits enemy 1 for 80",
			"0.8 enforcer hits enemy 1 for 80",
			"1.0 enforcer hits enemy 1 for 80",
			"1.3 enforcer hits enemy 1 for 680",
		],
		[
			"0.0 enemy 1 marked 1.20",
			"0.0 enemy 1 stunned",
			"0.2 enforcer hits enemy 1 for 96",
			"0.4 enforcer hits enemy 1 for 96",
			"0.6 enforcer hits enemy 1 for 96",
			"0.8 enforcer hits enemy 1 for 96",
			"1.0 enforcer hits enemy 1 for 96",
			"1.3 enforcer hits enemy 1 for 816",
			"1.5 enforcer hits enemy 1 for 168",
			"1.5 enemy 1 stunned no more",
			"1.6 enforcer hits enemy 2 for 120",
			"1.7 enforcer hits enemy 1 for 168",
			"1.8 enforcer hits enemy 2 for 120",
			"1.9 enforcer hits enemy 1 for 168",
			"2.0 enforcer hits enemy 2 for 120",
			"2.1 enforcer hits enemy 1 for 168",
			"2.3 enforcer hits enemy 1 for 168",
			"2.6 enforcer hits enemy 1 for 600",
			"5.0 enemy 1 marked no more",
		],
	],
	&"hat_trick":
	[
		[
			"0.3 enforcer hits enemy 1 for 180",
			"0.8 enforcer hits enemy 1 for 260",
			"1.3 enforcer hits enemy 1 for 400",
			"1.9 enforcer hits enemy 1 for 50",
			"1.9 enforcer hits enemy 2 for 50",
			"1.9 enforcer hits enemy 3 for 50",
			"2.2 enforcer hits enemy 1 for 50",
			"2.2 enforcer hits enemy 2 for 50",
			"2.2 enforcer hits enemy 3 for 50",
			"2.5 enforcer hits enemy 1 for 50",
			"2.5 enforcer hits enemy 2 for 50",
			"2.5 enforcer hits enemy 3 for 50",
			"2.8 enforcer hits enemy 1 for 50",
			"2.8 enforcer hits enemy 2 for 50",
			"2.8 enforcer hits enemy 3 for 50",
		],
		[
			"0.3 enforcer hits enemy 1 for 180",
			"0.8 enforcer hits enemy 1 for 260",
			"1.3 enforcer hits enemy 1 for 400",
			"1.3 bard mighty 1.20",
			"1.3 cleric mighty 1.20",
			"1.3 enforcer mighty 1.20",
			"1.3 knight mighty 1.20",
			"1.8 enforcer hits enemy 1 for 960",
			"1.8 enemy 1 stunned",
			"1.8 enemy 2 stunned",
			"1.8 enemy 3 stunned",
			"1.9 enforcer hits enemy 1 for 60",
			"1.9 enforcer hits enemy 2 for 60",
			"1.9 enforcer hits enemy 3 for 60",
			"1.9 bard shielded 80.00",
			"1.9 cleric shielded 80.00",
			"1.9 enforcer shielded 80.00",
			"1.9 knight shielded 80.00",
			"2.2 enforcer hits enemy 1 for 60",
			"2.2 enforcer hits enemy 2 for 60",
			"2.2 enforcer hits enemy 3 for 60",
			"2.5 enforcer hits enemy 1 for 60",
			"2.5 enforcer hits enemy 2 for 60",
			"2.5 enforcer hits enemy 3 for 60",
			"2.8 enforcer hits enemy 1 for 60",
			"2.8 enforcer hits enemy 2 for 60",
			"2.8 enforcer hits enemy 3 for 60",
			"2.8 enemy 1 stunned no more",
			"2.8 enemy 2 stunned no more",
			"2.8 enemy 3 stunned no more",
			"3.1 enforcer hits enemy 1 for 96",
			"3.1 enforcer hits enemy 2 for 96",
			"3.1 enforcer hits enemy 3 for 96",
			"3.4 enforcer hits enemy 1 for 96",
			"3.4 enforcer hits enemy 2 for 96",
			"3.4 enforcer hits enemy 3 for 96",
			"3.7 enforcer hits enemy 1 for 96",
			"3.7 enforcer hits enemy 2 for 96",
			"3.7 enforcer hits enemy 3 for 96",
			"4.0 enforcer hits enemy 1 for 96",
			"4.0 enforcer hits enemy 2 for 96",
			"4.0 enforcer hits enemy 3 for 96",
			"5.3 bard mighty no more",
			"5.3 cleric mighty no more",
			"5.3 enforcer mighty no more",
			"5.3 knight mighty no more",
			"6.9 bard shielded no more",
			"6.9 cleric shielded no more",
			"6.9 enforcer shielded no more",
			"6.9 knight shielded no more",
		],
	],
}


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
				_push(L.ENEMIES, 24.0, 0.0).merged({"repeats": 4, "every": 0.2}),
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
			[_damage(L.TARGET, 0.4, 0.0, 0.2, 5, 0.2), _damage(L.TARGET, 3.4, 0.0, 1.3)]
		],
		&"hat_trick":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			14.0,
			0.4,
			&"throw",
			[
				_damage(L.TARGET, 0.9, 0.0, 0.3),
				_damage(L.NEAREST_ENEMY, 1.3, 0.0, 0.8),
				_damage(L.NEAREST_ENEMY, 2.0, 0.0, 1.3),
				_damage(L.ENEMIES, 0.25, 0.0, 1.9, 4, 0.3)
			]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"slap_shot":
		[
			[&"one_timer", &"", 0.0, [_damage(L.ENEMIES, 1.2, 0.0, 1.6)]],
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
			[&"finish_your_check", &"full_speed", 0.0, [_damage(L.NEAREST_ENEMY, 2.6, 0.0, 1.6)]],
			[&"big_hit", &"pinned", 0.0, [_status_on(L.ALLIES, S.MIGHTY, 5.0, 1.15, 0.0, 0.6)]],
		],
		&"drop_the_gloves":
		[
			[&"five_for_fighting", &"", 0.0, [_damage(L.TARGET, 0.7, 0.0, 1.5, 5, 0.2)]],
			[&"over_the_head", &"", 0.0, [_status_on(L.TARGET, S.STUNNED, 1.5)]],
			[&"helmet_off", &"", 0.0, [_status_on(L.TARGET, S.MARKED, 5.0, 1.2)]],
			[
				&"missing_tooth",
				&"five_for_fighting",
				0.0,
				[
					_damage(L.TARGET, 2.5, 0.0, 2.6).merged(
						{"low_health_below": 0.5, "low_multiplier": 2.0}
					)
				]
			],
			[&"whos_next", &"over_the_head", 0.0, [_damage(L.ANOTHER, 0.6, 0.0, 1.6, 3, 0.2)]],
		],
		&"hat_trick":
		[
			[&"overtime", &"", 0.0, [_damage(L.NEAREST_ENEMY, 4.0, 0.0, 1.8)]],
			[&"more_hats", &"", 0.0, [_damage(L.ENEMIES, 0.4, 0.0, 3.1, 4, 0.3)]],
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


## The lines that the glow lightens to the colour itself, the cold ice and the under side of the
## puck; the lamps' red; and the inks of the goal, and of the hats, which are everybody else's.
func mixed_colours(tone: DeepglowTone) -> Array[Color]:
	var found: Array[Color] = [
		tone.dim.lerp(tone.colour, EnforcerLook.UNDER_GLOW),
		EnforcerFrost.ice_of(tone),
		EnforcerPuck.under_side(tone),
		EnforcerGoal.RED,
		EnforcerGoal.DARK_RED,
	]
	var worn: Array[DeepglowTone] = [tone]
	for class_id: StringName in EnforcerHats.PICTURES:
		worn.append(HeroLooks.own_tone(class_id))
	for one: DeepglowTone in worn:
		for ink: Color in EnforcerStamp.inks_of(one, Deepglow.colour(&"fill")):
			found.append(ink)
	return found

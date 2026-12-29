extends ClassTable
## The Shepherd's numbers. No cache holds its artifact yet.

## What somebody watching a calm fight sees of each, bare and with all five, in which it heals by
## 10: the Rogue is hurt the most and then the Bard, and enemy 1 strikes twice into the wool.
const SEEN: Dictionary[StringName, Array] = {
	&"fleece":
	[
		[
			"0.0 rogue shielded 14.00",
			"0.6 enemy 1 hits rogue's shield for 5",
			"0.6 rogue shielded 9.00",
			"2.5 enemy 1 hits rogue's shield for 5",
			"2.5 rogue shielded 4.00",
			"4.0 shepherd heals rogue by 4",
			"4.0 rogue shielded no more",
		],
		[
			"0.0 bard shielded 5.00",
			"0.0 knight shielded 5.00",
			"0.0 rogue mending 1.80",
			"0.0 rogue shielded 22.00",
			"0.0 shepherd shielded 5.00",
			"0.6 enemy 1 hits rogue's shield for 5",
			"0.6 rogue shielded 17.00",
			"1.0 shepherd heals rogue by 2",
			"1.0 shepherd hits enemy 1 for 4",
			"1.0 enemy 1 is moved +1.5",
			"1.9 shepherd hits enemy 2 for 4",
			"2.0 shepherd heals rogue by 2",
			"2.5 enemy 1 hits rogue's shield for 5",
			"2.5 rogue shielded 12.00",
			"2.8 shepherd hits enemy 2 for 4",
			"3.0 shepherd heals rogue by 2",
			"3.7 shepherd hits enemy 2 for 4",
			"4.0 shepherd heals rogue by 2",
			"4.0 shepherd heals rogue by 4",
			"4.0 bard shielded no more",
			"4.0 knight shielded no more",
			"4.0 rogue mending no more",
			"4.0 rogue shielded no more",
			"4.0 shepherd shielded no more",
		],
	],
	&"warm_milk":
	[
		[
			"0.8 shepherd heals rogue by 16",
		],
		[
			"0.8 shepherd heals rogue by 16",
			"0.8 rogue mending 2.00",
			"0.8 rogue mighty 1.20",
			"0.8 rogue shielded 6.00",
			"1.5 bard mighty 1.20",
			"1.6 shepherd heals bard by 9",
			"1.6 enemy 1 slowed 1.40",
			"1.6 enemy 2 slowed 1.40",
			"1.6 enemy 3 slowed 1.40",
			"1.8 shepherd heals rogue by 2",
			"2.8 shepherd heals rogue by 2",
			"3.8 shepherd heals rogue by 2",
			"4.8 shepherd heals rogue by 2",
			"5.6 enemy 1 slowed no more",
			"5.6 enemy 2 slowed no more",
			"5.6 enemy 3 slowed no more",
			"5.8 shepherd heals rogue by 2",
			"5.8 rogue mending no more",
			"5.8 rogue mighty no more",
			"5.8 rogue shielded no more",
			"6.5 bard mighty no more",
		],
	],
	&"counting_sheep":
	[
		[
			"0.4 shepherd heals knight by 3",
			"0.4 shepherd heals rogue by 3",
			"0.4 shepherd heals bard by 3",
			"0.4 shepherd heals shepherd by 3",
			"0.9 shepherd heals knight by 3",
			"0.9 shepherd heals rogue by 3",
			"0.9 shepherd heals bard by 3",
			"0.9 shepherd heals shepherd by 3",
			"1.4 shepherd heals knight by 3",
			"1.4 shepherd heals rogue by 3",
			"1.4 shepherd heals bard by 3",
			"1.4 shepherd heals shepherd by 3",
			"1.6 enemy 1 stunned",
			"1.6 enemy 2 stunned",
			"1.6 enemy 3 stunned",
			"2.8 enemy 1 stunned no more",
			"2.8 enemy 2 stunned no more",
			"2.8 enemy 3 stunned no more",
		],
		[
			"0.4 shepherd heals knight by 3",
			"0.4 shepherd heals rogue by 3",
			"0.4 shepherd heals bard by 3",
			"0.4 shepherd heals shepherd by 3",
			"0.9 shepherd heals knight by 3",
			"0.9 shepherd heals rogue by 3",
			"0.9 shepherd heals bard by 3",
			"0.9 shepherd heals shepherd by 3",
			"1.4 shepherd heals knight by 3",
			"1.4 shepherd heals rogue by 3",
			"1.4 shepherd heals bard by 3",
			"1.4 shepherd heals shepherd by 3",
			"1.6 bard mending 1.00",
			"1.6 enemy 1 marked 1.20",
			"1.6 enemy 1 stunned",
			"1.6 enemy 2 marked 1.20",
			"1.6 enemy 2 stunned",
			"1.6 enemy 3 marked 1.20",
			"1.6 enemy 3 stunned",
			"1.6 knight mending 1.00",
			"1.6 rogue mending 1.00",
			"1.6 shepherd mending 1.00",
			"1.9 shepherd heals knight by 3",
			"1.9 shepherd heals rogue by 3",
			"1.9 shepherd heals bard by 3",
			"1.9 shepherd heals shepherd by 3",
			"2.4 shepherd heals knight by 3",
			"2.4 shepherd heals rogue by 3",
			"2.4 shepherd heals bard by 3",
			"2.4 shepherd heals shepherd by 3",
			"2.6 shepherd heals knight by 1",
			"2.6 shepherd heals rogue by 1",
			"2.6 shepherd heals bard by 1",
			"2.6 shepherd heals shepherd by 1",
			"2.8 enemy 1 stunned no more",
			"2.8 enemy 2 stunned no more",
			"2.8 enemy 3 stunned no more",
			"2.9 shepherd hits enemy 1 for 18",
			"2.9 shepherd hits enemy 1 for 6",
			"2.9 shepherd hits enemy 2 for 6",
			"2.9 shepherd hits enemy 3 for 6",
			"3.6 shepherd heals knight by 1",
			"3.6 shepherd heals rogue by 1",
			"3.6 shepherd heals bard by 1",
			"3.6 shepherd heals shepherd by 1",
			"4.6 shepherd heals knight by 1",
			"4.6 shepherd heals rogue by 1",
			"4.6 shepherd heals bard by 1",
			"4.6 shepherd heals shepherd by 1",
			"5.6 shepherd heals knight by 1",
			"5.6 shepherd heals rogue by 1",
			"5.6 shepherd heals bard by 1",
			"5.6 shepherd heals shepherd by 1",
			"5.6 enemy 1 marked no more",
			"5.6 enemy 2 marked no more",
			"5.6 enemy 3 marked no more",
			"6.6 shepherd heals knight by 1",
			"6.6 shepherd heals rogue by 1",
			"6.6 shepherd heals bard by 1",
			"6.6 shepherd heals shepherd by 1",
			"6.6 bard mending no more",
			"6.6 knight mending no more",
			"6.6 rogue mending no more",
			"6.6 shepherd mending no more",
		],
	],
	&"whole_flock":
	[
		[
			"0.5 shepherd heals knight by 6",
			"0.5 shepherd heals rogue by 6",
			"0.5 shepherd heals bard by 6",
			"0.5 shepherd heals shepherd by 6",
			"1.0 shepherd hits enemy 1 for 4",
			"1.0 shepherd hits enemy 2 for 4",
			"1.0 shepherd hits enemy 3 for 4",
			"1.3 shepherd hits enemy 1 for 4",
			"1.3 shepherd hits enemy 2 for 4",
			"1.3 shepherd hits enemy 3 for 4",
			"1.6 shepherd hits enemy 1 for 4",
			"1.6 shepherd hits enemy 2 for 4",
			"1.6 shepherd hits enemy 3 for 4",
		],
		[
			"0.5 shepherd heals knight by 6",
			"0.5 shepherd heals rogue by 6",
			"0.5 shepherd heals bard by 6",
			"0.5 shepherd heals shepherd by 6",
			"0.8 enemy 1 stunned",
			"0.8 enemy 2 stunned",
			"0.8 enemy 3 stunned",
			"1.0 shepherd hits enemy 1 for 4",
			"1.0 shepherd hits enemy 2 for 4",
			"1.0 shepherd hits enemy 3 for 4",
			"1.0 enemy 1 slowed 1.50",
			"1.0 enemy 2 slowed 1.50",
			"1.0 enemy 3 slowed 1.50",
			"1.2 bard shielded 4.00",
			"1.2 knight shielded 4.00",
			"1.2 rogue shielded 4.00",
			"1.2 shepherd shielded 4.00",
			"1.3 shepherd hits enemy 1 for 4",
			"1.3 shepherd hits enemy 2 for 4",
			"1.3 shepherd hits enemy 3 for 4",
			"1.6 shepherd hits enemy 1 for 4",
			"1.6 shepherd hits enemy 2 for 4",
			"1.6 shepherd hits enemy 3 for 4",
			"1.8 enemy 1 stunned no more",
			"1.8 enemy 2 stunned no more",
			"1.8 enemy 3 stunned no more",
			"2.0 shepherd hits enemy 3 for 12",
			"2.0 enemy 3 stunned",
			"2.4 shepherd hits enemy 1 for 5",
			"2.4 shepherd hits enemy 2 for 5",
			"2.4 shepherd hits enemy 3 for 5",
			"2.8 shepherd hits enemy 1 for 5",
			"2.8 shepherd hits enemy 2 for 5",
			"2.8 shepherd hits enemy 3 for 5",
			"3.0 enemy 3 stunned no more",
			"5.0 enemy 1 slowed no more",
			"5.0 enemy 2 slowed no more",
			"5.0 enemy 3 slowed no more",
			"6.2 bard shielded no more",
			"6.2 knight shielded no more",
			"6.2 rogue shielded no more",
			"6.2 shepherd shielded no more",
		],
	],
}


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
				&"spilt_milk",
				&"honey_in_it",
				0.0,
				[_status_on(L.ENEMIES, S.SLOWED, 4.0, 1.4, 0.0, 1.6)]
			],
			[
				&"full_cream",
				&"seconds",
				0.0,
				[
					_status_on(L.TARGET, S.MIGHTY, 5.0, 1.2, 0.0, 0.8),
					_status_on(L.ANOTHER, S.MIGHTY, 5.0, 1.2, 0.0, 1.5)
				]
			],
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


## The lines of its wool and of its sheep, which the glow lightens to the colour itself, and the
## honey in its milk.
func mixed_colours(tone: DeepglowTone) -> Array[Color]:
	return [tone.dim.lerp(tone.colour, 0.6), Deepglow.colour(&"gold")]

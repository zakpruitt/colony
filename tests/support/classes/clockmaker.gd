extends ClassTable
## The Clockmaker's numbers. No cache holds its artifact yet.

## What each ability does in a fight, second by second, bare and with its five augments: what its
## card and theirs say. The Clockmaker deals 10, each hero has 1,000 health, enemy 1 is the nearest
## and enemy 3 the strongest ([method _calm]).
const SEEN: Dictionary[StringName, Array] = {
	&"wind_up":
	[
		[
			"0.0 rogue hasted 0.80",
			"1.5 rogue hasted 0.65",
			"3.0 rogue hasted 0.50",
			"6.0 rogue hasted no more",
		],
		[
			"0.0 knight hasted 0.70",
			"0.0 rogue hasted 0.80",
			"0.0 rogue nimble 0.25",
			"1.0 clockmaker hits enemy 1 for 8",
			"1.0 rogue hasted 0.50",
			"2.3 clockmaker hits enemy 1 for 8",
			"3.6 clockmaker hits enemy 1 for 8",
			"4.9 clockmaker hits enemy 1 for 8",
			"6.0 clockmaker hits enemy 1 for 30",
			"6.0 knight hasted no more",
			"6.0 rogue hasted no more",
			"6.0 rogue nimble no more",
		],
	],
	&"once_more":
	[
		[
			"0.3 clockmaker hits enemy 2 for 40",
			"0.8 clockmaker hits enemy 2 for 40",
		],
		[
			"0.0 enemy 1 blinded 1.00",
			"0.3 clockmaker hits enemy 2 for 60",
			"0.8 clockmaker hits enemy 2 for 60",
			"0.8 clockmaker hits enemy 1 for 11",
			"0.8 clockmaker hits enemy 2 for 40",
			"0.8 clockmaker hits enemy 1 for 12",
			"0.8 clockmaker hits enemy 3 for 13",
			"1.3 clockmaker hits enemy 2 for 40",
			"1.7 clockmaker hits enemy 2 for 60",
			"2.0 enemy 1 misses knight",
			"3.0 enemy 1 blinded no more",
		],
	],
	&"turn_it_back":
	[
		[
			"0.0 clockmaker heals cleric by 20",
			"0.0 clockmaker hits enemy 2 for 20",
		],
		[
			"0.0 clockmaker heals cleric by 20",
			"0.0 clockmaker hits enemy 2 for 20",
			"0.0 clockmaker stands rogue up with 250",
			"0.0 enemy 2 bleeding 8.00",
			"0.0 enemy 2 weakened 0.75",
			"0.4 clockmaker heals cleric by 30",
			"0.4 clockmaker hits enemy 1 for 30",
			"0.9 clockmaker hits enemy 2 for 30",
			"1.0 clockmaker hits enemy 2 for 8",
			"2.0 clockmaker hits enemy 2 for 8",
			"3.0 clockmaker hits enemy 2 for 8",
			"4.0 clockmaker hits enemy 2 for 8",
			"5.0 clockmaker hits enemy 2 for 8",
			"5.0 enemy 2 bleeding no more",
			"5.0 enemy 2 weakened no more",
		],
	],
	&"stop_the_clock":
	[
		[
			"0.0 enemy 1 stopped 1.00",
			"0.0 enemy 2 stopped 1.00",
			"0.0 enemy 3 stopped 1.00",
			"0.5 rogue's blow on enemy 1 waits, 20",
			"1.0 knight's blow on enemy 2 waits, 40",
			"2.0 rogue hits enemy 1 for 20",
			"2.0 knight hits enemy 2 for 40",
			"2.0 enemy 1 stopped no more",
			"2.0 enemy 2 stopped no more",
			"2.0 enemy 3 stopped no more",
		],
		[
			"0.0 enemy 1 stopped 1.25",
			"0.0 enemy 2 stopped 1.25",
			"0.0 enemy 3 stopped 1.25",
			"0.5 rogue's blow on enemy 1 waits, 20",
			"1.0 knight's blow on enemy 2 waits, 40",
			"1.0 clockmaker heals knight by 60",
			"1.0 clockmaker heals rogue by 60",
			"1.0 clockmaker heals clockmaker by 60",
			"1.0 clockmaker heals cleric by 60",
			"2.0 enemy 3 stunned",
			"3.2 rogue hits enemy 1 for 25",
			"3.2 knight hits enemy 2 for 50",
			"3.2 enemy 1 slowed 1.40",
			"3.2 enemy 1 stopped no more",
			"3.2 enemy 2 slowed 1.40",
			"3.2 enemy 2 stopped no more",
			"3.2 enemy 3 slowed 1.40",
			"3.2 enemy 3 stopped no more",
			"4.2 enemy 3 stunned no more",
			"7.2 enemy 1 slowed no more",
			"7.2 enemy 2 slowed no more",
			"7.2 enemy 3 slowed no more",
		],
	],
}


func fields() -> Dictionary:
	return {
		"display_name": "Clockmaker",
		"role": ROLE.SUPPORT,
		"max_health": 60,
		"health_per_level": 7,
		"damage": 4,
		"damage_per_level": 1,
		"attack_interval": 1.4,
		"windup": 0.4,
		"attack_range": 4.0,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"armor": 1,
		"microskills": [&"trapspotter"],
		"microskill_levels": [3],
		"artifact_name": "Clockmaker's Key",
		"artifact_picture": &"clockmakers_key",
		"artifact_chance": 0.0,
		"recruit_gold": 1600,
		"recruit_resource": &"embers",
		"recruit_resource_count": 25,
		"knack": &"ember_deep",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"wind_up":
		[
			AIM.DAMAGE_ALLY,
			ANYWHERE,
			14.0,
			0.4,
			&"cast",
			[
				_status_on(L.TARGET, S.HASTED, 6.0, 0.8),
				_status_on(L.TARGET, S.HASTED, 4.5, 0.65, 0.0, 1.5),
				_status_on(L.TARGET, S.HASTED, 3.0, 0.5, 0.0, 3.0)
			]
		],
		&"once_more":
		[AIM.DAMAGE_ALLY, ANYWHERE, 10.0, 0.3, &"cast", [_repeat(L.TARGET, 1.0, 0.0, 0.3, 2, 0.5)]],
		&"turn_it_back":
		[
			AIM.WEAKEST_ALLY,
			ANYWHERE,
			16.0,
			0.3,
			&"cast",
			[_undo(L.TARGET)],
			{"condition": AbilityDef.Condition.ALLY_BELOW, "condition_share": 0.7}
		],
		&"stop_the_clock":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			22.0,
			0.6,
			&"channel",
			[_status_on(L.ENEMIES, S.STOPPED, 2.0, 1.0)]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	var of_health: Dictionary = {"scale": AbilityEffect.Scale.RECEIVER_MAX_HEALTH}
	return {
		&"wind_up":
		[
			[&"overwound", &"", 0.0, [_status_on(L.TARGET, S.HASTED, 5.0, 0.5, 0.0, 1.0)]],
			[&"spare_spring", &"", 0.0, [_status_on(L.ANOTHER, S.HASTED, 6.0, 0.7)]],
			[&"loose_cog", &"", 0.0, [_damage(L.NEAREST_ENEMY, 0.8, 0.0, 1.0, 4, 1.3)]],
			[&"cuckoo", &"loose_cog", 0.0, [_damage(L.NEAREST_ENEMY, 3.0, 0.0, 6.0)]],
			[&"well_oiled", &"overwound", 0.0, [_status_on(L.TARGET, S.NIMBLE, 6.0, 0.25)]],
		],
		&"once_more":
		[
			[&"and_again", &"", 0.0, [_repeat(L.TARGET, 1.0, 0.0, 1.3)]],
			[&"the_good_one", &"", 0.0, [_repeat_best(L.TARGET, 0.6, 0.0, 1.7)]],
			[&"out_of_step", &"", 0.0, [_status_on(L.NEAREST_ENEMY, S.BLINDED, 3.0, 1.0)]],
			[&"all_of_you", &"and_again", 0.0, [_repeat(L.ALLIES, 1.0, 0.0, 0.8)]],
			[&"word_for_word", &"the_good_one", 0.0, [], {"strengthens": 0.5}],
		],
		&"turn_it_back":
		[
			[&"further_back", &"", 0.0, [_undo(L.TARGET, 1.0, 0.0, 0.4)]],
			[&"havent_we_met", &"", 0.0, [_damage(L.ITS_STRIKER, 3.0, 0.0, 0.9)]],
			[&"much_younger", &"", 0.0, [_status_on(L.ITS_STRIKER, S.WEAKENED, 5.0, 0.75)]],
			[&"good_morning", &"further_back", 0.0, [_revive(L.ALLIES, 0.25)]],
			[
				&"old_scars",
				&"havent_we_met",
				0.0,
				[_by_damage(L.ITS_STRIKER, S.BLEEDING, 5.0, 0.8)]
			],
		],
		&"stop_the_clock":
		[
			[&"five_more_minutes", &"", 0.0, [_status_on(L.ENEMIES, S.STOPPED, 3.2, 1.0)]],
			[&"interest", &"", 0.0, [_status_on(L.ENEMIES, S.STOPPED, 2.0, 1.25)]],
			[&"tidy_up", &"", 0.0, [_heal(L.ALLIES, 0.06, 1.0).merged(of_health)]],
			[
				&"running_late",
				&"five_more_minutes",
				0.0,
				[_status_on(L.ENEMIES, S.SLOWED, 4.0, 1.4, 0.0, 3.2)]
			],
			[
				&"wrong_time",
				&"interest",
				0.0,
				[_status_on(L.STRONGEST_ENEMY, S.STUNNED, 2.2, 0.0, 0.0, 2.0)]
			],
		],
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"eyeglass": [&"every", 4.4]}


## The lines of its clock faces, which the glow lightens to the colour itself.
func mixed_colours(tone: DeepglowTone) -> Array[Color]:
	return [tone.dim.lerp(tone.colour, 0.6)]

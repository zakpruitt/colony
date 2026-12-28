extends ClassTable
## The Clockmaker's numbers. No cache holds its artifact yet.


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

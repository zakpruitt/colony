extends ClassTable
## The Charmer's numbers. No cache holds its artifact yet.

## Each of its moves waits for an enemy within its reach.
const WAITS: Dictionary = {"condition": AbilityDef.Condition.ENEMY_WITHIN, "condition_tiles": 3.0}
## What each ability does in a fight, second by second, bare and with its five augments: what its
## card and theirs say. The Charmer deals 10, each hero has 1,000 health, and the enemies stand 1, 2
## and 3 tiles from it, the last the strongest.
const SEEN: Dictionary[StringName, Array] = {
	&"shed_skin":
	[
		[
			"0.0 charmer untouchable 0.00",
			"0.8 enemy 1 misses charmer",
			"2.0 charmer hits enemy 1 for 30",
			"2.0 charmer hits enemy 2 for 30",
			"2.0 charmer hits enemy 3 for 30",
			"2.0 charmer untouchable no more",
		],
		[
			"0.0 charmer heals charmer by 120",
			"0.0 charmer untouchable 0.00",
			"0.0 enemy 1 weakened 0.80",
			"0.0 enemy 2 weakened 0.80",
			"0.0 enemy 3 weakened 0.80",
			"0.5 charmer hits enemy 1 for 7",
			"0.5 charmer hits enemy 2 for 7",
			"0.5 charmer hits enemy 3 for 7",
			"0.8 enemy 1 misses charmer",
			"1.0 charmer hits enemy 1 for 7",
			"1.0 charmer hits enemy 2 for 7",
			"1.0 charmer hits enemy 3 for 7",
			"1.5 charmer hits enemy 1 for 7",
			"1.5 charmer hits enemy 2 for 7",
			"1.5 charmer hits enemy 3 for 7",
			"2.0 charmer hits enemy 1 for 30",
			"2.0 charmer hits enemy 2 for 30",
			"2.0 charmer hits enemy 3 for 30",
			"2.0 charmer shielded 120.00",
			"2.0 charmer untouchable no more",
			"2.0 enemy 1 blinded 0.50",
			"2.0 enemy 2 blinded 0.50",
			"2.0 enemy 3 blinded 0.50",
			"4.0 enemy 1 weakened no more",
			"4.0 enemy 2 weakened no more",
			"4.0 enemy 3 weakened no more",
			"5.0 enemy 1 blinded no more",
			"5.0 enemy 2 blinded no more",
			"5.0 enemy 3 blinded no more",
			"7.0 charmer shielded no more",
		],
	],
	&"big_softy":
	[
		[
			"0.0 bard shielded 150.00",
			"0.0 charmer shielded 150.00",
			"0.0 cleric shielded 150.00",
			"0.0 rogue shielded 150.00",
			"1.0 enemy 1 hits charmer's shield for 100",
			"1.0 charmer shielded 50.00",
			"5.0 bard shielded no more",
			"5.0 charmer shielded no more",
			"5.0 cleric shielded no more",
			"5.0 rogue shielded no more",
		],
		[
			"0.0 bard shielded 250.00",
			"0.0 charmer shielded 250.00",
			"0.0 cleric shielded 250.00",
			"0.0 enemy 1 slowed 1.40",
			"0.0 enemy 2 slowed 1.40",
			"0.0 enemy 3 slowed 1.40",
			"0.0 rogue mending 40.00",
			"0.0 rogue shielded 250.00",
			"1.0 enemy 1 hits charmer's shield for 100",
			"1.0 charmer heals rogue by 40",
			"1.0 charmer hits enemy 1 for 10",
			"1.0 charmer hits enemy 2 for 10",
			"1.0 charmer hits enemy 3 for 10",
			"1.0 charmer shielded 150.00",
			"2.0 charmer heals rogue by 40",
			"2.0 charmer hits enemy 1 for 10",
			"2.0 charmer hits enemy 2 for 10",
			"2.0 charmer hits enemy 3 for 10",
			"3.0 charmer heals rogue by 40",
			"3.0 charmer hits enemy 1 for 10",
			"3.0 charmer hits enemy 2 for 10",
			"3.0 charmer hits enemy 3 for 10",
			"4.0 charmer heals rogue by 40",
			"4.0 enemy 1 slowed no more",
			"4.0 enemy 1 stunned",
			"4.0 enemy 2 slowed no more",
			"4.0 enemy 2 stunned",
			"4.0 enemy 3 slowed no more",
			"4.0 enemy 3 stunned",
			"5.0 charmer heals rogue by 40",
			"5.0 enemy 1 stunned no more",
			"5.0 enemy 2 stunned no more",
			"5.0 enemy 3 stunned no more",
			"5.0 rogue mending no more",
			"6.0 bard shielded no more",
			"6.0 charmer shielded no more",
			"6.0 cleric shielded no more",
			"6.0 rogue shielded no more",
		],
	],
	&"snake_dance":
	[
		[
			"0.0 enemy 1 stunned",
			"0.0 enemy 2 stunned",
			"0.0 enemy 3 stunned",
			"1.5 enemy 1 stunned no more",
			"1.5 enemy 2 stunned no more",
			"1.5 enemy 3 stunned no more",
			"1.6 charmer hits enemy 1 for 35",
			"1.6 charmer hits enemy 2 for 35",
			"1.6 charmer hits enemy 3 for 35",
		],
		[
			"0.0 enemy 1 stunned",
			"0.0 enemy 2 stunned",
			"0.0 enemy 3 stunned",
			"0.4 charmer hits enemy 1 for 6",
			"0.4 charmer hits enemy 2 for 6",
			"0.4 charmer hits enemy 3 for 6",
			"0.8 charmer hits enemy 1 for 6",
			"0.8 charmer hits enemy 2 for 6",
			"0.8 charmer hits enemy 3 for 6",
			"0.9 charmer hits enemy 1 for 18",
			"0.9 charmer hits enemy 2 for 18",
			"0.9 charmer hits enemy 3 for 18",
			"1.2 charmer hits enemy 1 for 6",
			"1.2 charmer hits enemy 2 for 6",
			"1.2 charmer hits enemy 3 for 6",
			"1.6 charmer hits enemy 1 for 70",
			"1.6 charmer hits enemy 2 for 70",
			"1.6 charmer hits enemy 3 for 70",
			"1.6 enemy 1 slowed 1.40",
			"1.6 enemy 2 slowed 1.40",
			"1.6 enemy 3 slowed 1.40",
			"2.5 enemy 1 stunned no more",
			"2.5 enemy 2 stunned no more",
			"2.5 enemy 3 stunned no more",
			"5.6 enemy 1 slowed no more",
			"5.6 enemy 2 slowed no more",
			"5.6 enemy 3 slowed no more",
		],
	],
	&"swallowed_whole":
	[
		[
			"0.0 enemy 3 stunned",
			"2.5 charmer hits enemy 1 for 40",
			"2.5 charmer hits enemy 2 for 40",
			"2.5 charmer hits enemy 3 for 40",
			"2.5 enemy 3 stunned no more",
		],
		[
			"0.0 charmer mending 50.00",
			"0.0 enemy 2 stunned",
			"0.0 enemy 3 stunned",
			"0.5 charmer hits enemy 3 for 8",
			"1.0 charmer heals charmer by 50",
			"1.0 charmer hits enemy 3 for 8",
			"1.5 charmer hits enemy 3 for 8",
			"2.0 charmer heals charmer by 50",
			"2.0 charmer hits enemy 3 for 8",
			"2.5 charmer hits enemy 1 for 40",
			"2.5 charmer hits enemy 2 for 40",
			"2.5 charmer hits enemy 3 for 40",
			"2.5 enemy 1 stunned",
			"2.5 enemy 3 bleeding 4.00",
			"3.0 charmer heals charmer by 50",
			"3.5 charmer hits enemy 3 for 4",
			"3.5 enemy 1 stunned no more",
			"3.5 enemy 2 stunned no more",
			"3.5 enemy 3 stunned no more",
			"4.0 charmer heals charmer by 50",
			"4.0 charmer mending no more",
			"4.5 charmer hits enemy 3 for 4",
			"5.5 charmer hits enemy 3 for 4",
			"6.5 charmer hits enemy 3 for 4",
			"6.5 enemy 3 bleeding no more",
		],
	],
}


func fields() -> Dictionary:
	return {
		"display_name": "Charmer",
		"role": ROLE.TANK,
		"max_health": 135,
		"health_per_level": 16,
		"damage": 6,
		"damage_per_level": 1,
		"attack_interval": 1.1,
		"windup": 0.4,
		"attack_range": 3.0,
		"move_speed": 2.5,
		"crit_chance": 0.1,
		"armor": 3,
		"microskills": [&"strongarm"],
		"microskill_levels": [3],
		"artifact_name": "Charmer's Flute",
		"artifact_picture": &"charmers_flute",
		"artifact_chance": 0.0,
		"recruit_gold": 1400,
		"recruit_resource": &"embers",
		"recruit_resource_count": 25,
		"knack": &"ember_deep",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"shed_skin":
		[
			AIM.SELF,
			ANYWHERE,
			11.0,
			0.3,
			&"flourish",
			[_status_on(L.SELF, S.UNTOUCHABLE, 2.0), _damage(L.ENEMIES, 3.0, 3.0, 2.0)],
			WAITS
		],
		&"big_softy":
		[
			AIM.SELF,
			ANYWHERE,
			13.0,
			0.6,
			&"channel",
			[_of_health(L.ALLIES, S.SHIELDED, 5.0, 0.15)],
			WAITS
		],
		&"snake_dance":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			14.0,
			0.5,
			&"channel",
			[_status_on(L.ENEMIES, S.STUNNED, 1.5), _damage(L.ENEMIES, 3.5, 0.0, 1.6)],
			WAITS
		],
		&"swallowed_whole":
		[
			AIM.STRONGEST_ENEMY,
			ANYWHERE,
			14.0,
			0.5,
			&"heavy_swing",
			[_status_on(L.TARGET, S.STUNNED, 2.5), _damage(L.AROUND_TARGET, 4.0, 2.0, 2.5)],
			WAITS
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"shed_skin":
		[
			[&"spare_skin", &"", 0.0, [_of_health(L.SELF, S.SHIELDED, 5.0, 0.12, 0.0, 2.0)]],
			[&"itchy", &"", 0.0, [_damage(L.ENEMIES, 0.7, 3.0, 0.5, 3, 0.5)]],
			[
				&"good_as_new",
				&"",
				0.0,
				[_heal(L.SELF, 0.12).merged({"scale": AbilityEffect.Scale.RECEIVER_MAX_HEALTH})]
			],
			[&"paper_thin", &"itchy", 0.0, [_status_on(L.ENEMIES, S.BLINDED, 3.0, 0.5, 3.0, 2.0)]],
			[&"loose_fit", &"spare_skin", 0.0, [_status_on(L.ENEMIES, S.WEAKENED, 4.0, 0.8)]],
		],
		&"big_softy":
		[
			[&"another_loop", &"", 0.0, [_of_health(L.ALLIES, S.SHIELDED, 6.0, 0.25)]],
			[&"cold_blood", &"", 0.0, [_status_on(L.ENEMIES, S.SLOWED, 4.0, 1.4, 3.0)]],
			[&"tight_squeeze", &"", 0.0, [_damage(L.ENEMIES, 1.0, 3.0, 1.0, 3, 1.0)]],
			[
				&"head_on_your_lap",
				&"another_loop",
				0.0,
				[_of_health(L.ANOTHER, S.MENDING, 5.0, 0.04)]
			],
			[
				&"tail_end",
				&"tight_squeeze",
				0.0,
				[_status_on(L.ENEMIES, S.STUNNED, 1.0, 0.0, 3.0, 4.0)]
			],
		],
		&"snake_dance":
		[
			[&"second_verse", &"", 0.0, [_status_on(L.ENEMIES, S.STUNNED, 2.5)]],
			[&"off_key", &"", 0.0, [_damage(L.ENEMIES, 0.6, 0.0, 0.4, 3, 0.4)]],
			[&"slow_number", &"", 0.0, [_status_on(L.ENEMIES, S.SLOWED, 4.0, 1.4, 0.0, 1.6)]],
			[&"two_left_feet", &"off_key", 0.0, [_damage(L.ENEMIES, 1.8, 0.0, 0.9)]],
			[&"fangs_out", &"second_verse", 0.0, [], {"crits": true}],
		],
		&"swallowed_whole":
		[
			[&"chew_first", &"", 0.0, [_damage(L.TARGET, 0.8, 0.0, 0.5, 4, 0.5)]],
			[&"big_mouth", &"", 0.0, [_status_on(L.ANOTHER, S.STUNNED, 2.5)]],
			[&"full_up", &"", 0.0, [_of_health(L.SELF, S.MENDING, 4.0, 0.05)]],
			[
				&"excuse_me",
				&"big_mouth",
				0.0,
				[_status_on(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 2.5, 2.5)]
			],
			[
				&"aftertaste",
				&"chew_first",
				0.0,
				[_by_damage(L.TARGET, S.BLEEDING, 4.0, 0.4, 0.0, 2.5)]
			],
		],
	}


## The under side of its snake's bands, and those bands and their under side as its scales are pale.
func mixed_colours(tone: DeepglowTone) -> Array[Color]:
	return [
		CharmerSnake.shade_of(tone), CharmerSnake.pale_of(tone), CharmerSnake.pale_shade_of(tone)
	]


## Its scarf is alive, and no cloth.
func has_ribbon() -> bool:
	return false


## Its snake is never still.
func has_extras() -> bool:
	return false


## They are still to come.
func has_outfits() -> bool:
	return false

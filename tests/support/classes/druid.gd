extends ClassTable
## The Druid's numbers. No cache holds its artifact yet.

## What each ability does in a fight, second by second, bare and with its five augments: what its
## card and theirs say. The Druid heals by 100. Of 1,000 health the Rogue has 400, the Bard 500 and
## the others 600; for the stag, which comes only while nobody needs a heal, each has 850. The
## enemies stand 1, 2 and 3 tiles from the Knight, the last the strongest, and with the bark on it
## the Rogue is struck for 100.
const SEEN: Dictionary[StringName, Array] = {
	&"seedling":
	[
		[
			"0.0 rogue mending 12.00",
			"1.0 druid heals rogue by 12",
			"2.0 druid heals rogue by 12",
			"3.0 druid heals rogue by 12",
			"3.0 druid heals rogue by 140",
			"3.0 rogue mending no more",
		],
		[
			"0.0 bard mending 42.00",
			"0.0 rogue mending 12.00",
			"1.0 druid heals rogue by 12",
			"1.0 druid heals bard by 42",
			"1.0 druid hits enemy 1 for 50",
			"2.0 druid heals rogue by 12",
			"2.0 druid heals bard by 42",
			"2.0 druid hits enemy 1 for 50",
			"3.0 druid heals rogue by 12",
			"3.0 druid heals bard by 42",
			"3.0 druid heals rogue by 140",
			"3.0 druid hits enemy 1 for 50",
			"3.0 bard mending no more",
			"3.0 enemy 1 blinded 0.35",
			"3.0 enemy 2 blinded 0.35",
			"3.0 enemy 3 blinded 0.35",
			"3.0 rogue mending no more",
			"3.4 druid heals knight by 30",
			"3.4 druid heals rogue by 30",
			"3.4 druid heals bard by 30",
			"3.4 druid heals druid by 30",
			"4.5 druid heals rogue by 90",
			"6.0 enemy 1 blinded no more",
			"6.0 enemy 2 blinded no more",
			"6.0 enemy 3 blinded no more",
		],
	],
	&"barkskin":
	[
		[
			"0.0 rogue shielded 120.00",
			"2.0 enemy 1 hits rogue's shield for 100",
			"2.0 rogue shielded 20.00",
			"5.0 druid heals rogue by 60",
			"5.0 rogue shielded no more",
		],
		[
			"0.0 bard shielded 40.00",
			"0.0 druid shielded 40.00",
			"0.0 knight shielded 40.00",
			"0.0 rogue mending 10.00",
			"0.0 rogue mighty 1.20",
			"0.0 rogue shielded 120.00",
			"1.0 druid heals rogue by 10",
			"2.0 enemy 1 hits rogue's shield for 100",
			"2.0 druid heals rogue by 10",
			"2.0 rogue shielded 20.00",
			"3.0 druid heals rogue by 10",
			"4.0 druid heals rogue by 10",
			"5.0 druid heals rogue by 10",
			"5.0 druid heals rogue by 60",
			"5.0 druid hits enemy 1 for 80",
			"5.0 druid hits enemy 2 for 80",
			"5.0 druid hits enemy 3 for 80",
			"5.0 bard shielded no more",
			"5.0 druid shielded no more",
			"5.0 knight shielded no more",
			"5.0 rogue mending no more",
			"5.0 rogue mighty no more",
			"5.0 rogue shielded no more",
			"5.2 rogue shielded 90.00",
			"10.2 rogue shielded no more",
		],
	],
	&"old_oak":
	[
		[
			"0.8 druid heals knight by 20",
			"0.8 druid heals rogue by 20",
			"0.8 druid heals bard by 20",
			"0.8 druid heals druid by 20",
			"1.8 druid heals knight by 20",
			"1.8 druid heals rogue by 20",
			"1.8 druid heals bard by 20",
			"1.8 druid heals druid by 20",
			"2.8 druid heals knight by 20",
			"2.8 druid heals rogue by 20",
			"2.8 druid heals bard by 20",
			"2.8 druid heals druid by 20",
			"3.8 druid heals knight by 20",
			"3.8 druid heals rogue by 20",
			"3.8 druid heals bard by 20",
			"3.8 druid heals druid by 20",
		],
		[
			"0.8 druid heals knight by 20",
			"0.8 druid heals rogue by 20",
			"0.8 druid heals bard by 20",
			"0.8 druid heals druid by 20",
			"0.8 enemy 1 weakened 0.80",
			"0.8 enemy 2 weakened 0.80",
			"0.8 enemy 3 weakened 0.80",
			"1.2 druid hits enemy 1 for 25",
			"1.5 bard shielded 35.00",
			"1.5 druid shielded 35.00",
			"1.5 knight shielded 35.00",
			"1.5 rogue shielded 35.00",
			"1.8 druid heals knight by 20",
			"1.8 druid heals rogue by 20",
			"1.8 druid heals bard by 20",
			"1.8 druid heals druid by 20",
			"1.9 druid hits enemy 1 for 25",
			"2.6 druid hits enemy 1 for 25",
			"2.8 druid heals knight by 20",
			"2.8 druid heals rogue by 20",
			"2.8 druid heals bard by 20",
			"2.8 druid heals druid by 20",
			"3.3 druid hits enemy 1 for 25",
			"3.8 druid heals knight by 20",
			"3.8 druid heals rogue by 20",
			"3.8 druid heals bard by 20",
			"3.8 druid heals druid by 20",
			"4.0 druid hits enemy 1 for 25",
			"4.8 druid heals knight by 30",
			"4.8 druid heals rogue by 30",
			"4.8 druid heals bard by 30",
			"4.8 druid heals druid by 30",
			"5.8 druid heals knight by 30",
			"5.8 druid heals rogue by 30",
			"5.8 druid heals bard by 30",
			"5.8 druid heals druid by 30",
			"5.8 enemy 1 weakened no more",
			"5.8 enemy 2 weakened no more",
			"5.8 enemy 3 weakened no more",
			"6.4 druid heals knight by 40",
			"6.4 druid heals rogue by 40",
			"6.4 druid heals bard by 40",
			"6.4 druid heals druid by 40",
			"6.5 bard shielded no more",
			"6.5 druid shielded no more",
			"6.5 knight shielded no more",
			"6.5 rogue shielded no more",
		],
	],
	&"great_stag":
	[
		[
			"0.4 druid heals knight by 50",
			"0.4 druid heals rogue by 50",
			"0.4 druid heals bard by 50",
			"0.4 druid heals druid by 50",
			"1.0 druid hits enemy 1 for 100",
			"1.0 druid hits enemy 2 for 100",
			"1.0 druid hits enemy 3 for 100",
		],
		[
			"0.4 druid heals knight by 50",
			"0.4 druid heals rogue by 50",
			"0.4 druid heals bard by 50",
			"0.4 druid heals druid by 50",
			"0.4 bard mending 10.00",
			"0.4 druid mending 10.00",
			"0.4 knight mending 10.00",
			"0.4 rogue mending 10.00",
			"1.0 druid hits enemy 1 for 100",
			"1.0 druid hits enemy 2 for 100",
			"1.0 druid hits enemy 3 for 100",
			"1.0 druid heals knight by 20",
			"1.0 druid heals rogue by 20",
			"1.0 druid heals bard by 20",
			"1.0 druid heals druid by 20",
			"1.0 enemy 1 stunned",
			"1.0 enemy 2 stunned",
			"1.0 enemy 3 stunned",
			"1.1 druid hits enemy 3 for 150",
			"1.3 druid hits enemy 1 for 40",
			"1.3 druid hits enemy 2 for 40",
			"1.3 druid hits enemy 3 for 40",
			"1.4 druid heals knight by 10",
			"1.4 druid heals rogue by 10",
			"1.4 druid heals bard by 10",
			"1.4 druid heals druid by 10",
			"1.6 druid hits enemy 1 for 40",
			"1.6 druid hits enemy 2 for 40",
			"1.6 druid hits enemy 3 for 40",
			"2.0 druid hits enemy 1 for 70",
			"2.0 druid hits enemy 2 for 70",
			"2.0 druid hits enemy 3 for 70",
			"2.0 enemy 1 stunned no more",
			"2.0 enemy 2 stunned no more",
			"2.0 enemy 3 stunned no more",
			"2.4 druid heals knight by 10",
			"2.4 druid heals rogue by 10",
			"2.4 druid heals bard by 10",
			"2.4 druid heals druid by 10",
			"2.6 druid heals knight by 30",
			"2.6 druid heals rogue by 30",
			"2.6 druid heals bard by 30",
			"2.6 druid heals druid by 30",
			"3.4 druid heals knight by 10",
			"3.4 druid heals rogue by 10",
			"3.4 druid heals bard by 10",
			"3.4 druid heals druid by 10",
			"4.4 druid heals knight by 10",
			"4.4 druid heals rogue by 10",
			"4.4 druid heals bard by 10",
			"4.4 druid heals druid by 10",
			"5.4 druid heals knight by 10",
			"5.4 druid heals rogue by 10",
			"5.4 druid heals bard by 10",
			"5.4 druid heals druid by 10",
			"5.4 bard mending no more",
			"5.4 druid mending no more",
			"5.4 knight mending no more",
			"5.4 rogue mending no more",
		],
	],
}


## What its heals are measured by in the calm fight, the health of each hero in the order of their
## roles, and that of all while the stag is wanted: no ally is below the share under which its
## healer mends first.
const HEALS_BY: int = 100
const HURT: Array[int] = [600, 400, 500, 600]
const HARDLY_HURT: int = 850


## Makes the calm fight [param battle] ready for ability [param id] of the Druid [param user]: it is
## wanted, on the Rogue if on one ally.
static func make_ready(battle: Battle, user: Combatant, id: StringName) -> void:
	user.heal_power = HEALS_BY
	for i: int in battle.heroes.size():
		battle.heroes[i].health = HARDLY_HURT if id == &"great_stag" else HURT[i]


func fields() -> Dictionary:
	return {
		"display_name": "Druid",
		"role": ROLE.HEALER,
		"max_health": 75,
		"health_per_level": 10,
		"damage": 4,
		"damage_per_level": 1,
		"heal_power": 18,
		"heal_per_level": 1,
		"strikes_mend": true,
		"attack_interval": 1.4,
		"windup": 0.4,
		"attack_range": 1.8,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"armor": 2,
		"microskills": [&"mender"],
		"microskill_levels": [3],
		"artifact_name": "Druid's Acorn",
		"artifact_picture": &"druids_acorn",
		"artifact_chance": 0.0,
		"recruit_gold": 700,
		"recruit_resource": &"glowcaps",
		"recruit_resource_count": 40,
		"knack": &"old_crypt",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"seedling":
		[
			AIM.WEAKEST_ALLY,
			ANYWHERE,
			6.0,
			0.3,
			&"cast",
			[_status_on(L.TARGET, S.MENDING, 3.0, 0.12), _heal(L.TARGET, 1.4, 3.0)],
			{"condition": AbilityDef.Condition.ALLY_BELOW, "condition_share": 0.75}
		],
		&"barkskin":
		[
			AIM.WEAKEST_ALLY,
			ANYWHERE,
			11.0,
			0.3,
			&"prayer",
			[_status_on(L.TARGET, S.SHIELDED, 5.0, 1.2), _heal(L.TARGET, 0.6, 5.0)]
		],
		&"old_oak":
		[AIM.SELF, ANYWHERE, 13.0, 0.6, &"channel", [_heal(L.ALLIES, 0.2, 0.8, 4, 1.0)]],
		&"great_stag":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			17.0,
			0.6,
			&"channel",
			[_heal(L.ALLIES, 0.5, 0.4), _holy(L.ENEMIES, 1.0, 0.0, 1.0)]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"seedling":
		[
			[&"two_seeds", &"", 0.0, [_status_on(L.ANOTHER, S.MENDING, 3.0, 0.42)]],
			[&"dandelion", &"", 0.0, [_heal(L.ALLIES, 0.3, 3.4)]],
			[&"pollen", &"", 0.0, [_status_on(L.ENEMIES, S.BLINDED, 3.0, 0.35, 0.0, 3.0)]],
			[&"blooms_twice", &"dandelion", 0.0, [_heal(L.TARGET, 0.9, 4.5)]],
			[&"snapdragon", &"pollen", 0.0, [_holy(L.NEAREST_ENEMY, 0.5, 0.0, 1.0, 3, 1.0)]],
		],
		&"barkskin":
		[
			[&"sap", &"", 0.0, [_status_on(L.TARGET, S.MENDING, 5.0, 0.1)]],
			[&"splinters", &"", 0.0, [_holy(L.ENEMIES, 0.8, 0.0, 5.0)]],
			[&"shelter", &"", 0.0, [_status_on(L.ALLIES, S.SHIELDED, 5.0, 0.4)]],
			[&"evergreen", &"shelter", 0.0, [_status_on(L.TARGET, S.SHIELDED, 5.0, 0.9, 0.0, 5.2)]],
			[&"heartwood", &"sap", 0.0, [_status_on(L.TARGET, S.MIGHTY, 5.0, 1.2)]],
		],
		&"old_oak":
		[
			[&"squirrel", &"", 0.0, [_holy(L.NEAREST_ENEMY, 0.25, 0.0, 1.2, 5, 0.7)]],
			[&"falling_leaves", &"", 0.0, [_status_on(L.ALLIES, S.SHIELDED, 5.0, 0.35, 0.0, 1.5)]],
			[&"another_ring", &"", 0.0, [_heal(L.ALLIES, 0.3, 4.8, 2, 1.0)]],
			[
				&"cool_shade",
				&"falling_leaves",
				0.0,
				[_status_on(L.ENEMIES, S.WEAKENED, 5.0, 0.8, 0.0, 0.8)]
			],
			[&"ripe_acorns", &"another_ring", 0.0, [_heal(L.ALLIES, 0.4, 6.4)]],
		],
		&"great_stag":
		[
			[
				&"the_herd",
				&"",
				0.0,
				[_holy(L.ENEMIES, 0.4, 0.0, 1.3, 2, 0.3), _heal(L.ALLIES, 0.2, 1.0)]
			],
			[&"trample", &"", 0.0, [_status_on(L.ENEMIES, S.STUNNED, 1.0, 0.0, 0.0, 1.0)]],
			[&"fresh_grass", &"", 0.0, [_status_on(L.ALLIES, S.MENDING, 5.0, 0.1, 0.0, 0.4)]],
			[
				&"round_again",
				&"the_herd",
				0.0,
				[_holy(L.ENEMIES, 0.7, 0.0, 2.0), _heal(L.ALLIES, 0.3, 2.6)]
			],
			[&"on_the_horns", &"trample", 0.0, [_holy(L.STRONGEST_ENEMY, 1.5, 0.0, 1.1)]],
		],
	}


## They are still to come.
func has_outfits() -> bool:
	return false


func extras() -> Dictionary[StringName, Array]:
	return {&"antler": [&"kept", 6.0], &"leaf": [&"rate", 0.9]}


## The green its looks paint in most: under the glow the colour itself would be white.
func mixed_colours(tone: DeepglowTone) -> Array[Color]:
	return [tone.dim.lerp(tone.colour, DruidLook.UNDER_GLOW)]

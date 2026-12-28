extends ClassTable
## The Mage's numbers.


func fields() -> Dictionary:
	return {
		"display_name": "Mage",
		"role": ROLE.DAMAGE,
		"max_health": 55,
		"damage": 18,
		"armor": 0,
		"attack_interval": 1.4,
		"windup": 0.6,
		"attack_range": 7.0,
		"move_speed": 2.5,
		"crit_chance": 0.1,
		"health_per_level": 8,
		"damage_per_level": 4,
		"microskills": [&"runereader"],
		"microskill_levels": [4],
		"artifact_name": "Mage's Star Chart",
		"artifact_picture": &"mages_star_chart",
		"artifact_chance": 0.05,
		"recruit_gold": 300,
		"recruit_resource": &"glowcaps",
		"recruit_resource_count": 40,
		"knack": &"ember_deep",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"star_lance": [AIM.NEAREST_ENEMY, ANYWHERE, 6.0, 0.6, &"cast", [_damage(L.TARGET, 2.5)]],
		&"comet_fall":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			11.0,
			0.8,
			&"channel",
			[_damage(L.AROUND_TARGET, 2.0, 2.5, 0.6)]
		],
		&"orbit_darts":
		[
			AIM.WEAKEST_ENEMY,
			ANYWHERE,
			8.0,
			0.4,
			&"cast",
			[_damage(L.TARGET, 0.6, 0.0, 0.4, 5, 0.2)]
		],
		&"eventide_rift":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			14.0,
			0.8,
			&"channel",
			[
				_status_on(L.AROUND_TARGET, S.SLOWED, 2.0, 1.5, 2.0),
				_damage(L.AROUND_TARGET, 4.0, 2.0, 1.0)
			]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"star_lance":
		[
			[&"piercing_light", &"", 0.0, [_damage(L.AROUND_TARGET, 1.0, 1.5)]],
			[&"lingering_glare", &"", 0.0, [_by_damage(L.TARGET, S.BURNING, 4.0, 0.3)]],
			[&"twin_lance", &"", 0.0, [_damage(L.TARGET, 2.5, 0.0, 0.5)]],
			[&"third_star", &"twin_lance", 0.0, [_damage(L.TARGET, 3.0, 0.0, 1.0)]],
			[&"blinding", &"lingering_glare", 0.0, [_status_on(L.TARGET, S.WEAKENED, 4.0, 0.8)]],
		],
		&"comet_fall":
		[
			[&"bigger_comets", &"", 1.0, []],
			[&"craters", &"", 0.0, [_damage(L.GROUND, 0.5, 2.5, 1.6, 3, 1.0)]],
			[&"impact", &"", 0.0, [_status_on(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 2.5, 0.6)]],
			[&"fourth_comet", &"bigger_comets", 0.0, [_damage(L.AROUND_TARGET, 1.5, 2.5, 1.2)]],
			[&"smoulder", &"craters", 0.0, [_damage(L.GROUND, 1.5, 2.5, 4.6)]],
		],
		&"orbit_darts":
		[
			[&"seven_stars", &"", 0.0, [_damage(L.TARGET, 0.6, 0.0, 1.4, 2, 0.2)]],
			[&"scatter", &"", 0.0, [_damage(L.AROUND_TARGET, 0.4, 1.5, 0.4, 5, 0.2)]],
			[&"guiding_star", &"", 0.0, [_status_on(L.TARGET, S.MARKED, 4.0, 1.2)]],
			[&"supernova", &"seven_stars", 0.0, [_damage(L.AROUND_TARGET, 2.0, 1.5, 2.0)]],
			[&"star_ward", &"guiding_star", 0.0, [_of_health(L.SELF, S.SHIELDED, 4.0, 0.2)]],
		],
		&"eventide_rift":
		[
			[&"wider_rift", &"", 1.0, []],
			[&"drawn_in", &"", 0.0, [_status_on(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 2.0)]],
			[&"star_dust", &"", 0.0, [_damage(L.GROUND, 0.5, 2.0, 2.0, 3, 1.0)]],
			[&"collapse", &"drawn_in", 0.0, [_damage(L.AROUND_TARGET, 2.5, 2.0, 1.5)]],
			[
				&"afterglow",
				&"star_dust",
				0.0,
				[_status_on(L.ALLIES, S.MIGHTY, 4.0, 1.15, 0.0, 1.0)]
			],
		],
	}


func colourways() -> Dictionary[StringName, String]:
	return {&"mage_sunfire": "Sunfire", &"mage_blood_moon": "Blood Moon"}


func extras() -> Dictionary[StringName, Array]:
	return {
		&"hat_star": [&"kept", 2.0],
		&"robe_star": [&"kept", 5.0],
		&"orb_mote": [&"kept", 2.0],
		&"falling_star": [&"rate", 0.45],
	}

extends ClassTable
## The Witch Doctor's numbers.


func fields() -> Dictionary:
	return {
		"display_name": "Witch Doctor",
		"role": ROLE.HEALER,
		"max_health": 60,
		"health_per_level": 9,
		"damage": 5,
		"damage_per_level": 1,
		"heal_per_level": 2,
		"attack_interval": 1.2,
		"windup": 0.4,
		"attack_range": 6.0,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"armor": 1,
		"heal_power": 8,
		"microskills": [&"mender"],
		"microskill_levels": [4],
		"artifact_name": "Witch Doctor's Mask",
		"artifact_picture": &"witch_doctors_mask",
		"artifact_chance": 0.05,
		"recruit_gold": 1200,
		"recruit_resource": &"embers",
		"recruit_resource_count": 25,
		"knack": &"old_crypt",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"hex_swarm":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			7.0,
			0.6,
			&"cast",
			[_damage(L.TARGET, 2.0), _status_on(L.TARGET, S.BLEEDING, 4.0, 0.2)]
		],
		&"pinprick":
		[
			AIM.WEAKEST_ENEMY,
			ANYWHERE,
			8.0,
			0.4,
			&"flourish",
			[_damage(L.TARGET, 1.0, 0.0, 0.3, 2, 0.5), _damage(L.TARGET, 2.5, 0.0, 1.3)]
		],
		&"soul_siphon":
		[
			AIM.WEAKEST_ENEMY,
			ANYWHERE,
			9.0,
			0.5,
			&"channel",
			[_damage(L.TARGET, 1.0, 0.0, 0.3, 3, 0.3), _heal(L.ALLIES, 0.2, 0.3, 3, 0.3)]
		],
		&"big_juju":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			12.0,
			0.8,
			&"prayer",
			[_damage(L.AROUND_TARGET, 4.0, 1.5, 0.8)]
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"hex_swarm":
		[
			[&"lingering_hex", &"", 0.0, [_status_on(L.TARGET, S.BLEEDING, 4.0, 0.2, 0.0, 4.0)]],
			[
				&"spreading_swarm",
				&"",
				0.0,
				[_status_on(L.AROUND_TARGET, S.BLEEDING, 4.0, 0.15, 1.5)]
			],
			[&"wither", &"", 0.0, [_status_on(L.TARGET, S.WEAKENED, 5.0, 0.75)]],
			[
				&"second_swarm",
				&"lingering_hex",
				0.0,
				[_status_on(L.NEAREST_ENEMY, S.BLEEDING, 4.0, 0.2, 0.0, 1.0)]
			],
			[
				&"plague",
				&"spreading_swarm",
				0.0,
				[_status_on(L.AROUND_TARGET, S.SLOWED, 4.0, 1.4, 2.0)]
			],
		],
		&"pinprick":
		[
			[&"fourth_pin", &"", 0.0, [_damage(L.TARGET, 3.0, 0.0, 1.8)]],
			[&"nerve", &"", 0.0, [_status_on(L.TARGET, S.STUNNED, 1.0, 0.0, 0.0, 1.3)]],
			[&"voodoo_mark", &"", 0.0, [_status_on(L.TARGET, S.MARKED, 5.0, 1.25)]],
			[&"needle_storm", &"fourth_pin", 0.0, [_damage(L.TARGET, 1.0, 0.0, 2.0, 4, 0.2)]],
			[&"shared_pain", &"voodoo_mark", 0.0, [_damage(L.AROUND_TARGET, 1.5, 1.5, 1.3)]],
		],
		&"soul_siphon":
		[
			[&"deep_draw", &"", 0.0, [_damage(L.TARGET, 1.0, 0.0, 1.2, 3, 0.3)]],
			[&"shared_soul", &"", 0.0, [_heal(L.ALLIES, 0.6, 1.2)]],
			[&"drain_strength", &"", 0.0, [_status_on(L.TARGET, S.WEAKENED, 4.0, 0.75)]],
			[
				&"soul_feast",
				&"shared_soul",
				0.0,
				[_status_on(L.ALLIES, S.MENDING, 4.0, 0.15, 0.0, 1.2)]
			],
			[&"hollow", &"drain_strength", 0.0, [_status_on(L.TARGET, S.SLOWED, 4.0, 1.4)]],
		],
		&"big_juju":
		[
			[&"jawbreaker", &"", 0.0, [_status_on(L.AROUND_TARGET, S.STUNNED, 1.0, 0.0, 1.5, 0.8)]],
			[&"bigger_juju", &"", 1.0, []],
			[&"dread", &"", 0.0, [_status_on(L.ENEMIES, S.WEAKENED, 4.0, 0.8, 0.0, 0.8)]],
			[&"aftershock", &"bigger_juju", 0.0, [_damage(L.GROUND, 1.5, 2.0, 1.6)]],
			[&"skulls_favour", &"dread", 0.0, [_status_on(L.ALLIES, S.MIGHTY, 4.0, 1.2, 0.0, 0.8)]],
		],
	}


func colourways() -> Dictionary[StringName, String]:
	return {&"witch_doctor_bonefire": "Bonefire", &"witch_doctor_bloodhex": "Bloodhex"}


func extras() -> Dictionary[StringName, Array]:
	return {&"spirit": [&"kept", 3.0], &"smoke": [&"rate", 3.0]}

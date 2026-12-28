extends ClassTable
## The Knight's numbers.


func fields() -> Dictionary:
	return {
		"display_name": "Knight",
		"role": ROLE.TANK,
		"max_health": 150,
		"damage": 6,
		"armor": 4,
		"attack_interval": 1.2,
		"windup": 0.4,
		"attack_range": 1.2,
		"move_speed": 2.5,
		"crit_chance": 0.05,
		"health_per_level": 18,
		"damage_per_level": 1,
		"microskills": [&"strongarm"],
		"microskill_levels": [3],
		"knack": &"claypits",
	}


func abilities() -> Dictionary[StringName, Array]:
	return {
		&"cinder_cleave":
		[
			AIM.NEAREST_ENEMY,
			MELEE,
			6.0,
			0.4,
			&"heavy_swing",
			[_damage(L.AROUND_TARGET, 1.0, 1.5), _by_damage(L.TARGET, S.BURNING, 3.0, 0.4)]
		],
		&"skyfall":
		[
			AIM.NEAREST_ENEMY,
			ANYWHERE,
			10.0,
			0.5,
			&"leap",
			[_damage(L.AROUND_TARGET, 3.0, 1.5), _status_on(L.TARGET, S.STUNNED, 1.0, 0.0)]
		],
		&"ember_guard":
		[
			AIM.SELF,
			ANYWHERE,
			12.0,
			0.3,
			&"brace",
			[_of_health(L.SELF, S.SHIELDED, 5.0, 0.2), _damage(L.ENEMIES, 1.0, 2.0)]
		],
		&"whirl_of_coals":
		[
			AIM.NEAREST_ENEMY,
			MELEE,
			9.0,
			0.4,
			&"spin",
			[_damage(L.ENEMIES, 0.8, 2.0, 0.0, 3, 0.3), _damage(L.ENEMIES, 2.5, 2.0, 1.0)],
			{"condition": AbilityDef.Condition.ENEMY_WITHIN, "condition_tiles": 2.0}
		],
	}


func augments() -> Dictionary[StringName, Array]:
	return {
		&"cinder_cleave":
		[
			[&"wide_arc", &"", 0.5, []],
			[&"searing_edge", &"", 0.0, [_by_damage(L.AROUND_TARGET, S.BURNING, 4.0, 0.3, 1.5)]],
			[&"backswing", &"", 0.0, [_damage(L.AROUND_TARGET, 1.5, 1.5, 0.5)]],
			[&"third_cut", &"backswing", 0.0, [_damage(L.AROUND_TARGET, 2.0, 1.5, 1.0)]],
			[&"scorched_floor", &"searing_edge", 0.0, [_damage(L.GROUND, 0.8, 1.5, 1.0, 3, 1.0)]],
		],
		&"skyfall":
		[
			[&"crater", &"", 0.5, []],
			[&"flame_columns", &"", 0.0, [_damage(L.GROUND, 1.2, 2.5, 0.4, 2, 0.4)]],
			[&"heavy_landing", &"", 0.0, [_status_on(L.AROUND_TARGET, S.SLOWED, 4.0, 1.4, 1.5)]],
			[
				&"afterburn",
				&"flame_columns",
				0.0,
				[_by_damage(L.AROUND_TARGET, S.BURNING, 4.0, 0.3, 1.5)]
			],
			[&"shockwave", &"heavy_landing", 0.0, [_push(L.AROUND_TARGET, 1.5, 2.5)]],
		],
		&"ember_guard":
		[
			[&"banked_coals", &"", 0.0, [_of_health(L.SELF, S.MENDING, 5.0, 0.03)]],
			[&"bash_back", &"", 0.0, [_push(L.ENEMIES, 1.5, 2.0)]],
			[&"kindle", &"", 0.0, [_by_damage(L.ENEMIES, S.BURNING, 4.0, 0.3, 2.0)]],
			[&"stagger", &"bash_back", 0.0, [_status_on(L.ENEMIES, S.WEAKENED, 4.0, 0.8, 2.0)]],
			[&"shared_wall", &"banked_coals", 0.0, [_of_health(L.ALLIES, S.SHIELDED, 5.0, 0.1)]],
		],
		&"whirl_of_coals":
		[
			[&"second_wind", &"", 0.0, [_damage(L.ENEMIES, 0.8, 2.0, 1.3, 3, 0.3)]],
			[&"wave", &"", 0.0, [_damage(L.ENEMIES, 1.5, 3.5, 1.0)]],
			[&"bloodheat", &"", 0.0, [_of_health(L.SELF, S.MENDING, 4.0, 0.02)]],
			[&"ring_of_fire", &"wave", 0.0, [_by_damage(L.ENEMIES, S.BURNING, 4.0, 0.4, 3.5, 1.0)]],
			[&"last_ember", &"second_wind", 0.0, [_damage(L.ENEMIES, 3.0, 2.0, 2.2)]],
		],
	}


func colourways() -> Dictionary[StringName, String]:
	return {&"knight_verdigris": "Verdigris", &"knight_frostforged": "Frostforged"}


func extras() -> Dictionary[StringName, Array]:
	return {&"glint": [&"every", 2.6], &"spark": [&"rate", 5.0]}

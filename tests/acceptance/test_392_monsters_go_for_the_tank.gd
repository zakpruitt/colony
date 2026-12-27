extends AbilityKitFixture
## Acceptance tests for spec 392, monsters go for the tank: whom a monster strikes while the party's
## tank stands and once it has fallen, the moves that say whom they are for, the heroes and pets,
## who aim as before, and the taunt gone from the game. R6 is the recorded games
## (test_380_recorded_games) and the pull request's table of them.

const TANK: int = 1
## A hero of damage who stands nearer the monsters than the tank does.
const NEAR: int = 2
const FAR: int = 3
const HURT: int = 4
const BITER: int = 10
const SPITTER: int = 11
## More health than any fight here takes.
const STURDY: int = 1_000_000
## The middle of the room, and how wide it is, in tiles.
const MIDDLE: float = 12.0
const ROOM: float = 24.0
## What a monster's strike or move is aimed at someone in.
const AT_SOMEONE: Array[SimEvent.Kind] = [
	SimEvent.Kind.ATTACK_STARTED,
	SimEvent.Kind.PROJECTILE_LAUNCHED,
	SimEvent.Kind.HIT,
	SimEvent.Kind.MISSED,
]
## Every status each ability leaves, its own and then each augment's, and each pet's, as they were
## while there was a taunt: only Ember Guard's own has gone.
const STATUSES: Dictionary[StringName, String] = {
	&"cinder_cleave": "burning; searing_edge: burning",
	&"skyfall": "stunned; heavy_landing: slowed; afterburn: burning",
	&"ember_guard":
	"shielded; banked_coals: mending; kindle: burning; stagger: weakened; shared_wall: shielded",
	&"whirl_of_coals": "bloodheat: mending; ring_of_fire: burning",
	&"crossed_fangs": "bleeding; deep_cuts: bleeding; opening: marked; exposed: weakened",
	&"fan_of_knives": "barbed_tips: bleeding; pinning: slowed; hamstring: stunned",
	&"shadowstep": "untouchable; slip_away: nimble; throat_cut: bleeding; smoke_bomb: weakened",
	&"red_thread": "bleeding; longer_thread: bleeding; snare: slowed; tangle: slowed",
	&"star_lance": "lingering_glare: burning; blinding: weakened",
	&"comet_fall": "impact: stunned",
	&"orbit_darts": "guiding_star: marked; star_ward: shielded",
	&"eventide_rift": "slowed; drawn_in: stunned; afterglow: mighty",
	&"judgment": "halo: mending; verdict: weakened; sentence: marked",
	&"mend": "lasting_mend: mending; ward: shielded; stand_firm: mighty",
	&"consecrate": "blessed_floor: mending; sanctified: shielded",
	&"sunburst": "blinding_rays: weakened; warm_light: mending; high_noon: stunned; rise: shielded",
	&"longshot": "pinning_arrow: stunned",
	&"skyward_volley": "barbed_heads: bleeding; pinned_down: slowed",
	&"pounce": "rend: bleeding; maul: weakened; howl: mighty",
	&"thornsnare": "stunned; open_wounds: marked; healing_blossom: mending",
	&"ballad": "marching_beat: hasted; soothing_verse: mending; rousing_chorus: mighty",
	&"crescendo": "deafen: stunned; standing_ovation: mighty",
	&"earworm": "weakened; catchy: weakened; off_beat: slowed; dizzy: stunned",
	&"bassline": "the_drop: stunned; groove: hasted; feel_the_beat: shielded",
	&"gadget_lob": "shock_coil: stunned",
	&"sentry": "tracer: marked; suppress: slowed",
	&"scan_beam": "marked; weak_point: weakened; wide_scan: marked; readout: mighty",
	&"arc_welder": "slag: bleeding; flash: stunned; patch_up: mending",
	&"hex_swarm":
	(
		"bleeding; lingering_hex: bleeding; spreading_swarm: bleeding; wither: weakened; "
		+ "second_swarm: bleeding; plague: slowed"
	),
	&"pinprick": "nerve: stunned; voodoo_mark: marked",
	&"soul_siphon": "drain_strength: weakened; soul_feast: mending; hollow: slowed",
	&"big_juju": "jawbreaker: stunned; dread: weakened; skulls_favour: mighty",
	&"club_sweep": "",
	&"ember_breath": "burning",
	&"ember_spit": "burning",
	&"grave_chill": "weakened",
	&"quake": "stunned",
	&"royal_slam": "slowed",
	&"web": "slowed",
	&"wither": "weakened",
	&"gloop": "slowed",
	&"wick": "",
	&"singe": "burning",
}

# --- Helpers -------------------------------------------------------------------


## The party's tank, whom nothing here fells.
func _tank(overrides: Dictionary = {}) -> Combatant:
	var values: Dictionary = {"max_health": STURDY}
	values.merge(overrides, true)
	return _hero(TANK, values, HeroClassDef.Role.TANK)


## A hero who stands where it is put, strikes nobody and is felled by nothing here.
func _stander(id: int) -> Combatant:
	var values: Dictionary = {"attack_range": 1000.0, "move_speed": 0.0, "max_health": STURDY}
	values.merge(STILL)
	return _hero(id, values)


## A monster that walks up and bites.
func _biter(overrides: Dictionary = {}) -> Combatant:
	var values: Dictionary = {"attack_range": 1.0, "move_speed": 2.0, "windup": 0.3}
	values.merge(overrides, true)
	return Combatant.from_monster(_monster_def(values), 1, BITER)


## A monster that shoots from 5 tiles.
func _spitter() -> Combatant:
	var values: Dictionary = {"attack_range": 5.0, "move_speed": 2.0, "windup": 0.3}
	return Combatant.from_monster(_monster_def(values), 1, SPITTER)


## A fight with each fighter of [param places] put that many tiles from the middle of the room,
## those above 0 on the monsters' side of it: the party comes in [param from_left], or from the
## right.
func _fight_at(
	heroes: Array,
	monsters: Array,
	places: Dictionary[int, float],
	from_left: bool = true,
	pet_id: StringName = &""
) -> Battle:
	var rng := SimRng.new(SEED)
	var battle := Battle.new(_typed(heroes), _typed(monsters), 0.0, ROOM, from_left, rng, pet_id)
	for id: int in places:
		battle.combatant(id).x = MIDDLE + (places[id] if from_left else -places[id])
	return battle


## Whom [param source] aims at in [param events] of [param kinds], each once, in the order it
## first did.
func _whom(events: Array[SimEvent], source: int, kinds: Array[SimEvent.Kind]) -> Array[int]:
	var whom: Array[int] = []
	for event: SimEvent in _of_kinds(events, kinds):
		if event.source_id == source and not whom.has(event.target_id):
			whom.append(event.target_id)
	return whom


## Whom each strike [param source] starts in [param events] is aimed at, in order.
func _strikes_at(events: Array[SimEvent], source: int) -> Array[int]:
	return _targets(_of_kind(events, SimEvent.Kind.ATTACK_STARTED, source))


## Steps [param battle] until [param c] winds up on the fighter [param target_id].
func _until_wound_up(battle: Battle, c: Combatant, target_id: int) -> void:
	while c.state != Combatant.State.WINDUP or c.target_id != target_id:
		battle.step()
		if battle.tick > 200:
			fail_test("%d never wound up on %d" % [c.id, target_id])
			return
	battle.drain_events()


## Fights [param battle] to its end and returns what was told. [param passed_over] counts, by
## monster, the strikes begun with the hero [constant NEAR] nearer than the tank.
func _fight_it_out(battle: Battle, passed_over: Dictionary[int, int]) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	var tank: Combatant = battle.combatant(TANK)
	var near: Combatant = battle.combatant(NEAR)
	while battle.result() == Battle.Result.ONGOING:
		battle.step()
		var fresh: Array[SimEvent] = battle.drain_events()
		for event: SimEvent in _of_kind(fresh, SimEvent.Kind.ATTACK_STARTED):
			var c: Combatant = battle.combatant(event.source_id)
			if c.team == Combatant.Team.MONSTERS and absf(near.x - c.x) < absf(tank.x - c.x):
				passed_over[c.id] = passed_over.get(c.id, 0) + 1
		events.append_array(fresh)
	return events


## The names of the statuses [param effects] leave, in order.
func _statuses_left(effects: Array[AbilityEffect]) -> PackedStringArray:
	var names: PackedStringArray = []
	for effect: AbilityEffect in effects:
		if effect.does == AbilityEffect.Does.STATUS:
			names.append(_name(effect.status))
	return names


func _name(status: int) -> String:
	return str(AbilityEffect.Status.keys()[status]).to_lower()


## Every status the ability or pet [param id] leaves, as [constant STATUSES] writes them; "gone"
## for one the game has no more.
func _left_by(id: StringName) -> String:
	if Content.pet(id) != null:
		return "; ".join(_statuses_left([Content.pet(id).effect]))
	var ability: AbilityDef = Content.ability(id)
	if ability == null:
		return "gone"
	var parts: PackedStringArray = _statuses_left(ability.effects)
	for augment: AugmentDef in ability.augments:
		var added: PackedStringArray = _statuses_left(augment.adds)
		if not added.is_empty():
			parts.append("%s: %s" % [augment.id, ", ".join(added)])
	return "; ".join(parts)


# --- R1 ------------------------------------------------------------------------


func test_r1_they_strike_the_tank() -> void:
	# The tank is in the biter's reach from the start, or both monsters have to walk to it, past
	# the hero of damage: he stands at the biter's feet, before it and then behind it.
	for from_left: bool in [true, false]:
		for near: float in [-0.4, 0.4]:
			for away: float in [-1.0, -6.0]:
				_assert_only_the_tank(from_left, near, away)

	# On an untouchable tank every blow misses, and nobody is struck in its place.
	var out_of_reach: Array = [_st("UNTOUCHABLE", 1000.0, 0.0, "SELF")]
	var tank: Combatant = _give(
		_tank({"damage": 20}), [_passive(&"out_of_reach", "FIGHT_STARTS", out_of_reach)]
	)
	var at: Dictionary[int, float] = {TANK: -1.0, NEAR: -0.4, BITER: 0.0, SPITTER: 2.0}
	var fight: Battle = _fight_at([_stander(NEAR), tank], [_biter(), _spitter()], at)
	var told: Array[SimEvent] = run_battle(fight)
	assert_eq(fight.result(), Battle.Result.HEROES_WON, "untouchable: a whole fight")
	for id: int in [BITER, SPITTER]:
		assert_eq(_whom(told, id, AT_SOMEONE), [TANK] as Array[int], "%d, on the untouchable" % id)
		assert_eq(_of_kind(told, SimEvent.Kind.HIT, id).size(), 0, "%d hits nobody" % id)
		assert_gt(_of_kind(told, SimEvent.Kind.MISSED, id).size(), 1, "%d misses the tank" % id)

	# A guardian's strikes and its moves for the nearest go the same way.
	var guardians: int = 0
	for id: StringName in Content.monster_ids():
		var def: MonsterDef = Content.monster(id)
		if not def.guardian:
			continue
		guardians += 1
		var guardian: Combatant = Combatant.from_monster(def, def.base_level, BITER)
		guardian.max_health = STURDY
		guardian.health = STURDY
		fight = _fight_at(
			[_stander(NEAR), _tank()], [guardian], {TANK: -4.0, NEAR: -0.4, BITER: 0.0}
		)
		told = run_battle(fight, 400)
		assert_eq(_whom(told, BITER, [SimEvent.Kind.ATTACK_STARTED]), [TANK] as Array[int], id)
		for ability: AbilityDef in guardian.abilities:
			if ability.aim == AbilityDef.Aim.NEAREST_ENEMY:
				var moves: Array[SimEvent.Kind] = [
					SimEvent.Kind.ABILITY_STARTED, SimEvent.Kind.ABILITY_USED
				]
				assert_eq(_whom(told, BITER, moves), [TANK] as Array[int], ability.id)
	assert_gt(guardians, 0, "the game has guardians")


## A whole fight of a biter and a spitter, with the hero of damage [param near] tiles from the biter
## and the tank [param away]: they aim at the tank and at nobody else, though he is the nearer.
func _assert_only_the_tank(from_left: bool, near: float, away: float) -> void:
	var what: String = "from the left %s, he at %s, tank at %s" % [from_left, near, away]
	var heroes: Array = [_stander(NEAR), _tank({"damage": 20})]
	var places: Dictionary[int, float] = {TANK: away, NEAR: near, BITER: 0.0, SPITTER: 2.0}
	var battle: Battle = _fight_at(heroes, [_biter(), _spitter()], places, from_left)
	var passed_over: Dictionary[int, int] = {BITER: 0, SPITTER: 0}
	var events: Array[SimEvent] = _fight_it_out(battle, passed_over)
	assert_eq(battle.result(), Battle.Result.HEROES_WON, "%s: a whole fight" % what)
	for id: int in [BITER, SPITTER]:
		assert_eq(_whom(events, id, AT_SOMEONE), [TANK] as Array[int], what)
		assert_gt(_of_kind(events, SimEvent.Kind.HIT, id).size(), 1, "%s: struck" % what)
	assert_gt(passed_over[SPITTER], 1, "%s: the spitter's nearer one passed over" % what)
	if away == -1.0:
		assert_gt(passed_over[BITER], 1, "%s: the biter's nearer one passed over" % what)


# --- R2 ------------------------------------------------------------------------


func test_r2_when_it_has_fallen() -> void:
	# The tank falls to the first blow; the nearest who stands is struck from then on.
	var places: Dictionary[int, float] = {TANK: -3.0, NEAR: -1.0, FAR: -5.0, BITER: 0.0}
	var shooter: Dictionary = {"attack_range": 1000.0, "move_speed": 0.0}
	var tank: Combatant = _tank(STILL)
	tank.health = 1
	var biter: Combatant = _biter(shooter)
	var battle: Battle = _fight_at([tank, _stander(NEAR), _stander(FAR)], [biter], places)
	var aims: Array[int] = _strikes_at(run_battle(battle, 50), BITER)
	assert_eq(aims, [TANK, NEAR, NEAR, NEAR] as Array[int], "the tank, then the nearest standing")

	# Stood up again as a blow is wound up on another: that one lands there, the next is for it.
	_until_wound_up(battle, biter, NEAR)
	battle.revive(battle.combatant(FAR), tank, 1.0)
	var events: Array[SimEvent] = run_battle(battle, 40)
	var hits: Array[int] = _targets(_of_kind(events, SimEvent.Kind.HIT, BITER))
	assert_eq(hits.slice(0, 3), [NEAR, TANK, TANK] as Array[int], "the wind-up under way lands")
	assert_eq(_whom(events, BITER, [SimEvent.Kind.ATTACK_STARTED]), [TANK] as Array[int], "back")

	# With no tank it is the nearest it may aim at, the untouchable passed over.
	battle = _fight_at([_stander(NEAR), _stander(FAR)], [_biter(shooter)], _without(places, TANK))
	assert_eq(_strikes_at(run_battle(battle, 20), BITER), [NEAR, NEAR] as Array[int], "no tank")
	var away: Array = [_st("UNTOUCHABLE", 1000.0, 0.0, "SELF")]
	var hidden: Combatant = _give(_stander(NEAR), [_passive(&"away", "FIGHT_STARTS", away)])
	battle = _fight_at([hidden, _stander(FAR)], [_biter(shooter)], _without(places, TANK))
	assert_eq(_strikes_at(run_battle(battle, 20), BITER), [FAR, FAR] as Array[int], "passed over")

	# A move goes the same way. Walking up to another it turns to the tank stood up again; once
	# wound up it lands where it was aimed.
	var bolt: AbilityDef = _action(
		&"bolt", [_fx("DAMAGE", "TARGET")], {"anywhere": false, "reach": 1.0, "windup": 1.0}
	)
	for wound_up: bool in [false, true]:
		tank = _tank(STILL)
		tank.health = 0
		biter = _give(_biter(), [bolt])
		battle = _fight_at([tank, _stander(NEAR)], [biter], {TANK: -4.0, NEAR: 4.0, BITER: 0.0})
		if wound_up:
			_until_wound_up(battle, biter, NEAR)
		else:
			run_battle(battle, 5)
			assert_eq(biter.state, Combatant.State.MOVING, "on its way")
			assert_eq(biter.target_id, NEAR, "to the only one standing")
		battle.revive(battle.combatant(NEAR), tank, 1.0)
		events = run_battle(battle, 80)
		var landed: Array[int] = _targets(_of_kind(events, SimEvent.Kind.ABILITY_USED, BITER))
		assert_eq(landed, [NEAR if wound_up else TANK] as Array[int], "wound up: %s" % wound_up)


## [param places] without the fighter [param gone].
func _without(places: Dictionary[int, float], gone: int) -> Dictionary[int, float]:
	var left: Dictionary[int, float] = places.duplicate()
	left.erase(gone)
	return left


# --- R3 ------------------------------------------------------------------------


## Every monster's move lands on whom its data says, with the tank further than another hero: one
## for the nearest on the tank, and one for the furthest, the weakest, all in the room or all near
## on those.
func test_r3_a_move_keeps_its_aim() -> void:
	var places: Dictionary[int, float] = {TANK: -1.0, NEAR: -0.4, HURT: -4.0, FAR: -9.0}
	var aimed: Dictionary[AbilityDef.Aim, int] = {
		AbilityDef.Aim.NEAREST_ENEMY: TANK,
		AbilityDef.Aim.FURTHEST_ENEMY: FAR,
		AbilityDef.Aim.WEAKEST_ENEMY: HURT,
	}
	var moves: Array[AbilityDef] = []
	for id: StringName in Content.monster_ability_ids():
		moves.append(Content.ability(id))
	assert_gt(moves.size(), 0, "the monsters have moves")
	# What no monster's move does today: the furthest, the weakest, those round each, and the
	# nearest while another is aimed at.
	for aim: String in ["NEAREST_ENEMY", "FURTHEST_ENEMY", "WEAKEST_ENEMY"]:
		for lands: String in ["TARGET", "AROUND_TARGET", "GROUND", "ENEMIES", "NEAREST_ENEMY"]:
			var effects: Array = [_fx("DAMAGE", lands, {"radius": 1.0})]
			moves.append(_action(StringName("%s_%s" % [aim, lands]), effects, {"aim": aim}))
	for move: AbilityDef in moves:
		var user: Combatant = _give(_dummy(BITER), [move])
		var hurt: Combatant = _stander(HURT)
		hurt.health = 1000
		var heroes: Array = [_stander(NEAR), hurt, _stander(FAR), _tank(STILL)]
		var battle: Battle = _fight_at(heroes, [user], places)
		user.x = MIDDLE
		user.action_ready_tick[move.id] = 0
		var events: Array[SimEvent] = _landing(run_battle(battle, 40), move.id)
		var target: int = aimed[move.aim]
		assert_eq(_targets(_used(events, move.id)), [target] as Array[int], "%s: aim" % move.id)
		for effect: AbilityEffect in move.effects:
			var kind: SimEvent.Kind = SimEvent.Kind.HIT
			if effect.does == AbilityEffect.Does.STATUS:
				kind = SimEvent.Kind.STATUS_BEGAN
			var on: Array[int] = _whom(events, BITER, [kind])
			on.sort()
			var said: Array[int] = _said_to_reach(effect, target, places)
			assert_eq(on, said, "%s, landing %d" % [move.id, effect.lands])


## Whom [param effect] of a monster in the middle of the room lands on by its own data, used on
## [param target], of the heroes at [param places].
func _said_to_reach(
	effect: AbilityEffect, target: int, places: Dictionary[int, float]
) -> Array[int]:
	var centre: float = 0.0
	match effect.lands:
		AbilityEffect.Lands.TARGET:
			return [target]
		AbilityEffect.Lands.NEAREST_ENEMY:
			return [TANK]
		AbilityEffect.Lands.AROUND_TARGET, AbilityEffect.Lands.GROUND:
			centre = places[target]
	var reached: Array[int] = []
	for id: int in places:
		if effect.radius == 0.0 or absf(places[id] - centre) <= effect.radius:
			reached.append(id)
	reached.sort()
	return reached


# --- R4 ------------------------------------------------------------------------


## In a crowd on both sides of them the heroes strike the nearest they may, from where each
## stands, and a pet the one nearest the front hero; a monster built like a tank draws nobody.
func test_r4_heroes_aim_as_before() -> void:
	var shut: int = 10
	var ahead: int = 11
	var behind: int = 12
	var tough: int = 13
	var places: Dictionary[int, float] = {
		TANK: -1.0, NEAR: 0.0, FAR: -6.0, shut: 1.0, ahead: 2.0, behind: -3.0, tough: 7.0
	}
	var nearest: Dictionary[int, int] = {TANK: behind, NEAR: ahead, FAR: behind}
	var by_aim: Dictionary[String, int] = {
		"NEAREST_ENEMY": ahead, "FURTHEST_ENEMY": tough, "WEAKEST_ENEMY": tough
	}
	var archer: Dictionary = {"attack_range": 1000.0, "move_speed": 0.0}
	var hiding: Array = [_st("UNTOUCHABLE", 1000.0, 0.0, "SELF")]
	for from_left: bool in [true, false]:
		var heroes: Array = [_tank(archer), _hero(NEAR, archer), _hero(FAR, archer)]
		var crowd: Array = [_dummy(shut), _dummy(ahead), _dummy(behind), _dummy(tough)]
		_give(crowd[0] as Combatant, [_passive(&"hiding", "FIGHT_STARTS", hiding)])
		(crowd[3] as Combatant).role = HeroClassDef.Role.TANK
		var battle: Battle = _fight_at(heroes, crowd, places, from_left, &"singe")
		var events: Array[SimEvent] = run_battle(battle, 30)
		for id: int in nearest:
			var aims: Array[int] = _whom(events, id, AT_SOMEONE)
			assert_eq(aims, [nearest[id]] as Array[int], "hero %d strikes" % id)
			assert_gt(_strikes_at(events, id).size(), 1, "hero %d, again and again" % id)
		var bitten: Array[int] = _targets(_of_kind(events, SimEvent.Kind.PET_ACTED))
		assert_eq(bitten, [ahead] as Array[int], "the pet, by the front hero")
		# And their moves: for the nearest, the furthest and the weakest.
		battle.combatant(tough).health = 1
		for aim: String in by_aim:
			var move: AbilityDef = _action(&"move", [_fx("DAMAGE", "TARGET")], {"aim": aim})
			var target: Combatant = BattleAbilities.aim(battle, battle.combatant(NEAR), move)
			assert_eq(target.id, by_aim[aim], "a hero's move for %s" % aim)


# --- R5 ------------------------------------------------------------------------


func test_r5_no_taunt() -> void:
	assert_does_not_have(AbilityEffect.Status, "TAUNTING", "no such status")
	var held: int = 0
	for id: StringName in STATUSES:
		var left: String = _left_by(id)
		# A class that has left the game since took its abilities with it.
		if left != "gone":
			held += 1
			assert_eq(left, STATUSES[id], "%s's statuses" % id)
	assert_gt(held, 0, "they were read")

	# Ember Guard shields the Knight and hurts those near it, and says so.
	var guard: AbilityDef = Content.ability(&"ember_guard")
	assert_eq(guard.effects.size(), 2, "two things")
	assert_eq(guard.effects[0].lands, AbilityEffect.Lands.SELF, "on the Knight")
	assert_eq(guard.effects[0].status, AbilityEffect.Status.SHIELDED, "a shield")
	assert_eq(guard.effects[1].lands, AbilityEffect.Lands.ENEMIES, "on those near")
	assert_eq(guard.effects[1].does, AbilityEffect.Does.DAMAGE, "damage")
	assert_eq(
		guard.description,
		"A shield of embers guards the Knight and scorches enemies close by.",
		"its words"
	)

	# Each status has its mark, its picture in the talent tree, its place in the showcase and its
	# row in the wiki, and nothing else has.
	var every: Array[String] = []
	for status: int in AbilityEffect.Status.size():
		every.append(_name(status))
	var marks: PixelSheet = PixelSheet.load_sheet(StatusMarks.SHEET_PATH)
	assert_eq(Array(marks.part_names), every, "the marks over a head")
	var pictures: Array[String] = []
	for part: String in PixelSheet.load_sheet(AugmentPicture.SHEET).part_names:
		if every.has(part.trim_prefix("augment_")) or part.contains("taunt"):
			pictures.append(part.trim_prefix("augment_"))
	assert_eq(pictures, every, "the pictures in the talent tree")
	var shown: Array[String] = []
	for row: Array in Showcase.HERO_STATUSES + Showcase.MONSTER_STATUSES:
		for status: int in row:
			shown.append(_name(status))
	var sorted: Array[String] = every.duplicate()
	sorted.sort()
	shown.sort()
	assert_eq(shown, sorted, "the showcase's row of fighters")
	assert_eq(Showcase.STATUS_FROM.size(), every.size(), "each from an ability")
	var page: String = FileAccess.get_file_as_string("res://docs/wiki/combat.html")
	var rows: Array[String] = []
	for line: String in page.get_slice('id="statuses"', 1).get_slice("</table>", 0).split("\n"):
		if line.contains("status_icons.png"):
			rows.append(line.get_slice("<strong>", 1).get_slice("</strong>", 0).to_lower())
	assert_eq(rows, every, "the wiki's rows")

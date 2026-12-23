extends "res://tests/support/hud_fixture.gd"
## Spec 291: what a cast, a blow and the weakest ability of each class show.
##
## One hero uses one ability against five monsters that stand still and cannot die; what its
## drawer and the shared contact layer draw is read pixel by pixel, by place.

const Sparks = preload("res://game/effects/cast_sparks.gd")
const TICK: float = 0.1

var _hero: Hero
var _drawer: ClassDrawer
var _sparks: Sparks
var _battle: Battle
var _user: Combatant
var _aim: Combatant
## Tiles between the hero and what it aims at.
var _apart: float = 1.6
## Game seconds played into the tick under way.
var _into: float = 0.0


func before_each() -> void:
	super()
	_sim = Simulation.new(175)
	_build_world()
	_frame(0)
	var five: Callable = func() -> bool:
		return _fighting() and _sim.expedition.battle.monsters.size() >= 5
	assert_true(step_until(_sim, five, 20000))
	_frame(0)
	_frame(1)
	_sparks = _world.class_drawers._sparks
	_into = 0.0
	_apart = 1.6


# --- Staging -------------------------------------------------------------------


## [param class_id]'s hero winds up [param skill] at a monster that flies or not, by
## [param flying]. Returns the ability.
func _wind_up(class_id: StringName, skill: StringName, flying: bool = false) -> AbilityDef:
	_hero = stand_in(_sim.party, class_id, MAGE_PLACE)
	var nodes: Array[StringName] = []
	if skill != _hero.def().abilities[0]:
		nodes.append(skill)
	_hero.set_talents(nodes)
	_drawer = _world.class_drawers.drawer(class_id)
	_drawer.recording = true
	_sparks.clear()
	_sparks.recording = true
	_drawer.rng().seed = 41
	var heroes: Array[Combatant] = []
	for hero: Hero in _sim.party.heroes:
		heroes.append(hero.combatant())
	var monsters: Array[Combatant] = []
	for enemy: Combatant in _sim.expedition.battle.monsters:
		monsters.append(Combatant.from_monster(Content.monster(enemy.def_id), 1, enemy.id))
	var centre: float = _sim.expedition.chamber().rect.get_center().x
	_battle = Battle.new(heroes, monsters, centre - 5, centre + 5, true, SimRng.new(12))
	_sim.expedition.battle = _battle
	var row: int = 1
	_aim = null
	for fighter: Combatant in _battle.fighters():
		fighter.abilities = []
		fighter.move_speed = 0.0
		fighter.max_health = 100000
		fighter.health = 40000
		fighter.ready_tick = 10000
		if fighter.team == Combatant.Team.MONSTERS:
			var floats: bool = SpriteBounds.hover(_world.character(fighter.id)) > 0.0
			if _aim == null and floats == flying:
				_aim = fighter
				fighter.x = centre
			else:
				fighter.x = centre + 1.2 + row * 0.9
				row += 1
		else:
			fighter.x = centre - _apart if fighter.id == _hero.id else centre - 4.9
		_world.character(fighter.id).position = Vector2(fighter.x * World.TILE, _drawer.floor_row())
	assert_not_null(_aim, "a monster to aim at")
	_user = _battle.combatant(_hero.id)
	_broadcast(SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, _sim.tick))
	var ability: AbilityDef = _held_skill(skill)
	var wind := SimEvent.new(SimEvent.Kind.ABILITY_STARTED, _sim.tick, _user.id, _aim.id)
	wind.ability_id = skill
	wind.amount = Combatant.seconds_to_ticks(ability.windup)
	_broadcast(wind)
	return ability


## The ability just wound up is used, and what it does at once is heard.
func _let_go(ability: AbilityDef) -> void:
	_world.class_drawers.advance(ability.windup * 0.99 / GamePace.RATE, false)
	assert_true(BattleAbilities.use(_battle, _user, _held_skill(ability.id), _aim))
	for event: SimEvent in _battle.drain_events():
		event.tick = _sim.tick
		_broadcast(event)


func _cast_at(class_id: StringName, skill: StringName, flying: bool = false) -> void:
	_let_go(_wind_up(class_id, skill, flying))


func _held_skill(skill: StringName) -> AbilityDef:
	for choice: AbilityDef in _hero.combatant().abilities:
		if choice.id == skill:
			return choice
	return null


func _broadcast(event: SimEvent) -> void:
	_drawer._on_sim_event(event)
	_fx.ability_effects.credit.observe(event)
	_world.class_drawers._on_sim_event(event)


## Plays [param seconds] of the game, the drawers following a hundredth at a time.
func _play_on(seconds: float) -> void:
	for step: int in roundi(seconds * 100.0):
		_into += 0.01
		if _into >= TICK - 0.001:
			_into = 0.0
			_sim.step()
			for event: SimEvent in _sim.drain_events():
				_broadcast(event)
		_world.class_drawers.advance(0.01 / GamePace.RATE, false)


## Plays on until [param done] holds, 4 s at most.
func _play_till(done: Callable) -> void:
	for step: int in 400:
		if done.call():
			return
		_play_on(0.01)
	fail_test("it never came")


## What [param canvas] draws now, its loose sparks apart.
func _picture(canvas: DrawerCanvas) -> Dictionary[Vector2i, Color]:
	_drawer._fly_sparks(INF)
	canvas.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return canvas.recorded.duplicate()


## How many pixels of [param drawn] in [param box] are one of [param colours] (any, if empty; the
## black apart).
func _lit_in(drawn: Dictionary[Vector2i, Color], box: Rect2i, colours: Array[Color] = []) -> int:
	var found: int = 0
	for place: Vector2i in drawn:
		if not box.has_point(place):
			continue
		var wanted: bool = drawn[place] != _drawer.dark
		if not colours.is_empty():
			wanted = colours.has(drawn[place])
		found += 1 if wanted else 0
	return found


func _tone_of(skill: StringName) -> DeepglowTone:
	return (_drawer._looks[skill] as AbilityLook).tone()


func _act(look: StringName) -> ClassDrawer.Act:
	for act: ClassDrawer.Act in _drawer.acts():
		if act.look == look:
			return act
	fail_test("no act %s" % look)
	return null


## The pixel at the aimed fighter's feet, and at its middle.
func _aim_feet() -> Vector2i:
	return Vector2i(_world.character(_aim.id).position.round())


func _middle() -> Vector2i:
	return Vector2i(_drawer.middle_of(_aim.id).round())


## The furthest and nearest the gathered light is drawn from the caster's feet on the floor's row.
func _gathered(drawn: Dictionary[Vector2i, Color], side: int) -> Vector2i:
	var x: int = roundi(_world.character(_hero.id).position.x)
	var row: int = roundi(_drawer.floor_row()) - 1
	var span := Vector2i(1000, 0)
	for place: Vector2i in drawn:
		var out: int = (place.x - x) * side
		if place.y == row and out > 0:
			span = Vector2i(mini(span.x, out), maxi(span.y, out))
	return span


# --- The shared layer ------------------------------------------------------------


func test_r1_a_cast_is_seen_coming() -> void:
	var far: Dictionary[StringName, int] = {}
	for skill: StringName in [&"judgment", &"skyfall"] as Array[StringName]:
		var ability: AbilityDef = _wind_up(&"cleric" if skill == &"judgment" else &"knight", skill)
		var began: Dictionary[Vector2i, Color] = await _picture(_sparks)
		_world.class_drawers.advance(ability.windup * 0.8 / GamePace.RATE, false)
		var later: Dictionary[Vector2i, Color] = await _picture(_sparks)
		for side: int in [-1, 1]:
			assert_gt(_gathered(began, side).y, 0, "%s: light on the floor" % skill)
			assert_lt(_gathered(later, side).x, _gathered(began, side).x, "%s closes" % skill)
		far[skill] = _gathered(began, 1).x
		_sparks.throw(_hero.id, skill)
		_world.class_drawers.advance(0.12 / GamePace.RATE, false)
		var thrown: Dictionary[Vector2i, Color] = await _picture(_sparks)
		assert_gt(_gathered(thrown, 1).x, _gathered(later, 1).x, "%s: thrown out" % skill)
		_world.class_drawers.advance(Sparks.THROWN_LIFE / GamePace.RATE, false)
		assert_true(_sparks.gathers.is_empty(), "%s: and gone" % skill)
	assert_gt(far[&"skyfall"], far[&"judgment"], "a heavy one starts further out")
	_wind_up(&"knight", &"skyfall")
	assert_eq(_sparks.gathers.size(), 1)
	_broadcast(SimEvent.new(SimEvent.Kind.DIED, _sim.tick, _hero.id))
	assert_true(_sparks.gathers.is_empty(), "lost with its caster")
	_wind_up(&"knight", &"skyfall")
	_broadcast(SimEvent.new(SimEvent.Kind.ENCOUNTER_ENDED, _sim.tick))
	assert_true(_sparks.gathers.is_empty(), "and with the fight")


func test_every_ability_gathers_in_its_own_tone() -> void:
	var seen: int = 0
	_sparks.clear()
	for class_id: StringName in Content.hero_class_ids():
		_hero = stand_in(_sim.party, class_id, MAGE_PLACE)
		var drawer: ClassDrawer = _world.class_drawers.drawer(class_id)
		for skill: StringName in Content.hero_class(class_id).abilities:
			var wind := SimEvent.new(SimEvent.Kind.ABILITY_STARTED, _sim.tick, _hero.id, 1)
			wind.ability_id = skill
			_sparks.gather(drawer, wind, Content.ability(skill))
			assert_eq(_sparks.gathers.size(), 1, "%s: one a caster" % skill)
			assert_eq(
				_sparks.gathers[0].palette, (drawer._looks[skill] as AbilityLook).tone(), skill
			)
			seen += 1
	assert_eq(seen, 32)


func test_r2_a_heavy_blow_looks_heavy() -> void:
	_wind_up(&"knight", &"skyfall")
	_sparks.clear()
	_user.damage = 100
	var blow: Callable = func(target: int, times: float) -> void:
		var hit := SimEvent.new(SimEvent.Kind.HIT, _sim.tick, _user.id, target)
		hit.amount = ceili(_user.damage * times)
		_sparks.contact(_drawer, hit, &"skyfall")
	var wide: Array[int] = []
	for times: float in [1.4, 1.5]:
		_sparks.clear()
		blow.call(_aim.id, times)
		var drawn: Dictionary[Vector2i, Color] = await _picture(_sparks)
		var black: int = drawn.values().count(_drawer.dark)
		assert_eq(black > 0, times >= 1.5, "black at %.1f times" % times)
		var out: int = 0
		for place: Vector2i in drawn:
			out = maxi(out, absi(place.x - _middle().x))
		wide.append(out)
	assert_gt(wide[1], wide[0], "and it reaches further")
	_sparks.clear()
	for monster: Combatant in _battle.monsters.slice(0, 3):
		blow.call(monster.id, 2.0)
	var crowd: Dictionary[Vector2i, Color] = await _picture(_sparks)
	assert_gt(crowd.size(), 0, "three at once show")
	assert_eq(crowd.values().count(_drawer.dark), 0, "as ordinary contacts")


# --- One ability a class -----------------------------------------------------------


func test_r3_skyfall_lands() -> void:
	_cast_at(&"knight", &"skyfall")
	var act: ClassDrawer.Act = _act(&"landing")
	var high := Rect2i(roundi(act.at.x) - 6, roundi(act.at.y) - 50, 13, 20)
	assert_gt(_lit_in(await _picture(_drawer), high), 0, "over 30 tall as it lands")
	_play_on(KnightSkyfall.CROWN_LIFE + 0.02)
	assert_eq(_lit_in(await _picture(_drawer), high), 0, "torn off the floor and gone")


func test_r4_whirl_of_coals_ends() -> void:
	_cast_at(&"knight", &"whirl_of_coals")
	var x: int = roundi(_world.character(_hero.id).position.x)
	var row: int = roundi(_drawer.floor_row())
	var out: int = roundi(KnightWhirl.OUTER_OUT) + 4
	var beside := Rect2i(x + out, row - 45, 30, 38)
	assert_eq(_lit_in(await _picture(_drawer), beside), 0, "none past the ring as it turns")
	_play_till(func() -> bool: return _drawer.acts().any(_is_wave))
	_play_on(0.12)
	assert_gt(_lit_in(await _picture(_drawer), beside), 4, "the ring flies apart")
	_play_on(KnightWhirl.BURST_LIFE)
	assert_eq(_lit_in(await _picture(_drawer), beside), 0, "and is gone")


func _is_wave(act: ClassDrawer.Act) -> bool:
	return act.look == &"wave" or act.look == &"wave_tall"


func test_r5_fan_of_knives_fans() -> void:
	_apart = 4.0
	_cast_at(&"rogue", &"fan_of_knives")
	var from: int = roundi(_world.character(_hero.id).position.x) + 14
	var row: int = roundi(_drawer.floor_row())
	var between := Rect2i(from, row - 60, _aim_feet().x - 10 - from, 50)
	_play_on(RogueKnives.FLIGHT + 0.1)
	var red: Array[Color] = [_tone_of(&"fan_of_knives").colour, _tone_of(&"fan_of_knives").dim]
	assert_gt(_lit_in(await _picture(_drawer), between, red), 15, "their lines in the air")
	_play_on(RogueKnives.TRACE + 0.1)
	assert_eq(_lit_in(await _picture(_drawer), between, red), 0, "gone a moment later")


func test_r6_comet_fall_lands() -> void:
	_cast_at(&"mage", &"comet_fall")
	var landed: Callable = func() -> bool: return not _sparks.flashes.is_empty()
	_play_till(landed)
	_play_on(0.03)
	var high := Rect2i(_aim_feet().x - 34, _aim_feet().y - 40, 69, 22)
	var hot: Array[Color] = [_tone_of(&"comet_fall").hot]
	assert_gt(_lit_in(await _picture(_drawer), high, hot), 25, "rays stand over the landing")
	_play_on(MageComet.RAYS_LIFE)
	assert_eq(_lit_in(await _picture(_drawer), high, hot), 0, "and are gone")


func test_r7_skyward_volley_rains() -> void:
	_cast_at(&"ranger", &"skyward_volley")
	var streak: int = 0
	var stood: int = 0
	var floor_y: int = roundi(_drawer.floor_row())
	_play_till(func() -> bool: return not _sparks.flashes.is_empty())
	for step: int in 20:
		var drawn: Dictionary[Vector2i, Color] = await _picture(_drawer)
		var white: Dictionary[int, int] = {}
		for place: Vector2i in drawn:
			if place.y >= floor_y - 8 and drawn[place] == Color.WHITE:
				white[place.x] = white.get(place.x, 0) + 1
		streak = maxi(streak, _tallest(drawn, floor_y - 8))
		for x: int in white:
			stood = maxi(stood, white[x])
		_play_on(0.02)
	assert_gt(streak, 22, "a long streak behind an arrow")
	assert_gte(stood, 6, "a white line where one goes in")


## The rows the tallest unbroken line of [param drawn] covers above row [param under].
func _tallest(drawn: Dictionary[Vector2i, Color], under: int) -> int:
	var tallest: int = 0
	var seen: Dictionary[Vector2i, bool] = {}
	for start: Vector2i in drawn:
		var next: Array[Vector2i] = [start]
		var rows := Vector2i(start.y, start.y)
		while not next.is_empty():
			var place: Vector2i = next.pop_back()
			if seen.has(place) or place.y >= under or not drawn.has(place):
				continue
			seen[place] = true
			rows = Vector2i(mini(rows.x, place.y), maxi(rows.y, place.y))
			for x: int in [-1, 0, 1]:
				for y: int in [-1, 0, 1]:
					next.append(place + Vector2i(x, y))
		tallest = maxi(tallest, rows.y - rows.x + 1)
	return tallest


func test_r8_pounce_tears() -> void:
	_cast_at(&"ranger", &"pounce")
	_play_on(0.1)
	var drawn: Dictionary[Vector2i, Color] = await _picture(_drawer)
	var box := Rect2i(_middle() - Vector2i(16, 16), Vector2i(33, 33))
	assert_gt(_lit_in(drawn, box, [_drawer.dark] as Array[Color]), 8, "black behind the cuts")
	var top: int = 1000
	var low: int = 0
	for place: Vector2i in drawn:
		if box.has_point(place):
			top = mini(top, place.y)
			low = maxi(low, place.y)
	assert_gte(low - top, 20, "tall cuts")


func test_r9_ballad_reaches() -> void:
	_cast_at(&"bard", &"ballad")
	_play_till(func() -> bool: return not _sparks.flashes.is_empty())
	_play_on(0.12)
	var past := Rect2i(_middle() + Vector2i(13, -18), Vector2i(14, 37))
	assert_gt(_lit_in(await _picture(_drawer), past), 20, "an arc out of the far side")
	_play_on(BardBallad.BEAT_LIFE)
	assert_eq(_lit_in(await _picture(_drawer), past), 0, "then none")


func test_r10_the_sentry_shoots() -> void:
	_apart = 4.0
	_cast_at(&"tinker", &"sentry")
	_play_till(func() -> bool: return not _sparks.flashes.is_empty())
	var drawn: Dictionary[Vector2i, Color] = await _picture(_drawer)
	var tone: DeepglowTone = _tone_of(&"sentry")
	var flanked: int = 0
	for place: Vector2i in drawn:
		if place.x > _middle().x - 12 or drawn[place] == tone.colour:
			continue
		for side: Vector2i in [Vector2i.UP, Vector2i.LEFT]:
			var one: Color = drawn.get(place + side, Color.BLACK)
			var other: Color = drawn.get(place - side, Color.BLACK)
			if one == tone.colour and other == tone.colour:
				flanked += 1
				break
	assert_gt(flanked, 5, "the streak has the class colour either side")
	_play_on(0.05)
	drawn = await _picture(_drawer)
	var opened: bool = false
	for half: int in range(3, 9):
		var corners: int = 0
		for way: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			corners += 1 if drawn.get(_middle() + way * half, Color.BLACK) == tone.hot else 0
		opened = opened or corners == 4
	assert_true(opened, "a square opens where it goes in")


func test_r11_the_witch_doctor_finds_what_flies() -> void:
	_cast_at(&"witch_doctor", &"pinprick", true)
	var hover: float = SpriteBounds.hover(_world.character(_aim.id))
	assert_gt(hover, 8.0, "it flies")
	var doll := _drawer.shape_of(_act(&"doll")) as WitchDoctorPinprick.Doll
	_play_till(func() -> bool: return doll.pins > 0)
	assert_almost_eq(doll.on[0].y, _aim_feet().y - hover, 4.0, "the pin's foot is the figure's")
	_world.class_drawers.advance(0.0, true)
	_cast_at(&"witch_doctor", &"soul_siphon", true)
	var coil := _drawer.shape_of(_act(&"coil")) as WitchDoctorSoulSiphon.Coil
	assert_lte(coil.from.y, _aim_feet().y - hover, "the coil leaves the figure")
	_world.class_drawers.advance(0.0, true)
	_cast_at(&"witch_doctor", &"hex_swarm", true)
	var swarm := _drawer.shape_of(_act(&"swarm")) as WitchDoctorHexSwarm.Swarm
	assert_lte(swarm.aim.y, _aim_feet().y - hover, "the spirits circle the figure")
	assert_almost_eq(swarm.hit_at.y, _aim_feet().y - hover, 1.0, "and mark it")


func test_r11_a_pin_stays_over_the_floor() -> void:
	_cast_at(&"witch_doctor", &"pinprick")
	var floor_y: int = roundi(_drawer.floor_row())
	var low: int = 0
	for step: int in 75:
		_play_on(0.02)
		for place: Vector2i in await _picture(_drawer):
			low = maxi(low, place.y)
	assert_gt(low, floor_y - 14, "pins low on the figure")
	assert_lt(low, floor_y, "none under the floor's row")


func test_r12_consecrate_flares() -> void:
	_cast_at(&"cleric", &"consecrate")
	_play_till(func() -> bool: return not _sparks.flashes.is_empty())
	_play_on(0.12)
	var row: int = roundi(_drawer.floor_row())
	# Between the caster and its target, clear of the flames over those struck.
	var clear := Rect2i(_aim_feet().x - 12, row - 26, 10, 18)
	assert_gt(_lit_in(await _picture(_drawer), clear), 6, "rays stand up along the strip")
	_play_on(ClericConsecrate.CURTAIN_LIFE)
	assert_eq(_lit_in(await _picture(_drawer), clear), 0, "and are gone")

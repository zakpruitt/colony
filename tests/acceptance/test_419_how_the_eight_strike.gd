extends StrikeFixture
## Spec 419: each of the eight new heroes strikes in a way of its own.

## The heroes that strike in a way of their own.
const EIGHT: Array[StringName] = [&"lamplighter", &"clockmaker", &"druid"]
const TODAY: Array[StringName] = [&"knight", &"mage", &"rogue", &"cleric", &"bard"]
## The tiles a strike is seen from, and the reach of who strikes: a blow, and a shot from close by,
## from the middle and from as far as any.
const STANDS: Array[Vector2] = [
	Vector2(1.4, 1.4), Vector2(1.4, 5.0), Vector2(3.0, 5.0), Vector2(5.0, 5.0)
]
## How far from the body it strikes what is thrown may be as it touches it, in pixels.
const TOUCH: int = 3

# --- R1 ------------------------------------------------------------------------


func test_r1_a_class_draws_its_own_strike() -> void:
	for class_id: StringName in Content.hero_class_ids():
		var found: GDScript = HeroStrike.script_of(class_id)
		assert_eq(found != null, EIGHT.has(class_id), "%s: a strike by its id" % class_id)
	_open_fight()
	for class_id: StringName in EIGHT:
		_stand_off(class_id, 3.0)
		_assert_no_streak(class_id)
	for class_id: StringName in TODAY:
		_stand_off(class_id, 3.0)
		_assert_a_streak(class_id, "as before")
	_assert_told_once()
	assert_push_error_count(0)


## A strike hears of each strike of its hero's once: the wind-up, the shot and the landing, or the
## wind-up and the landing of a blow; and of a wind-up that comes to nothing.
func _assert_told_once() -> void:
	var strike := ToldStrike.new()
	_world.bolts.put(strike)
	_stand_off(&"knight", 3.0)
	for i: int in 2:
		_play_to(SimEvent.Kind.HIT)
		_play_to_stage(HeroStrike.Stage.REST)
	var shot: Array[StringName] = [&"_began", &"_threw", &"_struck"]
	assert_eq(strike.told, shot + shot, "told of two shots")
	assert_gt(strike.borrowed, 20, "and of each frame of them, before the heroes move")
	assert_eq(strike.placed, strike.borrowed, "and after")
	_stand_off(&"knight", 1.4, 1.4)
	strike.told.clear()
	_play_to(SimEvent.Kind.HIT)
	assert_eq(strike.told, [&"_began", &"_struck"] as Array[StringName], "told of a blow")
	_play_to(SimEvent.Kind.ATTACK_STARTED)
	strike.told.clear()
	_battle._die(_aim)
	for i: int in _tick_frames:
		_play_frame()
	var lost: Array[StringName] = [&"_lost", &"_began"]
	assert_eq(strike.told, lost, "told of a wind-up lost, and of the next")


## The hero's shot flies with no bolt, no trail and nothing else in the effects' way, and lands with
## the flash and the number of any other.
func _assert_no_streak(class_id: StringName) -> void:
	var bolts: Array[int] = [0]
	var trails: Array[int] = [0]
	var seen: Callable = func() -> void:
		bolts[0] += _world.bolts.flying.size()
		trails[0] += _particles(&"trail").size()
	_play_to(SimEvent.Kind.PROJECTILE_LAUNCHED, seen)
	_play_to(SimEvent.Kind.HIT, seen)
	assert_eq(bolts[0], 0, "%s: no streak" % class_id)
	assert_eq(trails[0], 0, "%s: no trail" % class_id)
	assert_gt(_particles(&"flash").size(), 4, "%s: a flash where it lands" % class_id)
	assert_gt(_texts(&"damage").size(), 0, "%s: a number over it" % class_id)


## The hero's next shot is a bolt with a trail.
func _assert_a_streak(class_id: StringName, what: String) -> void:
	assert_not_null(_play_to(SimEvent.Kind.PROJECTILE_LAUNCHED), "(%s shoots)" % class_id)
	assert_eq(_world.bolts.flying.size(), 1, "%s: a streak %s" % [class_id, what])
	_play_frame()
	assert_gt(_particles(&"trail").size(), 0, "%s: its trail %s" % [class_id, what])
	_play_to(SimEvent.Kind.HIT)
	for i: int in _tick_frames:
		_play_frame()
	assert_eq(_world.bolts.flying.size(), 0, "%s: and it is gone" % class_id)


# --- R2 ------------------------------------------------------------------------


func test_r2_it_lands_with_the_blow() -> void:
	_open_fight(false)
	for class_id: StringName in EIGHT:
		for stand: Vector2 in STANDS:
			_stand_off(class_id, stand.x, stand.y)
			var what: String = "%s, %.1f of %.1f tiles" % [class_id, stand.x, stand.y]
			_assert_in_time(what)
		_assert_in_a_hurry(class_id)
		_assert_heard_late(class_id)
	assert_push_error_count(0)


## What is thrown is on its way until the frame of the blow, at the target in it, and back before
## the next wind-up begins.
func _assert_in_time(what: String) -> void:
	var early: Array[int] = [0]
	var strike: HeroStrike = _strike()
	var landed: Callable = func() -> void: early[0] += 1 if strike.now >= strike.lands else 0
	_play_to(SimEvent.Kind.ATTACK_STARTED)
	assert_eq(strike.stage, HeroStrike.Stage.WINDING, "%s: it winds up at once" % what)
	_play_to(SimEvent.Kind.HIT, landed)
	assert_eq(early[0], 0, "%s: not there before the blow" % what)
	assert_eq(strike.now, strike.lands, "%s: there on its tick" % what)
	_assert_touches(what)
	var home: float = strike.home
	assert_gt(home, strike.lands, "%s: it has a way back" % what)
	var again: SimEvent = _play_to(SimEvent.Kind.ATTACK_STARTED)
	assert_lte(home, float(again.tick), "%s: back before the next" % what)


func _assert_touches(what: String) -> void:
	var body: Rect2 = SpriteBounds.body_rect(_world.character(_strike().target))
	var place: Vector2 = _strike().at
	assert_true(body.grow(TOUCH).has_point(place), "%s: at %s, in %s" % [what, place, body])


## A hero that strikes three times as fast has each of its strikes shown, all in time.
func _assert_in_a_hurry(class_id: StringName) -> void:
	_stand_off(class_id, 5.0)
	_user.attack_interval = 5.0
	for i: int in 3:
		_play_to(SimEvent.Kind.PROJECTILE_LAUNCHED)
		assert_eq(_world.bolts.flying.size(), 0, "%s in a hurry: its own strike" % class_id)
		_play_to(SimEvent.Kind.HIT)
		_assert_touches("%s in a hurry" % class_id)


## A strike heard some ticks late is as far as it would be, and as far on its way; after a stall it
## is not shown at all, and nothing is left of it.
func _assert_heard_late(class_id: StringName) -> void:
	var stages: Array[HeroStrike.Stage] = []
	var places: Array[Vector2] = []
	_stand_off(class_id, 5.0)
	for late: int in World.STALL_TICKS:
		_sim.step()
		for i: int in _tick_frames:
			_world.sync(_frame_seconds)
			if i == 0:
				stages.append(_strike().stage)
				places.append(_strike().at)
	for late: int in range(1, World.STALL_TICKS):
		_stand_off(class_id, 5.0)
		for i: int in late + 1:
			_sim.step()
		_world.sync(_frame_seconds)
		var what: String = "%s, heard %d ticks late" % [class_id, late]
		assert_eq(_strike().stage, stages[late], "%s: as far as it would be" % what)
		var off: float = _strike().at.distance_to(places[late])
		assert_lt(off, 8.0, "%s: where it would be" % what)
		assert_eq(_world.bolts.flying.size(), 0, "%s: no streak" % what)
	_stand_off(class_id, 5.0)
	_play_to(SimEvent.Kind.ATTACK_STARTED)
	_stall()
	_world.sync(_frame_seconds)
	assert_eq(_strike().stage, HeroStrike.Stage.REST, "%s: not after a stall" % class_id)
	assert_true(_is_whole(), "%s: whole after a stall" % class_id)


# --- R3 ------------------------------------------------------------------------


func test_r3_nothing_is_left_behind() -> void:
	_open_fight(false)
	for class_id: StringName in EIGHT:
		var winding: HeroStrike.Stage = HeroStrike.Stage.WINDING
		var out: HeroStrike.Stage = HeroStrike.Stage.OUT
		var back: HeroStrike.Stage = HeroStrike.Stage.BACK
		for stage: HeroStrike.Stage in [winding, out, back]:
			_assert_lets_go(class_id, stage, "its hero falls", func() -> void: _battle._die(_user))
			_assert_lets_go(class_id, stage, "its hero is stunned", _stun)
			_assert_lets_go(
				class_id, stage, "an ability", _hear_of.bind(SimEvent.Kind.ABILITY_STARTED)
			)
			_assert_lets_go(
				class_id, stage, "the fight ends", _hear_of.bind(SimEvent.Kind.ENCOUNTER_ENDED)
			)
			_assert_lets_go(class_id, stage, "a stall", _stall)
		for stage: HeroStrike.Stage in [winding, out]:
			_assert_lets_go(class_id, stage, "its target falls", _fell_the_target)
		_assert_lets_go(class_id, back, "its hero walks", _walk)
		_assert_comes_home_from_a_kill(class_id)
		_assert_an_ability_has_the_figure(class_id)
	assert_push_error_count(0)


## A strike at [param stage] that [param cut] cuts short leaves nothing: its hero is whole in the
## frame that tells of it, and soon nothing of it flies either.
func _assert_lets_go(
	class_id: StringName, stage: HeroStrike.Stage, what: String, cut: Callable
) -> void:
	_stand_off(class_id, 5.0)
	assert_true(_play_to_stage(stage), "(%s is at %d)" % [class_id, stage])
	_play_frame(false)
	cut.call()
	_play_frame()
	for i: int in _tick_frames:
		if _strike().stage != HeroStrike.Stage.REST:
			_play_frame()
	var told: String = "%s, stage %d, %s" % [class_id, stage, what]
	assert_eq(_strike().stage, HeroStrike.Stage.REST, "%s: over" % told)
	assert_true(_is_whole(), "%s: whole again" % told)
	assert_eq(_world.bolts.flying.size(), 0, "%s: no streak" % told)
	for i: int in 60:
		_play_frame(false)
	assert_eq(_strike().sparks(), 0, "%s: nothing in the air" % told)


func _hear_of(kind: SimEvent.Kind) -> void:
	var event := SimEvent.new(kind, _sim.tick, _user.id, _aim.id)
	event.ability_id = &"cleave" if kind == SimEvent.Kind.ABILITY_STARTED else &""
	_sim._events.append(event)


func _stun() -> void:
	var held := AbilityEffect.new()
	held.does = AbilityEffect.Does.STATUS
	held.status = AbilityEffect.Status.STUNNED
	held.seconds = 5.0
	BattleStatuses.apply(_battle, _aim, _user, held, &"")


func _stall() -> void:
	for i: int in World.STALL_TICKS + 1:
		_sim.step()


func _fell_the_target() -> void:
	_battle._die(_aim)


## Both monsters are out of its reach.
func _walk() -> void:
	_aim.x += 8.0
	_other.x += 8.0


## A strike that kills comes home all the same: its target fell to it.
func _assert_comes_home_from_a_kill(class_id: StringName) -> void:
	_stand_off(class_id, 3.0)
	_play_to(SimEvent.Kind.PROJECTILE_LAUNCHED)
	_aim.health = 1
	_play_to(SimEvent.Kind.HIT)
	assert_true(_world.character(_aim.id).is_dead(), "(%s kills)" % class_id)
	assert_eq(_strike().stage, HeroStrike.Stage.BACK, "%s: it comes home" % class_id)
	_play_to(SimEvent.Kind.ATTACK_STARTED)
	assert_eq(_strike().target, _other.id, "%s: and goes out again" % class_id)


## While a look has its hero's figure, or some of it, a strike is a swing and a streak; the one
## after is the hero's own again.
func _assert_an_ability_has_the_figure(class_id: StringName) -> void:
	var takes: Dictionary[String, Callable] = {
		"a pose": func() -> void: _striker().hold_pose(&"bare"),
		"the figure": func() -> void: _striker().loans.hide_figure(),
		"it squeezed": func() -> void: _striker().loans.squeeze(Vector2(0.5, 0.5)),
		"it elsewhere": func() -> void: _striker().loans.move_figure(Vector2(9.0, 0.0)),
	}
	if _striker().companion != null:
		takes["the companion"] = func() -> void: _striker().companion.take()
	var drawer := AskingDrawer.new()
	_world.class_drawers.put(drawer)
	for what: String in takes:
		var told: String = "%s, a look has %s" % [class_id, what]
		_stand_off(class_id, 3.0)
		drawer.asks = takes[what]
		_play_to(SimEvent.Kind.ATTACK_STARTED)
		assert_eq(_strike().stage, HeroStrike.Stage.REST, "%s: not shown" % told)
		assert_true(_striker().is_attacking(), "%s: it swings" % told)
		_play_to(SimEvent.Kind.PROJECTILE_LAUNCHED)
		assert_eq(_strike().stage, HeroStrike.Stage.REST, "%s: not shown at all" % told)
		assert_eq(_world.bolts.flying.size(), 1, "%s: a streak" % told)
		_play_to(SimEvent.Kind.HIT)
		drawer.asks = Callable()
		_play_to(SimEvent.Kind.ATTACK_STARTED)
		assert_eq(_strike().stage, HeroStrike.Stage.WINDING, "%s: its own again" % told)
		drawer.asks = takes[what]
		_play_frame()
		_play_frame(false)
		drawer.asks = Callable()
		_play_frame(false)
		assert_eq(_strike().stage, HeroStrike.Stage.REST, "%s: it gives way" % told)
		assert_true(_is_whole(), "%s: and leaves nothing" % told)


# --- R6 ------------------------------------------------------------------------


func test_r6_nothing_is_made_in_a_fight() -> void:
	_open_fight(false)
	for class_id: StringName in EIGHT:
		_stand_off(class_id, 5.0)
		_play_to(SimEvent.Kind.ATTACK_STARTED)  # what it works out once
		_play_to_stage(HeroStrike.Stage.REST)
		var made: int = 0
		for stage: HeroStrike.Stage in [HeroStrike.Stage.WINDING, HeroStrike.Stage.BACK]:
			while _strike().stage != stage:
				made += _made_in_a_frame()
			await _assert_drawn_with_nothing_made(class_id)
		while _strike().stage != HeroStrike.Stage.REST:
			made += _made_in_a_frame()
		assert_eq(made, 0, "%s: nothing made in a strike's frames" % class_id)
	assert_push_error_count(0)


## Drawing the strike as it is makes nothing: of some drawings one at least, as whatever else is in
## the tree draws itself for the first time too.
func _assert_drawn_with_nothing_made(class_id: StringName) -> void:
	var fewest: float = INF
	for i: int in 4:
		var before: float = Performance.get_monitor(Performance.OBJECT_COUNT)
		_strike().queue_redraw()
		await _frames()
		fewest = minf(fewest, Performance.get_monitor(Performance.OBJECT_COUNT) - before)
	assert_lte(fewest, 0.0, "%s: nothing made to draw it" % class_id)


## Plays a frame; returns how many objects, nodes among them, the world has more after it.
func _made_in_a_frame() -> int:
	if _frames_played % _tick_frames == 0:
		_sim.step()
	_frames_played += 1
	var before: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	_world.sync(_frame_seconds)
	return int(Performance.get_monitor(Performance.OBJECT_COUNT) - before)

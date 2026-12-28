extends StrikeFixture
## Spec 419: each of the eight new heroes strikes in a way of its own.

## The heroes that strike in a way of their own.
const EIGHT: Array[StringName] = [
	&"shellback",
	&"charmer",
	&"reaper",
	&"enforcer",
	&"lamplighter",
	&"clockmaker",
	&"druid",
	&"shepherd",
]
const TODAY: Array[StringName] = [&"knight", &"mage", &"rogue", &"cleric", &"bard"]
## One of them for each role.
const IN_PLACE_OF: Array[StringName] = [&"knight", &"rogue", &"bard", &"cleric"]
## The tiles a strike is seen from, and the reach of who strikes: a blow, and a shot from close by,
## from the middle and from as far as any.
const STANDS: Array[Vector2] = [
	Vector2(1.4, 1.4), Vector2(1.4, 5.0), Vector2(3.0, 5.0), Vector2(5.0, 5.0)
]
## How far from the body it strikes what is thrown may be as it touches it, in pixels.
const TOUCH: int = 3
## Those whose strike has nothing that comes home: a flame, and the arc of a log.
const GOES_OUT: Array[StringName] = [&"lamplighter", &"druid"]
## The canvas a strike has beside its own, by the name its drawing goes by.
const CANVASES: Dictionary[StringName, String] = {
	&"charmer": "snake", &"reaper": "mist", &"enforcer": "ice", &"shepherd": "lamb"
}
## Whom each of the eight strikes as what is made is counted: one that nobody has struck before.
const STRUCK_AT: Array[StringName] = [
	&"slime", &"cave_bat", &"goblin", &"skeleton", &"bone_lord", &"spider", &"wraith", &"ghoul"
]
## A colourway to put on a hero.
const COLOURWAY: StringName = &"bard_seafoam"
## More than this many pixels from one frame to the next is a jump: the fastest of them does six on
## its way home. And as near as this to a place is there.
const A_JUMP: float = 8.0
const NEARLY: float = 5.0
## What a strike is watched at: the tiles to it, the reach, the monster, and how many pixels it
## stands lower.
const WATCHED_AT: Array[Array] = [
	[1.4, 1.4, &"slime", 0.0],
	[5.0, 5.0, &"slime", 0.0],
	[3.0, 5.0, &"cave_bat", 0.0],
	[3.0, 5.0, &"goblin", 16.0],
	[4.0, 5.0, &"bone_lord", 0.0],
]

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
	_stand_off(&"knight", 3.0)
	strike.told.clear()
	var events: Array[SimEvent] = []
	while _ours(events, SimEvent.Kind.ATTACK_STARTED).is_empty():
		_sim.step()
		events = _sim.drain_events()
	_play_to(SimEvent.Kind.PROJECTILE_LAUNCHED)
	var unheard: Array[StringName] = [&"_began", &"_threw"]
	assert_eq(strike.told, unheard, "told of a shot whose wind-up nobody heard of")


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
			_side = -_side
			_stand_off(class_id, stand.x, stand.y)
			var to: String = "right" if _side > 0 else "left"
			_assert_in_time("%s, %.1f of %.1f tiles to the %s" % [class_id, stand.x, stand.y, to])
		_assert_in_a_hurry(class_id)
		_assert_heard_late(class_id)
	assert_push_error_count(0)


## What is thrown is on its way until the frame of the blow, at the target in it, and back before
## the next wind-up begins.
func _assert_in_time(what: String) -> void:
	var early: Array[int] = [0]
	var strike: HeroStrike = _own_strike()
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


## Where it struck, as its flash has it, is on the body of the one it was for.
func _assert_touches(what: String) -> void:
	var body: Rect2 = SpriteBounds.body_rect(_world.character(_own_strike().target))
	var place: Vector2 = _own_strike().struck_at
	assert_true(body.grow(TOUCH).has_point(place), "%s: at %s, in %s" % [what, place, body])


## A hero that strikes three times as fast has each of its strikes shown, all in time, also when it
## winds up on the very tick the last one lands on: its shot flies for four.
func _assert_in_a_hurry(class_id: StringName) -> void:
	for wait: float in [5.0, 4.0]:
		var what: String = "%s, every %.0f ticks" % [class_id, wait]
		_stand_off(class_id, 5.0)
		_user.attack_interval = wait
		for i: int in 3:
			_play_to(SimEvent.Kind.PROJECTILE_LAUNCHED)
			assert_eq(_world.bolts.flying.size(), 0, "%s: its own strike" % what)
			_play_to(SimEvent.Kind.HIT)
			_assert_touches(what)
	_assert_flies_on(class_id)


## One that winds up while its last shot is in the air throws a streak: that shot flies on, lands on
## its tick and comes home, and the strike after is the hero's own again.
func _assert_flies_on(class_id: StringName) -> void:
	_stand_off(class_id, 5.0)
	_user.attack_interval = 3.0
	var strike: HeroStrike = _own_strike()
	_play_to(SimEvent.Kind.PROJECTILE_LAUNCHED)
	var lands: float = strike.lands
	_play_to(SimEvent.Kind.ATTACK_STARTED)
	var what: String = "%s, faster than its shot" % class_id
	assert_lt(strike.now, lands, "(%s)" % what)
	_play_to(SimEvent.Kind.HIT)
	assert_eq(strike.now, lands, "%s: the one in the air lands on its tick" % what)
	_assert_touches(what)
	_play_to(SimEvent.Kind.PROJECTILE_LAUNCHED)
	assert_eq(_world.bolts.flying.size(), 1, "%s: the next is a streak" % what)
	_play_to(SimEvent.Kind.HIT)
	_play_to(SimEvent.Kind.PROJECTILE_LAUNCHED)
	assert_eq(_world.bolts.flying.size(), 0, "%s: the one after its own" % what)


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
				stages.append(_own_strike().stage)
				places.append(_own_strike().at)
	for late: int in range(1, World.STALL_TICKS):
		_stand_off(class_id, 5.0)
		for i: int in late + 1:
			_sim.step()
		_world.sync(_frame_seconds)
		var what: String = "%s, heard %d ticks late" % [class_id, late]
		assert_eq(_own_strike().stage, stages[late], "%s: as far as it would be" % what)
		var off: float = _own_strike().at.distance_to(places[late])
		assert_lt(off, 8.0, "%s: where it would be" % what)
		assert_eq(_world.bolts.flying.size(), 0, "%s: no streak" % what)
	_stand_off(class_id, 5.0)
	_play_to(SimEvent.Kind.ATTACK_STARTED)
	_stall()
	_world.sync(_frame_seconds)
	assert_eq(_own_strike().stage, HeroStrike.Stage.REST, "%s: not after a stall" % class_id)
	assert_true(_is_whole(), "%s: whole after a stall" % class_id)


# --- R3 ------------------------------------------------------------------------


func test_r3_nothing_is_left_behind() -> void:
	_open_fight(false)
	var winding: HeroStrike.Stage = HeroStrike.Stage.WINDING
	var out: HeroStrike.Stage = HeroStrike.Stage.OUT
	var back: HeroStrike.Stage = HeroStrike.Stage.BACK
	for class_id: StringName in EIGHT:
		var sets_out: Vector2 = _where_it_sets_out(class_id)
		for stage: HeroStrike.Stage in [winding, out, back]:
			_assert_lets_go(class_id, stage, "its hero falls", func() -> void: _battle._die(_user))
			_assert_lets_go(class_id, stage, "its hero is stunned", _stun)
			_assert_lets_go(
				class_id, stage, "an ability", _hear_of.bind(SimEvent.Kind.ABILITY_STARTED)
			)
			_assert_lets_go(class_id, stage, "a stall", _stall)
			_assert_lets_go(class_id, stage, "another stage", func() -> void: _world._shown += 1)
			_assert_seen_out(class_id, stage, "its hero walks on", _walk_on, sets_out)
			_assert_seen_out(class_id, stage, "the fight ends", _end_the_fight, sets_out)
		for stage: HeroStrike.Stage in [winding, out]:
			_assert_seen_out(class_id, stage, "its target falls", _fell_the_target, sets_out)
		_assert_nothing_thrown(class_id)
		_assert_comes_home_from_a_kill(class_id)
		_assert_goes_with_its_hero(class_id)
		_assert_turns_to_the_next(class_id)
		_assert_an_ability_has_the_figure(class_id)
	_assert_lets_go_of_a_friend("the healer falls", func() -> void: _battle._die(_user))
	_assert_lets_go_of_a_friend("the friend falls", _fell_the_target)
	_assert_the_mist_finds_it()
	_assert_turns_round_as_the_fight_ends()
	assert_push_error_count(0)


## A strike at [param stage] that [param cut] puts an end to leaves nothing: its hero is whole in
## the frame that tells of it, and soon nothing of it flies either.
func _assert_lets_go(
	class_id: StringName, stage: HeroStrike.Stage, what: String, cut: Callable
) -> void:
	_stand_off(class_id, 4.0)
	assert_true(_play_to_stage(stage), "(%s is at %d)" % [class_id, stage])
	_play_frame(false)
	cut.call()
	for i: int in _tick_frames:  # until the tick that tells of it
		_play_frame()
		if _own_strike().stage == HeroStrike.Stage.REST:
			break
	var told: String = "%s, stage %d, %s" % [class_id, stage, what]
	assert_eq(_own_strike().stage, HeroStrike.Stage.REST, "%s: over" % told)
	assert_true(_is_whole(), "%s: whole again" % told)
	assert_eq(_world.bolts.flying.size(), 0, "%s: no streak" % told)
	for i: int in 60:
		_play_frame(false)
	assert_eq(_own_strike().sparks(), 0, "%s: nothing in the air" % told)


## A strike at [param stage] that [param cut] takes the point from is seen to its end: what is out
## goes home from where it is, there all the while and nowhere else, or goes out there. When its
## hero strikes again meanwhile it has it back by then: at [param sets_out], as for any strike.
func _assert_seen_out(
	class_id: StringName, stage: HeroStrike.Stage, what: String, cut: Callable, sets_out: Vector2
) -> void:
	_stand_off(class_id, 4.0)
	assert_true(_play_to_stage(stage), "(%s is at %d)" % [class_id, stage])
	for i: int in 5:
		_play_frame()
	var strike: HeroStrike = _own_strike()
	var told: String = "%s, stage %d, %s" % [class_id, stage, what]
	var began: float = strike.began
	var goes_out: bool = class_id in GOES_OUT
	var away: bool = stage == HeroStrike.Stage.OUT if goes_out else not _is_whole()
	var spot: Vector2 = _where_shown()
	var from_home: float = 0.0
	var frames: int = 0
	cut.call()
	for i: int in 40 * _tick_frames:
		var last: Vector2 = spot
		_play_frame()
		if strike.stage == HeroStrike.Stage.REST or _is_struck_again(began):
			break
		spot = _where_shown()
		if strike.began == began and stage < HeroStrike.Stage.BACK and not strike.turned:
			continue  # it goes on as it was, until the tick that tells of it
		frames += 1
		from_home = 0.0 if goes_out else spot.distance_to(_home_now())
		var most: float = 1.0 if goes_out and strike.turned else A_JUMP
		if spot.is_finite() and last.is_finite() and spot.distance_to(last) > most:
			_wrong.append("frame %d: from %s to %s" % [frames, last, spot])
		if _is_whole() and from_home > A_JUMP:
			_wrong.append("frame %d: at %s, and at home" % [frames, spot])
	_nothing_wrong(told)
	if away:
		assert_gt(frames, _tick_frames, "%s: seen to its end" % told)
	if away and strike.stage == HeroStrike.Stage.REST:
		assert_lt(from_home, A_JUMP, "%s: which is at home" % told)
	elif not goes_out and class_id != &"reaper":  # which goes straight on in the mist
		var off: float = _ahead_of_the_hero(spot).distance_to(sets_out)
		assert_lt(off, NEARLY, "%s: home before the next sets out" % told)
	if _battle != null:
		_end_the_fight()
	assert_true(_play_to_stage(HeroStrike.Stage.REST), "%s: over" % told)
	assert_true(_is_whole(), "%s: whole again" % told)
	assert_eq(_world.bolts.flying.size(), 0, "%s: no streak" % told)


## A wind-up of which nothing comes, with no word of why, is over when it should have ended: nothing
## goes out to the one it was for.
func _assert_nothing_thrown(class_id: StringName) -> void:
	_stand_off(class_id, 4.0)
	_play_to_stage(HeroStrike.Stage.WINDING)
	_user.state = Combatant.State.IDLE
	_user.ready_tick = NEVER
	var strike: HeroStrike = _own_strike()
	while strike.stage != HeroStrike.Stage.REST and strike.now <= strike.due:
		_play_frame()
	var over: bool = strike.turned or strike.stage == HeroStrike.Stage.REST
	assert_true(over, "%s, a wind-up nothing comes of: over" % class_id)
	assert_true(_play_to_stage(HeroStrike.Stage.REST), "(%s rests)" % class_id)
	assert_true(_is_whole(), "%s, a wind-up nothing comes of: whole again" % class_id)


## A strike that mends lets go of the friend it has come down on, too: they are as tall as ever.
func _assert_lets_go_of_a_friend(what: String, cut: Callable) -> void:
	_stand_off(&"druid", 3.0)
	_hurt_a_friend(1.2)
	_play_to(SimEvent.Kind.HEALED)
	var friend: CharacterSprite = _world.character(_aim.id)
	while friend.loans.squeezed == Vector2.ONE and _own_strike().stage == HeroStrike.Stage.BACK:
		_play_frame()
	assert_ne(friend.loans.squeezed, Vector2.ONE, "(a friend is squashed, %s)" % what)
	cut.call()
	for i: int in 2:
		_play_frame()
	assert_eq(friend.loans.squeezed, Vector2.ONE, "a friend is themselves: %s" % what)
	assert_true(_play_to_stage(HeroStrike.Stage.REST), "and it is soon over: %s" % what)
	assert_eq(friend.loans.squeezed, Vector2.ONE, "a friend stays themselves: %s" % what)


## What is out for a friend as the last enemy falls was for nobody that fell: it turns round all the
## same, where it is.
func _assert_turns_round_as_the_fight_ends() -> void:
	_stand_off(&"shepherd", 3.0)
	_hurt_a_friend(4.5)
	_play_to(SimEvent.Kind.PROJECTILE_LAUNCHED)
	_end_the_fight()
	while _battle != null:
		_play_frame()
	var strike: HeroStrike = _own_strike()
	var turned_at: float = strike.at.x * strike.way
	assert_gt(strike.foot.x * strike.way, turned_at + 24.0, "(it is far from its friend)")
	while strike.stage != HeroStrike.Stage.REST:
		var most: float = maxf(turned_at, _home_now().x * strike.way) + 5.0
		assert_lt(strike.at.x * strike.way, most, "the fight is over: it comes no nearer to them")
		_play_frame()
	assert_true(_is_whole(), "the fight is over: it is home")


## The Reaper that slides home from one that fell close by is taken by the mist of its next strike
## where it is by then.
func _assert_the_mist_finds_it() -> void:
	_stand_off(&"reaper", 1.4)
	_user.attack_interval = 13.0
	_play_to(SimEvent.Kind.PROJECTILE_LAUNCHED)
	_fell_the_target()
	_play_to(SimEvent.Kind.ATTACK_STARTED)
	assert_true(_own_strike().late.is_finite(), "(the Reaper is not home yet)")
	assert_lt(_mist_rises_off(), 2.1, "the Reaper, sliding home: the mist takes it where it is")


## A strike that kills comes home all the same: its target fell to it.
func _assert_comes_home_from_a_kill(class_id: StringName) -> void:
	_stand_off(class_id, 3.0)
	_play_to(SimEvent.Kind.PROJECTILE_LAUNCHED)
	_aim.health = 1
	_play_to(SimEvent.Kind.HIT)
	assert_true(_world.character(_aim.id).is_dead(), "(%s kills)" % class_id)
	assert_eq(_own_strike().stage, HeroStrike.Stage.BACK, "%s: it comes home" % class_id)
	_play_to(SimEvent.Kind.ATTACK_STARTED)
	assert_eq(_own_strike().target, _other.id, "%s: and goes out again" % class_id)


## A strike still on its way home as another hero stands in its hero's place, under the same id, has
## nothing to do with that one.
func _assert_goes_with_its_hero(class_id: StringName) -> void:
	_stand_off(class_id, 3.0)
	_play_to_stage(HeroStrike.Stage.BACK)
	var strike: HeroStrike = _own_strike()
	_end_the_fight()
	_world.cast.remove(stand_in(_sim.party, IN_PLACE_OF[Content.hero_class(class_id).role]).id)
	_play_frame()
	assert_eq(strike.stage, HeroStrike.Stage.REST, "%s: gone with its hero" % class_id)


## A hero that walks on faces the next one it is after, here one behind it, though what it struck
## with is not home yet.
func _assert_turns_to_the_next(class_id: StringName) -> void:
	_stand_off(class_id, 4.0)
	_play_to_stage(HeroStrike.Stage.OUT)
	assert_eq(_striker().seat.facing, _side, "(%s faces the one it strikes)" % class_id)
	_other.x = _user.x - 6.5 * _side
	_world.character(_other.id).position.x = _other.x * TILE
	_user.move_speed = 2.5
	_fell_the_target()
	while _user.state != Combatant.State.MOVING:
		_play_frame()
	assert_ne(_own_strike().stage, HeroStrike.Stage.REST, "(%s: not home yet)" % class_id)
	assert_eq(_striker().seat.facing, -_side, "%s turns to the next" % class_id)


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
		assert_eq(_own_strike().stage, HeroStrike.Stage.REST, "%s: not shown" % told)
		assert_true(_striker().is_attacking(), "%s: it swings" % told)
		_play_to(SimEvent.Kind.PROJECTILE_LAUNCHED)
		assert_eq(_own_strike().stage, HeroStrike.Stage.REST, "%s: not shown at all" % told)
		assert_eq(_world.bolts.flying.size(), 1, "%s: a streak" % told)
		_play_to(SimEvent.Kind.HIT)
		drawer.asks = Callable()
		_play_to(SimEvent.Kind.ATTACK_STARTED)
		assert_eq(_own_strike().stage, HeroStrike.Stage.WINDING, "%s: its own again" % told)
		drawer.asks = takes[what]
		_play_frame()
		_play_frame(false)
		drawer.asks = Callable()
		_play_frame(false)
		assert_eq(_own_strike().stage, HeroStrike.Stage.REST, "%s: it gives way" % told)
		assert_true(_is_whole(), "%s: and leaves nothing" % told)


# --- R4, R5 --------------------------------------------------------------------


func test_r4_each_as_the_page_shows_it() -> void:
	_open_fight(false)
	for side: int in [1, -1]:
		_side = side
		var to: String = "to the right" if side > 0 else "to the left"
		_see_them_strike(to)
		_see_the_bonk(to)
		await _see_them_painted(to)
	assert_push_error_count(0)


## Each strike by the clock, frame by frame, from near and far, at one that stands, floats or
## towers.
func _see_them_strike(to: String) -> void:
	var looks: Dictionary[StringName, Callable] = {
		&"shellback": _see_the_shell,
		&"charmer": _see_the_snake,
		&"reaper": _see_the_mist,
		&"enforcer": _see_the_puck,
		&"lamplighter": _see_the_flame,
		&"clockmaker": _see_the_watch,
		&"druid": _see_the_log,
		&"shepherd": _see_the_lamb,
	}
	# The pixel of its figure that each strikes from.
	var grips: Dictionary[StringName, Array] = {
		&"shellback": [&"arm", ShellbackStrike.ON_ARM + Vector2(6, 0)],
		&"charmer": [&"head", CharmerCompanion.OVER[-1]],
		&"reaper": [&"arm", Vector2(18, 17)],
		&"enforcer": [&"weapon", Vector2(26, 30)],
		&"lamplighter": [&"weapon", LamplighterCompanion.WICK],
		&"clockmaker": [&"weapon", Vector2(21, 19)],
		&"druid": [&"arm", Vector2(18, 16)],
		&"shepherd": [&"arm", Vector2(18, 16)],
	}
	for class_id: StringName in EIGHT:
		var key: StringName = grips[class_id][0]
		var pixel: Vector2 = grips[class_id][1]
		for place: Array in WATCHED_AT:
			var tiles: float = place[0]
			var reach: float = place[1]
			var monster: StringName = place[2]
			var lower: float = place[3]
			_stand_off(class_id, tiles, reach, monster, lower)
			var what: String = "%s, %.1f tiles %s, a %s" % [class_id, tiles, to, monster]
			var frames: Array[StrikeFrame] = _frames_of_a_strike(key, pixel)
			assert_gt(frames.size(), 12, "%s: a strike" % what)
			looks[class_id].call(frames, what)
			_nothing_wrong(what)


## The Shellback's: the shell leaves its arm (its pose bare from then on), goes out, and is reeled
## in with slime dripping, until it is on the arm again, caught with a small step back.
func _see_the_shell(frames: Array[StrikeFrame], what: String) -> void:
	var gives: float = 0.0
	for frame: StrikeFrame in frames:
		gives = minf(gives, frame.aside.x * _side)
		var gone: bool = frame.stage == HeroStrike.Stage.OUT
		gone = gone or (frame.stage == HeroStrike.Stage.BACK and frame.share < 0.6)
		if gone and frame.pose != &"bare":
			_wrong.append("a shell on its arm too")
		if frame.stage == HeroStrike.Stage.WINDING and frame.pose != &"":
			_wrong.append("no shell on its arm yet")
		if frame.taken or not frame.seen:
			_wrong.append("its figure is not its own")
	var out: Array[StrikeFrame] = _at_stage(frames, HeroStrike.Stage.OUT)
	_assert_goes_on(out, what)
	assert_lt(out[0].at.distance_to(out[0].grip), 5.0, "%s: off its arm" % what)
	assert_eq(frames[-1].pose, &"", "%s: and on it again" % what)
	assert_between(gives, -2.0, -1.0, "%s: it gives to it" % what)
	var most: int = 0
	for frame: StrikeFrame in _at_stage(frames, HeroStrike.Stage.BACK):
		if frame.pose == &"bare":  # not yet caught, which sheds some of its own
			most = maxi(most, frame.sparks)
	assert_gt(most, 3, "%s: slime drips from the string" % what)


## The Charmer's: the snake's head draws back over the hood like a spring, is out within two ticks
## and back where it was, the figure its own and the tail in its place all the while.
func _see_the_snake(frames: Array[StrikeFrame], what: String) -> void:
	var before: Array[StrikeFrame] = frames.filter(
		func(frame: StrikeFrame) -> bool: return frame.stage < HeroStrike.Stage.BACK
	)
	var wound: float = INF
	for frame: StrikeFrame in before:
		wound = minf(wound, frame.ahead())
	for frame: StrikeFrame in frames:
		if frame.pose != &"" or not frame.seen or frame.taken:
			_wrong.append("its figure is not its own, or its tail gone")
	assert_lt(wound, frames[0].ahead() - 5.0, "%s: it draws back" % what)
	var early: StrikeFrame = before[-3 * _tick_frames / 2 - 1]
	assert_lt(early.ahead(), frames[0].ahead(), "%s: and shoots out all at once" % what)
	var off: float = frames[-1].at.distance_to(frames[0].at)
	assert_lt(off, 6.0, "%s: back where it was" % what)


## The Reaper's: the mist takes it, only its eyes left for a moment, lets it out beside the one it
## strikes, on their floor or as high as they float, and has let go of it as the next one begins.
func _see_the_mist(frames: Array[StrikeFrame], what: String) -> void:
	var gone: Array[StrikeFrame] = frames.filter(
		func(frame: StrikeFrame) -> bool: return not frame.seen and frame.stage < 3
	)
	assert_between(gone.size(), 3, 16, "%s: gone for a moment" % what)
	assert_true(frames[0].seen, "%s: there as it winds up" % what)
	assert_eq(frames[0].aside, Vector2.ZERO, "%s: at home" % what)
	var struck: StrikeFrame = _at_stage(frames, HeroStrike.Stage.BACK)[0]
	assert_true(struck.seen, "%s: there again as it strikes" % what)
	var place: Vector2 = struck.from + struck.aside
	var hover: float = roundf(SpriteBounds.hover(_world.character(_aim.id)))
	assert_almost_eq((struck.foot.x - place.x) * _side, 31.0, 1.0, "%s: beside them" % what)
	assert_almost_eq(place.y, struck.foot.y - hover, 1.0, "%s: on their level" % what)
	var last: StrikeFrame = frames[-1]
	assert_true(last.seen and last.aside.length() < 3.0, "%s: home again" % what)
	if struck.aside.length() >= 16.0:
		var home: Array[StrikeFrame] = _at_stage(frames, HeroStrike.Stage.BACK).filter(
			func(frame: StrikeFrame) -> bool: return not frame.seen
		)
		assert_gt(home.size(), 3, "%s: it fades home" % what)
	_user.attack_interval = 13.0  # so that it is home on the very tick the next one begins
	for i: int in 2:
		_play_to(SimEvent.Kind.ATTACK_STARTED)
	var bank := _own_strike().get_node("Mist") as Node2D
	assert_true(_is_whole() and not bank.visible, "%s: itself as the next begins" % what)
	assert_lt(_mist_rises_off(), 2.1, "%s: whose mist takes it where it stands" % what)


## The Enforcer's: the puck, off its stick, runs along the floor and up only as it gets there, and
## finds its own way back along the floor and under the stick.
func _see_the_puck(frames: Array[StrikeFrame], what: String) -> void:
	for frame: StrikeFrame in frames:
		var over: float = frame.from.y - 2.0 - frame.at.y
		var runs: bool = frame.stage == HeroStrike.Stage.OUT and frame.share < 0.5
		runs = runs or (frame.stage == HeroStrike.Stage.BACK and frame.share > 0.5)
		if not frame.taken:
			_wrong.append("a puck under its stick too")
		if frame.pose != &"" or not frame.seen:
			_wrong.append("its figure is not its own")
		if runs and absf(over) > 1.0:
			_wrong.append("%.1f over the floor, %.2f into %d" % [over, frame.share, frame.stage])
	var out: Array[StrikeFrame] = _at_stage(frames, HeroStrike.Stage.OUT)
	_assert_goes_on(out, what)
	assert_lt(out[0].at.distance_to(out[0].grip), 4.0, "%s: off the stick" % what)
	assert_between(frames[0].ahead(), 6.0, 19.0, "%s: from under the stick" % what)
	assert_between(frames[-1].ahead(), 6.0, 19.0, "%s: and back there" % what)


## What it throws is further from its hero in each of [param frames] than in the one before, but for
## what the hand that holds it sways.
func _assert_goes_on(frames: Array[StrikeFrame], what: String) -> void:
	for i: int in range(1, frames.size()):
		if frames[i].ahead() < frames[i - 1].ahead() - 0.5:
			_wrong.append("back by %.1f" % (frames[i - 1].ahead() - frames[i].ahead()))
	assert_gt(frames[-1].ahead(), frames[0].ahead(), "%s: out it goes" % what)


## The Lamplighter's: a flame hops out of the lantern in an arc, leaving sparks, and the figure and
## the moths stay as they are.
func _see_the_flame(frames: Array[StrikeFrame], what: String) -> void:
	for frame: StrikeFrame in frames:
		if frame.pose != &"" or not frame.seen or frame.taken:
			_wrong.append("its figure is not its own")
		if frame.stage == HeroStrike.Stage.WINDING and frame.at.distance_to(frame.grip) > 2.0:
			_wrong.append("the flame at %s, the lantern at %s" % [frame.at, frame.grip])
	var out: Array[StrikeFrame] = _at_stage(frames, HeroStrike.Stage.OUT)
	var over: float = 0.0
	for frame: StrikeFrame in out:
		var straight: Vector2 = out[0].at.lerp(frame.mark, frame.share)
		over = maxf(over, straight.y - frame.at.y)
	assert_gt(over, 7.0, "%s: in an arc" % what)
	assert_gt(out[-1].sparks, 1, "%s: leaving sparks" % what)


## The Clockmaker's: the hand is empty (its pose bare), the watch goes round it once on the chain,
## further and further out, lashes out and is back where the hand holds it.
func _see_the_watch(frames: Array[StrikeFrame], what: String) -> void:
	for frame: StrikeFrame in frames:
		if frame.pose != &"bare":
			_wrong.append("a watch in its hand too")
	var winding: Array[StrikeFrame] = _at_stage(frames, HeroStrike.Stage.WINDING)
	var turned: float = 0.0
	for i: int in range(1, winding.size()):
		var was: float = (winding[i - 1].at - winding[i - 1].grip).angle()
		turned += wrapf((winding[i].at - winding[i].grip).angle() - was, -PI, PI) * _side
	assert_between(turned, TAU * 0.7, TAU * 1.1, "%s: once round, forwards" % what)
	var near: float = winding[0].at.distance_to(winding[0].grip)
	var far: float = winding[-1].at.distance_to(winding[-1].grip)
	assert_gt(far, near + 2.0, "%s: further and further out" % what)
	assert_lt(frames[-1].at.distance_to(frames[-1].grip), 9.0, "%s: back in the hand" % what)


## The Druid's: the log goes from behind it over its head and comes down before it, the figure its
## own all the while.
func _see_the_log(frames: Array[StrikeFrame], what: String) -> void:
	var out: Array[StrikeFrame] = _at_stage(frames, HeroStrike.Stage.OUT)
	var top: float = 0.0
	for frame: StrikeFrame in out:
		top = maxf(top, frame.grip.y - frame.at.y)
		if frame.pose != &"" or not frame.seen:
			_wrong.append("its figure is not its own")
	assert_lt(out[0].ahead(), -8.0, "%s: from behind it" % what)
	assert_gt(top, 20.0, "%s: over its head" % what)
	var down: StrikeFrame = _at_stage(frames, HeroStrike.Stage.BACK)[0]
	assert_gt(down.ahead(), 18.0, "%s: down before it" % what)


## The Shepherd's: the lamb, gone from its place, runs past its hero along the floor and up only as
## it gets there, kicking up dust, and trots back to its place behind, where it may be due a hop.
func _see_the_lamb(frames: Array[StrikeFrame], what: String) -> void:
	for frame: StrikeFrame in frames:
		var over: float = frame.from.y - 4.5 - frame.at.y
		var runs: bool = frame.stage == HeroStrike.Stage.OUT and frame.share < 0.6
		var trots: bool = frame.stage == HeroStrike.Stage.BACK and frame.share > 0.6
		if not frame.taken:
			_wrong.append("a lamb in its place too")
		if frame.pose != &"" or not frame.seen:
			_wrong.append("its figure is not its own")
		if (runs and over > 5.5) or (trots and over > 7.5) or ((runs or trots) and over < -0.5):
			_wrong.append("%.1f over the floor, %.2f into %d" % [over, frame.share, frame.stage])
	var out: Array[StrikeFrame] = _at_stage(frames, HeroStrike.Stage.OUT)
	_assert_goes_on(out, what)
	assert_lt(frames[0].ahead(), -5.0, "%s: from behind its hero" % what)
	assert_lt(frames[-1].ahead(), -5.0, "%s: and back there" % what)
	assert_gt(out[-1].sparks, 2, "%s: kicking up dust" % what)


## The Druid turns to a hurt friend behind it and bonks them on the head, over whoever stands
## between: they are squashed for a moment, and leaves fly.
func _see_the_bonk(to: String) -> void:
	for tiles: float in [1.2, 3.0]:
		_stand_off(&"druid", 3.0)
		_hurt_a_friend(tiles)
		_other.x = _aim.x - 2.5 * _side  # one of the friend's own: the Druid would step behind them
		var what: String = "the Druid, an enemy %s, a friend %.1f tiles behind it" % [to, tiles]
		var friend: CharacterSprite = _world.character(_aim.id)
		var strike: HeroStrike = _own_strike()
		_play_to(SimEvent.Kind.ATTACK_STARTED)
		assert_eq(strike.target, _aim.id, "%s: at its friend" % what)
		var healed: SimEvent = _play_to(SimEvent.Kind.HEALED, _note_a_turned_back)
		_nothing_wrong(what)
		assert_eq(strike.now, float(healed.tick), "%s: there on the heal's tick" % what)
		assert_almost_eq(strike.at.x, friend.position.x, 3.0, "%s: on them" % what)
		assert_almost_eq(strike.at.y, strike.head_of(_aim.id).y, 6.0, "%s: on the head" % what)
		assert_gt(strike.sparks(), 6, "%s: leaves fly" % what)
		_aim.health = _aim.max_health  # nobody is hurt: it aims at an enemy from here on
		var lowest: float = 1.0
		var widest: float = 1.0
		while strike.stage == HeroStrike.Stage.BACK:
			lowest = minf(lowest, friend.loans.squeezed.y)
			widest = maxf(widest, friend.loans.squeezed.x)
			_note_a_turned_back()
			_play_frame()
		_nothing_wrong(what)
		assert_lt(lowest, 0.9, "%s: squashed" % what)
		assert_gt(widest, 1.1, "%s: and wider for it" % what)
		assert_eq(friend.loans.squeezed, Vector2.ONE, "%s: themselves again" % what)


## The hero faces the one it strikes, whatever the fight has it aim at next.
func _note_a_turned_back() -> void:
	var mirror := _striker().get_node("Mirror") as Node2D
	if mirror.scale.x != _own_strike().way or _own_strike().way != -_side:
		_wrong.append("it faces %d, and strikes to %d" % [mirror.scale.x, _own_strike().way])


## What each paints at the moment that is its own, in its hero's colours, and what it shows on a
## canvas beside its own.
func _see_them_painted(to: String) -> void:
	var paints: Dictionary[StringName, Callable] = {
		&"shellback": _see_the_sling,
		&"charmer": _see_the_bite,
		&"reaper": _see_the_chop,
		&"enforcer": _see_the_puck_run,
		&"lamplighter": _see_the_flame_fly,
		&"clockmaker": _see_the_lash,
		&"druid": _see_the_arc,
		&"shepherd": _see_the_lamb_turn,
	}
	for class_id: StringName in EIGHT:
		_stand_off(class_id, 5.0)
		await paints[class_id].call("%s, painted %s" % [class_id, to])


## The Shellback's: a string from its arm to the shell, which spins, and ends where it touches.
func _see_the_sling(what: String) -> void:
	var sling: Dictionary[Vector2i, Color] = await _picture(_half_way)
	var strike := _own_strike() as ShellbackStrike
	var fist: Vector2 = strike.on_figure(&"arm", ShellbackStrike.HAND)
	assert_true(_joins(sling, fist, strike.at), "%s: a string from its arm to the shell" % what)
	assert_between(_reaches_past(sling), -2.0, 2.0, "%s: the shell's rim where it touches" % what)
	var turned: float = strike.shell.turn
	_play_frame()
	assert_ne(strike.shell.turn, turned, "%s: spinning" % what)


## The Charmer's: the snake bites with its jaws open, its body in one piece from the hood to there,
## and has no other head meanwhile.
func _see_the_bite(what: String) -> void:
	var strike := _own_strike() as CharmerStrike
	var gapes: Array[bool] = [false]
	_play_to(SimEvent.Kind.HIT, func() -> void: gapes[0] = strike.bites)
	assert_true(gapes[0] and strike.bites, "%s: jaws open as it comes, and as it bites" % what)
	assert_true((_striker().companion as CharmerCompanion).headless, "%s: one head" % what)
	var body: Dictionary[Vector2i, Color] = {}
	for pixel: Vector2 in strike.body.pixels():
		body[Vector2i(pixel)] = Color.WHITE
	var hood: Vector2 = strike.on_figure(&"head", CharmerCompanion.OVER[-1])
	assert_true(_joins(body, hood, strike.at), "%s: in one piece" % what)
	await _frames()
	var seen: Rect2 = _drawn_on(strike.snake)
	assert_true(seen.has_point(hood) and seen.has_point(strike.at), "%s: seen so" % what)


## The Reaper's: the mist that rolls to the one it strikes, only its eyes in it, the arc its scythe
## cuts from over its head down on them, and the mist that rolls home.
func _see_the_chop(what: String) -> void:
	var strike: HeroStrike = _own_strike()
	var worn: DeepglowTone = strike.tone()
	var eyes: Dictionary[Vector2i, Color] = await _picture(
		func(frame: StrikeFrame) -> bool: return not frame.seen
	)
	assert_eq(eyes.values(), [worn.hot, worn.hot], "%s: only its eyes, bright as ever" % what)
	var bank := strike.get_node("Mist") as Node2D
	assert_eq(_drawn_on(bank).size, ReaperCompanion.BANK.size, "%s: and mist" % what)
	var chop: Dictionary[Vector2i, Color] = await _picture(
		func(frame: StrikeFrame) -> bool: return frame.stage == HeroStrike.Stage.BACK
	)
	# The arc ends 100 degrees round from straight up, 25 pixels off its shoulder.
	var shoulder: Vector2 = strike.at - Vector2(24.6 * _side, 4.3)
	var top: float = 0.0
	for pixel: Vector2i in chop:
		top = maxf(top, shoulder.y - pixel.y)
		var off: float = shoulder.distance_to(pixel)
		if off < 21.0 or off > 26.0 or not chop[pixel] in [worn.hot, worn.colour]:
			_wrong.append("%s, %.1f from its shoulder, in %s" % [pixel, off, chop[pixel]])
	_nothing_wrong(what)
	assert_gt(chop.size(), 80, "%s: an arc" % what)
	assert_gt(top, 22.0, "%s: over its head" % what)
	assert_between(_reaches_past(chop), -1.0, 2.0, "%s: and down on them" % what)
	_stand_off(&"reaper", 5.0)
	_play_to(SimEvent.Kind.ATTACK_STARTED)
	_assert_rolls(bank, HeroStrike.Stage.OUT, 0.0, 49.0, what)
	_assert_rolls(bank, HeroStrike.Stage.BACK, 49.0, 0.0, what)


## Plays this strike of the Reaper's to the end of [param stage]: the mist of [param bank] rolls
## meanwhile from [param start] pixels before its hero's place to [param end], never the other way.
func _assert_rolls(
	bank: Node2D, stage: HeroStrike.Stage, start: float, end: float, what: String
) -> void:
	var places: Array[float] = _places_of(bank, stage)
	var told: String = "%s: mist rolls from %.0f to %.0f" % [what, start, end]
	assert_gt(places.size(), 15, told)
	var rolled: Array[float] = places.duplicate()
	rolled.sort()
	if start > end:
		rolled.reverse()
	assert_eq(places, rolled, told)
	if not places.is_empty():
		assert_almost_eq(places[0], start, 3.0, told)
		assert_almost_eq(places[-1], end, 3.0, told)


## The Enforcer's: the puck, three pixels by two and lit on top, its track behind it, a pixel lit
## and one not; and ice on the floor's top row, from its hero to the one it strikes.
func _see_the_puck_run(what: String) -> void:
	var picture: Dictionary[Vector2i, Color] = await _picture(_half_way)
	var strike := _own_strike() as EnforcerStrike
	var middle := Vector2i(strike.at.round())
	var row: String = ""
	for behind: int in range(-3, 14):
		row += "#" if picture.has(middle - Vector2i(behind * _side, 0)) else "."
	assert_eq(row, "..####.#.#.#.#.#.", "%s: the puck, and its track behind it" % what)
	var top: Color = picture.get(middle, Color.TRANSPARENT)
	assert_eq(top, strike.tone().hot, "%s: lit on top" % what)
	assert_true(picture.has(middle + Vector2i.DOWN), "%s: two pixels high" % what)
	for flung: Vector2 in strike._spark_velocity:
		assert_gt(flung.x * _side, 0.0, "%s: chips fly along with it" % what)
	var rink: Dictionary[float, bool] = {}
	for pixel: Vector2 in strike.ice.pixels():
		assert_eq(pixel.y, strike.from.y, "%s: ice, on the floor's top row" % what)
		rink[pixel.x] = true
	assert_gt(rink.size(), 60, "%s: a sheet of it" % what)
	var seen: Rect2 = _drawn_on(strike.get_node("Ice") as Node2D)
	for spot: Vector2 in [strike.from + Vector2(12.0 * _side, 0.0), strike.foot]:
		assert_true(seen.has_point(spot), "%s: from it to the one it strikes" % what)


## The Lamplighter's: a little flame, with a tail and sparks behind it.
func _see_the_flame_fly(what: String) -> void:
	var flame: Dictionary[Vector2i, Color] = await _picture(_half_way)
	var near: int = 0
	for pixel: Vector2i in flame:
		near += 1 if Vector2(pixel).distance_to(_own_strike().at) < 3.6 else 0
	assert_between(near, 9, 14, "%s: a little flame" % what)
	assert_between(flame.size() - near, 3, 30, "%s: with a tail, and sparks" % what)
	assert_lt(_reaches_past(flame), 4.0, "%s: behind it" % what)


## The Clockmaker's: a chain from the hand to the watch, whose own hands are lit.
func _see_the_lash(what: String) -> void:
	var lash: Dictionary[Vector2i, Color] = await _picture(_half_way)
	var strike: HeroStrike = _own_strike()
	var hand: Vector2 = strike.on_figure(&"weapon", Vector2(21, 19))
	assert_true(_joins(lash, hand, strike.at), "%s: a chain from hand to watch" % what)
	var middle := Vector2i(strike.at.round())
	var disc: int = 0
	for pixel: Vector2i in lash:
		disc += 1 if Vector2(pixel - middle).length() < 3.5 else 0
	assert_gt(disc, 34, "%s: a watch" % what)
	for lit: Vector2i in [Vector2i.ZERO, Vector2i.UP, Vector2i(_side, 0)]:
		var shown: Color = lash.get(middle + lit, Color.TRANSPARENT)
		assert_eq(shown, strike.tone().hot, "%s: its hands" % what)


## The Druid's: a green arc, as far as the log has come.
func _see_the_arc(what: String) -> void:
	_stand_off(&"druid", 1.8, 1.8)
	var arc: Dictionary[Vector2i, Color] = await _picture(_half_way)
	assert_gt(arc.size(), 50, "%s: an arc" % what)
	var worn: DeepglowTone = _own_strike().tone()
	for pixel: Vector2i in arc:
		assert_true(arc[pixel] in [worn.colour, worn.hot], "%s: green" % what)
	assert_between(_reaches_past(arc), -1.0, 2.0, "%s: down before it" % what)


## The Shepherd's: the lamb goes with its head down, and turns round to come home.
func _see_the_lamb_turn(what: String) -> void:
	var strike := _own_strike() as ShepherdStrike
	_play_to_stage(HeroStrike.Stage.OUT)
	await _see_the_whole_lamb("%s, going" % what)
	assert_eq(strike.lamb.scale.x, float(_side), "%s: at the one it strikes" % what)
	assert_gt(strike.nods, 0, "%s: its head down" % what)
	assert_gt(strike.sparks(), 3, "%s: dust" % what)
	for flung: Vector2 in strike._spark_velocity:
		assert_lt(flung.x * _side, 0.0, "%s: which flies from under its feet" % what)
	_play_to_stage(HeroStrike.Stage.BACK)
	while strike.gone_by(strike.lands, strike.home) < 0.5:
		_play_frame()
	await _see_the_whole_lamb("%s, coming" % what)
	assert_eq(strike.lamb.scale.x, float(-_side), "%s: and home again" % what)
	assert_eq(strike.nods, 0, "%s: its head up" % what)


## The lamb is seen where the strike has it: nine pixels long on its legs, its nose foremost.
func _see_the_whole_lamb(what: String) -> void:
	await _frames()
	var strike := _own_strike() as ShepherdStrike
	var seen: Rect2 = _drawn_on(strike.lamb)
	assert_eq(seen.size, Vector2(9, 7), "%s: a whole lamb" % what)
	var front: float = seen.end.x if strike.lamb.scale.x > 0.0 else seen.position.x
	assert_almost_eq(front, strike.at.x, 1.5, "%s: nose foremost" % what)


# --- R6 ------------------------------------------------------------------------


func test_r6_nothing_is_made_in_a_fight() -> void:
	_open_fight(false)
	for class_id: StringName in EIGHT:
		var canvas: String = CANVASES.get(class_id, "")
		var strike: HeroStrike = CountedStrike.of(class_id, canvas)
		_world.bolts.put(strike)
		var arcs: int = strike._crescents.size()
		for side: int in [1, -1]:
			_side = side
			_stand_off(class_id, 4.0, 5.0, STRUCK_AT[EIGHT.find(class_id)])
			if class_id == &"charmer":
				_assert_painted("as it is met")
				_striker().look.colourway = COLOURWAY
				_assert_painted("in other colours")
			await _play_drawn(HeroStrike.Stage.BACK)
			await _play_drawn(HeroStrike.Stage.OUT)
			_fell_the_target()
			await _play_drawn(HeroStrike.Stage.WINDING)
			_stun()
			await _play_drawn(HeroStrike.Stage.REST)
		var drawings: int = strike.get(&"drawings")
		var made: int = strike.get(&"made")
		assert_gt(drawings, 30, "(%s is drawn)" % class_id)
		assert_eq(made, 0, "%s: nothing made, from its first on" % class_id)
		assert_eq(strike._crescents.size(), arcs, "%s: no arc worked out in a fight" % class_id)
	assert_push_error_count(0)


## The body the Charmer's snake is to stretch has its colours before it strikes: the ones its neck
## has, pixel for pixel, and on from there.
func _assert_painted(what: String) -> void:
	var snake := _striker().companion as CharmerCompanion
	for step: int in PixelTube.EVERY:
		for side: int in PixelTube.SIDES.size():
			var short: PackedColorArray = snake.neck._colours[step][side]
			var long: PackedColorArray = []
			if not snake.stretched._colours.is_empty():
				long = snake.stretched._colours[step][side]
			if long.size() != CharmerCompanion.STRETCHED or long.slice(0, short.size()) != short:
				_wrong.append("step %d, side %d: %d colours" % [step, side, long.size()])
	_nothing_wrong("the Charmer: its body painted %s" % what)

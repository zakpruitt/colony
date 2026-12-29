extends ReaperFixture
## Acceptance tests for R4 and R9 of specs/408-the-reaper/spec.md: whatever cuts a move of the
## Reaper's short, its figure and all its parts are there again at once (R4), and what the move has
## up as the fight is over closes as it always does (R9). The rest of the spec is
## test_408_the_reaper.

## The moments at which each move is cut short, in ticks after the use, -1 for the wind-up; and one
## at which it meets a step and a strike of its own.
const MOMENTS: Dictionary[StringName, Array] = {
	&"out_of_the_mist": [-1, 3, 10, 25],
	&"sow_and_reap": [-1, 3, 19, 35],
	&"last_straw": [-1, 1, 6, 9],
	&"harvest_moon": [-1, 2, 10, 20],
}
const GOES_ON: Dictionary[StringName, int] = {
	&"out_of_the_mist": 3,
	&"sow_and_reap": 17,
	&"last_straw": 5,
	&"harvest_moon": 9,
}
## The ticks after the use of each move at which a blow of it comes later, bare.
const LANDS: Dictionary[StringName, Array] = {
	&"out_of_the_mist": [5, 10, 15],
	&"sow_and_reap": [20],
	&"last_straw": [8],
	&"harvest_moon": [12],
}
## The ticks after a use in which it is watched for what its wind-up may have left.
const AFTER_A_USE: int = 3
## The most the moon goes to the side in one frame, and how near it is to its place a tick before it
## has to be there, in pixels.
const NEVER_JUMPS: float = 5.0
const NEARLY_THERE: float = 9.0

# --- R4 ------------------------------------------------------------------------


## Cut short in any way, at any moment of a move, it has all its parts again at once, and once the
## party walks on nothing of the move is left. A step and a strike of its own in the middle of one
## cut nothing short.
func test_r4_it_lets_go() -> void:
	for ability: StringName in MOMENTS:
		_fight(_five_of_each())
		_check_a_step_in_its_middle(ability)
		_check_it_lets_go(ability, MOMENTS[ability], CORN if ability == MIST else MIST)
		assert_eq((await _snap()).size(), 0, "%s: walking on, with nothing left" % ability)
	await _check_what_it_sent_out_lands()
	_begins(MOON)
	_play_to(_sim.tick + 3)
	_stunned()
	_play_to(_sim.tick + 4)
	assert_eq((await _snap()).size(), 0, "a moon that is broken off goes down")
	_let_it_be()
	_play_a_move(STRAW, 2)
	_fell_all()
	_play_to(_sim.tick + 5)
	assert_eq((await _snap()).size(), 0, "a full blade goes out as the fight is won")
	_check_a_mist_told_late()


## A slow frame tells of the use and of the fight won right after it at once: the mist lies where
## the wind-up had it, though nobody is left there, and has no walls about it in a tunnel.
func _check_a_mist_told_late() -> void:
	_fight(_five_of_each())
	_play_a_move(MIST, -1)
	var fog: ReaperFog = _fog()
	var row := Vector2(_feet_of(_user).x, _feet_of(_battle.monsters[2].id).x)
	_sim.step()
	_fell_all()
	_frame(1)
	assert_null(_battle, "(it is won in the same frame)")
	assert_true(fog.visible, "the mist thins away")
	for frames: int in 6:
		assert_between(fog.span.x, row.x - 24.0, row.y, "from the Reaper on")
		assert_between(fog.span.y, row.x, row.y + 40.0, "to the last of them")
		_play_frames()
	var in_a_tunnel: Callable = func() -> bool: return _sim.expedition.chamber() == null
	assert_true(step_until(_sim, in_a_tunnel, 400), "(the party walks on into a tunnel)")
	fog.lie(row.x, row.y, 9.0, 1.0)
	assert_true(fog.visible, "it is there while it is asked for")


## In the middle of its move the fight walks it a step and has it strike, once: the move has its
## figure still, and alone, and as it ends the figure is where the fight took it.
func _check_a_step_in_its_middle(ability: StringName) -> void:
	_play_a_move(ability, GOES_ON[ability])
	var had: bool = _is_out()
	_fighter().x += 0.5
	_fighter().ready_tick = _battle.tick
	_fighter().attack_interval = NEVER
	_play_to(_sim.tick + 1)
	assert_eq(_is_out(), had, "%s: a step and a strike leave it as it is" % ability)
	var own: HeroStrike = _world.bolts.strike_of(&"reaper")
	assert_eq(own.stage, HeroStrike.Stage.REST, "%s: that has it alone" % ability)
	var lands: int = _sim.tick + _fighter().strike_tick - _battle.tick
	_play_to(_sim.tick + 50)
	assert_eq(_named_at(lands).size(), 1, "%s: (it struck)" % ability)
	assert_eq(_feet_of(_user).x, roundf(_fighter().x * World.TILE), "%s: (it walked)" % ability)
	_check_it_is_whole("%s: it goes along" % ability)


## What is on its way as the Reaper falls is seen as it lands, the cuts of the mist in the mist that
## waits for them and thins away after the last.
func _check_what_it_sent_out_lands() -> void:
	_fight()
	var fog: ReaperFog = _fog()
	for ability: StringName in LANDS:
		_play_a_move(ability, 1)
		var used: int = _sim.tick - 1
		_fell(_user)
		for after: int in LANDS[ability]:
			_play_into(used + after)
			await _check_it_lands("%s: it has fallen, and the blow at %d" % [ability, after])
			assert_eq(fog.visible, ability == MIST, "%s, %d: mist lies there" % [ability, after])
		_play_to(_sim.tick + 5)
		assert_false(fog.visible, "%s: and no more" % ability)
		_let_it_be()


## When whoever a move was for falls to another in the middle of its wind-up, the Reaper begins it
## again on the next, with nothing told between. What it shows goes on from where it was: there is
## one of each thing and not two, the moon goes on rising and its figure is no less apart.
func test_r4_it_begins_again() -> void:
	for ability: StringName in _four:
		_check_it_begins_again(ability)
	await _check_the_moon_goes_on()
	_check_it_stays_apart()


## From there on [param ability] shows no more of anything, tick by tick, than if whoever it was for
## had fallen before it began.
func _check_it_begins_again(ability: StringName) -> void:
	var shown: Array[Array] = []
	var lost: int = -1
	for broken: bool in [true, false]:
		_fight(_five_of_each())
		_stand_apart(ability)
		if broken:
			var first: SimEvent = _cast(ability, SimEvent.Kind.ABILITY_STARTED)
			lost = first.target_id
			_play_to(first.tick + first.amount / 2)
		_fell_to_another(_battle.combatant(lost))
		shown.append(_acts_from(_cast(ability, SimEvent.Kind.ABILITY_STARTED)))
	for i: int in shown[1].size():
		var once: Dictionary[StringName, int] = shown[1][i]
		var again: Dictionary[StringName, int] = shown[0][i]
		for look: StringName in again:
			var what: String = "%s begun again, %d ticks on: as many %s" % [ability, i, look]
			assert_lte(again[look], once.get(look, 0) as int, what)


## Another kills [param lost], and the next enemy takes its place.
func _fell_to_another(lost: Combatant) -> void:
	_battle._die(lost)
	var next: Combatant = _battle.aim.nearest_enemy(_fighter())
	next.x = lost.x
	_world.character(next.id).position.x = next.x * World.TILE


## How many acts of each look there are at the end of each tick of the wind-up that [param began]
## tells of, and of a few after the use.
func _acts_from(began: SimEvent) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for i: int in began.amount + AFTER_A_USE:
		_play_to(began.tick + i)
		var looks: Dictionary[StringName, int] = {}
		for act: ClassDrawer.Act in _drawer().acts():
			looks[act.look] = looks.get(act.look, 0) + 1
		found.append(looks)
	return found


## The moon that is on its way goes on from as high as it is, and glides over to the new gap: there
## it is as it is used. It goes down when the Reaper begins something else on the next instead.
func _check_the_moon_goes_on() -> void:
	_fight(_five_of_each())
	_stand_apart(MOON)
	var first: SimEvent = _cast(MOON, SimEvent.Kind.ABILITY_STARTED)
	_play_to(first.tick + first.amount / 2)
	var moon: Dictionary[Vector2i, Color] = await _snap()
	var high: int = _highest(moon)
	var at: float = _middle_of(moon)
	var lost: Combatant = _battle.combatant(first.target_id)
	lost.x += 20.0  # it is not in the next one's way
	_battle._die(lost)
	var again: SimEvent = _cast(MOON, SimEvent.Kind.ABILITY_STARTED)
	assert_ne(again.target_id, first.target_id, "(on the next)")
	while _sim.tick < again.tick + again.amount - 1:
		moon = await _snap()
		assert_gte(_highest(moon), high, "it goes on rising")
		assert_almost_eq(_middle_of(moon), at, NEVER_JUMPS, "and glides")
		high = _highest(moon)
		at = _middle_of(moon)
		_play_frames()
	var tank: float = _feet_of(_battle.heroes[0].id).x
	var gap: float = (tank + _feet_of(again.target_id).x) / 2.0
	assert_almost_eq(at, gap, NEARLY_THERE, "to the gap that is there now")
	assert_gte(high, 50, "(it is up)")
	_let_it_be()
	_stand_apart(MOON)
	first = _cast(MOON, SimEvent.Kind.ABILITY_STARTED)
	_play_to(first.tick + first.amount / 2)
	assert_gt(await _moon_seen(), 100, "(a moon on its way)")
	_battle._die(_battle.combatant(first.target_id))
	_cast(STRAW, SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 4)
	assert_eq(await _moon_seen(), 0, "another move, and the moon goes down")


## Its figure, which has begun to come apart, is no nearer to whole as the mist begins again.
func _check_it_stays_apart() -> void:
	_fight()
	_stand_apart(MIST)
	var first: SimEvent = _cast(MIST, SimEvent.Kind.ABILITY_STARTED)
	_play_to(first.tick + 1)
	var apart: float = _mist_of_its_own().apart
	assert_gt(apart, 0.3, "(it has begun to)")
	_fell_to_another(_battle.combatant(first.target_id))
	var again: SimEvent = _cast(MIST, SimEvent.Kind.ABILITY_STARTED)
	while _sim.tick < again.tick + again.amount:
		var gone: float = _mist_of_its_own().apart if _is_out() else 1.0
		assert_gte(gone, apart, "it goes on from there")
		apart = gone
		_play_frames()


# --- R9 ------------------------------------------------------------------------


## However the fight is won in the middle of a move, by a blow of it or by another's, what is seen
## of it goes, and nothing stays.
func test_r9_a_win_in_its_middle() -> void:
	for ability: StringName in _four:
		await _check_a_win_in_its_middle(ability)


## A fight that is lost leaves the enemies standing: the corn on them falls all the same, and the
## crows are off.
func test_r9_the_corn_falls_in_a_lost_fight() -> void:
	_fight([&"crows"])
	_play_a_move(CORN, 8)
	_battle.echoes.clear()  # nothing more lands
	_hear_the_end()
	_play_into(_sim.tick + 2)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for i: int in 3:
		assert_ne(_crow_at(drawn, i), "in it", "no beak is in the corn on enemy %d" % (i + 1))
	_play_to(_sim.tick + 4)
	assert_lt((await _snap()).size(), drawn.size() / 2, "the corn is down")
	_play_to(_sim.tick + 4)
	assert_eq((await _snap()).size(), 0, "and all of it is gone")


## The moon and its wolf as the fight is won, which no blow has come of yet.
func test_r9_the_moon_takes_its_wolf_along() -> void:
	_fight(_five_of_each())
	await _check_the_moon_sets()
	_fight(_five_of_each())
	await _check_a_running_wolf_runs_on()
	_fight(_five_of_each())
	_play_a_move(MOON, 17)
	_fell_all()
	_play_frames()
	_no_sparks()
	_play_to(_sim.tick + 4)
	assert_eq(_drawer().sparks(), 0, "New Moon: no second edge comes off a moon that wanes")


## The wolf that sits in the moon sinks back into it; the light on the allies goes out as at its
## end, and that of the blade as after its swing.
func _check_the_moon_sets() -> void:
	_play_a_move(MOON, 8)
	var allies: Array[int] = _ally_ids()
	var sits: Rect2i = _where_the_wolf_sits()
	var wolf: int = _lit(await _snap(), sits, [_tone().colour])
	var blade: int = _bright(await _snap(), _box_of_the_weapon(_user, 10))
	assert_gt(mini(wolf, blade / 6), 15, "(a wolf sits in the moon, whose edge is the blade)")
	_fell_all()
	_play_frames()
	assert_null(_battle, "(it is won)")
	assert_gt(_lit(await _snap(), sits, [_tone().colour]), wolf / 2, "the wolf is there yet")
	assert_gt(_bright(await _snap(), _box_of_the_weapon(_user, 10)), blade / 2, "and the blade")
	assert_eq(await _lit_from_above(allies), allies, "and the light on each ally")
	_play_frames(8)
	assert_lt(_lit(await _snap(), sits, [_tone().colour]), wolf / 3, "it sinks back into the moon")
	_play_to(_sim.tick + 4)
	assert_eq((await _snap()).size(), 0, "and all of it goes")


## The wolf that is on its way to the strongest of them runs on past where that was, and is gone.
func _check_a_running_wolf_runs_on() -> void:
	_play_a_move(MOON, 14)
	var from: float = _feet_of(_battle.heroes[0].id).x + 12.0
	var runs := Rect2i(roundi(from), _floor_row() - 10, 200, 6)
	_fell_all()
	var ran: Array[float] = []
	for frame: int in 24:
		_play_frames()
		_no_sparks()
		var wolf: Dictionary[Vector2i, Color] = _only(await _snap(), runs, [_tone().dim])
		if wolf.size() > 30:
			ran.append(_middle_of(wolf))
	assert_between(ran.size(), 4, 16, "it blinks, and is gone")
	assert_gt(ran[-1] - ran[0], 20.0, "it runs on")

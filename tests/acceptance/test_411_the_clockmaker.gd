extends HeroCardsFixture
## Acceptance tests for specs/411-the-clockmaker/spec.md: what its cards say is so in a fight (R2),
## each move is drawn on its beat (R3) and lets go (R4), a small word (R8), that Turn It Back keeps
## to the enemy it turned back (R9), and that two of them wait for a blow (R10). R1 is
## test_380_every_class with the Clockmaker's table, R6 and R7 the tests over every hero, and R5 the
## tables of `dev.py parties` in the pull request.

const SEED: int = 407
const ONCE: StringName = &"once_more"
const TURN: StringName = &"turn_it_back"
const STOP: StringName = &"stop_the_clock"
const HIT := SimEvent.Kind.HIT
const HEALED := SimEvent.Kind.HEALED
const BEGAN := SimEvent.Kind.STATUS_BEGAN
## What its cards promise, second by second, is with its numbers.
const TABLE := preload("res://tests/support/classes/clockmaker.gd")
## Three moments of each move at which it is cut short, in ticks after its use: in its wind-up, in
## the middle of what it does, and as it is used.
const MOMENTS: Dictionary[StringName, Array] = {
	&"wind_up": [-1, 22, 0],
	&"once_more": [-1, 6, 0],
	&"turn_it_back": [-1, 2, 0],
	&"stop_the_clock": [-1, 12, 0],
}
## The act of each that goes on after its use.
const GOES_ON: Dictionary[StringName, StringName] = {
	&"wind_up": &"key",
	&"once_more": &"again",
	&"turn_it_back": &"turned",
	&"stop_the_clock": &"stopped",
}
## The furthest a small word stands from the place it is said at, in pixels, and the most it rises.
const NEAR: float = 30.0
const RISES: float = 14.0


func before_all() -> void:
	super()
	_of_class(&"clockmaker", SEED)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(TABLE.SEEN)
	_check_it_strikes_faster_and_faster()


## What the cards of Once More and Turn It Back stand on has happened, everybody is hurt, and the
## Rogue, who is to be stood up, has fallen; the heroes strike into the stopped clock, and enemy 1
## strikes while it is blinded.
func _make_ready(ability: StringName) -> void:
	var foes: Array[Combatant] = _battle.monsters
	var knight: Combatant = _battle.heroes[0]
	var rogue: Combatant = _battle.heroes[1]
	var cleric: Combatant = _battle.heroes[3]
	for hero: Combatant in _battle.heroes:
		hero.health = 600
	knight.health = 500
	match ability:
		&"once_more":
			_strike(rogue, foes[1], 100)
			_strike(rogue, foes[1], 40)
			_strike(knight, foes[0], 11)
			_strike(_fighter(), foes[0], 12)
			_strike(cleric, foes[2], 13)
		&"turn_it_back":
			cleric.health = 400
			_strike(foes[0], cleric, 30)
			_strike(foes[1], cleric, 20)
			rogue.health = 0
			rogue.state = Combatant.State.DEAD


## What the others do while the hero's ability [param ability] goes on, [param ticks] after it.
func _strike_into(ability: StringName, ticks: int) -> void:
	var foes: Array[Combatant] = _battle.monsters
	if ability == &"stop_the_clock" and ticks == 4:
		_strike(_battle.heroes[1], foes[0], 20)
	elif ability == &"stop_the_clock" and ticks == 9:
		_strike(_battle.heroes[0], foes[1], 40)
	elif foes[0].has_status(AbilityEffect.Status.BLINDED):
		if ticks == 16:
			foes[0].ready_tick = _battle.tick
			foes[0].windup_ticks = 3
		elif ticks == 20:
			_hold_still()


## The Rogue's strikes come closer together as the key turns, and closer still once it is
## overwound.
func _check_it_strikes_faster_and_faster() -> void:
	var gaps: Array[Array] = []
	for taken: StringName in [&"none", &"overwound"]:
		_fight([taken])
		_calm()
		var from: int = _cast(&"wind_up").tick
		_battle.heroes[1].ready_tick = _battle.tick
		_play_to(from + 60)
		var struck: Array[int] = []
		for event: SimEvent in _heard:
			if event.kind == HIT and event.source_id == _battle.heroes[1].id:
				struck.append(event.tick - from)
		var apart: Array[int] = []
		for i: int in range(1, struck.size()):
			apart.append(struck[i] - struck[i - 1])
		gaps.append(apart)
	gut.p("ticks between the Rogue's strikes: %s, overwound %s" % gaps)
	for apart: Array[int] in gaps:
		assert_gt(apart[0] + apart[1], apart[-1] + apart[-2], "it strikes faster and faster")
	assert_gt(gaps[1].size(), gaps[0].size(), "overwound, it strikes more often")


# --- R3 ------------------------------------------------------------------------


## Each move as its card is shown, bare and with its five augments.
func test_r3_each_move_is_seen_on_its_beat() -> void:
	for taken: int in 2:
		var augments: Array[StringName] = []
		if taken == 1:
			augments = _five_of_each()
		_fight(augments)
		await _check_once_more(taken == 1)
		await _check_wind_up(taken == 1)
		await _check_turn_it_back(taken == 1)
		await _check_stop_the_clock(taken == 1)


## A move whose use the game skipped, as after a hitch, lands where it would have.
func test_r3_what_lands_unannounced_is_in_its_place() -> void:
	for all: bool in [false, true]:
		var augments: Array[StringName] = []
		if all:
			augments = _five_of_each()
		_fight(augments)
		for ability: StringName in _four:
			await _check_what_lands_unannounced(ability)
	# With no key seen in an ally's back there are no doors over one: the bird strikes, no more.
	_stand_apart(&"wind_up")
	var used: int = _skip_its_use(&"wind_up")
	_play_into(_blows_to_come(&"wind_up", used)[-1])
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var on_it: int = _lit(drawn, _about(_battle.monsters[0].id))
	assert_gt(on_it, 0, "the bird strikes")
	assert_eq(drawn.size() - on_it, 0, "and has no doors to go back to")


## An ally whose sprite was made again in the fight strikes again as that one stands.
func test_r3_the_ghost_of_one_drawn_anew() -> void:
	_fight([])
	_calm()
	var ally: Combatant = _battle.heroes[1]
	for made: int in 2:
		if made == 1:
			_world.cast.remove(ally.id)
			_play_to(_sim.tick + 1)
		_strike(ally, _battle.monsters[0], 40)
		_play_to(_sim.tick + 2)
	_play_into(_cast(&"once_more").tick + 1)
	var called: Array[ClockmakerGhost] = _ghosts()
	assert_eq(called.size(), 1, "its ghost is called")
	for ghost: ClockmakerGhost in called:
		assert_gt(ghost.first.count, 0, "drawn back as it was")
		assert_gt(ghost.second.count, 0, "and struck out")


## A clock face opens round the ally as the watch winds up and clicks. Each blow that happens again
## is a ghost of whoever struck it, drawing back as the hand jumps, and striking on its tick.
func _check_once_more(all: bool) -> void:
	_stand_apart(ONCE)
	var ally: Combatant = _battle.heroes[1]
	# Beside the one it has struck: from further off its ghost's blow is a streak past another.
	ally.x = _battle.monsters[1].x - 1.0
	_world.character(ally.id).position.x = ally.x * World.TILE
	var nearest: CharacterSprite = _world.character(_battle.monsters[0].id)
	var looked: int = nearest.seat.facing
	_cast(ONCE, SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 1)
	var round_it := Vector2(_feet_of(ally.id).x, _floor_row() - 16)
	assert_between(_rim_seen(await _snap(), round_it, 21), 0.1, 0.9, "a face opens round the ally")
	var from: int = _cast(ONCE).tick
	assert_gt(_rim_seen(await _snap(), round_it, 21), 0.9, "and stands as it is used")
	assert_eq(_word_said(), "CLICK", "the watch clicks")
	var beats: Dictionary[int, Array] = {3: [ally.id], 8: [ally.id]}
	if all:
		beats = {3: [ally.id], 8: _ally_ids() + [ally.id], 13: [ally.id], 17: [ally.id]}
	var away: Array[int] = []
	for after: int in 25:
		_play_into(from + after)
		if nearest.seat.facing != looked:
			away.append(after)
		var new: Array[int] = []
		for ghost: ClockmakerGhost in _ghosts():
			if ghost.struck_at >= 0.0 and ghost.age - ghost.struck_at < 1.5 * _frame_of_game():
				new.append(ghost.of)
				assert_eq(ghost.whole, all, "%d: whole, or its lines alone" % after)
				assert_eq(ghost.bright, after == 17, "%d: the good one is bright" % after)
		new.sort()
		var due: Array = beats.get(after, [])
		due.sort()
		assert_eq(new, due as Array[int], "%d: whose ghosts strike" % after)
		if not due.is_empty():
			await _check_seen_at(_named_at(from + after), "once_more, %d" % after)
	var wrong: Array = [0, 1, 2, 3, 4, 7, 8, 9, 12, 13, 14, 16, 17, 18] if all else []
	assert_eq(away, wrong as Array[int], "the nearest enemy looks the wrong way at each blow")
	assert_lt(_rim_seen(await _snap(), round_it, 21), 0.1, "the face has gone")


## A key flies into the ally's back as the watch winds up, turns there to a tick, and falls out as
## the haste ends. Each cog, and the bird after them, is on its way to the nearest enemy before it
## lands on it.
func _check_wind_up(all: bool) -> void:
	_stand_apart(&"wind_up")
	var ally: int = _battle.heroes[1].id
	_cast(&"wind_up", SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 2)
	var back := Rect2i(Vector2i(_feet_of(ally)) + Vector2i(-21, -21), Vector2i(14, 12))
	var flying: int = _lit(await _snap(), back)
	var from: int = _cast(&"wind_up").tick
	assert_eq(_word_said(), "TICK", "it ticks as it turns")
	var stuck: int = _lit(await _snap(), back)
	assert_gt(stuck, flying + 8, "and stands in the ally's back")
	var turns: Array[Dictionary] = []
	for after: int in [1, 3, 5]:
		_play_into(from + after)
		turns.append(await _snap())
		assert_gt(_lit(turns[-1], back), 8, "%d: it is still there" % after)
	assert_ne(turns[0], turns[1], "it turns")
	assert_ne(turns[1], turns[2], "and turns on")
	if all:
		var spare := Rect2i(
			Vector2i(_feet_of(_battle.heroes[0].id)) + Vector2i(-19, -20), Vector2i(12, 10)
		)
		assert_gt(_lit(turns[-1], spare), 4, "another ally has a smaller one")
		for after: int in [10, 23, 36, 49, 60]:
			_play_into(from + after - 1)
			var on_its_way: Dictionary[Vector2i, Color] = await _snap()
			var way := Rect2i(back.end.x, _floor_row() - 80, 170, 75)
			assert_gt(_lit(on_its_way, way), 0, "%d: it is on its way" % after)
			_play_into(from + after)
			await _check_seen_at([_battle.monsters[0].id], "wind_up, %d" % after)
	var under := Rect2i(back.position.x - 4, _floor_row() - 5, back.size.x + 8, 5)
	_play_into(from + 65)
	assert_gt(_lit(await _snap(), under), 8, "the key lies on the floor")
	_play_into(from + 67)
	assert_eq(_lit(await _snap(), back), 0, "and is in its back no more")
	_play_into(from + 74)
	assert_eq((await _snap()).size(), 0, "and it is all gone")


## A clock face opens behind the ally and runs backwards, and the enemy that struck it last goes to
## it again and is pulled back past its place, there as the blow lands on it, whose number has gone
## over to it. What comes later is seen on that same enemy, but the blow before, which goes back to
## who dealt it: the one that stands furthest off.
func _check_turn_it_back(all: bool) -> void:
	_stand_apart(TURN)
	var ally: int = _battle.heroes[3].id
	var foes: Array[Combatant] = _battle.monsters
	_strike(foes[2], _battle.heroes[3], 35)
	_strike(foes[1], _battle.heroes[3], 25)
	_cast(TURN, SimEvent.Kind.ABILITY_STARTED)
	assert_almost_eq(_gone(25, ally, foes[1].id), 0.0, 0.1, "the last blow's number is at the ally")
	_play_to(_sim.tick + 1)
	assert_gt(_nearer(foes[1].id, ally), 6.0, "the enemy that struck last goes to the ally again")
	assert_eq(_nearer(foes[0].id, ally), 0.0, "and no other")
	assert_between(_gone(25, ally, foes[1].id), 0.6, 0.9, "and the number goes over to it")
	var from: int = _cast(TURN).tick
	assert_eq(_word_said(), "CLICK", "the watch clicks")
	assert_lt(_nearer(foes[1].id, ally), -4.0, "it is pulled back past where it stands")
	var behind := Vector2(_feet_of(ally).x + 12.0, _floor_row() - 34)
	assert_gt(_rim_seen(await _snap(), behind, 27), 0.7, "a face stands behind the ally")
	await _check_seen_at([foes[1].id], "turn_it_back, 0")
	_play_into(from + 2)
	assert_between(_nearer(foes[1].id, ally), -1.0, 0.0, "it stands in its place again")
	if all:
		assert_between(
			_gone(35, ally, foes[2].id), 0.1, 0.6, "the number of the blow before goes too"
		)
		_check_pulled_again(from, 4, foes[2].id, ally)
		# The one that struck last has its first scar.
		await _check_seen_at([foes[1].id, foes[2].id], "turn_it_back, 4")
		_play_into(from + 7)
		assert_gt(_nearer(foes[1].id, ally), 4.0, "it steps forward")
		assert_eq(_word_said(), "?", "and wonders")
		_check_pulled_again(from, 9, foes[1].id, ally)
		assert_lt(_world.character(foes[1].id).loans.squeezed.y, 1.0, "it is smaller for a while")
		var scars: int = 0
		for after: int in [15, 25, 35, 45]:
			_play_into(from + after)
			await _check_seen_at([foes[1].id], "turn_it_back, %d" % after)
			var open: int = _lit(await _snap(), _about(foes[1].id))
			assert_gt(open, scars, "%d: one more scar opens" % after)
			scars = open
	_play_into(from + 56)
	assert_eq((await _snap()).size(), 0, "it is all gone")
	assert_eq(_nearer(foes[1].id, ally), 0.0, "the enemy is in its place")
	assert_eq(_world.character(foes[1].id).loans.squeezed, Vector2.ONE, "and has its size")


## The blow that lands [param after] ticks from tick [param from] finds enemy [param id] pulled away
## from fighter [param ally], to whom it was nearer just before.
func _check_pulled_again(from: int, after: int, id: int, ally: int) -> void:
	_play_into(from + after - 2)
	assert_gt(_nearer(id, ally), 4.0, "%d: it is nearer the ally" % (after - 2))
	_play_into(from + after)
	assert_lt(_nearer(id, ally), -4.0, "%d: and is pulled back" % after)


## Which share of the way from over fighter [param ally] to over enemy [param id] the number of the
## undone blow that took [param took] has gone; -1 if none is seen.
func _gone(took: int, ally: int, id: int) -> float:
	for node: Node2D in _world.fx.nodes(&"clockmaker_number"):
		if node.visible and (node as FxText).text == str(took):
			return inverse_lerp(_feet_of(ally).x, _feet_of(id).x, node.position.x)
	return -1.0


## How many pixels nearer fighter [param to] than it stands fighter [param id] is drawn.
func _nearer(id: int, to: int) -> float:
	return _off_its_place(id).x * signf(_feet_of(to).x - _feet_of(id).x)


## A huge clock face opens behind the enemies, and from the use on its hands stand still and the
## watch hangs in the air. Each enemy that is stopped loses its colour, and a star stays on it for
## each blow that waits, on nobody else; as its time goes on they all burst.
func _check_stop_the_clock(all: bool) -> void:
	_stand_apart(STOP)
	var foes: Array[Combatant] = _battle.monsters
	var rogue: Combatant = _battle.heroes[1]
	_cast(STOP, SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 1)
	var middle: Vector2 = (_feet_of(foes[0].id) + _feet_of(foes[2].id)) / 2.0 - Vector2(0, 36)
	assert_between(_rim_seen(await _snap(), middle, 40), 0.1, 0.9, "a face opens behind them")
	var from: int = _cast(STOP).tick
	assert_eq(_word_said(), "CLICK", "the watch clicks")
	assert_gt(_rim_seen(await _snap(), middle, 40), 0.9, "and the face stands")
	assert_gt(_washed(foes[0].id), 0.5, "each enemy loses its colour")
	_play_into(from + 2)
	assert_eq(_world.character(_user).look.pose, &"bare", "the watch hangs in the air")
	assert_eq(_lit(await _over_figures(), _about(foes[0].id, 7)), 0, "no blow waits")
	_strike(rogue, foes[0], 30)
	_play_into(from + 3)
	await _check_seen_at([foes[0].id], "stop_the_clock, 3")
	_play_into(from + 5)
	var one: int = _lit(await _over_figures(), _about(foes[0].id))
	_battle.deal(rogue, foes[0], 60, true, Battle.Via.STRIKE)
	_play_into(from + 8)
	var both: int = _lit(await _over_figures(), _about(foes[0].id))
	assert_gt(both, 2 * one, "a critical blow's star is bigger")
	if all:
		await _check_while_it_stands(from)
	var ends: int = from + (32 if all else 20)
	_play_into(ends - 1)
	var wait: int = _lit(await _over_figures(), _about(foes[0].id))
	assert_gt(wait, both + (8 if all else -1), "the stars stay, and with Interest they swell")
	_play_into(ends)
	assert_eq(_washed(foes[0].id), 0.0, "as its time goes on it has its colour")
	assert_gt(_lit(await _over_figures(), _about(foes[0].id)), 0, "and all of it lands")
	if all:
		await _check_after_it_stood(from)
	_play_into(from + (75 if all else 24))
	assert_eq((await _snap()).size(), 0, "it is all gone")
	assert_eq(_world.character(_user).look.pose, &"", "and the watch is in its hand")


## A brush at each ally as it is healed, a small face behind the strongest enemy as it is stunned.
func _check_while_it_stands(from: int) -> void:
	var allies: Array[Combatant] = _battle.heroes
	_play_into(from + 9)
	var before: Dictionary[Vector2i, Color] = await _over_figures()
	_play_into(from + 10)
	var dusted: Dictionary[Vector2i, Color] = await _over_figures()
	for ally: Combatant in [allies[0], allies[1], allies[3]]:
		var more: int = _lit(dusted, _about(ally.id)) - _lit(before, _about(ally.id))
		assert_gt(more, 8, "%s is dusted off" % _name_of(ally.id))
	var foes: Array[Combatant] = _battle.monsters
	_play_into(from + 20)
	await _check_seen_at([foes[0].id, foes[2].id], "stop_the_clock, 20")


## The hands of a small clock drag behind each enemy that is slowed, and the strongest stands still
## before its own face until its stun is over.
func _check_after_it_stood(from: int) -> void:
	var foes: Array[Combatant] = _battle.monsters
	var strongest: int = foes[2].id
	var small := Vector2(_mid(strongest))
	_play_into(from + 38)
	assert_gt(_rim_seen(await _snap(), small, 13), 0.7, "a small face stands behind the strongest")
	assert_gt(_washed(strongest), 0.5, "which has no colour yet")
	var drawn: Dictionary[Vector2i, Color] = await _over_figures()
	for i: int in 3:
		var heel := Rect2i(_mid(foes[i].id) + Vector2i(3, -4), Vector2i(18, 14))
		assert_gt(_lit(drawn, heel), 4, "hands drag behind enemy %d" % (i + 1))
	_play_into(from + 46)
	assert_lt(_rim_seen(await _snap(), small, 13), 0.1, "the small face has gone")
	assert_eq(_washed(strongest), 0.0, "and the strongest moves again")


## What the drawer has over the figures in this frame.
func _over_figures() -> Dictionary[Vector2i, Color]:
	var behind: Node2D = _drawer().get_node("Behind")
	behind.visible = false
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	behind.visible = true
	return drawn


## What share of the rim of a clock face [param size] pixels from [param middle] is in
## [param drawn], of what lies over the floor.
func _rim_seen(drawn: Dictionary[Vector2i, Color], middle: Vector2, size: int) -> float:
	var over: int = 0
	var seen: int = 0
	for i: int in 60:
		var at := Vector2i((middle + ClockmakerDial.way(i / 60.0) * size).round())
		if at.y >= _floor_row():
			continue
		over += 1
		seen += 1 if _lit(drawn, Rect2i(at - Vector2i.ONE, Vector2i(3, 3))) > 0 else 0
	return float(seen) / over


## The ghosts showing.
func _ghosts() -> Array[ClockmakerGhost]:
	var found: Array[ClockmakerGhost] = []
	for node: Node2D in _world.fx.nodes(ClockmakerGhost.BUDGET):
		found.append(node as ClockmakerGhost)
	return found


# --- R4 ------------------------------------------------------------------------


## Whatever cuts a move short, the watch is in the Clockmaker's hand in that very frame. What is on
## its way still lands where it is seen.
func test_r4_it_lets_go() -> void:
	_tick_frames = 1
	for ability: StringName in _four:
		_fight(_five_of_each())
		await _check_what_is_out_still_lands(ability)
		await _check_it_goes_along(ability)
		_check_it_walks_on(ability)
		_fight(_five_of_each())
		_check_it_lets_go(ability, MOMENTS[ability], &"wind_up" if ability == ONCE else ONCE)


## What [param ability] still lands after the Clockmaker is stunned or has fallen is seen on each
## enemy it reaches, and at each ally, over it or behind.
func _check_what_is_out_still_lands(ability: StringName) -> void:
	for falls: bool in [false, true]:
		_play_a_move(ability, 0)
		if falls:
			_strike(_battle.monsters[0], _fighter(), ENDLESS)
			_play_tick()
		else:
			_stunned()
		_shown.clear()
		for later: int in 62:
			var before: int = _shown.size()
			_play_tick()
			for shown: Shown in _shown.slice(before):
				var over: Dictionary[Vector2i, Color] = await _over_figures()
				var drawn: Dictionary[Vector2i, Color] = await _snap()
				for id: int in shown.reached:
					var seen: int = _lit(over if _foe_ids().has(id) else drawn, _about(id))
					var what: String = "%s, %s, %d" % [ability, falls, later]
					assert_gt(seen, 0, "%s: seen at %s" % [what, _name_of(id)])
		assert_gt(_shown.size(), 1, "%s, %s: it lands" % [ability, falls])
		_let_it_be()


## A step and a strike in the middle of [param ability] end nothing of it, and while the watch
## hangs in the air it goes along.
func _check_it_goes_along(ability: StringName) -> void:
	_play_a_move(ability, 0)
	_fighter().x += 0.5
	_fighter().attack_range = Battle.MELEE_REACH  # with it, from where it stands
	_fighter().state = Combatant.State.IDLE
	_fighter().ready_tick = _battle.tick
	_heard.clear()
	for later: int in range(1, 9):
		_play_tick()
		var what: String = "%s, a step and a strike, %d" % [ability, later]
		assert_eq(_acts_of(GOES_ON[ability]).size(), 1, "%s: it goes on" % what)
		assert_ne(_is_itself(), ability == STOP or ability == TURN and later < 3, what)
		if ability == STOP:
			var hangs := Vector2i(_feet_of(_user).round()) + Vector2i(9, -30)
			assert_gt(_lit(await _over_figures(), Rect2i(hangs, Vector2i(7, 7))), 20, what)
	var strikes := func(event: SimEvent) -> bool: return event.kind == SimEvent.Kind.ATTACK_STARTED
	assert_true(_heard.any(strikes), "setup: it strikes")
	_let_it_be()


## The fight is won in the middle of [param ability], the party walks on, and soon nothing of it is
## left where the enemies stood.
func _check_it_walks_on(ability: StringName) -> void:
	var middle: int = MOMENTS[ability][1]
	_play_a_move(ability, middle)
	for hero: Combatant in _battle.heroes:
		hero.health = hero.max_health
	_fell_all()
	var stood: float = _feet_of(_user).x
	for later: int in 10:
		_play_tick()
	assert_gt(absf(_feet_of(_user).x - stood), 16.0, "setup: the party walks on")
	assert_eq(_drawer().acts().size(), 0, "%s: and nothing of it goes on" % ability)


## R9 of specs/408-the-reaper/spec.md, which holds for every hero on this fixture: however the fight
## is won in the middle of a move, by a blow of it or by another's, all that is seen of it goes.
func test_r4_a_win_in_its_middle() -> void:
	for ability: StringName in _four:
		await _check_a_win_in_its_middle(ability)


# --- R6 ------------------------------------------------------------------------


## Its moment in the showcase is seen: the first of the party is hurt until Turn It Back, which
## waits for that, has been used, and no longer.
func test_r6_its_moment_in_the_showcase() -> void:
	var scene: PackedScene = load("res://game/dev/showcase.tscn")
	var showcase: Showcase = scene.instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	var moment := StringName("clockmaker" + Showcase.CLASS_MOMENT)
	showcase.skip_to(moment)
	var used: Dictionary[StringName, bool] = {}
	var note := func(event: SimEvent) -> void:
		if event.kind == SimEvent.Kind.ABILITY_USED:
			used[event.ability_id] = true
	showcase.main.world.sim_event.connect(note)
	var let_go: bool = false
	var start: float = showcase.elapsed
	while showcase.moment() == moment and showcase.elapsed - start < Showcase.GIVE_UP_SECONDS:
		var battle: Battle = showcase.main.simulation.expedition.battle
		var asked: bool = used.has(TURN) and not let_go and battle != null
		if asked:
			battle.heroes[0].health = battle.heroes[0].max_health
		showcase.advance(1.0 / 30.0)
		if asked:
			let_go = battle.heroes[0].health > battle.heroes[0].max_health / 2
	for ability: StringName in _four:
		assert_true(used.has(ability), "%s is used" % ability)
	assert_true(let_go, "nobody is kept hurt once it has been used")
	assert_true(showcase.evidence.get(moment, false) as bool, "its moment is seen")


# --- R8 ------------------------------------------------------------------------


func test_r8_a_small_word() -> void:
	_sim = Simulation.new(SEED)
	_build_world()
	_frame_parts = [_fx.advance]
	_frame(0)
	_check_word_alone()
	_check_word_by_a_number()
	_check_word_by_a_name()
	_check_one_at_a_time()
	_check_no_word_in_a_stall()


## Every hero's word is in its class's hot, at the smallest size of the numbers' font, rises a
## little from the place it is said at and is gone in 0.7 seconds.
func _check_word_alone() -> void:
	var hots: Dictionary[Color, bool] = {}
	for hero: Hero in _sim.party.heroes:
		var at: Vector2 = _open_place(hero.id)
		SmallWord.say(_world, "TICK", at, hero.id)
		var word: SmallWord = _word_of(hero.id)
		if not _is_said(word, "the %s says a word" % hero.class_id):
			return
		assert_eq(word.text, "TICK")
		assert_eq(word.color, _world.looks.tone_of(hero.class_id).hot, "in its class's hot")
		hots[word.color] = true
		assert_lte(word.position.distance_to(at), 1.0, "where it is said")
		var seen: float = 0.0
		var top: float = at.y
		while _word_of(hero.id) != null and seen < 2.0:
			assert_eq(word.font_size(), PixelText.SIZE, "at the font's smallest size")
			assert_almost_eq(word.position.x, at.x, 1.0, "it goes to no side")
			assert_lte(word.position.y, top, "and never down")
			top = word.position.y
			_frame(0, STEP)
			seen += STEP
		assert_almost_eq(seen, 0.7, 1.5 * STEP, "gone in 0.7 seconds")
		assert_between(at.y - top, 3.0, RISES, "it has risen a little")
	assert_eq(hots.size(), 4, "four heroes, four colours")


## A word said where a number is stands beside it, one a number comes over steps aside or goes, and
## none is seen over a number in any frame.
func _check_word_by_a_number() -> void:
	var at: Vector2 = _open_place(1)
	var kept: int = 0
	# On the word, and from under it, up through it.
	for below: float in [0.0, 16.0]:
		for older: bool in [true, false]:
			var kind: StringName = &"damage" if older else &"heal"
			var told: String = "a number %s, %d under it" % ["first" if older else "after", below]
			if older:
				_lay_number(at + Vector2(0, below), kind)
			SmallWord.say(_world, "TICK", at, 1)
			var word: SmallWord = _word_of(1)
			if not _is_said(word, "%s: the word is said" % told):
				return
			if older:
				assert_false(_over_a_number(word), "%s: it is not on it" % told)
			else:
				_play_effects(0.1)
				_lay_number(at + Vector2(0, below), kind)
			var spot: Vector2 = word.screen_offset
			for i: int in 60:
				_frame(0, STEP)
				if _word_of(1) == null:
					break
				kept += 1
				assert_false(_over_a_number(word), "%s: on it at %.2f" % [told, word.age])
				assert_lte(word.position.distance_to(at), NEAR, "%s: it stays near" % told)
				if older:
					assert_eq(word.screen_offset, spot, "%s: it need not step aside" % told)
			_play_effects(1.0)
	assert_gt(kept, 140, "and it stays to be read beside them")

	# With numbers all round there is no room, and no word.
	for x: int in range(-3, 4):
		for y: int in range(-4, 4):
			_lay_number(at + Vector2(x * 18, y * 12))
	SmallWord.say(_world, "TICK", at, 1)
	assert_null(_word_of(1), "no room for a word, and none is said")
	_play_effects(1.0)
	SmallWord.say(_world, "TICK", at, 1)
	_play_effects(0.1)
	for x: int in range(-3, 4):
		for y: int in range(-4, 4):
			_lay_number(at + Vector2(x * 18, y * 12))
	_frame(0, STEP)
	assert_null(_word_of(1), "nor does one stay when they come")
	_play_effects(1.0)


## A word said under an ability's name does not rise into it, nor is it over one that comes later.
func _check_word_by_a_name() -> void:
	var at: Vector2 = _open_place(1)
	for older: bool in [true, false]:
		if older:
			_lay_name(at + Vector2(-9, -9))
		SmallWord.say(_world, "CLICK", at, 1)
		var word: SmallWord = _word_of(1)
		if not older:
			_play_effects(0.2)
			_lay_name(at + Vector2(-9, -4))
		var seen: int = 0
		for i: int in 60:
			_frame(0, STEP)
			if _word_of(1) == null:
				break
			seen += 1
			for other: Node2D in _world.fx.nodes(&"ability_name"):
				var on_it: bool = other != word and (other as FxText).rect().intersects(word.rect())
				assert_false(on_it, "a name %s: on it at %.2f" % [older, word.age])
		assert_gt(seen, 20, "and it stays to be read beside one")
		_play_effects(1.5)


## An ability's name with its middle at [param at], rising as they do.
func _lay_name(at: Vector2) -> void:
	var called := FxText.new()
	called.kind = &"name"
	called.text = "Once More"
	called.outline = true
	called.pops = false
	called.life = AbilityEffects.NAME_LIFE
	called.velocity = Vector2(0, -AbilityEffects.NAME_DRIFT)
	called.set_anchor(at)
	_world.fx.add(called, &"ability_name")


## A hero's second word takes its first's place; another hero's stands beside it.
func _check_one_at_a_time() -> void:
	var at: Vector2 = _open_place(1)
	SmallWord.say(_world, "TICK", at, 1)
	_play_effects(0.2)
	SmallWord.say(_world, "TOCK", at, 1)
	SmallWord.say(_world, "CLICK", at, 2)
	var said: Array[String] = []
	for word: SmallWord in _small_words():
		said.append(word.text)
	assert_eq(said, ["TOCK", "CLICK"] as Array[String], "one word a hero, its last")
	if said.size() == 2:
		assert_lt(_word_of(1).age, 0.1, "which starts anew")
		assert_false(_word_of(1).rect().intersects(_word_of(2).rect()), "and neither on the other")
	_play_effects(1.0)


## While the world catches up on a stall no word is said, and one said before is gone after it.
func _check_no_word_in_a_stall() -> void:
	var at: Vector2 = _open_place(1)
	SmallWord.say(_world, "TICK", at, 1)
	assert_not_null(_word_of(1), "one before it")
	var stalled: int = World.STALL_TICKS + 1
	_frame(stalled, GamePace.real_of_ticks(stalled))
	assert_true(_world.catching_up(), "the world catches up")
	assert_null(_word_of(1), "the word from before it is gone")
	SmallWord.say(_world, "TICK", at, 1)
	assert_null(_word_of(1), "none is said in it")
	_frame(1)
	SmallWord.say(_world, "TICK", at, 1)
	assert_not_null(_word_of(1), "and one is again after it")


## Whether there is [param word], which a failed assert says when there is none.
func _is_said(word: SmallWord, what: String) -> bool:
	assert_not_null(word, what)
	return word != null


## A place over hero [param id]'s head, where nothing else is written.
func _open_place(id: int) -> Vector2:
	return (_world.feet_position(id) + Vector2(0, -44)).round()


## A number of [param kind] that starts with its middle at [param at] and leaps as they do.
func _lay_number(at: Vector2, kind: StringName = &"damage") -> void:
	var number: FxText = _fx.new_text(kind)
	number.text = "138"
	number.scale_factor = CombatEffects.NUMBER_SCALE
	number.life = CombatEffects.NUMBER_LIFE
	number.velocity = Vector2(CombatEffects.NUMBER_DRIFT, -CombatEffects.NUMBER_LEAP)
	number.gravity = CombatEffects.NUMBER_GRAVITY
	number.start(at + Vector2(0, number.rect().size.y / 2.0))
	_fx.show_text(number)


func _over_a_number(word: SmallWord) -> bool:
	return _fx.texts().any(func(text: FxText) -> bool: return text.rect().intersects(word.rect()))


# --- R9 ------------------------------------------------------------------------


## Three monsters strike the same ally: the second's blow is the last to hurt it, and the third's
## falls on its shield.
func test_r9_the_one_it_turned_back() -> void:
	_fight([&"further_back", &"havent_we_met", &"much_younger", &"old_scars"])
	_calm()
	var ally: Combatant = _battle.heroes[0]
	var foes: Array[Combatant] = _battle.monsters
	ally.health = 500
	_strike(foes[0], ally, 30)
	_strike(foes[1], ally, 20)
	_shielded(ally, 50)
	_strike(foes[2], ally, 10)
	var at: int = _cast(TURN).tick
	assert_eq(_got(HEALED, at), [Vector2i(ally.id, 20)] as Array[Vector2i], "what hurt it last")
	assert_eq(_got(HIT, at), [Vector2i(foes[1].id, 20)] as Array[Vector2i], "at who dealt it")
	assert_eq(_named_at(at, BEGAN), [foes[1].id] as Array[int], "who bleeds and is weakened too")

	# The third strikes again, through the shield, before the rest has landed.
	_play_to(at + 2)
	_strike(foes[2], ally, 100)
	_play_to(at + 4)
	assert_eq(_got(HEALED, at + 4), [Vector2i(ally.id, 30)] as Array[Vector2i], "the one before")
	assert_eq(_got(HIT, at + 4), [Vector2i(foes[0].id, 30)] as Array[Vector2i], "at who dealt that")
	_play_to(at + 9)
	assert_eq(_got(HIT, at + 9), [Vector2i(foes[1].id, 30)] as Array[Vector2i], "and again")
	_check_what_is_gone_is_let_be(ally, foes)
	_check_one_felled_by_its_own_blow(ally, foes)
	await _check_the_fallen_is_let_lie()


## One that has fallen since is struck no more, nor anyone in its place; and a blow come since is
## not the one before it, though there was none.
func _check_what_is_gone_is_let_be(ally: Combatant, foes: Array[Combatant]) -> void:
	_calm()
	ally.health = 500
	_strike(foes[1], ally, 20)
	var at: int = _cast(TURN).tick
	assert_eq(_got(HIT, at), [Vector2i(foes[1].id, 20)] as Array[Vector2i], "setup: it is undone")
	_strike(foes[2], ally, 10)
	_strike(ally, foes[1], ENDLESS)
	_play_to(at + 10)
	for later: int in range(1, 10):
		assert_eq(_got(HEALED, at + later), [] as Array[Vector2i], "%d later: no heal" % later)
		assert_eq(_got(HIT, at + later), [] as Array[Vector2i], "%d later: nobody struck" % later)


## The striker falls to its own blow, sent back: what is left lands on nobody, though two more stand
## beside it.
func _check_one_felled_by_its_own_blow(ally: Combatant, foes: Array[Combatant]) -> void:
	_calm()
	ally.health = 500
	_strike(foes[1], ally, 30)
	_strike(foes[1], ally, 20)
	foes[1].health = 20
	var told: Array[String] = [
		"0.0 clockmaker heals knight by 20",
		"0.0 clockmaker hits enemy 2 for 20",
		"0.4 clockmaker heals knight by 30",
	]
	assert_eq(_watched(TURN), told, "nobody else is struck, weakened or bleeds")


## Nor is anything seen of what is left at the one that fell: the number of the blow before does not
## go to it, it wonders at nothing, and no rings pull at it.
func _check_the_fallen_is_let_lie() -> void:
	_fight([&"further_back", &"havent_we_met", &"much_younger", &"old_scars"])
	_stand_apart(TURN)
	var ally: Combatant = _battle.heroes[3]
	var foe: Combatant = _battle.monsters[1]
	_strike(foe, ally, 35)
	_strike(foe, ally, 25)
	foe.health = 25
	var from: int = _cast(TURN).tick
	for after: int in [3, 7, 8]:
		_play_into(from + after)
		assert_eq(_gone(35, ally.id, foe.id), -1.0, "%d: no number goes to the fallen" % after)
		assert_ne(_word_said(), "?", "%d: it does not wonder" % after)
		assert_eq(_lit(await _snap(), _about(foe.id)), 0, "%d: nothing pulls at it" % after)
	assert_false(foe.is_alive(), "setup: it has fallen")


# --- R10 -----------------------------------------------------------------------


## The two that go by a blow of the one they are for are not begun while that one has none, though
## another has, and are the next thing the Clockmaker does once it has.
func test_r10_it_waits_for_a_blow() -> void:
	for taken: int in 2:
		var augments: Array[StringName] = []
		if taken == 1:
			augments = _five_of_each()
		_fight(augments)
		var foe: Combatant = _battle.monsters[0]
		var knight: Combatant = _battle.heroes[0]
		var rogue: Combatant = _battle.heroes[1]
		_check_it_waits(ONCE, _strike.bind(knight, foe, 10), _strike.bind(rogue, foe, 10))
		_check_it_waits(TURN, _strike.bind(foe, knight, 10), _strike.bind(foe, rogue, 10))


## [param ability] for the Rogue, which is hurt but by no blow, is not begun while only
## [param of_another]'s blow has been, and is once [param of_its] own has.
func _check_it_waits(ability: StringName, of_another: Callable, of_its: Callable) -> void:
	_calm()
	_battle.heroes[1].health = 500
	of_another.call()
	_let(ability)
	var from: int = _heard.size()
	_play_to(_sim.tick + 12)
	assert_null(_heard_since(from, ability, SimEvent.Kind.ABILITY_STARTED), "%s waits" % ability)
	assert_not_null(_heard_since(from, &"", SimEvent.Kind.ATTACK_STARTED), "it strikes meanwhile")
	of_its.call()
	_let(ability)
	_play_to(_sim.tick + 1)
	var begun: SimEvent = _heard_since(from, ability, SimEvent.Kind.ABILITY_STARTED)
	var whom: int = begun.target_id if begun != null else -1
	assert_eq(whom, _battle.heroes[1].id, "%s is begun right after it" % ability)

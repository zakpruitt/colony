extends HeroCardsFixture
## Acceptance tests for specs/411-the-clockmaker/spec.md: what its cards say is so in a fight (R2),
## each move is drawn on its beat (R3) and lets go (R4), a small word (R8), that Turn It Back keeps
## to the enemy it turned back (R9), and that two of them wait for a blow (R10). R1 is
## test_380_every_class with the Clockmaker's table, R6 and R7 the tests over every hero, and R5 the
## tables of `dev.py parties` in the pull request.

const SEED: int = 411
const ONCE: StringName = &"once_more"
const TURN: StringName = &"turn_it_back"
const STOP: StringName = &"stop_the_clock"
const HIT := SimEvent.Kind.HIT
const HEALED := SimEvent.Kind.HEALED
const BEGAN := SimEvent.Kind.STATUS_BEGAN
## What each ability does in a fight, second by second, bare and with its five augments: what its
## card and theirs say. The Clockmaker deals 10, each hero has 1,000 health, enemy 1 is the nearest
## and enemy 3 the strongest ([method _calm]).
const SEEN: Dictionary[StringName, Array] = {
	&"wind_up":
	[
		[
			"0.0 rogue hasted 0.80",
			"1.5 rogue hasted 0.65",
			"3.0 rogue hasted 0.50",
			"6.0 rogue hasted no more",
		],
		[
			"0.0 knight hasted 0.70",
			"0.0 rogue hasted 0.80",
			"0.0 rogue nimble 0.25",
			"1.0 clockmaker hits enemy 1 for 8",
			"1.0 rogue hasted 0.50",
			"2.3 clockmaker hits enemy 1 for 8",
			"3.6 clockmaker hits enemy 1 for 8",
			"4.9 clockmaker hits enemy 1 for 8",
			"6.0 clockmaker hits enemy 1 for 30",
			"6.0 knight hasted no more",
			"6.0 rogue hasted no more",
			"6.0 rogue nimble no more",
		],
	],
	&"once_more":
	[
		[
			"0.3 clockmaker hits enemy 2 for 40",
			"0.8 clockmaker hits enemy 2 for 40",
		],
		[
			"0.0 enemy 1 blinded 1.00",
			"0.3 clockmaker hits enemy 2 for 60",
			"0.8 clockmaker hits enemy 2 for 60",
			"0.8 clockmaker hits enemy 1 for 11",
			"0.8 clockmaker hits enemy 2 for 40",
			"0.8 clockmaker hits enemy 1 for 12",
			"0.8 clockmaker hits enemy 3 for 13",
			"1.3 clockmaker hits enemy 2 for 40",
			"1.7 clockmaker hits enemy 2 for 60",
			"2.0 enemy 1 misses knight",
			"3.0 enemy 1 blinded no more",
		],
	],
	&"turn_it_back":
	[
		[
			"0.0 clockmaker heals cleric by 20",
			"0.0 clockmaker hits enemy 2 for 20",
		],
		[
			"0.0 clockmaker heals cleric by 20",
			"0.0 clockmaker hits enemy 2 for 20",
			"0.0 clockmaker stands rogue up with 250",
			"0.0 enemy 2 bleeding 8.00",
			"0.0 enemy 2 weakened 0.75",
			"0.4 clockmaker heals cleric by 30",
			"0.4 clockmaker hits enemy 1 for 30",
			"0.9 clockmaker hits enemy 2 for 30",
			"1.0 clockmaker hits enemy 2 for 8",
			"2.0 clockmaker hits enemy 2 for 8",
			"3.0 clockmaker hits enemy 2 for 8",
			"4.0 clockmaker hits enemy 2 for 8",
			"5.0 clockmaker hits enemy 2 for 8",
			"5.0 enemy 2 bleeding no more",
			"5.0 enemy 2 weakened no more",
		],
	],
	&"stop_the_clock":
	[
		[
			"0.0 enemy 1 stopped 1.00",
			"0.0 enemy 2 stopped 1.00",
			"0.0 enemy 3 stopped 1.00",
			"0.5 rogue's blow on enemy 1 waits, 20",
			"1.0 knight's blow on enemy 2 waits, 40",
			"2.0 rogue hits enemy 1 for 20",
			"2.0 knight hits enemy 2 for 40",
			"2.0 enemy 1 stopped no more",
			"2.0 enemy 2 stopped no more",
			"2.0 enemy 3 stopped no more",
		],
		[
			"0.0 enemy 1 stopped 1.25",
			"0.0 enemy 2 stopped 1.25",
			"0.0 enemy 3 stopped 1.25",
			"0.5 rogue's blow on enemy 1 waits, 20",
			"1.0 knight's blow on enemy 2 waits, 40",
			"1.0 clockmaker heals knight by 60",
			"1.0 clockmaker heals rogue by 60",
			"1.0 clockmaker heals clockmaker by 60",
			"1.0 clockmaker heals cleric by 60",
			"2.0 enemy 3 stunned",
			"3.2 rogue hits enemy 1 for 25",
			"3.2 knight hits enemy 2 for 50",
			"3.2 enemy 1 slowed 1.40",
			"3.2 enemy 1 stopped no more",
			"3.2 enemy 2 slowed 1.40",
			"3.2 enemy 2 stopped no more",
			"3.2 enemy 3 slowed 1.40",
			"3.2 enemy 3 stopped no more",
			"4.2 enemy 3 stunned no more",
			"7.2 enemy 1 slowed no more",
			"7.2 enemy 2 slowed no more",
			"7.2 enemy 3 slowed no more",
		],
	],
}
## Tiles between one enemy and the next where what is drawn at each is told apart.
const APART: float = 4.0
## Ticks after its use in which each ability is in the middle of what it does, and its act that goes
## on then.
const MIDDLE: Dictionary[StringName, int] = {
	&"wind_up": 22, &"once_more": 6, &"turn_it_back": 2, &"stop_the_clock": 12
}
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
	_check_cards(SEEN)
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


## Each move as its card is shown, bare and with its five augments, in a fight whose enemies stand
## [constant APART] tiles from each other, so that what is drawn at one is at no other.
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
	_stood_apart(ONCE)
	var ally: Combatant = _battle.heroes[1]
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
	_stood_apart(&"wind_up")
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
			var way := Rect2i(back.end.x, _floor_row() - 60, 8, 55)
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
## it again and is pulled back past its place, there as the blow lands on it. What comes later is
## seen on that same enemy, but the blow before, which goes back to who dealt it.
func _check_turn_it_back(all: bool) -> void:
	_stood_apart(&"turn_it_back")
	var ally: int = _battle.heroes[3].id
	var foes: Array[Combatant] = _battle.monsters
	_cast(&"turn_it_back", SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 1)
	assert_gt(_nearer(foes[1].id, ally), 6.0, "the enemy that struck last goes to the ally again")
	assert_eq(_nearer(foes[0].id, ally), 0.0, "and no other")
	var from: int = _cast(&"turn_it_back").tick
	assert_eq(_word_said(), "CLICK", "the watch clicks")
	assert_lt(_nearer(foes[1].id, ally), -4.0, "it is pulled back past where it stands")
	var behind := Vector2(_feet_of(ally).x + 12.0, _floor_row() - 34)
	assert_gt(_rim_seen(await _snap(), behind, 27), 0.7, "a face stands behind the ally")
	await _check_seen_at([foes[1].id], "turn_it_back, 0")
	_play_into(from + 2)
	assert_between(_nearer(foes[1].id, ally), -1.0, 0.0, "it stands in its place again")
	if all:
		_check_pulled_again(from, 4, foes[0].id, ally)
		# The one that struck last has its first scar.
		await _check_seen_at([foes[0].id, foes[1].id], "turn_it_back, 4")
		_play_into(from + 7)
		assert_gt(_nearer(foes[1].id, ally), 4.0, "it steps forward")
		assert_eq(_word_said(), "?", "and wonders")
		_check_pulled_again(from, 9, foes[1].id, ally)
		assert_lt(_world.character(foes[1].id).loans.squeezed.y, 1.0, "it is smaller for a while")
		var scars: int = 0
		for after: int in [15, 25, 35, 45]:
			_play_into(from + after)
			await _check_seen_at([foes[1].id], "turn_it_back, %d" % after)
			var open: int = _lit(await _snap(), _about(foes[1].id, 7))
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


## How many pixels nearer fighter [param to] than it stands fighter [param id] is drawn.
func _nearer(id: int, to: int) -> float:
	var sprite: CharacterSprite = _world.character(id)
	var mirror := sprite.get_node("Mirror") as Node2D
	var aside: float = mirror.position.x - (0.0 if sprite.seat.facing > 0 else 1.0)
	return aside * signf(_feet_of(to).x - _feet_of(id).x)


## A huge clock face opens behind the enemies, and from the use on its hands stand still and the
## watch hangs in the air. Each enemy that is stopped loses its colour, and a star stays on it for
## each blow that waits, on nobody else; as its time goes on they all burst.
func _check_stop_the_clock(all: bool) -> void:
	_stood_apart(&"stop_the_clock")
	var foes: Array[Combatant] = _battle.monsters
	var rogue: Combatant = _battle.heroes[1]
	_cast(&"stop_the_clock", SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 1)
	var middle: Vector2 = (_feet_of(foes[0].id) + _feet_of(foes[2].id)) / 2.0 - Vector2(0, 36)
	assert_between(_rim_seen(await _snap(), middle, 40), 0.1, 0.9, "a face opens behind them")
	var from: int = _cast(&"stop_the_clock").tick
	assert_eq(_word_said(), "CLICK", "the watch clicks")
	assert_gt(_rim_seen(await _snap(), middle, 40), 0.9, "and the face stands")
	assert_gt(_washed(foes[0].id), 0.5, "each enemy loses its colour")
	_play_into(from + 2)
	assert_eq(_world.character(_user).look.pose, &"bare", "the watch hangs in the air")
	assert_eq(_lit(await _in_front(), _about(foes[0].id, 7)), 0, "no blow waits")
	_strike(rogue, foes[0], 30)
	_play_into(from + 3)
	await _check_seen_at([foes[0].id], "stop_the_clock, 3")
	_play_into(from + 5)
	var one: int = _lit(await _in_front(), _about(foes[0].id))
	_battle.deal(rogue, foes[0], 60, true, Battle.Via.STRIKE)
	_play_into(from + 8)
	var both: int = _lit(await _in_front(), _about(foes[0].id))
	assert_gt(both, 2 * one, "a critical blow's star is bigger")
	if all:
		await _check_while_it_stands(from)
	var ends: int = from + (32 if all else 20)
	_play_into(ends - 1)
	var wait: int = _lit(await _in_front(), _about(foes[0].id))
	assert_gt(wait, both + (8 if all else -1), "the stars stay, and with Interest they swell")
	_play_into(ends)
	assert_eq(_washed(foes[0].id), 0.0, "as its time goes on it has its colour")
	assert_gt(_lit(await _in_front(), _about(foes[0].id)), 0, "and all of it lands")
	if all:
		await _check_after_it_stood(from)
	_play_into(from + (75 if all else 24))
	assert_eq((await _snap()).size(), 0, "it is all gone")
	assert_eq(_world.character(_user).look.pose, &"", "and the watch is in its hand")


## A brush at each ally as it is healed, a small face behind the strongest enemy as it is stunned.
func _check_while_it_stands(from: int) -> void:
	var allies: Array[Combatant] = _battle.heroes
	_play_into(from + 9)
	var before: Dictionary[Vector2i, Color] = await _in_front()
	_play_into(from + 10)
	var dusted: Dictionary[Vector2i, Color] = await _in_front()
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
	var drawn: Dictionary[Vector2i, Color] = await _in_front()
	for i: int in 3:
		var heel := Rect2i(_mid(foes[i].id) + Vector2i(3, -4), Vector2i(18, 14))
		assert_gt(_lit(drawn, heel), 4, "hands drag behind enemy %d" % (i + 1))
	_play_into(from + 46)
	assert_lt(_rim_seen(await _snap(), small, 13), 0.1, "the small face has gone")
	assert_eq(_washed(strongest), 0.0, "and the strongest moves again")


## What the drawer has over the figures in this frame.
func _in_front() -> Dictionary[Vector2i, Color]:
	var behind: Node2D = _drawer().get_node("Behind")
	behind.visible = false
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	behind.visible = true
	return drawn


## In this frame what the drawer has over the figures lies on each fighter of [param reached] and
## on no enemy else.
func _check_seen_at(reached: Array[int], what: String) -> void:
	assert_gt(reached.size(), 0, "%s: it lands on somebody" % what)
	var drawn: Dictionary[Vector2i, Color] = await _in_front()
	for i: int in 3:
		var id: int = _battle.monsters[i].id
		var lit: int = _lit(drawn, _about(id, 7))
		if reached.has(id):
			assert_gt(lit, 0, "%s: seen at enemy %d" % [what, i + 1])
		else:
			assert_eq(lit, 0, "%s: and not at enemy %d" % [what, i + 1])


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


## Whatever cuts a move short, as it winds up, as it is used and in the middle of it, the watch is
## in the Clockmaker's hand in that very frame. What is on its way still lands where it is seen.
func test_r4_it_lets_go() -> void:
	_tick_frames = 1
	for ability: StringName in _four:
		_fight(_five_of_each())
		for moment: int in 3:
			for cut: StringName in [&"stun", &"another", &"end", &"stall", &"fall"]:
				var what: String = "%s, moment %d, %s" % [ability, moment, cut]
				_begin_again(ability, moment)
				var has_it_out: bool = ability == TURN or ability == STOP and moment > 0
				assert_eq(_is_bare(), has_it_out, "%s: before it" % what)
				_cut_short(cut)
				assert_false(_is_bare(), "%s: its watch is in its hand" % what)
		for cut: StringName in [&"stun", &"fall"]:
			await _check_what_is_out_still_lands(ability, cut)
		await _check_it_goes_along(ability)
		_check_it_walks_on(ability)


## The Clockmaker is at [param moment] of its [param ability]: 0 as it winds up, 1 as it uses it, 2
## in the middle of what comes of it.
func _begin_again(ability: StringName, moment: int) -> void:
	_hold(_five_of_each())
	if _world.character(_user).is_dead():
		_fighter().health = 1
		_hear([_by_hero(SimEvent.Kind.REVIVED, &"", _user)])
	_stood_apart(ability)
	if moment == 0:
		_cast(ability, SimEvent.Kind.ABILITY_STARTED)
		_play_tick()
	else:
		var used: int = _cast(ability).tick
		_play_to(used + (MIDDLE[ability] if moment == 2 else 0))


## True while the watch is not on its figure.
func _is_bare() -> bool:
	return _world.character(_user).look.pose == &"bare"


## It is stunned, begins another ability or falls, or the fight ends or skips a stretch.
func _cut_short(cut: StringName) -> void:
	match cut:
		&"stun":
			var stun := AbilityEffect.new()
			stun.does = AbilityEffect.Does.STATUS
			stun.seconds = 2.0
			BattleStatuses.apply(_battle, _battle.monsters[0], _fighter(), stun, &"")
			_play_tick()
		&"another":
			var rogue: int = _battle.heroes[1].id
			_hear([_by_hero(SimEvent.Kind.ABILITY_STARTED, &"once_more", rogue, 3)])
		&"end":
			_hear_the_end()
		&"stall":
			var skipped: int = World.STALL_TICKS + 1
			_frame(skipped, GamePace.real_of_ticks(skipped))
		&"fall":
			_strike(_battle.monsters[0], _fighter(), ENDLESS)
			_play_tick()


## What [param ability] still lands after the Clockmaker is lost to [param cut] is seen on each
## enemy it reaches, and at each ally, over it or behind.
func _check_what_is_out_still_lands(ability: StringName, cut: StringName) -> void:
	_begin_again(ability, 1)
	_cut_short(cut)
	_shown.clear()
	for later: int in 62:
		var before: int = _shown.size()
		_play_tick()
		for shown: Shown in _shown.slice(before):
			var over: Dictionary[Vector2i, Color] = await _in_front()
			var drawn: Dictionary[Vector2i, Color] = await _snap()
			for id: int in shown.reached:
				var seen: int = _lit(over if _foe_ids().has(id) else drawn, _about(id))
				assert_gt(seen, 0, "%s, %s, %d: seen at %s" % [ability, cut, later, _name_of(id)])
	assert_gt(_shown.size(), 1, "%s, %s: it lands" % [ability, cut])


## A step and a strike in the middle of [param ability] end nothing of it, and while the watch
## hangs in the air it goes along.
func _check_it_goes_along(ability: StringName) -> void:
	_begin_again(ability, 1)
	var stood: float = _feet_of(_user).x
	_fighter().move_speed = 2.5
	_fighter().attack_range = 2.0
	_heard.clear()
	for later: int in range(1, 9):
		_play_tick()
		if later == 2:
			assert_gt(_feet_of(_user).x, stood + 2.0, "setup: it steps")
			_fighter().attack_range = 20.0
			_fighter().ready_tick = _battle.tick
		var what: String = "%s, a step and a strike, %d" % [ability, later]
		assert_eq(_acts_of(GOES_ON[ability]).size(), 1, "%s: it goes on" % what)
		assert_eq(_is_bare(), ability == STOP or ability == TURN and later < 3, what)
		if ability == STOP:
			var hangs := Vector2i(_feet_of(_user).round()) + Vector2i(9, -30)
			assert_gt(_lit(await _in_front(), Rect2i(hangs, Vector2i(7, 7))), 20, what)
	var strikes := func(event: SimEvent) -> bool: return event.kind == SimEvent.Kind.ATTACK_STARTED
	assert_true(_heard.any(strikes), "setup: it strikes")


## The fight is won in the middle of [param ability], the party walks on, and soon nothing of it is
## left where the enemies stood.
func _check_it_walks_on(ability: StringName) -> void:
	_begin_again(ability, 2)
	for hero: Combatant in _battle.heroes:
		hero.health = hero.max_health
	_fell_all()
	var stood: float = _feet_of(_user).x
	for later: int in 10:
		_play_tick()
		assert_false(_is_bare(), "%s, %d after the fight" % [ability, later])
	assert_gt(absf(_feet_of(_user).x - stood), 16.0, "setup: the party walks on")
	assert_eq(_drawer().acts().size(), 0, "%s: and nothing of it goes on" % ability)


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
## beside it, and it does not go to the ally again.
func _check_one_felled_by_its_own_blow(ally: Combatant, foes: Array[Combatant]) -> void:
	for seen: bool in [false, true]:
		_calm()
		ally.health = 500
		_strike(foes[1], ally, 30)
		_strike(foes[1], ally, 20)
		foes[1].health = 20
		if seen:
			_play_into(_cast(TURN).tick + 7)
			assert_ne(_word_said(), "?", "and none steps forward and wonders")
			assert_eq(_nearer(foes[1].id, ally.id), 0.0, "nor is the fallen drawn going there")
		else:
			var told: Array[String] = [
				"0.0 clockmaker heals knight by 20",
				"0.0 clockmaker hits enemy 2 for 20",
				"0.4 clockmaker heals knight by 30",
			]
			assert_eq(_watched(TURN), told, "nobody else is struck, weakened or bleeds")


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


# --- A quiet fight --------------------------------------------------------------


## The calm fight made ready for [param ability] ([method _make_ready]) with [constant APART] tiles
## between one enemy and the next, the Rogue beside the second.
func _stood_apart(ability: StringName) -> void:
	_calm()
	for i: int in 3:
		_battle.monsters[i].x = _battle.monsters[0].x + i * APART
	_battle.heroes[1].x = _battle.monsters[1].x - 1.0
	_play_to(_sim.tick + LAST_BLOWS)
	_make_ready(ability)
	_play_to(_sim.tick + LAST_BLOWS)

extends DrawnAbilitiesFixture
## Acceptance tests for specs/411-the-clockmaker/spec.md: what its cards say is so in a fight (R2),
## each move is drawn on its beat (R3) and lets go (R4), a small word (R8), and that Turn It Back
## keeps to the enemy it turned back (R9). R1 is test_380_every_class with the Clockmaker's table,
## R6 and R7 the tests over every hero, and R5 the tables of `dev.py parties` in the pull request.

const SEED: int = 411
const TURN: StringName = &"turn_it_back"
const HIT := SimEvent.Kind.HIT
const HEALED := SimEvent.Kind.HEALED
const BEGAN := SimEvent.Kind.STATUS_BEGAN
## Ticks in which a strike begun and a bolt in the air have come down.
const LAST_BLOWS: int = 20
## What a tick of the fight can tell of besides the statuses: how it is said ([method _watched]).
const SAID: Dictionary[SimEvent.Kind, String] = {
	SimEvent.Kind.HIT: "%s hits %s for %d",
	SimEvent.Kind.HEALED: "%s heals %s by %d",
	SimEvent.Kind.MISSED: "%s misses %s",
	SimEvent.Kind.BLOW_WAITS: "%s's blow on %s waits, %d",
	SimEvent.Kind.REVIVED: "%s stands %s up with %d",
}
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
## Seconds after which nothing of any of the four is left.
const ALL_DONE: float = 8.0
## The furthest a small word stands from the place it is said at, in pixels, and the most it rises.
const NEAR: float = 30.0
const RISES: float = 14.0


func before_all() -> void:
	super()
	_of_class(&"clockmaker", SEED)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	for taken: int in 2:
		var augments: Array[StringName] = []
		if taken == 1:
			augments = _five_of_each()
		_fight(augments)
		for ability: StringName in _four:
			_calm()
			_make_ready(ability)
			var whole: String = "%s, %s" % [ability, "all five taken" if taken == 1 else "bare"]
			assert_eq(_watched(ability), _lines(SEEN[ability][taken] as Array), whole)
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


## What somebody watching the fight would tell of the hero's [param ability], from its use until
## [constant ALL_DONE] seconds after it, each line led by its second: who strikes, heals and stands
## up whom, whose blow misses or waits, and then who has which status, changed or no more.
func _watched(ability: StringName) -> Array[String]:
	var told: Array[String] = []
	var had: Dictionary[String, String] = {}
	_heard.clear()
	var from: int = _cast(ability).tick
	_hold_still()
	for ticks: int in roundi(ALL_DONE * Simulation.TICKS_PER_SECOND) + 1:
		_play_to(from + ticks)
		var at: String = "%.1f " % (float(ticks) / Simulation.TICKS_PER_SECOND)
		for event: SimEvent in _heard:
			if event.tick == from + ticks and SAID.has(event.kind):
				var said: String = SAID[event.kind]
				var fighters: Array = [_name_of(event.source_id), _name_of(event.target_id)]
				told.append(at + said % (fighters + [event.amount]).slice(0, said.count("%")))
		var has: Dictionary[String, String] = _statuses()
		var lines: Array[String] = []
		for bearer: String in has:
			if not had.has(bearer) or had[bearer] != has[bearer]:
				lines.append(at + bearer + has[bearer])
		for bearer: String in had:
			if not has.has(bearer):
				lines.append(at + bearer + " no more")
		lines.sort()
		told.append_array(lines)
		had = has
		_strike_into(ability, ticks)
	return told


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


## Every status in the fight, as "rogue hasted" and how strong it is.
func _statuses() -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {}
	for fighter: Combatant in _battle.fighters():
		for kind: int in fighter.statuses:
			var its_name: String = AbilityEffect.Status.find_key(kind)
			var amount: float = fighter.statuses[kind].amount
			found["%s %s" % [_name_of(fighter.id), its_name.to_lower()]] = (
				"" if kind == AbilityEffect.Status.STUNNED else " %.2f" % amount
			)
	return found


## Fighter [param id] in a line told: a hero by its class, a monster by its place.
func _name_of(id: int) -> String:
	for i: int in _battle.monsters.size():
		if _battle.monsters[i].id == id:
			return "enemy %d" % (i + 1)
	return String(_battle.combatant(id).def_id)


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


## A clock face opens round the ally as the watch winds up and clicks. Each blow that happens again
## is a ghost of whoever struck it, drawing back as the hand jumps, and striking on its tick.
func _check_once_more(all: bool) -> void:
	_stood_apart(&"once_more")
	var ally: Combatant = _battle.heroes[1]
	_cast(&"once_more", SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 1)
	var round_it := Vector2(_feet_of(ally.id).x, _floor_row() - 16)
	assert_between(_rim_seen(await _snap(), round_it, 21), 0.1, 0.9, "a face opens round the ally")
	var from: int = _cast(&"once_more").tick
	assert_gt(_rim_seen(await _snap(), round_it, 21), 0.9, "and stands as it is used")
	assert_eq(_word_said(), "CLICK", "the watch clicks")
	var beats: Dictionary[int, Array] = {3: [ally.id], 8: [ally.id]}
	if all:
		beats = {3: [ally.id], 8: _ally_ids() + [ally.id], 13: [ally.id], 17: [ally.id]}
	for after: int in 25:
		_play_into(from + after)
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


## How far fighter [param id]'s figure is washed in another colour, 0 to 1.
func _washed(id: int) -> float:
	return _world.character(id).look.shown_tint()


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


## A frame's seconds of game time.
func _frame_of_game() -> float:
	return 1.0 / Simulation.TICKS_PER_SECOND / _tick_frames


## The word the hero is saying, or nothing.
func _word_said() -> String:
	var word: SmallWord = _word_of(_user)
	return word.text if word != null else ""


## The ghosts showing.
func _ghosts() -> Array[ClockmakerGhost]:
	var found: Array[ClockmakerGhost] = []
	for node: Node2D in _world.fx.nodes(ClockmakerGhost.BUDGET):
		found.append(node as ClockmakerGhost)
	return found


# --- R8 ------------------------------------------------------------------------


func test_r8_a_small_word() -> void:
	_sim = Simulation.new(SEED)
	_build_world()
	_frame_parts = [_fx.advance]
	_frame(0)
	await _check_word_alone()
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
	await get_tree().process_frame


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


## The small words showing, oldest first, and hero [param id]'s, or null.
func _small_words() -> Array[SmallWord]:
	var found: Array[SmallWord] = []
	for node: Node2D in _world.fx.nodes(SmallWord.BUDGET):
		if node is SmallWord:
			found.append(node as SmallWord)
	return found


func _word_of(id: int) -> SmallWord:
	for word: SmallWord in _small_words():
		if word.hero_id == id:
			return word
	return null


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


## From here on nobody in the fight does anything of itself, but the hero what it is let
## ([method _cast]); what was done before is forgotten, and everybody is whole. The Clockmaker deals
## 10 and a hero has 1,000 health; three enemies stand, the first the nearest, in reach of the
## Knight and the Rogue, and the third the strongest.
func _calm() -> void:
	_hold_still()
	_play_to(_sim.tick + LAST_BLOWS)
	_hold_still()  # a strike that has just landed set when its fighter's next is due
	for fighter: Combatant in _battle.fighters():
		fighter.statuses.clear()
		fighter.memory = FightMemory.new()
		fighter.armor = 0
		fighter.crit_chance = 0.0
	var middle: float = _sim.expedition.chamber().rect.get_center().x
	for i: int in _battle.heroes.size():
		var hero: Combatant = _battle.heroes[i]
		hero.max_health = 1000
		hero.health = 1000
		hero.state = Combatant.State.IDLE
		hero.x = middle - 1.0 - i
	for i: int in _battle.monsters.size():
		var foe: Combatant = _battle.monsters[i]
		foe.max_health = ENDLESS * (2 if i == 2 else 1)
		foe.health = foe.max_health if i < 3 else 0
		foe.state = Combatant.State.IDLE if i < 3 else Combatant.State.DEAD
		foe.x = middle + i
		foe.attack_range = Battle.MELEE_REACH
	_fighter().damage = 10


## Nobody strikes from here on, and nobody walks.
func _hold_still() -> void:
	for fighter: Combatant in _battle.fighters():
		fighter.ready_tick = _battle.tick + NEVER
		fighter.move_speed = 0.0


## [param source] strikes [param target] for [param amount] now.
func _strike(source: Combatant, target: Combatant, amount: int) -> void:
	_battle.deal(source, target, amount, false, Battle.Via.STRIKE)


## A shield of [param points] on [param bearer], from the first hero.
func _shielded(bearer: Combatant, points: int) -> void:
	var shield := AbilityEffect.new()
	shield.does = AbilityEffect.Does.STATUS
	shield.status = AbilityEffect.Status.SHIELDED
	shield.scale = AbilityEffect.Scale.RECEIVER_MAX_HEALTH
	shield.seconds = 60.0
	shield.amount = float(points) / bearer.max_health
	BattleStatuses.apply(_battle, _battle.heroes[0], bearer, shield, &"")


## Whom the hero's ability gave a [param kind] in tick [param tick], and how much of it: no status's
## burn or bleeding.
func _got(kind: SimEvent.Kind, tick: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for event: SimEvent in _heard:
		var its: bool = event.source_id == _user and event.ability_id != &"" and event.status < 0
		if its and event.kind == kind and event.tick == tick:
			found.append(Vector2i(event.target_id, event.amount))
	return found


## Every augment of the hero's four abilities.
func _five_of_each() -> Array[StringName]:
	var found: Array[StringName] = []
	for ability: StringName in _four:
		for each: AugmentDef in Content.ability(ability).augments:
			found.append(each.id)
	return found


static func _lines(of: Array) -> Array[String]:
	var lines: Array[String] = []
	lines.assign(of)
	return lines

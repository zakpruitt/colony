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
## The furthest a small word stands from the place it is said at, in pixels, and the most it rises.
const NEAR: float = 30.0
const RISES: float = 14.0


func before_all() -> void:
	super()
	_of_class(&"clockmaker", SEED)


# --- R8 ------------------------------------------------------------------------


func test_r8_a_small_word() -> void:
	_sim = Simulation.new(SEED)
	_build_world()
	_frame_parts = [_fx.advance]
	_frame(0)
	await _check_word_alone()
	_check_word_by_a_number()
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
	ally.health = ally.max_health / 2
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
	var thrice: int = roundi(_fighter().damage * 3.0)
	assert_eq(_got(HIT, at + 9), [Vector2i(foes[1].id, thrice)] as Array[Vector2i], "and again")
	_check_what_is_gone_is_let_be(ally, foes)


## One that has fallen since is struck no more, nor anyone in its place; and a blow come since is
## not the one before it, though there was none.
func _check_what_is_gone_is_let_be(ally: Combatant, foes: Array[Combatant]) -> void:
	_calm()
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


## From here on nobody in the fight does anything of itself, but the hero what it is let
## ([method _cast]); what was done before is forgotten, and everybody is whole.
func _calm() -> void:
	_hold_still()
	_play_to(_sim.tick + LAST_BLOWS)
	for fighter: Combatant in _battle.fighters():
		fighter.statuses.clear()
		fighter.memory = FightMemory.new()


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

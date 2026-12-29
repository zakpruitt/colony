extends HeroCardsFixture
## Acceptance tests for specs/409-the-enforcer/spec.md: what its cards say is so in a fight (R2),
## each move is drawn on its beat (R3) and lets go (R4), and whoever is shoved to a wall stands
## beside the others there (R9). R1 is test_380_every_class with the Enforcer's table, R6 and R7 the
## tests over every hero, and R5 the tables of `dev.py parties` in the pull request.

const SEED: int = 417
const SLAP: StringName = &"slap_shot"
const BOARDS: StringName = &"into_the_boards"
const GLOVES: StringName = &"drop_the_gloves"
const HATS: StringName = &"hat_trick"
## What its cards promise, second by second, is with its numbers.
const TABLE := preload("res://tests/support/classes/enforcer.gd")
## What it deals here: whatever share of it a card says, that is a whole number.
const DEALS: int = 200
## How far a puck may be from whom it goes through as the blow is told, in pixels: a frame of it.
const A_FRAME: float = 14.0
## The most ticks from the use of one of them to its last landing, and to when a light that flies to
## an ally with one is there.
const ALL_LANDED: int = 42
const FLOWN: int = 4
## The moments each is cut short at, in ticks after its use, below 0 in its wind-up. In the second
## the fight is won as well.
const MOMENTS: Dictionary[StringName, Array] = {
	SLAP: [-1, 9, 0, 13],
	BOARDS: [-1, 3, 0, 8, 17],
	GLOVES: [-1, 7, 0, 17],
	HATS: [-1, 10, 0, 25],
}
## The act of each, from its wind-up to its end.
const GOES_ON: Dictionary[StringName, StringName] = {
	SLAP: EnforcerSlapShot.RALLY,
	BOARDS: EnforcerIntoTheBoards.CHECK,
	GLOVES: EnforcerDropTheGloves.BOUT,
	HATS: EnforcerHatTrick.TRICK,
}
## What an augment has at those who are not before the Enforcer, or for longer than a blow, which is
## looked at on its own.
const APART: Array[StringName] = [&"frozen_puck", &"big_hit", &"spare_hat", &"nice_assist"]
## A room for shoves, in tiles across, and where in it who shoves stands.
const ROOM: float = 16.0
const SHOVES_AT: float = 4.0

## How its figure is drawn as it begins another ability with nothing before it ([method _as_drawn]).
var _begun: Array[Variant] = []


func before_all() -> void:
	super()
	_of_class(&"enforcer", SEED)


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_tick_frames = 1  # what is told is the same however smoothly it is shown
	_check_cards(TABLE.SEEN)


## It stays where it stands, with the tank behind it here, and after the use does nothing of itself.
func _make_ready(_ability: StringName) -> void:
	_fighter().damage = DEALS
	_fighter().attack_range = Battle.MELEE_REACH
	_fighter().attack_interval = NEVER


## One that is moved is told by how far off the wall it comes to be, whatever the room is wide.
func _watched(ability: StringName) -> Array[String]:
	var wall: float = _sim.expedition.chamber().floor_columns().y
	var moved: Dictionary[String, String] = {}
	for foe: Combatant in _battle.monsters.slice(0, 3):
		for place: int in 3:
			var off: float = place * Battle.MIN_SPACING
			var by: String = "%s is moved " % _name_of(foe.id)
			var to: String = "to the wall" if place == 0 else "to %.1f off the wall" % off
			moved["%s%+.1f" % [by, wall - off - foe.x]] = by + to
	var told: Array[String] = []
	for line: String in super(ability):
		for by: String in moved:
			line = line.replace(by, moved[by])
		told.append(line)
	return told


# --- R3 ------------------------------------------------------------------------


## Each move as its card is shown, bare and with its five augments.
func test_r3_each_move_is_seen_on_its_beat() -> void:
	for all: bool in [false, true]:
		var augments: Array[StringName] = []
		if all:
			augments = _five_of_each()
		_fight(augments)
		await _check_slap_shot(all)
		await _check_into_the_boards(all)
		await _check_drop_the_gloves(all)
		await _check_hat_trick(all)
	_fight()
	await _check_one_that_has_lost()
	await _check_it_picks_the_next()


## The stick goes back while ice runs out past the last of them and a pane comes up at its end. At
## each blow the puck is among them, on its way out, back and out again, and off the glass with a
## BANG; the third throws them far higher. Then it is home, and all of it gone.
func _check_slap_shot(all: bool) -> void:
	var from: int = _play_its_windup(SLAP)
	var foes: Array[int] = _first_three()
	var near: float = _feet_of(foes[0]).x
	var far: float = _feet_of(foes[2]).x
	assert_eq(_its_pose(), &"wind", "the stick goes back")
	assert_lt(_lit(await _snap(), _past(far)), 80, "a pane of glass is on its way up")
	_play_into(from)
	assert_gt(_ice_ends(), far + 16.0, "ice has run out past the last of them")
	assert_gt(_lit(await _snap(), _past(far)), 120, "and the glass stands at its end")
	var stick: float = _feet_of(_user).x + EnforcerPuck.LIES.x
	assert_almost_eq((await _puck_at()).x, stick, 1.0, "the puck is on the ice yet")
	var blows: Array[int] = [3, 7, 12]
	if all:
		blows = [3, 5, 7, 12, 16]
	var high: Dictionary[int, float] = {}
	for blow: int in blows:
		_play_into(from + blow)
		if blow == 5:
			await _check_deflection(foes)
			continue
		var what: String = "slap_shot, %d" % blow
		await _check_seen_at(foes, what)
		var at: Vector2 = await _puck_at()
		assert_between(at.x, near - A_FRAME, far + A_FRAME, "%s: the puck is among them" % what)
		if blow == 12 and all:
			await _check_the_bar(foes)
		_play_frames()
		var goes: float = (await _puck_at()).x - at.x
		if blow == 7:
			assert_lt(goes, -4.0, "%s: on its way back" % what)
		else:
			assert_gt(goes, 4.0, "%s: and goes on" % what)
			assert_eq(_its_pose(), &"up", "%s: its stick has gone through" % what)
		high[blow] = _thrown_up(foes)
	assert_gt(high[3], 1.0, "each blow has them off their feet")
	assert_gt(high[12], 2.0 * high[3], "and the big one far more")
	if all:
		await _check_splinters_and_frost(from, foes)
	_play_into(from + (44 if all else 20))
	await _check_it_is_over(SLAP)


## The puck has come to the first of them, and goes on at an angle: the blow is seen on that one and
## on nobody else.
func _check_deflection(foes: Array[int]) -> void:
	assert_eq(_word_said(), "BANG", "it has been off the glass")
	var over: Dictionary[Vector2i, Color] = await _over_figures()
	assert_gt(_bright(over, _about(foes[0], 7)), 12, "the puck flies off the first of them")
	for i: int in [1, 2]:
		assert_lt(_bright(over, _about(foes[i], 7)), 6, "enemy %d is too far off" % (i + 1))
	var at: Vector2 = await _puck_at()
	assert_almost_eq(at.x, _feet_of(foes[0]).x, 2.0 * A_FRAME, "and is there")
	_play_frames(4)
	assert_gt(at.y - (await _puck_at()).y, 6.0, "on its way up")


## A frame of light stands round the last of them, and round no other.
func _check_the_bar(foes: Array[int]) -> void:
	_play_frames(3)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for i: int in 3:
		var foot := Vector2i(roundi(_feet_of(foes[i]).x), _floor_row())
		var over_it := Rect2i(foot - Vector2i(14, 34), Vector2i(29, 22))
		var bar: int = _longest_row(drawn, over_it, Color.WHITE)
		assert_eq(bar >= 14, i == 2, "the bar of a goal over enemy %d: %d" % [i + 1, bar])


## Splinters stick in each of them for a while, and ice stands round their feet for as long as they
## are slow.
func _check_splinters_and_frost(from: int, foes: Array[int]) -> void:
	_play_into(from + 20)
	var stuck: Dictionary[Vector2i, Color] = await _over_figures()
	_play_into(from + 24)
	var after: Dictionary[Vector2i, Color] = await _over_figures()
	for id: int in foes:
		var gone: int = _bright(stuck, _about(id, 8)) - _bright(after, _about(id, 8))
		assert_gt(gone, 8, "splinters stick in %s, and then no more" % _name_of(id))
	_play_into(from + 42)
	after = await _over_figures()
	for id: int in foes:
		var ice: Array[Color] = [EnforcerFrost.ice_of(_tone())]
		assert_gt(_lit(after, _about(id, 16), ice), 12, "ice round the feet of %s" % _name_of(id))


## It is at the nearest of them with its shoulder, and they all go ahead of it, as far as the glass,
## which has them flat, one on top of the other. Then each is beside the next at its own place, and
## the Enforcer home.
func _check_into_the_boards(all: bool) -> void:
	var from: int = _play_its_windup(BOARDS)
	var foes: Array[int] = _first_three()
	var wall: float = _sim.expedition.chamber().floor_columns().y * World.TILE
	_play_into(from)
	assert_gt(_lit(await _snap(), _past(wall - 10.0)), 120, "glass stands at the end of the room")
	await _check_seen_at(foes, "into_the_boards, 0")
	var were: Array[int] = _in_line(foes)
	assert_between(were[1] - were[0], 8, 24, "its shoulder is at the nearest")
	for after: int in range(1, 6):
		_play_into(from + after)
		var are: Array[int] = _in_line(foes)
		for i: int in 4:
			assert_gte(are[i], were[i] - 1, "%d: nobody comes back" % after)
			assert_true(i == 0 or are[i] >= are[i - 1] - 1, "%d: ahead of it, in line" % after)
		assert_between(are[1] - are[0], 8, 24, "%d: its shoulder is at them" % after)
		were = are
	_play_into(from + 6)
	await _check_seen_at(foes, "into_the_boards, 6")
	if all:
		await _check_sticks_are_tapped()
	_play_into(from + 7)
	_check_they_are_flat(foes, wall)
	if all:
		await _check_the_pane_and_the_other_shoulder(from, foes, wall)
	_play_into(from + (26 if all else 14))
	var stand: Array[int] = _in_line(foes)
	for i: int in 3:
		var place: float = wall - (2 - i) * Battle.MIN_SPACING * World.TILE
		assert_almost_eq(float(stand[i + 1]), place, 1.5, "enemy %d is at its place" % (i + 1))
		var size: Vector2 = _world.character(foes[i]).loans.squeezed
		assert_eq(size, Vector2.ONE, "enemy %d has its size" % (i + 1))
	assert_true(_is_itself(), "the Enforcer is home")
	_play_into(from + (30 if all else 18))
	await _check_it_is_over(BOARDS)


## [param those] are narrow and tall, at the glass past column [param wall].
func _check_they_are_flat(those: Array[int], wall: float) -> void:
	for id: int in those:
		var size: Vector2 = _world.character(id).loans.squeezed
		assert_lt(size.x, 0.5, "%s is flat against the glass" % _name_of(id))
		assert_gte(size.y, 1.0, "%s is no smaller for that" % _name_of(id))
		assert_almost_eq(float(_mid(id).x), wall, 14.0, "%s is there" % _name_of(id))


## A stick at the feet of each of its side.
func _check_sticks_are_tapped() -> void:
	var over: Dictionary[Vector2i, Color] = await _over_figures()
	for hero: Combatant in _battle.heroes:
		var before_it := Rect2i(_mid(hero.id).x + 4, _floor_row() - 16, 14, 17)
		assert_gt(_lit(over, before_it), 12, "one for the %s" % hero.def_id)


## The pane comes down on them in three lots, while they are held flat. At the third it has the
## nearest with its other shoulder: that one is thrown the way it goes home, and the others stay.
func _check_the_pane_and_the_other_shoulder(from: int, foes: Array[int], wall: float) -> void:
	for lot: int in [10, 13, 16]:
		_play_into(from + lot - 1)
		var falls := Rect2i(roundi(wall) - 30, _floor_row() - 62, 60, 34)
		assert_gt(_lit(await _over_figures(), falls), 3, "%d: pieces of the glass fall" % lot)
		_play_into(from + lot)
		await _check_seen_at(foes, "into_the_boards, %d" % lot)
	assert_between(_mid(_user).x - _mid(foes[0]).x, 0, 24, "it comes at the nearest from behind")
	_play_into(from + 18)
	assert_lt(_off_its_place(foes[0]).x, -6.0, "which is thrown its way")
	assert_lt(_off_its_place(foes[0]).y, -6.0, "and up")
	_play_into(from + 20)
	_check_they_are_flat(_first_three().slice(1), wall)


## Its gloves fly off, and it is beside the first of them, whom it has with a fist at each blow.
## The sixth has that one up in the air. It goes home, and has its gloves again.
func _check_drop_the_gloves(all: bool) -> void:
	var from: int = _play_its_windup(GLOVES)
	var first: int = _first_three()[0]
	assert_eq(_its_pose(), &"bare", "its gloves are off")
	_play_into(from - 1)
	var round_it := Rect2i(_mid(_user).x - 40, _floor_row() - 50, 80, 45)
	assert_gt(_lit(await _over_figures(), round_it), 60, "and in the air")
	for blow: int in [2, 4, 6, 8, 10]:
		_play_into(from + blow)
		assert_between(_mid(first).x - _mid(_user).x, 10, 28, "%d: it is beside it" % blow)
		await _check_a_punch(first, blow)
	_play_into(from + 13)
	assert_gt(_bright(await _over_figures(), _about(first, 7)), 9, "the sixth is at it as well")
	if all:
		await _check_both_fists(from)
	else:
		_play_into(from + 16)
		assert_lt(_off_its_place(first).y, -24.0, "the sixth has it up in the air")
		_play_into(from + 22)
		assert_almost_eq(_off_its_place(first), Vector2.ZERO, Vector2.ONE, "and down again")
		assert_true(_is_itself(), "the Enforcer is home, its gloves on")
	_play_into(from + (46 if all else 30))
	await _check_it_is_over(GLOVES)


## The blow at tick [param blow] is a light on enemy [param id], and on no other.
func _check_a_punch(id: int, blow: int) -> void:
	var now: Dictionary[Vector2i, Color] = await _over_figures()
	var lit: Dictionary[int, int] = {}
	for foe: int in _first_three():
		lit[foe] = _bright(now, _about(foe, 7))
	_play_into(_sim.tick + 1)
	now = await _over_figures()
	for foe: int in lit:
		var gone: int = lit[foe] - _bright(now, _about(foe, 7))
		var what: String = "drop_the_gloves, %d: %s, %d" % [blow, _name_of(foe), gone]
		assert_eq(gone > 3, foe == id, what)


## With all that can be taken: the first of them has its shirt over its head until it can strike
## again, and its helmet lies on the ice. It is kept up in the air by five more, and the next one
## has three in between, with the Enforcer between the two of them. The last blow has a tooth out.
func _check_both_fists(from: int) -> void:
	var foes: Array[int] = _first_three()
	for blow: int in [15, 16, 17, 18, 19, 20, 21, 23, 26]:
		_play_into(from + blow)
		var whose: int = foes[1 if blow in [16, 18, 20] else 0]
		await _check_a_punch(whose, blow)


## A goal comes up behind them as the stick goes back. At each shot the puck is in the nearest of
## them and then in the net, and one more lamp is on. It rains hats on all of them then, and those
## lie there until all of it goes.
func _check_hat_trick(all: bool) -> void:
	var from: int = _play_its_windup(HATS)
	var foes: Array[int] = _first_three()
	var goal: Rect2i = _past(_feet_of(foes[2]).x)
	assert_eq(_its_pose(), &"wind", "the stick goes back")
	_play_into(from)
	assert_gt(_lit(await _snap(), goal), 200, "a goal stands behind the last of them")
	var goals: Array[int] = [3, 8, 13]
	if all:
		goals.append(18)
	for i: int in goals.size():
		_play_into(from + goals[i])
		await _check_a_goal(foes[0], "hat_trick, %d" % goals[i])
		_play_into(from + goals[i] + 4)
		var red: int = _lit(await _snap(), goal, [EnforcerGoal.RED, EnforcerGoal.DARK_RED])
		if i == 3:
			assert_gt(red, 40, "one big lamp for the fourth")
		else:
			var on: int = 0 if all and i == 2 else i + 1  # they go out for the fourth
			assert_eq(red, 9 * on, "%d of its lamps on" % on)
	var lots: Array[int] = [19, 22, 25, 28]
	if all:
		lots.append_array([31, 34, 37, 40])
	for lot: int in lots:
		_play_into(from + lot)
		await _check_seen_at(foes, "hat_trick, %d" % lot)
		for id: int in foes:
			var size: Vector2 = _world.character(id).loans.squeezed
			assert_gt(size.x, 1.1, "%d: one comes down on %s" % [lot, _name_of(id)])
	_play_into(from + (45 if all else 33))
	assert_eq(_its_pose(), &"up", "it has its stick up")
	var near: int = roundi(_feet_of(foes[0]).x)
	var ice := Rect2i(near - 20, _floor_row() - 14, goal.position.x - near + 20, 14)
	var lie: int = _lit(await _snap(), ice) - _lit(await _over_figures(), ice)
	assert_gt(lie, 100, "and hats lie on the ice")
	if all:
		await _check_spare_hats(from)
	_play_into(from + (72 if all else 40))
	await _check_it_is_over(HATS)


## The puck is in enemy [param id], and has it off its feet, and nobody else.
func _check_a_goal(id: int, what: String) -> void:
	assert_gt(_bright(await _over_figures(), _about(id, 8)), 5, "%s: it goes through it" % what)
	var at: Vector2 = await _puck_at()
	assert_almost_eq(at.x, _feet_of(id).x, 2.0 * A_FRAME, "%s: the puck is there" % what)
	_play_frames(3)
	assert_eq(_thrown(), [id] as Array[int], "%s: and has that one off its feet" % what)
	_play_into(_sim.tick + 2)
	assert_eq(_word_said(), "GOAL", what)


## Each of its side has one on its head for as long as the shield that came with it.
func _check_spare_hats(from: int) -> void:
	for after: int in [52, 68, 70]:
		_play_into(from + after)
		var over: Dictionary[Vector2i, Color] = await _over_figures()
		for hero: Combatant in _battle.heroes:
			var on_it := Rect2i(_mid(hero.id).x - 9, _floor_row() - 46, 19, 28)
			var what: String = "%d: a hat on the %s" % [after, hero.def_id]
			assert_eq(_lit(over, on_it) > 8, after < 69, what)


## One that is down before the sixth blow has lost: the Enforcer puts its arms up, and has its
## gloves again.
func _check_one_that_has_lost() -> void:
	_play_a_move(GLOVES, 6)
	var over_its_head := Rect2i(_mid(_user).x - 12, _floor_row() - 38, 25, 11)
	assert_eq(_lit(await _over_figures(), over_its_head), 0, "its fists are down")
	_fell(_first_three()[0])
	_play_to(_sim.tick + 2)
	assert_gt(_lit(await _over_figures(), over_its_head), 12, "and up, over one that is down")
	_play_to(_sim.tick + 9)
	assert_true(_is_itself(), "it is home soon, its gloves on")
	_play_to(_sim.tick + 6)
	await _check_it_is_over(GLOVES)
	_let_it_be()


## With the first of them gone the next goal is for the next one: the line of the shot turns to
## that one before it, and the puck goes there.
func _check_it_picks_the_next() -> void:
	var from: int = _play_its_windup(HATS)
	var foes: Array[int] = _first_three()
	_play_to(from + 4)
	_fell(foes[0])
	_play_to(from + 6)
	var stick := Vector2(_feet_of(_user).x + 20.0, _floor_row() - 2.0)
	var lines: Array[Color] = [_tone().dim.lerp(_tone().colour, EnforcerLook.UNDER_GLOW)]
	var line: int = _lit_along(await _snap(), stick, Vector2(_mid(foes[1])), lines)
	assert_gt(line, 6, "a line from the puck to the next of them")
	_play_into(from + 8)
	await _check_a_goal(foes[1], "the second goal, with the first of them gone")


## A landing of a use that came in a stretch the game skipped is seen where it lands, and none of
## it behind the Enforcer: bare, and with what can be taken.
func test_r3_what_lands_unannounced_is_in_its_place() -> void:
	var rest: Array[StringName] = _five_of_each()
	rest.assign(rest.filter(func(id: StringName) -> bool: return not APART.has(id)))
	var none: Array[StringName] = []
	for augments: Array[StringName] in [none, rest]:
		_fight(augments)
		for ability: StringName in [SLAP, BOARDS, GLOVES]:
			await _check_what_lands_unannounced(ability)
	await _check_goals_unannounced()
	_fight(_five_of_each())
	for ability: StringName in [SLAP, BOARDS, HATS]:
		await _check_all_of_it_is_seen("%s, unannounced" % ability, _skips.bind(ability))


## The goals of a use that the game skipped go through the nearest of them, whichever way the fight
## goes. Its hats come from all sides, the party's from behind the Enforcer.
func _check_goals_unannounced() -> void:
	for way: int in [1, -1]:
		_stand_apart(HATS)
		if way < 0:
			_turn_about()
		var used: int = _skip_its_use(HATS)
		for blow: int in [3, 8, 13]:
			_play_into(used + blow)
			var what: String = "hat_trick, unannounced, facing %d, %d" % [way, blow]
			await _check_a_goal(_first_three()[0], what)
		_let_it_be()


## A guardian is thrown by none of them, nor turned over, nor flattened: it only shudders, each time
## it is struck. It is shoved to the glass with the others, and stands at its place else.
func test_r3_a_guardian_stays_on_its_feet() -> void:
	for all: bool in [false, true]:
		var augments: Array[StringName] = []
		if all:
			augments = _five_of_each()
		_fight(augments)
		var guardian: Combatant = _battle.monsters[0]
		guardian.def_id = &"slime_king"
		_world.cast.remove(guardian.id)
		_world.guardians.note(_sim)
		_play_frames()
		for ability: StringName in _four:
			_stand_apart(ability)
			var from: int = _cast(ability).tick
			var figure := _world.character(guardian.id).get_node(^"Mirror") as Node2D
			var high: float = 0.0
			while _sim.tick < from + ALL_LANDED:
				_play_frames()
				var off: Vector2 = _off_its_place(guardian.id)
				var is_shoved: bool = ability == BOARDS and _sim.tick < from + 30
				high = maxf(high, -off.y + absf(figure.rotation) * 20.0)
				var what: String = "%s, %d" % [ability, _sim.tick - from]
				assert_true(is_shoved or absf(off.x) < 6.0, "%s: it is at its place" % what)
				assert_lt(absf(off.y), 6.0, "%s: on its feet" % what)
				assert_lt(absf(figure.rotation), 0.35, "%s: upright" % what)
				var size: Vector2 = _world.character(guardian.id).loans.squeezed
				assert_almost_eq(size, Vector2.ONE, Vector2.ONE * 0.05, "%s: its size" % what)
			assert_gt(high, 1.0, "%s: it shudders" % ability)
			_let_it_be()


# --- R4 ------------------------------------------------------------------------


func test_r4_it_lets_go() -> void:
	_tick_frames = 1
	for ability: StringName in _four:
		_fight(_five_of_each())
		await _check_it_lands_without_it(ability)
		_check_it_steps_and_strikes(ability)
		_check_the_party_goes_on(ability)
		var another: StringName = SLAP if ability == HATS else HATS
		_fight(_five_of_each())
		_stand_apart(another)
		_begins(another)
		_begun = _as_drawn()
		_let_it_be()
		_check_it_lets_go(ability, MOMENTS[ability], another)


## Its figure is its own again, unless it has begun another ([param slack]): then it is as that has
## it in its first frame, and nothing before that shows.
func _check_it_is_whole(what: String, slack: float = 0.0) -> void:
	if slack == 0.0:
		super(what)
	else:
		assert_eq(_as_drawn(), _begun, "%s: it is as that has it" % what)


## How its figure is drawn now: how far from its place, how much it is turned and squeezed, in which
## pose, and whether its puck is on the ice.
func _as_drawn() -> Array[Variant]:
	var sprite: CharacterSprite = _world.character(_user)
	var turned: float = snappedf((sprite.get_node(^"Mirror") as Node2D).rotation, 0.05)
	var off: Vector2 = _off_its_place().round()
	return [off, turned, sprite.loans.squeezed, sprite.look.pose, sprite.companion.taken]


## What [param ability] still lands after the Enforcer is stunned or has fallen is seen on each of
## those it reaches.
func _check_it_lands_without_it(ability: StringName) -> void:
	for falls: bool in [false, true]:
		_play_a_move(ability, 0)
		var cut: Callable = _stunned
		if falls:
			cut = _strike.bind(_battle.monsters[0], _fighter(), ENDLESS)
		await _check_all_of_it_is_seen("%s, %s" % [ability, "fallen" if falls else "stunned"], cut)


## After [param begins] every landing of the move that is under way is seen at each of those it
## reaches: at an enemy as it lands, at an ally soon.
func _check_all_of_it_is_seen(what: String, begins: Callable) -> void:
	begins.call()
	_shown.clear()
	var expected: Dictionary[String, Vector2i] = {}  # whom something is to be seen at, and by when
	for later: int in ALL_LANDED * _tick_frames:
		var before: int = _shown.size()
		_play_frames()
		for shown: Shown in _shown.slice(before):
			for id: int in shown.reached:
				var lands: String = "%s's effect %d" % [what, shown.landing.target_id]
				var soon: int = 0 if _foe_ids().has(id) else FLOWN
				expected["%s: seen at %s" % [lands, _name_of(id)]] = Vector2i(id, _sim.tick + soon)
		if expected.is_empty():
			continue
		var over: Dictionary[Vector2i, Color] = await _over_figures()
		for at: String in expected.keys():
			var id: int = expected[at].x
			var on_it := Rect2i(_mid(id) - Vector2i(11, 24), Vector2i(23, 36))
			var is_seen: bool = _lit(over, on_it) > 0
			if is_seen or _sim.tick >= expected[at].y:
				assert_true(is_seen, at)
				expected.erase(at)
	assert_gt(_shown.size(), 1, "%s: it lands" % what)
	_let_it_be()


## The calm fight, wide apart, with the use of [param ability] in a stretch the game skipped.
func _skips(ability: StringName) -> void:
	_stand_apart(ability)
	_skip_its_use(ability)


## In the middle of [param ability] the fight walks the Enforcer a step and has it strike one who is
## in its reach: nothing of the move ends but the pose it would strike in, and at its end the
## Enforcer is whole.
func _check_it_steps_and_strikes(ability: StringName) -> void:
	var middle: int = MOMENTS[ability][1]
	_play_a_move(ability, middle)
	_fighter().x += 0.5
	_battle.monsters[2].x = _fighter().x + 1.0
	_fighter().state = Combatant.State.IDLE
	_fighter().ready_tick = _battle.tick
	_heard.clear()
	var used: int = _sim.tick - middle
	for later: int in 5:
		_play_tick()
		var what: String = "%s, a step and a strike, %d" % [ability, later]
		assert_eq(_acts_of(GOES_ON[ability]).size(), 1, "%s: it goes on" % what)
		if ability in [SLAP, HATS] and _fighter().state == Combatant.State.WINDUP:
			assert_eq(_its_pose(), &"", "%s: it is not held in a pose" % what)
	var strikes := func(event: SimEvent) -> bool: return event.kind == SimEvent.Kind.ATTACK_STARTED
	assert_true(_heard.any(strikes), "%s: (it strikes)" % ability)
	_play_to(used + 74)
	assert_eq(_drawer().acts().size(), 0, "%s: it comes to its end" % ability)
	_check_it_is_whole("%s: after a step and a strike" % ability)


## The fight is won in the middle of [param ability], the party walks on, and soon nothing of it is
## left where the enemies stood.
func _check_the_party_goes_on(ability: StringName) -> void:
	var middle: int = MOMENTS[ability][1]
	_play_a_move(ability, middle)
	for hero: Combatant in _battle.heroes:
		hero.health = hero.max_health
	_fell_all()
	var stood: float = _sim.expedition.x
	for later: int in 12:
		_play_tick()
	assert_gt(absf(_sim.expedition.x - stood), 0.5, "%s: (the party walks on)" % ability)
	assert_eq(_drawer().acts().size(), 0, "%s: and nothing of it goes on" % ability)
	assert_false((_drawer() as EnforcerDrawer).ice.visible, "%s: nor its ice" % ability)


# --- What is seen --------------------------------------------------------------


## Plays the calm fight, wide apart, into the wind-up of [param ability]. The tick of its use.
func _play_its_windup(ability: StringName) -> int:
	_stand_apart(ability)
	var began: int = _cast(ability, SimEvent.Kind.ABILITY_STARTED).tick
	return began + Combatant.seconds_to_ticks(Content.ability(ability).windup)


## Nothing of [param ability] is seen any more, and the Enforcer is whole.
func _check_it_is_over(ability: StringName) -> void:
	assert_eq((await _snap()).size(), 0, "%s: all of it is gone" % ability)
	assert_eq(_drawer().acts().size(), 0, "%s: and over" % ability)
	assert_false((_drawer() as EnforcerDrawer).ice.visible, "%s: the ice has melted" % ability)
	_check_it_is_whole("%s: at its end" % ability)


## What lies over the figures: the glass, the goal and the hats on the ice are behind them.
func _over_figures() -> Dictionary[Vector2i, Color]:
	var behind: Node2D = _drawer().get_node("Behind")
	behind.visible = false
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	behind.visible = true
	return drawn


## The middle of fighter [param id] as it is drawn now: these moves throw them about.
func _mid(id: int) -> Vector2i:
	var sprite: CharacterSprite = _world.character(id)
	var figure := sprite.get_node(^"Mirror") as Node2D
	var middle: Vector2 = _drawer().middle_of(id) - sprite.position
	return Vector2i((sprite.position + figure.transform * middle).round())


func _first_three() -> Array[int]:
	var found: Array[int] = []
	found.assign(_foe_ids().slice(0, 3))
	return found


## The columns that the Enforcer and then each of [param foes] are drawn in.
func _in_line(foes: Array[int]) -> Array[int]:
	var found: Array[int] = [_mid(_user).x]
	for id: int in foes:
		found.append(_mid(id).x)
	return found


## The box past column [param far] in which the glass or the goal stands.
func _past(far: float) -> Rect2i:
	return Rect2i(roundi(far) + 14, _floor_row() - 40, 60, 40)


## The last column of the ice that lies there now.
func _ice_ends() -> float:
	var ends: float = -INF
	var ice: EnforcerIce = (_drawer() as EnforcerDrawer).ice
	if ice.visible:
		for pixel: Vector2 in ice.pixels():
			ends = maxf(ends, pixel.x)
	return ends


func _its_pose() -> StringName:
	return _world.character(_user).look.pose


## The middle of the puck, by its under side, which nothing else has the colour of; far off if it
## isn't seen.
func _puck_at() -> Vector2:
	var seen: Dictionary[Vector2i, Color] = _only(
		await _snap(), EVERYWHERE, [EnforcerPuck.under_side(_tone())]
	)
	var middle := Vector2.ZERO
	for place: Vector2i in seen:
		middle += Vector2(place) / seen.size()
	return middle if not seen.is_empty() else Vector2(-1000.0, -1000.0)


## How high each of [param foes] is thrown at least, from now to the end of the next tick.
func _thrown_up(foes: Array[int]) -> float:
	var high: Dictionary[int, float] = {}
	var until: int = _sim.tick + 1
	while _sim.tick < until or _tick_frame != 0:
		for id: int in foes:
			high[id] = maxf(high.get(id, 0.0) as float, -_off_its_place(id).y)
		_play_frames()
	return high.values().min()


## The longest unbroken run of [param colour] in a row of [param box].
static func _longest_row(drawn: Dictionary[Vector2i, Color], box: Rect2i, colour: Color) -> int:
	var longest: int = 0
	for y: int in range(box.position.y, box.end.y):
		var run: int = 0
		for x: int in range(box.position.x, box.end.x):
			run = run + 1 if drawn.get(Vector2i(x, y), Color.BLACK) == colour else 0
			longest = maxi(longest, run)
	return longest


# --- R8 ------------------------------------------------------------------------


## On the way to another area the heroes that have poses come into its light one figure a frame,
## each as it is seen first. One that is held before its turn is lit then, and none is lit twice.
func test_r8_one_pose_is_lit_a_frame() -> void:
	var posed: Array[StringName] = []
	for class_id: StringName in Content.hero_class_ids():
		if not HeroLooks.poses_for(class_id).is_empty():
			posed.append(class_id)
	assert_true(posed.has(&"enforcer"), "(it has poses)")
	for classes: Array[StringName] in class_parties(posed).slice(1):
		_sim = full_party(classes, 1)
		_build_world()
		for i: int in 30:
			_frame(0)  # they come into the light of where they are
		_check_a_crossing()
		for hero: Hero in _sim.party.heroes:
			_check_one_held_before_its_turn(_world.character(hero.id), hero.class_id)


func _check_a_crossing() -> void:
	const TO: StringName = &"claypits"
	_sim.expedition.travel.open[TO] = true
	_sim.set_destination(TO, 1)
	for i: int in _step_limit:
		_sim.step()
		if _sim.expedition.state == Expedition.State.JOURNEYING:
			break
	DeepglowRim._kept.clear()
	var most: int = 0
	var in_all: int = 0
	while _sim.expedition.state == Expedition.State.JOURNEYING:
		var before: int = _figures_lit()
		_frame(1)
		most = maxi(most, _figures_lit() - before)
		in_all += _figures_lit() - before
		for hero: Hero in _sim.party.heroes:
			if _world.character(hero.id).area == TO:
				_check_it_is_in_its_light(_world.character(hero.id), hero.class_id)
	assert_eq(most, 1, "%s: one figure a frame" % _who_they_are())
	var figures: int = 0
	for hero: Hero in _sim.party.heroes:
		var sprite: CharacterSprite = _world.character(hero.id)
		assert_eq(sprite.area, TO, "the %s is in the new area's light" % hero.class_id)
		figures += HeroPoses.of(hero.class_id, sprite.look._sheet).size()
	assert_eq(in_all, figures, "%s: each of them before they are there" % _who_they_are())


## [param sprite] comes into another light and is held in a pose at once: that is lit there and
## then, no other in that frame, and the others in those that follow, each once.
func _check_one_held_before_its_turn(sprite: CharacterSprite, class_id: StringName) -> void:
	var poses: Array[StringName] = HeroPoses.of(class_id, sprite.look._sheet).keys()
	if poses.size() < 2:
		return
	var before: int = _figures_lit()
	sprite.area = &"old_crypt"
	assert_eq(_figures_lit() - before, 1, "%s: what is seen of it is lit" % class_id)
	sprite.hold_pose(poses[-1])
	assert_eq(_figures_lit() - before, 2, "%s: and what it is held in" % class_id)
	_check_it_is_in_its_light(sprite, class_id)
	_frame(0)
	assert_eq(_figures_lit() - before, 2, "%s: and no other in that frame" % class_id)
	for i: int in 2 * poses.size():
		_frame(0)
	assert_eq(_figures_lit() - before, poses.size(), "%s: and each other, once" % class_id)


## Each part of [param sprite] is drawn as it is in its pose now, in the light of its area.
func _check_it_is_in_its_light(sprite: CharacterSprite, class_id: StringName) -> void:
	var look: SpriteLook = sprite.look
	var light: Color = Deepglow.ramp(sprite.area)[DeepglowRim.CAVE_STEP]
	var made: int = DeepglowRim.made
	var worn: Dictionary[StringName, Texture2D] = DeepglowRim.parts(
		look.drawn_sheet, look.rim, light
	)
	assert_eq(DeepglowRim.made, made, "%s: it has been lit" % class_id)
	var body: Texture2D = (sprite.get_node(^"Mirror/Rig/body") as Sprite2D).texture
	assert_eq(body, worn[&"body"], "%s: drawn in the light of %s" % [class_id, sprite.area])


## How many figures of heroes, each pose one, have been drawn in an area's light yet.
func _figures_lit() -> int:
	var found: int = 0
	for key: String in DeepglowRim._kept:
		var is_lit: bool = not key.ends_with(" " + Color.BLACK.to_html(false))
		found += int(key.begins_with(CharacterSprite.HEROES_DIR) and is_lit)
	return found


func _who_they_are() -> String:
	var names: Array = _sim.party.heroes.map(func(hero: Hero) -> StringName: return hero.class_id)
	return ", ".join(names)


# --- R9 ------------------------------------------------------------------------


## Whoever is shoved to a wall takes the first free place from it, the farthest first, and none
## comes nearer to who shoves than it stood. One that comes to no wall is moved as far as it says.
func test_r9_side_by_side_at_the_wall() -> void:
	var far: float = 24.0
	var row: Array[float] = [13.6, 14.2, 14.8, 15.4, 16.0]
	_check_shoved([6.0, 6.6, 7.2, 7.8, 8.4], far, row, "five to the wall")
	_check_shoved([7.2, 6.0, 8.4, 6.6, 7.8], far, [14.8, 13.6, 16.0, 14.2, 15.4], "in their order")
	_check_shoved([12.0, 12.6, 13.2, 14.8, 15.4], 1.5, [13.5, 14.1, 14.7, 15.4, 16.0], "by less")
	_check_shoved([9.0], far, [16.0], "one alone")
	_check_shoved([6.0, 7.0, 16.0], far, [14.8, 15.4, 16.0], "one of them there already")
	_check_shoved(
		[7.0, 7.5, 16.0], 9.0, [14.8, 15.4, 16.0], "one there that it does not reach", 4.0
	)
	_check_shoved([15.7, 15.8, 16.0], far, [15.7, 15.8, 16.0], "none comes nearer")
	_check_shoved([6.0, 6.2, 9.0], 1.5, [7.5, 7.7, 10.5], "to no wall")
	var small := Vector2(4.0, 6.0)  # two tiles, for five
	_check_shoved([4.2, 4.4, 4.6, 4.8, 5.0], far, [4.2, 4.5, 5.0, 5.5, 6.0], "no room", 0.0, small)


## Enemies that stand at [param stood], in tiles, are at [param stand] once they are shoved
## [param tiles], those within [param radius] of who does it (0: all), in a room from wall to wall
## of [param walls]: whether they stood or walked, and the same the other way about.
func _check_shoved(
	stood: Array[float],
	tiles: float,
	stand: Array[float],
	what: String,
	radius: float = 0.0,
	walls: Vector2 = Vector2(0.0, ROOM)
) -> void:
	for way: float in [1.0, -1.0]:
		for state: Combatant.State in [Combatant.State.IDLE, Combatant.State.MOVING]:
			var hero := Combatant.from_hero(Content.hero_class(_class), 1, 0)
			var foes: Array[Combatant] = []
			for i: int in stood.size():
				var id: int = Expedition.FIRST_MONSTER_ID + i
				foes.append(Combatant.from_monster(make_monster_def(), 1, id))
			var ends: Vector2 = walls * way
			var battle := Battle.new([hero], foes, ends.x, ends.y, way > 0.0, SimRng.new(SEED))
			hero.x = SHOVES_AT * way
			for i: int in stood.size():
				foes[i].x = stood[i] * way
				foes[i].state = state
			var shove := AbilityEffect.new()
			shove.does = AbilityEffect.Does.PUSH
			shove.lands = AbilityEffect.Lands.ENEMIES
			shove.push_tiles = tiles
			shove.radius = radius
			var ability := AbilityDef.new()
			ability.effects = [shove]
			BattleAbilities.land(battle, hero, ability, shove, foes[0], 0)
			var said: String = "%s, %+.0f, %s" % [what, way, Combatant.State.find_key(state)]
			for i: int in stood.size():
				assert_almost_eq(foes[i].x * way, stand[i], 0.001, "%s: enemy %d" % [said, i + 1])

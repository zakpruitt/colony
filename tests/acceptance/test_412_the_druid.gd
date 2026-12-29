extends HeroCardsFixture
## Acceptance tests for specs/412-the-druid/spec.md: what its cards say is so in a fight (R2), each
## move is seen on its beat (R3) and lets go of its figure (R4), the showcase plays all four (R6)
## and no move makes or reads anything in a fight (R7). What that walk through the moves goes past
## is in test_412_the_druid_up_close, R8 too. The tests over every hero hold R1, R6 and R7 as well,
## and the tables of `dev.py parties` R5.

## A fight in a wide room, whose party walks right.
const SEED: int = 10
const SEEDLING: StringName = &"seedling"
const BARKSKIN: StringName = &"barkskin"
const OAK: StringName = &"old_oak"
const STAG: StringName = &"great_stag"
## What its cards promise, second by second, is with its numbers.
const TABLE := preload("res://tests/support/classes/druid.gd")
## While what is drawn is looked at, the Druid stands hindmost, so many tiles from the wall behind
## it, its allies so far from one another in front of it, and the enemies so far from it.
const FROM_THE_WALL: float = 2.0
const BETWEEN: float = 2.0
const IN_FRONT: Array[float] = [8.5, 12.5, 16.5]
## And while the oak stands over the party, where its crown and its bough are not over them.
const OFF_THE_OAK: Array[float] = [11.0, 14.5, 18.0]
## When each is cut short: as it winds up, soon after its use, and well into what it still does.
const MOMENTS: Dictionary[StringName, Array] = {
	SEEDLING: [-1, 8, 30],
	BARKSKIN: [-1, 10, 50],
	OAK: [-1, 8, 30],
	STAG: [-1, 4, 12],
}
## The ticks in which all that any of the four has sent out has landed, and those in which what is
## still in the air at a fight's end is gone.
const ALL_LANDED: int = 68
const LIES_STILL: int = 12
## The tick after its use in which, with all its augments, a blow of it is at one enemy and
## something else of it at others: the last bite and the cloud, the horns and the marks of the
## charge.
const AT_OTHERS_TOO: Dictionary[StringName, int] = {SEEDLING: 30, STAG: 11}
## How far a guardian shudders, in pixels, and how far it is over at most.
const SHUDDERS: int = 6
const SHUDDERS_OVER: float = 0.35
const SHOWCASE: String = "res://game/dev/showcase.tscn"


func before_all() -> void:
	super()
	_of_class(&"druid", SEED)
	_apart = IN_FRONT


# --- R2 ------------------------------------------------------------------------


func test_r2_each_card_is_true() -> void:
	_check_cards(TABLE.SEEN)


func _make_ready(ability: StringName) -> void:
	TABLE.make_ready(_battle, _fighter(), ability)


func _stand_apart(ability: StringName, apart: Array[float] = _apart) -> void:
	super(ability, apart)
	var behind: float = _sim.expedition.chamber().rect.position.x + FROM_THE_WALL
	for i: int in _battle.heroes.size():
		_battle.heroes[i].x = behind + BETWEEN * (_battle.heroes.size() - 1 - i)
	for i: int in 3:
		_battle.monsters[i].x = behind + apart[i]
	for fighter: Combatant in _battle.heroes + _battle.monsters.slice(0, 3):
		_world.character(fighter.id).position.x = fighter.x * World.TILE
	_frame(0)


## [param one] and [param other] stand where the other did.
func _change_places(one: Combatant, other: Combatant) -> void:
	var stood: float = one.x
	one.x = other.x
	other.x = stood
	for fighter: Combatant in [one, other]:
		_world.character(fighter.id).position.x = fighter.x * World.TILE
	_frame(0)


## A blow falls on the one that wears the bark.
func _strike_into(ability: StringName, ticks: int) -> void:
	if ability == BARKSKIN and ticks == 19:
		_strike(_battle.monsters[0], _battle.heroes[1], 100)


# --- R3 ------------------------------------------------------------------------


## Each move as its card is shown, bare and with its five augments.
func test_r3_each_move_is_seen_on_its_beat() -> void:
	_fight()
	await _check_seedling()
	await _check_barkskin()
	await _check_old_oak()
	await _check_great_stag()
	_fight(_five_of_each())
	await _check_the_whole_seedling()
	await _check_the_whole_barkskin()
	await _check_the_whole_oak()
	await _check_the_whole_stag()


## Whatever its moves do to the others, a guardian shudders and stays on its feet, as big as it is.
func test_r3_a_guardian_stays_on_its_feet() -> void:
	_fight(_five_of_each())
	_calm()
	var guardian: Combatant = _battle.monsters[0]
	guardian.def_id = &"slime_king"
	_world.cast.remove(guardian.id)
	_world.guardians.note(_sim)
	for ability: StringName in [SEEDLING, STAG]:
		_stand_apart(ability)
		_battle.monsters[0].max_health *= 3  # the strongest, whom the horns take
		_battle.monsters[0].health = _battle.monsters[0].max_health
		var from: int = _cast(ability).tick
		var sprite: CharacterSprite = _world.character(guardian.id)
		var figure: Node2D = sprite.get_node(^"Mirror")
		var off: float = 0.0
		var over: float = 0.0
		var flat: float = 1.0
		while _sim.tick < from + 50:
			_play_frames()
			off = maxf(off, _off_its_place(guardian.id).length())
			over = maxf(over, absf(figure.rotation))
			flat = minf(flat, sprite.loans.squeezed.y)
		assert_between(off, 1.0, float(SHUDDERS), "%s: it shudders" % ability)
		assert_lt(over, SHUDDERS_OVER, "%s: and stays on its feet" % ability)
		assert_almost_eq(flat, 1.0, 0.05, "%s: as big as it is" % ability)


## A move whose use the game skipped, as after a hitch, lands where it would have, bare and with
## its five augments.
func test_r3_what_lands_unannounced_is_in_its_place() -> void:
	var bare: Array[StringName] = []
	for all: bool in [false, true]:
		_fight(_five_of_each() if all else bare)
		for ability: StringName in _four:
			await _check_what_lands_unannounced(ability)
			_stand_apart(ability)
			_skip_its_use(ability)
			await _check_what_lands_is_seen("%s, unannounced" % ability)


## The blow that fells the last enemy, which ends the fight, is seen there like any other, in that
## frame and in the next ones, and the stag runs on a little.
func test_r3_the_blow_that_wins_is_seen() -> void:
	for ability: StringName in _four:
		_fight(_five_of_each())
		_stand_apart(ability)
		var last: int = _battle.monsters[0].id
		var lands: int = _blows_to_come(ability, _cast(ability).tick)[0]
		_play_to(lands - 1)
		_last_left(last)
		_play_into(lands)
		assert_null(_battle, "%s: (the fight is over)" % ability)
		var place: Rect2i = _round(last)
		var ran: int = await _foremost()
		for later: int in 2:
			var seen: int = _lit(await _over_figures(), place)
			assert_gt(seen, 6, "%s: it is seen, %d" % [ability, later])
			_play_frames(3)
		if ability == STAG:
			assert_gt(await _foremost(), ran + 5, "it runs on")


## When the ally falls that has the plant, that stands on the floor there, grows on, opens in its
## time, and what it sends out comes: to the enemies and to each ally left.
func test_r3_a_plant_outlives_its_bearer() -> void:
	_fight([&"dandelion", &"pollen"])
	_stand_apart(SEEDLING)
	var bearer: Combatant = _battle.heroes[1]
	var from: int = _cast(SEEDLING).tick
	_play_to(from + 14)
	_strike(_battle.monsters[0], bearer, ENDLESS)
	var stands := Rect2i(roundi(_feet_of(bearer.id).x) - 14, _floor_row() - 30, 29, 30)
	var tops: Array[int] = [_floor_row() - 6]
	for beat: int in [18, 28, 32]:
		_play_to(from + beat)
		tops.append(_topmost(await _snap(), stands))
		assert_lt(tops[-1], tops[-2] - 4, "it stands on the floor and grows: %s" % str(tops))
	await _check_seen_at(_foe_ids().slice(0, 3), "the cloud")
	_play_to(from + 35)
	for id: int in _ally_ids():
		var there: bool = _lit(await _snap(), _head_of(id), [Color.WHITE]) > 2
		assert_eq(there, id != bearer.id, "a parachute at %s" % _name_of(id))
	_play_to(from + 65)
	await _check_nothing_is_left()


## When the one under the bark falls, or the fight is won, the bark falls to pieces, and what ran
## and glowed in it is gone with it.
func test_r4_nothing_runs_on_without_the_bark() -> void:
	for won: bool in [false, true]:
		_fight([&"sap", &"heartwood"])
		_stand_apart(BARKSKIN)
		var bearer: int = _battle.heroes[1].id
		_play_to(_cast(BARKSKIN).tick + 14)
		var place: Rect2i = _round(bearer)
		if won:
			_fell_all()
		else:
			_strike(_battle.monsters[0], _battle.heroes[1], ENDLESS)
		_play_tick()
		assert_gt(_lit(await _over_figures(), place), 20, "it falls to pieces where it was")
		for i: int in 3 if won else 10:  # the chips off its last blow fall for a second
			_play_tick()
		var left: int = _lit(await _over_figures(), place)
		assert_eq(left, 0, "nothing hangs in the air there (won: %s)" % won)


## All but the one of which nothing can be told by whom it is seen at ([constant AT_OTHERS_TOO]).
func _blows_to_come(ability: StringName, used: int) -> Array[int]:
	var ticks: Array[int] = super(ability, used)
	ticks.erase(used + AT_OTHERS_TOO.get(ability, 0) as int)
	return ticks


## A seed flies from the log to the weakest ally's head, and a plant comes up there and on nobody
## else. It is a step higher with each heal, opens into a flower with the last, whose light falls on
## the one below, and is gone.
func _check_seedling() -> void:
	_stand_apart(SEEDLING)
	var bearer: int = _battle.heroes[1].id
	_cast(SEEDLING, SimEvent.Kind.ABILITY_STARTED)
	_play_tick()
	var air := Rect2i(roundi(_feet_of(_user).x) + 8, _floor_row() - 80, 52, 48)
	assert_gt(_lit(await _snap(), air), 3, "a seed is in the air")
	var from: int = _cast(SEEDLING).tick
	var tops: Array[int] = []
	for beat: int in [9, 10, 19, 20, 29]:
		_play_to(from + beat)
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		tops.append(_topmost(drawn, _over_head(bearer)))
		for id: int in _ally_ids():
			var there: bool = _lit(drawn, _over_head(id)) > 0
			assert_eq(there, id == bearer, "%d: a plant on %s" % [beat, _name_of(id)])
	for step: int in [1, 3]:
		assert_lt(tops[step], tops[step - 1] - 1, "a step up at each heal: %s" % str(tops))
	var lights := Rect2i(roundi(_feet_of(bearer).x) - 8, _floor_row() - 20, 17, 16)
	assert_false(_flowers(await _snap(), bearer), "a bud, until its last heal")
	assert_eq(_lit(await _snap(), lights), 0, "and no light falls yet")
	_play_to(from + 32)
	assert_gt(_lit(await _snap(), lights), 3, "its light falls on the one below")
	_play_to(from + 34)
	assert_true(_flowers(await _snap(), bearer), "a flower as big as a head")
	await _check_none_at_enemies("the flower")
	_play_to(from + 48)
	await _check_nothing_is_left()


## With its augments another ally has a plant that steps with its own mending and opens with the
## last of it, as the first does. The first has jaws: they are at the nearest enemy at 1, 2 and 3
## seconds and back between. At 3 a cloud is at all the enemies, and each of them sneezes. The
## plants open as clocks, whose parachutes are on every head at 3.4; the first closes, and is a
## flower at 4.5.
func _check_the_whole_seedling() -> void:
	_stand_apart(SEEDLING)
	var bearer: int = _battle.heroes[1].id
	var other: int = _battle.heroes[2].id
	var enemies: Array[int] = _foe_ids().slice(0, 3)
	var from: int = _cast(SEEDLING).tick
	for bite: int in [10, 20]:
		_play_to(from + bite - 1)
		var before: int = _topmost(await _snap(), _over_head(other))
		_play_into(from + bite)
		await _check_seen_at(enemies.slice(0, 1), "the bite at %d" % bite)
		var stalk: int = _lit(await _snap(), _between(bearer, enemies[0]))
		assert_gt(stalk, 20, "%d: on a stalk from its plant" % bite)
		_play_to(from + bite + 2)
		var after: int = _topmost(await _snap(), _over_head(other))
		assert_lt(after, before - 1, "%d: the other steps too" % bite)
		if bite == 10:  # by the second the cloud is on its way
			_play_to(from + 16)
			await _check_none_at_enemies("after the bite")
			for id: int in _ally_ids():
				var there: bool = _lit(await _snap(), _over_head(id)) > 0
				assert_eq(there, id == bearer or id == other, "a plant on %s" % _name_of(id))
	_play_to(from + 27)
	assert_gt(_lit(await _snap(), _between(bearer, enemies[1])), 12, "a cloud is on its way")
	_play_into(from + 30)
	assert_eq(_named_at(from + 30, SimEvent.Kind.HEALED), [bearer, other] as Array[int], "healed")
	await _check_seen_at(enemies, "the cloud and the bite")
	_play_to(from + 31)
	for id: int in enemies:
		assert_ne(_off_its_place(id), Vector2.ZERO, "%s sneezes" % _name_of(id))
	for id: int in [bearer, other]:
		var clock: int = _topmost(await _snap(), _over_head(id))
		assert_lt(clock, _over_head(id).end.y - 15, "%s: a clock on it" % _name_of(id))
		assert_false(_flowers(await _snap(), id), "%s: not a flower" % _name_of(id))
	_play_to(from + 35)
	for id: int in enemies:
		assert_eq(_off_its_place(id), Vector2.ZERO, "%s is done" % _name_of(id))
	for id: int in _ally_ids():
		var chute: int = _lit(await _snap(), _head_of(id), [Color.WHITE])
		assert_gt(chute, 2, "%s: a parachute on it" % _name_of(id))
	_play_to(from + 43)
	assert_false(_flowers(await _snap(), bearer), "it has closed")
	assert_eq(_lit(await _snap(), _over_head(other)), 0, "the other's is gone")
	_play_to(from + 48)
	assert_true(_flowers(await _snap(), bearer), "and opens once more")
	_play_to(from + 65)
	await _check_nothing_is_left()


## Plates of bark come at the weakest ally while the Druid winds up, and close round it from the
## feet up, round nobody else. A blow turns the plate it falls on white and knocks a chip off, and
## the one that uses its shield up leaves a thin layer. That flies apart five seconds after the use,
## a light runs up the ally, and nothing is left.
func _check_barkskin() -> void:
	_stand_apart(BARKSKIN)
	var ally: Combatant = _battle.heroes[1]
	var coat: Rect2i = _coat(ally.id)
	_cast(BARKSKIN, SimEvent.Kind.ABILITY_STARTED)
	_play_tick()
	assert_gt(_lit(await _snap(), coat.grow(20)), 4, "plates are on their way")
	var from: int = _cast(BARKSKIN).tick
	var closing: Array[float] = []
	for beat: int in 4:
		_play_to(from + beat)
		closing.append(_middle_row(await _snap(), coat, [Color.WHITE]))
	for beat: int in 3:
		assert_lt(closing[beat + 1], closing[beat], "it closes from the feet up: %s" % str(closing))
	_play_to(from + 8)
	for id: int in _ally_ids():
		assert_eq(_lit(await _snap(), _coat(id)) > 0, id == ally.id, "bark on %s" % _name_of(id))
	var whole: int = _lit(await _snap(), coat)
	assert_eq(_lit(await _snap(), coat, [Color.WHITE]), 0, "closed, it has no white in it")
	_strike(_battle.monsters[0], ally, 10)
	_play_frames()
	assert_gt(_lit(await _snap(), coat, [Color.WHITE]), 8, "the plate that is struck is white")
	_play_to(from + 11)
	var ahead := Rect2i(coat.end.x, coat.position.y, 20, coat.size.y)
	assert_gt(_lit(await _snap(), ahead), 5, "a chip has come off")
	_play_to(from + 25)
	var chipped: int = _lit(await _snap(), coat)
	assert_between(chipped, whole / 2, whole - 3, "and is gone from the plate")
	var shield: float = ally.statuses[AbilityEffect.Status.SHIELDED].amount
	_strike(_battle.monsters[0], ally, ceili(shield) + 1)
	_play_to(from + 49)
	assert_between(_lit(await _snap(), coat), 20, chipped / 2, "used up, a thin layer is left")
	_play_to(from + 50)
	for beside: int in [coat.position.x - 8, coat.end.x]:
		var flies := Rect2i(beside, coat.position.y, 8, coat.size.y)
		assert_gt(_lit(await _snap(), flies), 3, "it flies apart")
	_play_to(from + 51)
	var low: int = _light_on(await _snap(), ally.id)
	_play_to(from + 53)
	var high: int = _light_on(await _snap(), ally.id)
	assert_between(low, coat.position.y, _floor_row(), "a light on it")
	assert_between(high, coat.position.y - 8, low - 8, "which runs up it")
	assert_eq(_named_at(from + 50, SimEvent.Kind.HEALED), [ally.id] as Array[int], "as it heals")
	await _check_none_at_enemies("the bark")
	_play_to(from + 65)
	await _check_nothing_is_left()


## With its augments each other ally has one plate, ahead of it though the bark is on one behind the
## Druid, bright drops run down inside the coat and rings go out through it. It bursts at the
## enemies, and shards are at all three as it heals. A thin coat with a small leaf on each plate
## closes on the ally, on nobody else, and falls to pieces ten seconds after the use.
func _check_the_whole_barkskin() -> void:
	_stand_apart(BARKSKIN)
	var ally: int = _battle.heroes[1].id
	_change_places(_battle.heroes[1], _fighter())
	var from: int = _cast(BARKSKIN).tick
	_play_to(from + 8)
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	var thick: int = _lit(drawn, _coat(ally))
	for id: int in _ally_ids():
		if id == ally:
			continue
		var there: Rect2i = _coat(id)
		var back := Rect2i(_mid(id) - Vector2i(11, 18), Vector2i(11, there.size.y))
		assert_between(_lit(drawn, there), 10, thick / 4, "one plate on %s" % _name_of(id))
		assert_eq(_lit(drawn, back), 0, "ahead of %s" % _name_of(id))
	var hollow := Rect2i(_mid(ally) - Vector2i(6, 9), Vector2i(13, 19))
	assert_gt(_lit(drawn, hollow, [Color.WHITE]), 0, "drops run down inside it")
	assert_gt(_lit(drawn, hollow, [_tone().dim]), 8, "rings go out through it")
	await _check_none_at_enemies("the bark")
	_play_to(from + 49)
	var way: Rect2i = _between(_battle.heroes[0].id, _foe_ids()[0])
	assert_gt(_lit(await _snap(), way), 8, "shards are on their way")
	_play_into(from + 50)
	await _check_seen_at(_foe_ids().slice(0, 3), "the shards")
	for beat: int in [65, 100]:
		_play_to(from + beat)
		drawn = await _snap()
		for id: int in _ally_ids():
			var much: int = _lit(drawn, _coat(id))
			if id == ally:
				assert_between(much, 20, thick * 2 / 3, "%d: a thin coat" % beat)
				assert_gt(_beyond_its_plates(drawn, id), 8, "%d: leaves stand off it" % beat)
			else:
				assert_eq(much, 0, "%d: none on %s" % [beat, _name_of(id)])
		await _check_none_at_enemies("%d: the new bark" % beat)
	_play_to(from + 106)
	assert_gt(_topmost(await _snap()), _topmost(drawn) + 6, "it falls to pieces")
	_play_to(from + 115)
	await _check_nothing_is_left()


## Lights run along the floor as the Druid winds up, and a trunk comes up in the middle of the
## party, then a crown over every head. With each heal light goes through that and falls on each
## ally, and between two it is calm and nobody is lit. After the last it goes from the top down.
func _check_old_oak() -> void:
	_stand_apart(OAK, OFF_THE_OAK)
	_cast(OAK, SimEvent.Kind.ABILITY_STARTED)
	_play_tick()
	var floor_strip := Rect2i(roundi(_feet_of(_user).x) - 20, _floor_row() - 2, 160, 2)
	assert_gt(_lit(await _snap(), floor_strip), 6, "lights run along the floor")
	var from: int = _cast(OAK).tick
	_play_to(from + 1)
	var foot := Vector2i((_shape_of(_sole(&"oak")) as DruidOldOak.Oak).foot)
	var trunk := Rect2i(foot - Vector2i(4, 25), Vector2i(9, 26))
	var over := Rect2i(foot.x - 60, _floor_row() - 80, 121, 80 - 36)
	var druid := _drawer() as DruidDrawer
	assert_eq(druid._calm.visibility_layer & WorldGlow.LAYER, 0, "what is calm does not glow")
	assert_gt(_lit(await _snap(), trunk), 40, "a trunk comes up")
	assert_eq(_lit(await _snap(), over), 0, "before its crown")
	for heal: int in [8, 18, 28, 38]:
		_play_to(from + heal - 4)
		var before: Dictionary[Vector2i, Color] = await _snap()
		assert_gt(_lit(before, over), 600, "%d: the crown is there" % heal)
		var glows: int = _lit(druid._behind.recorded, over) + _bright(before, over)
		assert_true(glows > 1500 if heal == 8 else glows == 0, "it opens in light, then is calm")
		for side: int in [foot.x - 17, foot.x + 5]:
			var bough := Rect2i(side, _floor_row() - 26, 13, 6)
			assert_gt(_lit(before, bough), 12, "%d: on its boughs" % heal)
		for id: int in _ally_ids():
			assert_gt(_lit(before, _over_head(id)), 60, "over %s" % _name_of(id))
			var early: int = _lit(before, _legs_of(id), [Color.WHITE])
			assert_eq(early, 0, "no light on %s yet" % _name_of(id))
		_play_to(from + heal - 2)
		await _snap()
		assert_gt(_lit(druid._behind.recorded, over), 1500, "%d: light goes through it" % heal)
		_play_into(from + heal)
		var healed: Array[int] = _named_at(from + heal, SimEvent.Kind.HEALED)
		assert_eq(healed.size(), _ally_ids().size(), "%d: all are healed" % heal)
		for id: int in healed:
			var light: int = _unlike(before, await _snap(), _head_of(id).grow(8))
			assert_gt(light, 8, "%d: light falls on %s" % [heal, _name_of(id)])
		await _check_none_at_enemies("%d: the light" % heal)
		_play_frames(2)
		for id: int in healed:
			var light: int = _lit(await _snap(), _legs_of(id), [Color.WHITE])
			assert_gt(light, 1, "down %s" % _name_of(id))
		_play_to(from + heal + 1)
		await _snap()
		assert_lt(_lit(druid._behind.recorded, over), 150, "%d: and is soon out of it" % heal)
	var top: int = _topmost(await _snap())
	_play_to(from + 42)
	assert_gt(_topmost(await _snap()), top + 5, "it goes from the top")
	assert_gt(_lit(await _snap(), trunk), 40, "down")
	_play_to(from + 60)
	await _check_nothing_is_left()


## With its augments a shade reaches out over the enemies and falls on each of them, a squirrel at
## the crown's edge sits, winds up and throws, its nut is at the nearest enemy on each of its beats
## and at nobody between, a leaf lies on each head as the shields come,
## the trunk is thicker after each heal, and at the end an acorn is on each head and bounces off it.
func _check_the_whole_oak() -> void:
	_stand_apart(OAK, OFF_THE_OAK)
	var enemies: Array[int] = _foe_ids().slice(0, 3)
	var from: int = _cast(OAK).tick
	_play_to(from + 2)
	for id: int in enemies:
		assert_eq(_lit(await _snap(), _over_head(id)), 0, "no shade over %s yet" % _name_of(id))
	_play_into(from + 8)
	_play_frames(2)
	for id: int in enemies:
		assert_gt(_lit(await _snap(), _over_head(id)), 80, "a shade over %s" % _name_of(id))
		assert_gt(_lit(await _snap(), _legs_of(id)), 3, "which falls on %s" % _name_of(id))
	await _check_a_nut_at(from + 12, enemies[0])
	var tree := _shape_of(_sole(&"oak")) as DruidOldOak.Oak
	var seat := Rect2i(Vector2i(tree.squirrel.at) - Vector2i(6, 13), Vector2i(15, 13))
	assert_gt(seat.position.x, roundi(tree.foot.x + tree.half), "at the edge of the crown")
	_play_to(from + 13)
	var sits: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_lit(sits, seat), 100, "a squirrel sits")
	_play_to(from + 14)
	var leaves: Dictionary[Vector2i, Color] = await _snap()
	assert_gt(_unlike(sits, leaves, seat), 20, "winds up")
	_play_to(from + 16)
	assert_gt(_unlike(leaves, await _snap(), seat), 20, "and throws")
	await _check_a_nut_at(from + 19, enemies[0])
	_play_to(from + 25)
	for id: int in _ally_ids():
		var leaf: int = _unlike(leaves, await _snap(), _head_of(id))
		assert_gt(leaf, 25, "a leaf was on %s" % _name_of(id))
	var foot := Vector2i(tree.foot)
	var wide: Array[int] = []
	for beat: int in [25, 36, 46, 56, 61]:
		_play_to(from + beat)
		wide.append(_longest_run(await _snap(), foot.y - 12, foot.x - 20, foot.x + 20))
	for i: int in 4:
		assert_gt(wide[i + 1], wide[i], "a ring thicker with each heal: %s" % str(wide))
	var before: Dictionary[Vector2i, Color] = await _snap()
	assert_eq(_lit(before, _over_head(enemies[1])), 0, "the shade is gone")
	_play_into(from + 63)
	for id: int in _ally_ids():
		assert_gt(_lit(await _over_figures(), _over_head(id)), 15, "one falls on %s" % _name_of(id))
	_play_into(from + 64)
	var acorns: Dictionary[Vector2i, Color] = await _snap()
	for id: int in _ally_ids():
		assert_gt(_unlike(before, acorns, _head_of(id)), 25, "an acorn on %s" % _name_of(id))
	_play_to(from + 70)
	for id: int in _ally_ids():
		var beside := Rect2i(_mid(id) - Vector2i(18, 0), Vector2i(37, 15))
		assert_gt(_lit(await _snap(), beside, [Color.WHITE]), 1, "off %s" % _name_of(id))
	_play_to(from + 82)
	await _check_nothing_is_left()


## A ring opens behind the Druid as it winds up, and a stag comes out of it, of which nothing is
## seen on its far side. Its head is in the middle of the party as light goes up round each ally, as
## they are healed; then it lowers its antlers and runs through the enemies, who are thrown up as
## they are struck and not before. Past the last of them it goes out. Sparks and leaves fly in its
## track.
func _check_great_stag() -> void:
	_stand_apart(STAG)
	var enemies: Array[int] = _foe_ids().slice(0, 3)
	_cast(STAG, SimEvent.Kind.ABILITY_STARTED)
	_play_to(_sim.tick + 4)
	var ring: Rect2i = _ring_of(_sole(&"calling"))
	assert_lt(ring.end.x, roundi(_feet_of(_user).x), "behind the Druid")
	assert_gt(_lit(await _snap(), ring), 500, "a ring opens")
	var way := Rect2i(ring.end.x, _floor_row() - 70, 400, 69)
	assert_eq(_lit(await _snap(), way), 0, "and nothing has come out of it")
	var from: int = _cast(STAG).tick
	for beat: int in [1, 2, 3]:
		_play_to(from + beat)
		_no_sparks()
		var drawn: Dictionary[Vector2i, Color] = await _snap()
		var past := Rect2i(ring.position.x - 90, _floor_row() - 70, 90, 70)
		assert_eq(_lit(drawn, past), 0, "%d: nothing of it is seen behind the ring" % beat)
		assert_gt(_lit(drawn, way), 80 * beat, "%d: it comes out" % beat)
		assert_eq((await _over_figures()).size(), 0, "%d: and nobody is healed" % beat)
	_play_into(from + 4)
	assert_eq(_named_at(from + 4, SimEvent.Kind.HEALED), _ally_ids(), "all are healed")
	for id: int in _ally_ids():
		assert_gt(_lit(await _over_figures(), _round(id)), 15, "leaves round %s" % _name_of(id))
	assert_gt(await _tall_at(_sole(&"stag"), 0.0), 47, "its head is high")
	var allies: int = roundi((_feet_of(_battle.heroes[0].id).x + _feet_of(_user).x) / 2.0)
	assert_between(await _foremost(), allies, allies + 15, "its head is in the middle of them")
	_play_to(from + 8)
	assert_lt(await _foremost(), roundi(_feet_of(enemies[1]).x), "it comes to the enemies")
	assert_gt(_drawer()._spark_at.size(), 8, "sparks fly off its hooves")
	_play_to(from + 9)
	_no_sparks()
	assert_between(await _tall_at(_sole(&"stag"), 0.0), 25, 45, "with its antlers lowered")
	assert_eq((await _over_figures()).size(), 0, "nobody is struck yet")
	assert_eq(_thrown(), [] as Array[int], "all stand")
	_play_into(from + 10)
	assert_eq(_named_at(from + 10), enemies, "all are struck")
	await _check_seen_at(enemies, "the blow")
	_play_to(from + 11)
	assert_eq(_thrown(), enemies, "and thrown up")
	assert_gt(await _foremost(), roundi(_feet_of(enemies[2]).x), "it is past the last")
	_no_sparks()
	await _check_seen_at(enemies, "the strokes of its antlers")
	_play_to(from + 12)
	var track: Rect2i = _between(_battle.heroes[0].id, enemies[1])
	assert_gt(_lit(await _drawn_behind(), track), 10, "leaves fly where it ran")
	_play_to(from + 14)
	assert_eq(_thrown(), [] as Array[int], "they are down again")
	_play_to(from + 30)
	await _check_nothing_is_left()


## With its augments two hinds of half its size run in its track: light goes up round each ally as
## they are healed again, and each blow of theirs is seen at the enemies. Those are pressed flat
## with hoof marks on them until their stun ends, and the strongest goes up on the antlers, turns
## over and comes down flat. Grass stands wherever the stag has run, sways, and goes with its
## mending. The stag comes back, enemies first, and goes into the ring.
func _check_the_whole_stag() -> void:
	_stand_apart(STAG)
	var enemies: Array[int] = _foe_ids().slice(0, 3)
	var from: int = _cast(STAG).tick
	_play_to(from + 8)
	var ring: Rect2i = _ring_of(_sole(&"stag"))
	assert_gt(_lit(await _snap(), ring), 400, "the ring is open until all are out")
	_play_to(from + 9)
	_no_sparks()
	assert_eq((await _over_figures()).size(), 0, "the stag's leaves are gone")
	assert_gt(await _deer_among_allies(), 120, "the first hind runs there")
	for late: float in (_shape_of(_sole(&"stag")) as DruidGreatStag.Shown).herd:
		assert_between(await _tall_at(_sole(&"stag"), late), 15, 30, "half as tall as the stag")
	_play_into(from + 10)
	for id: int in _ally_ids():
		assert_gt(_lit(await _over_figures(), _round(id)), 8, "a hind's round %s" % _name_of(id))
	for beat: int in [13, 16]:
		_play_to(from + beat - 1)
		_no_sparks()
		if beat == 13:
			assert_gt(await _deer_among_allies(), 120, "and the second")
		var before: Dictionary[Vector2i, Color] = await _over_figures()
		_play_into(from + beat)
		for id: int in enemies:
			var struck: int = _unlike(before, await _over_figures(), _about(id))
			assert_gt(struck, 5, "%d: a hind's blow at %s" % [beat, _name_of(id)])
		if beat == 13:
			assert_eq(_thrown(), enemies.slice(2), "the strongest is on its horns")
			assert_lt(_off_its_place(enemies[2]).y, -30.0, "high up")
			var figure: Node2D = _world.character(enemies[2]).get_node(^"Mirror")
			assert_gt(absf(figure.rotation), 2.0, "and turned over")
	_play_to(from + 16)
	for id: int in enemies:
		assert_lt(_world.character(id).loans.squeezed.y, 0.5, "%s is flat" % _name_of(id))
		assert_gt(_bright(await _over_figures(), _under(id)), 6, "with hoof marks on it")
	_play_into(from + 20)
	for id: int in enemies:
		assert_eq(_world.character(id).loans.squeezed, Vector2.ONE, "%s is up" % _name_of(id))
	await _check_seen_at(enemies, "the stag is back")
	_play_into(from + 26)
	for id: int in _ally_ids():
		assert_gt(_lit(await _over_figures(), _round(id)), 15, "leaves round %s" % _name_of(id))
	assert_gt(_lit(await _snap(), ring), 400, "the ring is open for it")
	var swayed: Dictionary[Vector2i, Color] = {}
	for beat: int in [34, 37, 50]:
		_play_to(from + beat)
		var grass: Dictionary[Vector2i, Color] = await _snap()
		var moved := func(place: Vector2i) -> bool: return not swayed.has(place)
		assert_gt(grass.keys().filter(moved).size(), 10, "%d: it sways" % beat)
		swayed = grass
		var above := Rect2i(ring.position.x - 90, _floor_row() - 70, 600, 58)
		assert_eq(_lit(grass, above), 0, "%d: the deer are gone" % beat)
		for id: int in _ally_ids() + enemies:
			assert_gt(_lit(grass, _under(id)), 8, "%d: grass at %s" % [beat, _name_of(id)])
	_play_to(from + 64)
	await _check_nothing_is_left()


## How high over the floor a deer of [param act] reaches that runs [param late] seconds after the
## stag, the leaves that fly about it left out.
func _tall_at(act: ClassDrawer.Act, late: float) -> int:
	var shown := _shape_of(act) as DruidGreatStag.Shown
	var flying: Array[Vector3] = shown.flurries
	var whirls: Array[DruidGreatStag.Whirl] = shown.whirls
	shown.flurries = []
	shown.whirls = []
	var middle: int = roundi(shown.run.place(act.age - late))
	var box := Rect2i(middle - 14, _floor_row() - 80, 55, 80)
	var tall: int = _floor_row() - _topmost(await _drawn_behind(), box)
	shown.flurries = flying
	shown.whirls = whirls
	return tall


## How much is lit behind the allies, over the grass.
func _deer_among_allies() -> int:
	var among: Rect2i = _between(_user, _battle.heroes[0].id).grow_side(SIDE_BOTTOM, -8)
	return _lit(await _snap(), among) - _lit(await _over_figures(), among)


## A nut is at fighter [param at] and at no other enemy on tick [param tick], and at none before it,
## when it is in the air.
func _check_a_nut_at(tick: int, at: int) -> void:
	for before: int in [3, 1, 0]:
		_play_into(tick - before)
		if before == 1:
			var air: Rect2i = _between(_battle.heroes[0].id, at)
			assert_gt(_bright(await _over_figures(), air), 3, "%d: a nut in the air" % tick)
			continue
		for id: int in _foe_ids().slice(0, 3):
			var nut: int = _bright(await _snap(), _about(id, 7))
			assert_eq(nut > 3, id == at and before == 0, "%d: a nut at %s" % [tick, _name_of(id)])


## Nothing of it is seen any more, and no act goes on unseen.
func _check_nothing_is_left() -> void:
	assert_eq((await _snap()).size(), 0, "and nothing is left")
	assert_eq(_drawer().acts().size(), 0, "nor goes on unseen")


# --- R4 ------------------------------------------------------------------------


## Cut short in any way, at any moment of a move, it has all its parts again at once, and so have
## those that its move had. What it has sent out still lands, and a step or a strike of its own ends
## nothing.
func test_r4_it_lets_go() -> void:
	_tick_frames = 1
	for ability: StringName in _four:
		_fight(_five_of_each())
		for falls: bool in [false, true]:
			_play_a_move(ability, 0)
			if falls:
				_strike(_battle.monsters[0], _fighter(), ENDLESS)
				_play_tick()
			else:
				_stunned()
			await _check_what_lands_is_seen("%s, %s" % [ability, "fallen" if falls else "stunned"])
			_let_it_be()
		_check_a_step_leaves_it_be(ability)
		_check_it_walks_on(ability)
		_fight(_five_of_each())
		_check_it_lets_go(ability, MOMENTS[ability], BARKSKIN if ability == OAK else OAK)
	_check_it_lets_go_of_them()


## In the middle of [param ability] the fight walks it a step and has it strike: all of the move
## goes on.
func _check_a_step_leaves_it_be(ability: StringName) -> void:
	_play_a_move(ability, 8)
	var showing: int = _drawer().acts().size()
	_fighter().x += 0.5
	_fighter().attack_range = LONGEST  # it strikes from where it stands
	_fighter().state = Combatant.State.IDLE
	_fighter().ready_tick = _battle.tick
	_heard.clear()
	for later: int in 8:
		_play_tick()
		assert_eq(_drawer().acts().size(), showing, "%s, %d: it goes on" % [ability, later])
		_check_it_is_whole("%s, a step and a strike, %d" % [ability, later])
	var strikes := func(event: SimEvent) -> bool: return event.kind == SimEvent.Kind.ATTACK_STARTED
	assert_true(_heard.any(strikes), "%s: (it strikes)" % ability)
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
	for later: int in LIES_STILL:
		_play_tick()
	assert_gt(absf(_feet_of(_user).x - stood), 16.0, "%s: (the party walks on)" % ability)
	assert_eq(_drawer().acts().size(), 0, "%s: and nothing of it goes on" % ability)


## Those the stag has trodden flat lie there though the Druid is stunned. At the end of the fight
## all stand as they are at once.
func _check_it_lets_go_of_them() -> void:
	_fight(_five_of_each())
	_play_a_move(STAG, 12)
	_stunned()
	var enemies: Array[int] = _foe_ids().slice(0, 3)
	assert_lt(_world.character(enemies[0]).loans.squeezed.y, 0.5, "it lies flat")
	assert_eq(_thrown(), enemies.slice(2), "and the strongest is up in the air")
	_hear_the_end()
	assert_eq(_thrown(), [] as Array[int], "nobody is")
	for id: int in enemies:
		assert_eq(_world.character(id).loans.squeezed, Vector2.ONE, "%s stands" % _name_of(id))


# --- R6 ------------------------------------------------------------------------


func test_r6_its_moment_in_the_showcase_shows_all_four() -> void:
	var showcase: Showcase = (load(SHOWCASE) as PackedScene).instantiate() as Showcase
	add_child_autofree(showcase)
	showcase.set_process(false)
	var moment := StringName("druid" + Showcase.CLASS_MOMENT)
	showcase.skip_to(moment)
	while showcase.moment() == moment:
		showcase.advance(STEP)
	assert_has(showcase.evidence, moment, "each of its four was used")


# --- R7 ------------------------------------------------------------------------


## What its moves paint with was made as the game began, and what they ask of anybody's sheet was
## read before the first of them: none of the four makes or reads any in the fight.
func test_r7_a_move_makes_no_picture_and_reads_no_sheet() -> void:
	var kept := KeptReaches.new()
	for cache: Dictionary in [SpriteBounds._reaches, SpriteBounds._bodies, SpriteBounds._regions]:
		cache.clear()
	HeroHat._crowns.clear()
	_fight(_five_of_each())
	while not _world.cast.reach_due.is_empty():
		_frame(0)  # the world measures whoever comes, long before the fight
	var sheets: Dictionary[String, bool] = {}
	for fighter: Combatant in _battle.fighters():
		sheets[_world.character(fighter.id).look.sheet_path] = true
	var known: Array[int] = _made_and_read(sheets)
	assert_does_not_have(known, 0, "(there are some of each)")
	for ability: StringName in _four:
		_stand_apart(ability)
		var used: int = _cast(ability).tick
		while _sim.tick < used + ALL_LANDED:
			_play_tick()
			await get_tree().process_frame
		assert_eq(_made_and_read(sheets), known, String(ability))
	kept.give_back()


## How many pictures there are, textures of them, sheets read for a crown, and parts of
## [param sheets] read for their pixels.
func _made_and_read(sheets: Dictionary[String, bool]) -> Array[int]:
	var textures: int = 0
	for stamp: DruidStamp in DruidStamp._made:
		textures += stamp._textures.size()
	var parts: int = 0
	for part: String in SpriteBounds._regions:
		parts += 1 if sheets.has(part.get_slice(" ", 0)) else 0
	return [DruidStamp._made.size(), textures, HeroHat._crowns.size(), parts]


# --- What is drawn --------------------------------------------------------------


## Nothing the drawer has over the figures in this frame lies on an enemy.
func _check_none_at_enemies(what: String) -> void:
	var drawn: Dictionary[Vector2i, Color] = await _over_figures()
	for id: int in _foe_ids().slice(0, 3):
		assert_eq(_lit(drawn, _round(id)), 0, "%s: none of it at %s" % [what, _name_of(id)])


## Whatever lands from now on is seen on that tick at everyone it reaches: at an enemy over its
## figure, at an ally over it or behind.
func _check_what_lands_is_seen(what: String) -> void:
	_shown.clear()
	for later: int in ALL_LANDED * _tick_frames:
		var before: int = _shown.size()
		_play_frames()
		for shown: Shown in _shown.slice(before):
			for id: int in shown.reached:
				var drawn: Dictionary[Vector2i, Color] = await _snap()
				if _foe_ids().has(id):
					drawn = await _over_figures()
				var seen: int = _lit(drawn, _round(id).merge(_about(id, 10)))
				var lands: String = "%s's effect %d" % [what, shown.landing.target_id]
				assert_gt(seen, 0, "%s: at %s" % [lands, _name_of(id)])
	assert_gt(_shown.size(), 0, "%s: it lands" % what)


## What lies over the figures: a tree, a stag and grass stand behind them.
func _over_figures() -> Dictionary[Vector2i, Color]:
	var druid := _drawer() as DruidDrawer
	druid._behind.visible = false
	druid._calm.visible = false
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	druid._behind.visible = true
	druid._calm.visible = true
	return drawn


## What the drawer has behind the figures in this frame that glows.
func _drawn_behind() -> Dictionary[Vector2i, Color]:
	await _snap()
	return (_drawer() as DruidDrawer)._behind.recorded


## The box of the ring that [param act] of the stag shows.
func _ring_of(act: ClassDrawer.Act) -> Rect2i:
	var at: int = roundi((_shape_of(act) as DruidGreatStag.Shown).run.ring)
	return Rect2i(at - 11, _floor_row() - 54, 23, 53)


## The column of the foremost pixel, a hind's height over the floor, of what is drawn behind the
## figures.
func _foremost() -> int:
	var foremost: int = -1_000_000
	for place: Vector2i in await _drawn_behind():
		if place.y < _floor_row() - 24:
			foremost = maxi(foremost, place.x)
	return foremost


## The box about fighter [param id] as it is drawn now, [param half] of its pixels or all of its
## body to each side: the stag throws some and presses others flat.
func _about(id: int, half: int = 14) -> Rect2i:
	var sprite: CharacterSprite = _world.character(id)
	var drawn: Rect2i = _box_over(sprite)
	var middle: Vector2i = Vector2i(sprite.position) + drawn.get_center()
	var box := Rect2i(middle - Vector2i(half, half), Vector2i(half * 2 + 1, half * 2 + 1))
	return box.merge(Rect2i(Vector2i(sprite.position) + drawn.position, drawn.size))


## The box round fighter [param id], from the floor to over its head, and the one about its feet.
func _round(id: int) -> Rect2i:
	return Rect2i(roundi(_feet_of(id).x) - 15, _floor_row() - 40, 31, 39)


func _under(id: int) -> Rect2i:
	return Rect2i(roundi(_feet_of(id).x) - 9, _floor_row() - 7, 19, 6)


## The box about the legs of hero [param id], under any bough, and the one that whatever lies on
## its head is in.
func _legs_of(id: int) -> Rect2i:
	return Rect2i(roundi(_feet_of(id).x) - 6, _floor_row() - 17, 13, 15)


func _head_of(id: int) -> Rect2i:
	var look := _drawer()._looks[OAK] as DruidLook
	return Rect2i(Vector2i(look.crown_of(id)) - Vector2i(6, 9), Vector2i(13, 10))


## How many places in [param box] are not the same in [param a] as in [param b].
static func _unlike(
	a: Dictionary[Vector2i, Color], b: Dictionary[Vector2i, Color], box: Rect2i
) -> int:
	var found: int = 0
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var place := Vector2i(x, y)
			found += 1 if a.get(place, Color.BLACK) != b.get(place, Color.BLACK) else 0
	return found


## The topmost row of [param drawn] in [param box]; one far down for none.
static func _topmost(drawn: Dictionary[Vector2i, Color], box: Rect2i = DruidStamp.ANYWHERE) -> int:
	var top: int = 1_000_000
	for place: Vector2i in drawn:
		top = mini(top, place.y) if box.has_point(place) else top
	return top


## The box that a coat of bark on hero [param id] fills.
func _coat(id: int) -> Rect2i:
	return Rect2i(_mid(id) - Vector2i(14, 18), Vector2i(29, 34))


## How many pixels of [param drawn] stand further off hero [param id] than its thin plates reach.
func _beyond_its_plates(drawn: Dictionary[Vector2i, Color], id: int) -> int:
	var middle: Vector2 = (_drawer()._looks[BARKSKIN] as DruidLook).body_of(id)
	var reach: Vector2 = DruidBark.HOLLOW + Vector2.ONE * (DruidBark.THIN + 1)
	var found: int = 0
	for place: Vector2i in _only(drawn, _coat(id).grow(4), _any()):
		found += 1 if ((Vector2(place) - middle) / reach).length() > 1.0 else 0
	return found


## The row that the pixels of [param drawn] in [param box] of one of [param colours] lie about; the
## box's end for none.
static func _middle_row(
	drawn: Dictionary[Vector2i, Color], box: Rect2i, colours: Array[Color]
) -> float:
	var found: Dictionary[Vector2i, Color] = _only(drawn, box, colours)
	var rows: float = 0.0
	for place: Vector2i in found:
		rows += place.y
	return rows / found.size() if not found.is_empty() else float(box.end.y)


## The topmost row that is lit right across hero [param id]; the floor's for none.
func _light_on(drawn: Dictionary[Vector2i, Color], id: int) -> int:
	var middle: int = _mid(id).x
	for y: int in range(_floor_row() - 60, _floor_row()):
		if _longest_run(drawn, y, middle - 9, middle + 9) >= 15:
			return y
	return _floor_row()


## The most pixels of [param drawn] side by side on row [param y], from [param left] to
## [param right].
static func _longest_run(drawn: Dictionary[Vector2i, Color], y: int, left: int, right: int) -> int:
	var run: int = 0
	var longest: int = 0
	for x: int in range(left, right + 1):
		run = run + 1 if drawn.has(Vector2i(x, y)) else 0
		longest = maxi(longest, run)
	return longest


## The box over the head of hero [param id], horns and hat included, as wide as a flower's.
func _over_head(id: int) -> Rect2i:
	var head: int = roundi(_feet_of(id).y) + _box_over(_world.character(id)).position.y
	return Rect2i(roundi(_feet_of(id).x) - 12, head - 40, 25, 40)


## True if a flower sits over the head of hero [param id]: six rows of 9 pixels side by side.
func _flowers(drawn: Dictionary[Vector2i, Color], id: int) -> bool:
	var over: Rect2i = _over_head(id)
	var rows: int = 0
	for y: int in range(over.position.y, over.end.y):
		rows += 1 if _longest_run(drawn, y, over.position.x, over.end.x - 1) >= 9 else 0
	return rows >= 6


## The box between fighters [param from] and [param to], a hero's height and more, both left out.
func _between(from: int, to: int) -> Rect2i:
	var left: int = roundi(_feet_of(from).x) + 12
	return Rect2i(left, _floor_row() - 60, roundi(_feet_of(to).x) - 12 - left, 55)

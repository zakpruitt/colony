class_name ShepherdFixture
extends HeroCardsFixture
## What the tests for specs/413-the-shepherd/spec.md need: a Shepherd in a wide room, which stands
## hindmost while what is drawn is looked at, as it does in a fight, its allies in front of it in
## the order of their roles; and what of its moves is where.

## A seed whose party walks to the right and meets five in a wide room.
const SEED: int = 10
const FLEECE: StringName = &"fleece"
const MILK: StringName = &"warm_milk"
const COUNT: StringName = &"counting_sheep"
const FLOCK: StringName = &"whole_flock"
const STARTED := SimEvent.Kind.ABILITY_STARTED
## What its cards promise, second by second, is with its numbers.
const TABLE := preload("res://tests/support/classes/shepherd.gd")
## The act of each that goes on after its use.
const GOES_ON: Dictionary[StringName, StringName] = {
	FLEECE: &"wool", MILK: &"milk", COUNT: &"count", FLOCK: &"flock"
}
## While what is drawn is looked at, the Shepherd stands so many tiles from the wall behind it, its
## allies so far from one another in front of it, and the enemies so far from it.
const FROM_THE_WALL: float = 2.0
const BETWEEN: float = 2.0
const IN_FRONT: Array[float] = [8.5, 12.5, 16.5]
## The ticks after a use in which all of it has landed.
const LANDS_WITHIN: int = 42
## The most ticks a party's way to its next fight is waited for.
const WALK_LIMIT: int = 2000


func before_all() -> void:
	super()
	_of_class(&"shepherd", SEED)
	_apart = IN_FRONT


## Everybody is hurt, the Rogue the most and the Bard after it.
func _make_ready(_ability: StringName) -> void:
	for hero: Combatant in _battle.heroes:
		hero.health = 600
	_battle.heroes[1].health = 400
	_battle.heroes[2].health = 500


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


## The party wins the fight and walks on into its next, played up to the tick that begins it: the
## figures are still two or three tiles behind the places that has given them, and run after. In it
## too nobody falls, every hero is at half its health and the hero uses nothing until told.
func _walk_into_the_next() -> void:
	_fell_all()
	_play_tick()
	for walked: int in WALK_LIMIT:
		_play_tick()
		if _battle != null:
			_none_falls(2)
			_hush()
			return
	fail_test("the party comes to its next fight")


## From now on no blow fells anybody in the fight, only the hero has abilities, and every hero has
## its health, or one part of [param parts] of it.
func _none_falls(parts: int = 1) -> void:
	# At the start of its level, no hero reaches the next by a kill and loses the health below.
	for each: Hero in _sim.party.heroes:
		each.xp = Hero.xp_for_level(each.level)
	for monster: Combatant in _battle.monsters:
		monster.max_health = ENDLESS
		monster.health = ENDLESS
		monster.damage = 1
		monster.abilities = []
		monster.pending_action = null
	for fighter: Combatant in _battle.heroes:
		fighter.max_health = ENDLESS
		fighter.health = ENDLESS / parts
		if fighter.id != _user:
			fighter.abilities = []
			fighter.pending_action = null


# --- What is where -----------------------------------------------------------------


func _over_figures() -> Dictionary[Vector2i, Color]:
	var behind: ShepherdBehind = (_drawer() as ShepherdDrawer)._behind
	behind.visible = false
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	behind.visible = true
	return drawn


## The colours wool is painted in: that of its lines, and hot.
func _wool() -> Array[Color]:
	var lines: DeepglowTone = (_drawer()._looks[FLEECE] as ShepherdLook).lines
	return [lines.colour, lines.hot]


## The box round [param x], [param half] pixels to either side, from [param low] to [param high]
## pixels over the floor.
func _over(x: float, low: int, high: int, half: int) -> Rect2i:
	return Rect2i(roundi(x) - half, _floor_row() - high, half * 2 + 1, high - low)


## The same round fighter [param id].
func _over_id(id: int, low: int, high: int, half: int) -> Rect2i:
	return _over(_feet_of(id).x, low, high, half)


## How many pixels are drawn behind the figures in [param box].
func _behind_in(box: Rect2i) -> int:
	return _lit(await _snap(), box) - _lit(await _over_figures(), box)


## How far over the figure of fighter [param id] is turned, in radians, and how big it is drawn.
func _turned(id: int) -> float:
	return absf((_world.character(id).get_node(^"Mirror") as Node2D).rotation)


func _shape(id: int) -> Vector2:
	return _world.character(id).loans.squeezed


func _lamb() -> ShepherdLamb:
	return (_drawer() as ShepherdDrawer).lamb


## The first three enemies, by their ids.
func _foremost() -> Array[int]:
	return _foe_ids().slice(0, 3)


## What the drawer paints in this frame that it does not once [param off] has been called: the part
## of the picture that takes out. [param on] puts it back.
func _what_goes(off: Callable, on: Callable) -> Dictionary[Vector2i, Color]:
	var whole: Dictionary[Vector2i, Color] = await _snap()
	off.call()
	var rest: Dictionary[Vector2i, Color] = await _snap()
	on.call()
	var found: Dictionary[Vector2i, Color] = {}
	for place: Vector2i in whole:
		if not rest.has(place) or rest[place] != whole[place]:
			found[place] = whole[place]
	return found


## The box all of [param drawn] lies in.
static func _all_round(drawn: Dictionary[Vector2i, Color]) -> Rect2i:
	var box := Rect2i()
	for place: Vector2i in drawn:
		var spot := Rect2i(place, Vector2i.ONE)
		box = box.merge(spot) if box.has_area() else spot
	return box


## The eyes of the sheep that are seen in this frame, those before the figures white and those
## behind them hot.
func _eyes_seen() -> Array[Vector2i]:
	var hot: Array[Color] = [_tone().hot]
	var over: Dictionary[Vector2i, Color] = await _over_figures()
	var eyes: Array[Vector2i] = _only(over, EVERYWHERE, [Color.WHITE]).keys()
	var behind: Dictionary[Vector2i, Color] = _only(await _snap(), EVERYWHERE, hot)
	for place: Vector2i in behind:
		if not over.has(place) or over[place] != _tone().hot:
			eyes.append(place)
	return eyes


## Which of the enemies are over their places.
func _of_them_thrown() -> Array[int]:
	var found: Array[int] = []
	for id: int in _thrown():
		if _foe_ids().has(id):
			found.append(id)
	found.sort()
	return found


## Of the flock, whose sheep run on over whoever a blow of it does not strike: each of
## [param reached] is thrown up, and no other enemy is.
func _check_seen_at(reached: Array[int], what: String) -> void:
	if not what.begins_with(FLOCK):
		await super(reached, what)
		return
	assert_gt(reached.size(), 0, "%s: somebody is reached" % what)
	var struck: Array[int] = reached.duplicate()
	struck.sort()
	assert_eq(_of_them_thrown(), struck, "%s: whom it throws up" % what)


## Whatever lands from now on is seen on that tick at everyone it reaches: at an enemy over its
## figure, at an ally over it or behind.
func _check_what_lands_is_seen(what: String) -> void:
	_shown.clear()
	for later: int in LANDS_WITHIN * _tick_frames:
		var before: int = _shown.size()
		_play_frames()
		for shown: Shown in _shown.slice(before):
			for id: int in shown.reached:
				var drawn: Dictionary[Vector2i, Color] = await _snap()
				if _foe_ids().has(id):
					drawn = await _over_figures()
				var lands: String = "%s's effect %d" % [what, shown.landing.target_id]
				var seen: int = _lit(drawn, _over_id(id, 0, 76, 14))
				assert_gt(seen, 0, "%s: at %s" % [lands, _name_of(id)])
	assert_gt(_shown.size(), 0, "%s: it lands" % what)


## Nothing of it is seen any more, and no act goes on unseen.
func _check_nothing_is_left(what: String) -> void:
	assert_eq((await _snap()).size(), 0, "%s: nothing is left" % what)
	assert_eq(_drawer().acts().size(), 0, "%s: nor goes on unseen" % what)

class_name ReaperFixture
extends HeroCardsFixture
## The fights that the Reaper's own tests watch: whom it meets, where they stand and what has
## happened by the time it uses something; and what is seen in them of its figure, its mist, its
## moon and those it struck.

## A fight in a room 24 tiles wide, and who its first three enemies are: all stand on the floor, and
## none is wider than two tiles.
const SEED: int = 387
const KINDS: Array[StringName] = [&"goblin", &"skeleton", &"ghoul"]
const MIST: StringName = &"out_of_the_mist"
const CORN: StringName = &"sow_and_reap"
const STRAW: StringName = &"last_straw"
const MOON: StringName = &"harvest_moon"
## Tiles from the Reaper to each enemy, so far apart that what is drawn at one is at no other. The
## third stands beside the second.
const ROW: Array[float] = [3.0, 6.6, 9.6]


func before_all() -> void:
	super()
	_of_class(&"reaper", SEED)
	_gone_with_the_fight = [&"mist", &"wounds", &"cold", &"shine"]


func _fight(augments: Array[StringName] = [], hurt: bool = false) -> void:
	super(augments, hurt)
	for i: int in KINDS.size():
		_make_it(i, KINDS[i])


## Enemy [param i] (from 0) is a [param kind] from here on.
func _make_it(i: int, kind: StringName) -> void:
	_battle.monsters[i].def_id = kind
	_world.cast.remove(_battle.monsters[i].id)
	_world.guardians.note(_sim)


## Enemy 2 is the weakest wherever it stands, with a third beside it and further from the nearest;
## the Reaper is hurt.
func _make_ready(ability: StringName) -> void:
	_fighter().damage = 20
	_fighter().health = 600
	for i: int in 3:
		_battle.monsters[i].x = _fighter().x + [2.0, 5.0, 6.0][i]
	if ability == STRAW:
		_battle.monsters[1].health = roundi(_battle.monsters[1].max_health * 0.3)


## The tank stands right before the enemies; of these there are as many as [param apart] has places.
func _stand_apart(ability: StringName, apart: Array[float] = ROW) -> void:
	super(ability, apart)
	var tank: Combatant = _battle.heroes[0]
	tank.x = _fighter().x + apart[0] - 1.2
	var placed: Array[Combatant] = [tank]
	for i: int in range(3, apart.size()):
		var more: Combatant = _battle.monsters[i]
		more.x = _fighter().x + apart[i]
		more.state = Combatant.State.IDLE
		more.health = more.max_health
		placed.append(more)
	_frame(0)
	for fighter: Combatant in placed:
		_world.character(fighter.id).position.x = fighter.x * World.TILE


## All of it is there: its mist has it no more.
func _check_it_is_whole(what: String, slack: float = 0.0) -> void:
	super(what, slack)
	assert_almost_eq(_mist_of_its_own().apart, 0.0, slack, "%s: all of it" % what)


## In this frame a blow of the Reaper's lands on somebody, is seen on each it lands on and on no
## enemy else.
func _check_it_lands(what: String) -> void:
	var struck: Array[int] = _named_at(_sim.tick)
	assert_gt(struck.size(), 0, "%s lands on somebody" % what)
	await _check_seen_at(struck, what)


## Its own mist, which has as much of its figure as that is apart.
func _mist_of_its_own() -> ReaperCompanion:
	return _world.character(_user).companion as ReaperCompanion


## The mist that lies over them.
func _fog() -> ReaperFog:
	return (_drawer() as ReaperDrawer).fog


## The box round the weapon of hero [param id], as that is held in this frame, and [param around]
## pixels about it.
func _box_of_the_weapon(id: int, around: int = 0) -> Rect2i:
	var weapon := _world.character(id).get_node(^"Mirror/Rig/weapon") as Sprite2D
	var box := Rect2(SpriteBounds.opaque(weapon.texture as AtlasTexture))
	box.position += weapon.offset
	return Rect2i(weapon.global_transform * box).grow(around)


## The box the Reaper's hood is in, its figure drawn [param off] its place.
func _box_of_the_hood(off: Vector2 = Vector2.ZERO) -> Rect2i:
	return Rect2i(Vector2i(_feet_of(_user) + off) - Vector2i(8, 26), Vector2i(17, 11))


## How many of the three enemies lean back, away from the Reaper.
func _count_leaning() -> int:
	var found: int = 0
	for i: int in 3:
		var mirror := _world.character(_battle.monsters[i].id).get_node(^"Mirror") as Node2D
		found += 1 if mirror.rotation * _toward_foes() > 0.0 else 0
	return found


## Where the crow of enemy [param i] is, in what is [param drawn]: with its beak "in it", high "over
## it", or "" for on its wings right above it or for none.
func _crow_at(drawn: Dictionary[Vector2i, Color], i: int) -> String:
	var body := Rect2i(SpriteBounds.body_rect(_world.character(_battle.monsters[i].id)))
	var beak := Rect2i(body.get_center().x - 12, body.position.y, 25, 3)
	if _lit(drawn, beak, [_drawer().dark]) > 0:
		return "in it"
	var over := Rect2i(body.get_center().x - 40, body.position.y - 60, 80, 42)
	return "over it" if _lit(drawn, over, [_drawer().dark]) > 9 else ""


## How much of the moon is in the sky: the pixels over all heads between the Reaper and them, its
## blade and what it holds left out.
func _moon_seen() -> int:
	var hood: float = _feet_of(_user).x + 14.0
	var near: float = _feet_of(_battle.monsters[0].id).x
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	return _lit(drawn, Rect2i(roundi(hood), _floor_row() - 70, roundi(near - hood), 43))


## The middle of the gap between the foremost of the Reaper's side and the nearest enemy.
func _gap_before_them() -> float:
	var tank: float = _feet_of(_battle.heroes[0].id).x
	return roundf((tank + _feet_of(_battle.monsters[0].id).x) / 2.0)


## Where the wolf sits in the thin moon.
func _where_the_wolf_sits() -> Rect2i:
	return Rect2i(roundi(_gap_before_them()) - 6, _floor_row() - 45, 8, 14)


## Those of [param allies] over whose heads light falls in this frame.
func _lit_from_above(allies: Array[int]) -> Array[int]:
	var found: Array[int] = []
	var drawn: Dictionary[Vector2i, Color] = await _snap()
	for ally: int in allies:
		var head := Vector2i(_drawer().head_of(ally))
		if _lit(drawn, Rect2i(head - Vector2i(9, 14), Vector2i(19, 10))) > 3:
			found.append(ally)
	return found


## Of [param drawn], how many rows over the floor the highest pixel is.
func _highest(drawn: Dictionary[Vector2i, Color]) -> int:
	var high: int = 0
	for place: Vector2i in drawn:
		high = maxi(high, _floor_row() - place.y)
	return high


## The column that the pixels of [param drawn] have their middle in.
static func _middle_of(drawn: Dictionary[Vector2i, Color]) -> float:
	var sum: float = 0.0
	for place: Vector2i in drawn:
		sum += place.x
	return sum / maxi(drawn.size(), 1)

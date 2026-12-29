class_name DruidFixture
extends HeroCardsFixture
## The fights that the Druid's own tests watch: where all stand and what has happened by the time it
## uses something; and what is seen in them behind the figures, over them, and at each of them.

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
## And while that is the oak, neither whose crown nor whose bough is over them there.
const OFF_THE_OAK: Array[float] = [11.0, 14.5, 18.0]


func before_all() -> void:
	super()
	_of_class(&"druid", SEED)
	_apart = IN_FRONT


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


# --- What is drawn --------------------------------------------------------------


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
	return (_drawer() as DruidDrawer)._behind.recorded.duplicate()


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


# --- Where it is looked for -----------------------------------------------------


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


func _feet_box(id: int) -> Rect2i:
	return Rect2i(roundi(_feet_of(id).x) - 9, _floor_row() - 7, 19, 6)


## The box about the legs of hero [param id], under any bough, and the one that whatever lies on
## its head is in.
func _legs_of(id: int) -> Rect2i:
	return Rect2i(roundi(_feet_of(id).x) - 6, _floor_row() - 17, 13, 15)


func _head_of(id: int) -> Rect2i:
	var look := _drawer()._looks[OAK] as DruidLook
	return Rect2i(Vector2i(look.crown_of(id)) - Vector2i(6, 9), Vector2i(13, 10))


## The box over the head of hero [param id], horns and hat included, as wide as a flower's.
func _over_head(id: int) -> Rect2i:
	var head: int = roundi(_feet_of(id).y) + _box_over(_world.character(id)).position.y
	return Rect2i(roundi(_feet_of(id).x) - 12, head - 40, 25, 40)


## The box between fighters [param from] and [param to], a hero's height and more, both left out.
func _between(from: int, to: int) -> Rect2i:
	var left: int = roundi(_feet_of(from).x) + 12
	return Rect2i(left, _floor_row() - 60, roundi(_feet_of(to).x) - 12 - left, 55)


## The box that a coat of bark on hero [param id] fills.
func _coat(id: int) -> Rect2i:
	return Rect2i(_mid(id) - Vector2i(14, 18), Vector2i(29, 34))


# --- What is told of it ---------------------------------------------------------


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

extends HeroCardsFixture
## Acceptance tests for specs/412-the-druid/spec.md, R3, R4 and R8: what the walk through its four
## moves (test_412_the_druid) goes past. Where each stands in a fight that has just begun.

const SEED: int = 10
const OAK: StringName = &"old_oak"
## The ticks after its use in which an oak heals, and how many of the four it is to be over then.
const HEALS: Array[int] = [8, 18, 28, 38]
const MOST_OF_THEM: int = 3
## How high over the floor the leaves of an oak begin, at the lowest, and end; and how many pixels of
## them are over one who stands under its crown: there are three times as many over its middle.
const LEAVES := Vector2i(30, 80)
const ENOUGH: int = 150


func before_all() -> void:
	super()
	_of_class(&"druid", SEED)


# --- Where it stands ------------------------------------------------------------


## As a fight begins the figures run in behind the places it has given them, and from those the party
## walks on to the enemies. An oak planted at once stands in the room, no leaf of it over the rock,
## and with each of its heals the crown is over most of the party.
func test_r3_an_oak_planted_as_a_fight_begins_is_over_the_party() -> void:
	_fight()
	for fight: int in 2:
		_walk_into_the_next()
		var behind: float = absf(_feet_of(_user).x - _fighter().x * World.TILE)
		assert_gt(behind, 1.5 * World.TILE, "(the Druid's figure is on its way in)")
		var from: int = _cast(OAK).tick
		var floors: Vector2i = _sim.expedition.chamber().floor_columns() * World.TILE
		for heal: int in HEALS:
			_play_into(from + heal)
			var drawn: Dictionary[Vector2i, Color] = await _snap()
			var under: int = 0
			for id: int in _ally_ids():
				under += 1 if _lit(drawn, _leaves_over(id)) > ENOUGH else 0
			assert_gte(under, MOST_OF_THEM, "%d: of the party under its crown" % heal)
			var out: int = 0
			for place: Vector2i in drawn:
				var inside: bool = place.x >= floors.x and place.x < floors.y + int(World.TILE)
				out += 1 if not inside and place.y < _floor_row() - LEAVES.x else 0
			assert_eq(out, 0, "%d: pixels of it over the rock" % heal)


# --- What is drawn --------------------------------------------------------------


## The box over hero [param id], as wide as a head, that the leaves of an oak are in.
func _leaves_over(id: int) -> Rect2i:
	var left: int = roundi(_feet_of(id).x) - 6
	return Rect2i(left, _floor_row() - LEAVES.y, 13, LEAVES.y - LEAVES.x)

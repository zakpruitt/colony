extends ColonyTest
## Acceptance tests for specs/275-a-send-test-that-stands-alone/spec.md.
##
## test_254's panel lists Content.trip_ids() and fails when an earlier script of its process has
## put a trip in and taken it out with _put_content, which listed the kind by id: the trips came
## back as day, long, short. These hold _put_content to the order Content keeps for each kind.

## Every kind the data lists by more than its ids, each with a definition of it to put in.
const ORDERED: Array[Content.Kind] = [
	Content.Kind.UPGRADES,
	Content.Kind.TRAINING,
	Content.Kind.AREAS,
	Content.Kind.RESOURCES,
	Content.Kind.COSMETICS,
	Content.Kind.PETS,
	Content.Kind.TRIPS,
	Content.Kind.FINDS,
	Content.Kind.DRAUGHTS,
]
const MADE_UP: StringName = &"test_275_made_up"

var _put: Array[Content.Kind] = []


func after_each() -> void:
	for kind: Content.Kind in _put:
		_put_content(kind, MADE_UP, null)
	_put.clear()
	super()


## The ids of [param kind] as Content lists them now, copied.
static func _listed_now(kind: Content.Kind) -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(Content._ids_of(kind))
	return ids


## A copy of the first definition of [param kind] under [constant MADE_UP], set to come last.
static func _made_up(kind: Content.Kind) -> Resource:
	var first: Resource = Content._find(kind, Content._ids_of(kind)[0])
	var def: Resource = first.duplicate()
	def.set(&"id", MADE_UP)
	if &"order" in def:
		def.set(&"order", 1 << 20)
	return def


# --- R2 ------------------------------------------------------------------------


func test_r2_the_trips_come_back_in_their_order() -> void:
	var trips: Array[StringName] = [&"short_trip", &"day_trip", &"long_trip"]
	assert_eq(_listed_now(Content.Kind.TRIPS), trips, "setup: the trips by their order")
	_put_content(Content.Kind.TRIPS, MADE_UP, _made_up(Content.Kind.TRIPS))
	_put.append(Content.Kind.TRIPS)
	assert_eq(_listed_now(Content.Kind.TRIPS), trips + [MADE_UP], "one put in comes by its order")
	_put_content(Content.Kind.TRIPS, MADE_UP, null)
	_put.clear()
	assert_eq(_listed_now(Content.Kind.TRIPS), trips, "taken out, the trips as they were")
	assert_true(Content.trip_ids().is_read_only(), "and read-only")


# --- R3 ------------------------------------------------------------------------


func test_r3_every_kind_keeps_its_order() -> void:
	for kind: Content.Kind in ORDERED:
		var before: Array[StringName] = _listed_now(kind)
		var first: StringName = before[0]
		var def: Resource = Content._find(kind, first)
		_put_content(kind, MADE_UP, _made_up(kind))
		_put.append(kind)
		assert_eq(_listed_now(kind), before + [MADE_UP], "%s: one put in comes by its order" % kind)
		_put_content(kind, first, def)
		assert_eq(_listed_now(kind), before + [MADE_UP], "%s: one put back keeps its place" % kind)
		_put_content(kind, MADE_UP, null)
		_put.erase(kind)
		assert_eq(_listed_now(kind), before, "%s: taken out, as they were" % kind)

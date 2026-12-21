extends ColonyTest
## Acceptance test for specs/274-the-second-round-in-balance/spec.md, R3a: an empty place of the
## notice board draws its request's area as the party's own two times in three, else evenly from
## the other open areas (all of them when the party's own cannot take the request drawn).

## Where a new game's party stands.
const HERE: StringName = &"mossy_hollow"
const OTHERS: Array[StringName] = [&"claypits", &"old_crypt"]


## A new game of [param seed_value] with [param beaten]'s guardian beaten and every area of
## [constant OTHERS] open; stepped once, so its board is full.
static func _board(seed_value: int, beaten: StringName) -> Simulation:
	var sim := Simulation.new(seed_value)
	sim.expedition.travel.guardians_beaten[beaten] = true
	for area: StringName in OTHERS:
		sim.expedition.travel.open[area] = true
	sim.step()
	return sim


func test_r3a_where_a_request_asks() -> void:
	assert_eq(Requests.OWN_AREA_NUMERATOR, 2, "two")
	assert_eq(Requests.OWN_AREA_DENOMINATOR, 3, "in three")
	var own: int = 0
	var drawn: int = 0
	var others: Dictionary[StringName, int] = {}
	for seed_value: int in range(1, 121):
		var sim: Simulation = _board(seed_value, HERE)
		assert_eq(sim.expedition.place, HERE, "the party stands in Mossy Hollow")
		for place: int in Requests.PLACES:
			var area: StringName = sim.requests.area_at(place)
			drawn += 1
			if area == HERE:
				own += 1
			else:
				others[area] = others.get(area, 0) + 1
	var share: float = own / float(drawn)
	assert_between(share, 0.58, 0.75, "its own area two times in three (%d of %d)" % [own, drawn])
	assert_eq(others.size(), 2, "else the other open areas: %s" % others)
	var low: int = mini(others[OTHERS[0]], others[OTHERS[1]])
	var high: int = maxi(others[OTHERS[0]], others[OTHERS[1]])
	assert_gt(low * 2, high, "evenly between them: %s" % others)

	# A guardian request the party's own area cannot take (its guardian stands) goes where one fell.
	var guardians: int = 0
	for seed_value: int in range(1, 121):
		var sim: Simulation = _board(seed_value, OTHERS[0])
		for place: int in Requests.PLACES:
			var def: RequestDef = Content.request(sim.requests.request_at(place))
			if def.kind == RequestDef.Kind.GUARDIAN:
				guardians += 1
				assert_eq(sim.requests.area_at(place), OTHERS[0], "only where a guardian fell")
	assert_gt(guardians, 0, "guardian requests were drawn")

	# One draw of the place and the tick: twins post the same.
	var a: Simulation = _board(9, HERE)
	var b: Simulation = _board(9, HERE)
	assert_eq(a.state_hash(), b.state_hash(), "twins draw the same board")

extends ColonyTest
## Acceptance tests for specs/260-the-works-in-balance/spec.md: the shape of the numbers the
## balance run settled on (R3). The bands themselves are measured by 300-hour runs, recorded in
## docs/balance.md, too long for the suite.

const KILN: StringName = &"kiln"
const BEACON: StringName = &"beacon"
## The look the balance run plays, in real hours.
const LOOK_HOURS: float = 2.0
## R3's band for the Beacon's light, read as hours of firing at the last level, less the batches a
## full queue fires after a look has filled it.
const FIRING_LEAST: float = 150.0
const FIRING_MOST: float = 260.0


## Real hours a batch takes at the kiln's last level.
static func _last_batch_hours(kiln: WorkshopDef) -> float:
	return GamePace.real_of_ticks(kiln.batch_ticks(kiln.levels())) / 3600.0


func test_r3_the_beacons_prices_rise() -> void:
	var beacon: GreatWorkDef = Content.great_work(BEACON)
	assert_eq(beacon.stage_prices.size(), 4, "four stages")
	for i: int in range(1, beacon.stage_prices.size()):
		assert_gt(
			beacon.stage_prices[i],
			beacon.stage_prices[i - 1],
			"stage %d asks more than stage %d" % [i + 1, i]
		)
	var kiln: WorkshopDef = Content.workshop(KILN)
	assert_eq(kiln.inputs.keys(), [&"clay", &"embers"], "the recipe stays clay and embers")


func test_r3_the_light_takes_its_firing() -> void:
	var beacon: GreatWorkDef = Content.great_work(BEACON)
	var kiln: WorkshopDef = Content.workshop(KILN)
	var total: int = 0
	for price: int in beacon.stage_prices:
		total += price
	var batches: int = ceili(total / float(kiln.amount))
	var queue: int = kiln.level_holds.back()
	var hours: float = _last_batch_hours(kiln)
	assert_true(
		queue * hours >= LOOK_HOURS,
		"a full queue (%d batches of %.2f h) keeps firing through a look" % [queue, hours]
	)
	var firing: float = (batches - queue) * hours
	assert_between(
		firing,
		FIRING_LEAST,
		FIRING_MOST,
		"the light's %d batches, less a queue of %d, at %.2f h each" % [batches, queue, hours]
	)


func test_r3_a_haul_an_hour_falls_with_length() -> void:
	var ids: Array[StringName] = Content.trip_ids()
	assert_eq(ids.size(), 3, "three trips")
	var before: float = INF
	var before_minutes: int = 0
	for id: StringName in ids:
		var trip: TripDef = Content.trip(id)
		assert_gt(trip.game_minutes, before_minutes, "%s is longer than the one before" % id)
		var an_hour: float = trip.haul / (GamePace.real_of_ticks(trip.ticks()) / 3600.0)
		assert_lt(an_hour, before, "%s brings less an hour than a shorter trip" % id)
		before = an_hour
		before_minutes = trip.game_minutes

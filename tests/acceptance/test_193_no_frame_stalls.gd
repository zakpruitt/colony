extends "res://tests/support/play_fixture.gd"
## Acceptance tests for specs/193-no-frame-stalls-on-a-fight/spec.md.
##
## R1 found two things. A fight's first frame measured how far each fighter's pixels reach
## (SpriteBounds.reach: some 360 poses of a copy of the character, once a sheet), and a kill's
## frame placed its numbers by working out every box of every path again for every spot tried
## (NumberPlace). R2's test counts the reaches measured, R3's the paths worked out; R4's two see
## that what is measured ahead, and where a number starts, is what it was.

const SEED: int = 7
## A party of this level uses its abilities from a fight's first tick.
const LEVEL: int = 20
const KNIGHT: int = 1
## The blows a kill's frame tells of at once.
const BLOWS: int = 4
## The numbers over the monster as the kill comes: enough that a new one tries several steps.
const SHOWING: int = 6
## Scenes of numbers placed one after another, and the most numbers in one.
const SCENES: int = 60
const CROWD: int = 14
## A colour for each number a test of the numbers' cost shows over one monster: blows of one
## colour told together join (spec 205), and these must each be a number of its own.
const HUES: Array[StringName] = [
	&"white",
	&"gold",
	&"bone",
	&"soft",
	&"faint",
	&"knight",
	&"mage",
	&"rogue",
	&"cleric",
	&"knight_hot",
	&"mage_hot"
]

## The reaches measured, and those still to be counted, as the test found them.
var _reaches_kept: Dictionary[String, float] = {}
var _uncounted_kept: Dictionary[String, bool] = {}


func before_each() -> void:
	super()
	_reaches_kept = SpriteBounds._reaches.duplicate()
	_uncounted_kept = SpriteBounds._uncounted.duplicate()


func after_each() -> void:
	SpriteBounds.drop_unfinished()
	SpriteBounds._reaches.assign(_reaches_kept)
	SpriteBounds._uncounted.assign(_uncounted_kept)
	super()


# --- Helpers -------------------------------------------------------------------


## A game whose party is of [constant LEVEL], shown with its effects, no reach yet measured.
func _fresh_world() -> void:
	SpriteBounds._reaches.clear()
	SpriteBounds.drop_unfinished()
	var simulation := Simulation.new(SEED, Labyrinth.Shape.WINDING)
	raise_party(simulation, LEVEL)
	_show(simulation, true)


## The sheets of the sprites the world shows whose reach is not yet measured.
func _unmeasured() -> Array[String]:
	var found: Array[String] = []
	for id: int in _world.cast.sprites:
		var due: String = SpriteBounds.reach_due(_world.cast.sprites[id])
		if not due.is_empty() and not found.has(due):
			found.append(due)
	return found


## Plays to the end of the fight under way, and returns how many abilities aimed at the other
## side were begun in it from here: each asks how far two fighters reach.
func _play_out_fight() -> int:
	var aimed: int = 0
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		var told: Array[SimEvent] = _play_frame()
		for event: SimEvent in told:
			var started: bool = event.kind == SimEvent.Kind.ABILITY_STARTED
			if started and event.target_id >= Expedition.FIRST_MONSTER_ID:
				aimed += 1
		if _has(told, SimEvent.Kind.ENCOUNTER_ENDED):
			return aimed
	fail_test("the fight did not end")
	return aimed


## A number of [param amount] over [param target_id] in the [param index]th of [constant HUES],
## as a blow's.
func _number_on(target_id: int, amount: int, index: int) -> void:
	_fx.numbers.show_number(target_id, amount, &"damage", HUES[index], false)


## A living monster of the fight under way that the world shows, or -1.
func _monster_fought() -> int:
	var battle: Battle = _sim.expedition.battle
	if battle == null:
		return -1
	for monster: Combatant in battle.monsters:
		if monster.is_alive() and _world.character(monster.id) != null:
			return monster.id
	return -1


## A number as CombatEffects makes one, not yet placed: a crit one time in four.
func _fresh_number(rng: RandomNumberGenerator) -> FxText:
	var crit: bool = rng.randi_range(0, 3) == 0
	var number := FxText.new()
	number.kind = &"damage" if rng.randi_range(0, 2) > 0 else &"heal"
	number.text = str(rng.randi_range(1, 99999)) + ("!" if crit else "")
	number.scale_factor = CombatEffects.CRIT_SCALE if crit else CombatEffects.NUMBER_SCALE
	number.life = CombatEffects.CRIT_LIFE if crit else CombatEffects.NUMBER_LIFE
	number.gravity = CombatEffects.NUMBER_GRAVITY
	return number


## The same number again, for the other way of placing it.
func _twin(number: FxText) -> FxText:
	var twin := FxText.new()
	twin.kind = number.kind
	twin.text = number.text
	twin.scale_factor = number.scale_factor
	twin.life = number.life
	twin.gravity = number.gravity
	return twin


# --- Placing a number a box at a time -------------------------------------------
# NumberPlace.place as it was before it worked from an arc's furthest points: every box of every
# path, for every spot. What the game places is compared with it.


static func _place_by_boxes(
	number: FxText,
	base: Vector2,
	drift: float,
	lean: float,
	target: Vector2,
	view: Rect2,
	showing: Array[FxText]
) -> bool:
	var leap: float = CombatEffects.NUMBER_LEAP
	var inside: Rect2 = view.grow(-NumberPlace.SCREEN_MARGIN)
	var keep_on_screen: bool = inside.has_point(target)
	var best_clash: float = INF
	var best_at: Vector2 = base
	var best_velocity := Vector2(drift * lean, -leap)
	var paths: Array[Array] = []
	for other: FxText in showing:
		if other == number or (other.kind != &"damage" and other.kind != &"heal"):
			continue
		var boxes: Array[Rect2] = []
		var t: float = 0.0
		while t < number.life and other.age + t < other.life:
			boxes.append(other.rect_at(other.age + t))
			t += NumberPlace.PATH_STEP
		if not boxes.is_empty():
			paths.append(boxes)
	for spot: Vector2i in NumberPlace.SPOTS:
		var side: float = signf(spot.x) if spot.x != 0 else lean
		number.velocity = Vector2(drift * side, -leap)
		number.start(base + Vector2(spot.x * NumberPlace.STEP, -spot.y * NumberPlace.RISE))
		if keep_on_screen:
			number.start(number.position + _shift_by_boxes(number, inside))
		var clash: float = _clash_by_boxes(_path_by_boxes(number), paths)
		if clash < best_clash:
			best_clash = clash
			best_at = number.position
			best_velocity = number.velocity
		if clash <= 0.0:
			break
	if best_clash > 0.0:
		return false
	number.velocity = best_velocity
	number.start(best_at)
	return true


static func _clash_by_boxes(mine: Array[Rect2], paths: Array[Array]) -> float:
	var worst: float = 0.0
	for theirs: Array in paths:
		for i: int in mini(mine.size(), theirs.size()):
			var my_box: Rect2 = mine[i]
			var their_box: Rect2 = theirs[i]
			var smaller: float = minf(my_box.get_area(), their_box.get_area())
			if smaller > 0.0:
				var shared: float = my_box.intersection(their_box).get_area()
				worst = maxf(worst, shared / smaller - NumberPlace.OVERLAP)
	return maxf(worst, 0.0)


static func _path_by_boxes(number: FxText) -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	var t: float = 0.0
	while t < number.life:
		boxes.append(number.rect_at(t))
		t += NumberPlace.PATH_STEP
	return boxes


static func _shift_by_boxes(number: FxText, view: Rect2) -> Vector2:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var t: float = 0.0
	while t <= number.life:
		var box: Rect2 = number.rect_at(t)
		low = low.min(box.position)
		high = high.max(box.end)
		t += NumberPlace.PATH_STEP
	var shift := Vector2.ZERO
	if low.x < view.position.x:
		shift.x = view.position.x - low.x
	elif high.x > view.end.x:
		shift.x = view.end.x - high.x
	if low.y < view.position.y:
		shift.y = view.position.y - low.y
	elif high.y > view.end.y:
		shift.y = view.end.y - high.y
	return shift.round()


# --- R2 ------------------------------------------------------------------------


func test_r2_a_second_fight_works_nothing_out_again() -> void:
	_fresh_world()
	var before: int = SpriteBounds.measured
	var sheets: int = _unmeasured().size()
	assert_gt(sheets, 4, "the heroes' sheets and the waiting monsters' are still to be measured")

	# Up to the frame the first fight's first event is shown in: all are measured before it.
	var due_before: Array[String] = _unmeasured()
	var slowest: int = 0
	var began: bool = false
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		due_before = _unmeasured()
		var measured: int = SpriteBounds.measured
		began = _has(_play_frame(), SimEvent.Kind.ENCOUNTER_STARTED)
		if began:
			break
		slowest = maxi(slowest, SpriteBounds.measured - measured)
	assert_true(began, "a fight began")
	assert_eq(due_before, [] as Array[String], "every reach is measured before the fight's frame")
	assert_gte(SpriteBounds.measured - before, sheets, "each sheet's was measured, ahead")
	assert_lte(slowest, 1, "no frame before it measured more than one sheet's")

	var first: int = SpriteBounds.measured
	var aimed: int = _play_out_fight()
	assert_gt(aimed, 0, "abilities were aimed in the first fight: reaches were asked for")
	assert_eq(SpriteBounds.measured, first, "the first fight measured none")

	assert_true(_play_until(SimEvent.Kind.ENCOUNTER_STARTED), "a second fight began")
	var second: int = SpriteBounds.measured
	aimed = _play_out_fight()
	assert_gt(aimed, 0, "abilities were aimed in the second fight")
	assert_eq(SpriteBounds.measured, second, "the second fight measured none")
	assert_eq(_unmeasured(), [] as Array[String], "and every sprite's reach is known")


func test_r2_a_reach_measured_ahead_is_the_reach_measured_whole() -> void:
	_fresh_world()
	var sprite: CharacterSprite = _world.character(KNIGHT)
	var sheet: String = SpriteBounds.reach_due(sprite)
	assert_ne(sheet, "", "the Knight's reach is still to be measured")
	var made: int = CharacterSprite._created
	var whole: float = SpriteBounds.reach(sprite)
	assert_gt(whole, 0.0, "measured whole when a fight asks first")
	assert_eq(CharacterSprite._created, made + 1, "its copy is counted as a sprite, as asked for")
	SpriteBounds.reach(sprite)
	assert_eq(CharacterSprite._created, made + 1, "and once")

	# The copy's phase is the count of sprites made, so each measure starts from the same count.
	SpriteBounds._reaches.erase(sheet)
	CharacterSprite._created = made
	var due: Array[String] = [sheet]
	var calls: int = 0
	while not due.is_empty() and calls < SpriteBounds.REACH_STEPS:
		SpriteBounds.measure_ahead(due, World.REACH_STEPS)
		calls += 1
	assert_eq(
		calls, ceili(float(SpriteBounds.REACH_STEPS) / World.REACH_STEPS), "a few poses a call"
	)
	assert_eq(CharacterSprite._created, made, "measured ahead, its copy is not counted")
	assert_eq(SpriteBounds.reach(sprite), whole, "the same reach, measured a few poses at a time")
	assert_eq(CharacterSprite._created, made + 1, "the copy is counted when a fight asks")

	# Half measured when a fight asks: it is finished there, and is the same.
	SpriteBounds._reaches.erase(sheet)
	CharacterSprite._created = made
	due = [sheet]
	SpriteBounds.measure_ahead(due, World.REACH_STEPS)
	assert_eq(SpriteBounds.reach(sprite), whole, "the same reach, finished when asked for")
	SpriteBounds.measure_ahead(due, World.REACH_STEPS)
	assert_eq(due, [] as Array[String], "and it is not measured again")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_kill_builds_nothing_it_can_keep() -> void:
	_fresh_world()
	assert_true(_play_until(SimEvent.Kind.HIT), "a blow landed")
	var target: int = _monster_fought()
	assert_gt(target, 0, "a monster is fought")
	# Numbers showing, each a few frames old.
	for i: int in SHOWING:
		_number_on(target, 100 + i, i)
		_play_frame(false)
	var showing: int = _fx.live_numbers()
	assert_gte(showing, SHOWING, "numbers are showing")

	# A kill: four blows told in one frame, each number placed clear of every one before it.
	var made: int = FxText.paths_made
	var arcs: int = NumberPlace.arcs_made
	for i: int in BLOWS:
		_number_on(target, 2000 + i, SHOWING + i)
	# A number's own path is worked out once for each way it may drift, then slid to each step.
	assert_gt(NumberPlace.arcs_made, arcs, "the new numbers' paths were worked out")
	assert_lte(
		NumberPlace.arcs_made - arcs, 2 * BLOWS, "a number's path once a side, not once a step"
	)
	var placed: int = _fx.live_numbers() - showing
	assert_gt(placed, 0, "a number of the kill is placed, among so many")
	assert_gt(FxText.paths_made, made, "the paths of the numbers showing were worked out")
	# Each blow's number but the last becomes one more showing for the blows after it.
	assert_lte(
		FxText.paths_made - made,
		showing + BLOWS - 1,
		"each showing number's path once, however many numbers the frame places"
	)

	# The same frame's next number works out only the path of the one placed before it.
	made = FxText.paths_made
	_number_on(target, 3000, SHOWING + BLOWS)
	assert_lte(FxText.paths_made - made, 1, "a number more builds none of them again")

	# A frame on, the numbers have moved: their paths are worked out from where they are.
	_play_frame(false)
	var texts: Array[FxText] = _fx.texts()
	var offsets: PackedFloat64Array = [0.0, NumberPlace.PATH_STEP]
	made = FxText.paths_made
	var newest: FxText = texts[texts.size() - 1]
	var ahead: Array[Rect2] = newest.rects_ahead(offsets, 2)
	assert_eq(FxText.paths_made, made + 1, "worked out again once it has moved on")
	assert_eq(ahead[0], newest.rect_at(newest.age), "from where it is now")
	assert_same(newest.rects_ahead(offsets, 2), ahead, "and kept until it moves again")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_number_starts_where_it_did() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 193
	var placed: int = 0
	var refused: int = 0
	var moved_in: int = 0
	for scene: int in SCENES:
		# A fight in a corner of the screen now and then, so numbers are pushed back inside.
		var view := Rect2(rng.randf_range(0.0, 9000.0), rng.randf_range(0.0, 3000.0), 640, 360)
		var feet: Vector2 = (
			view.position + Vector2(rng.randf_range(20, 620), rng.randf_range(40, 340))
		)
		if scene % 5 == 0:
			feet = view.position + Vector2(rng.randf_range(6, 30), rng.randf_range(20, 50))
		var crowded: bool = scene % 3 == 0
		var mine: Array[FxText] = []
		var theirs: Array[FxText] = []
		for n: int in CROWD:
			var number: FxText = autofree(_fresh_number(rng))
			var twin: FxText = autofree(_twin(number))
			var spread: float = 2.0 if crowded else 30.0
			var base: Vector2 = (
				feet + Vector2(rng.randf_range(-spread, spread), -rng.randf_range(10, 20))
			)
			var drift: float = rng.randf_range(0.4, 1.0) * CombatEffects.NUMBER_DRIFT
			var lean: float = -1.0 if rng.randi_range(0, 1) == 0 else 1.0
			var target: Vector2 = feet if scene % 7 != 0 else view.position - Vector2(50, 0)
			var arcs: int = NumberPlace.arcs_made
			var shown: bool = NumberPlace.place(
				number, base, CombatEffects.NUMBER_LEAP, drift, lean, target, view, mine
			)
			var was_shown: bool = _place_by_boxes(twin, base, drift, lean, target, view, theirs)
			var which: String = "scene %d number %d (%s)" % [scene, n, number.text]
			assert_eq(shown, was_shown, "%s: placed or not, as it was" % which)
			assert_lte(NumberPlace.arcs_made - arcs, 2, "%s: its path once a side" % which)
			assert_eq(number.position, twin.position, "%s: where it starts" % which)
			assert_eq(number.velocity, twin.velocity, "%s: the way it drifts" % which)
			assert_eq(number.rect_at(0.3), twin.rect_at(0.3), "%s: where it goes" % which)
			if not shown:
				refused += 1
				continue
			placed += 1
			if number.position != (base + Vector2(0, 0)).round():
				moved_in += 1
			mine.append(number)
			theirs.append(twin)
			# Some frames pass before the next blow, or none.
			var frames: int = rng.randi_range(0, 6) if not crowded else rng.randi_range(0, 1)
			for index: int in mine.size():
				mine[index].age += frames * STEP
				theirs[index].age += frames * STEP
	assert_gt(placed, SCENES * 4, "numbers were placed")
	assert_gt(refused, 0, "and some found no clear step")
	assert_gt(moved_in, SCENES, "and many started a step or more from their place")

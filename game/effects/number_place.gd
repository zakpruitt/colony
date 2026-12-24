class_name NumberPlace
extends RefCounted
## Where a damage or heal number starts over its target, so that its whole path stays clear of
## the numbers already showing (and on screen, when its target is): the first of a list of
## steps from its place whose path clashes with none. [CombatEffects] makes the number and asks.
##
## A path is the number's box every [constant PATH_STEP] of its life, and a crowded fight tries
## thirty steps for each of several numbers in one frame, so nothing here is worked out a box at a
## time that can be had another way: how far the number's arc carries it is worked out once a
## placing ([Arc]; the other way it may drift is that arc turned about), a step's edges come from
## the arc's furthest points, a step is tried without moving the number there, a step is given up
## at the first box that clashes, and the paths of the numbers showing, and the box around each,
## are theirs to keep ([method FxText.rects_ahead], [method FxText.bounds_ahead]).

## The steps tried, in order: each is STEP pixels across and RISE pixels up from the number's
## place over the target, and a number drifts the way its step leans.
const SPOTS: Array[Vector2i] = [
	Vector2i(0, 0),
	Vector2i(1, 1),
	Vector2i(-1, 1),
	Vector2i(2, 0),
	Vector2i(-2, 0),
	Vector2i(1, 2),
	Vector2i(-1, 2),
	Vector2i(3, 1),
	Vector2i(-3, 1),
	Vector2i(0, 3),
	Vector2i(2, 3),
	Vector2i(-2, 3),
	Vector2i(4, 0),
	Vector2i(-4, 0),
	Vector2i(3, 3),
	Vector2i(-3, 3),
	Vector2i(0, -1),
	Vector2i(2, -1),
	Vector2i(-2, -1),
	Vector2i(5, 2),
	Vector2i(-5, 2),
	Vector2i(1, 4),
	Vector2i(-1, 4),
	Vector2i(4, 4),
	Vector2i(-4, 4),
	Vector2i(6, 0),
	Vector2i(-6, 0),
	Vector2i(0, 5),
	Vector2i(3, 5),
	Vector2i(-3, 5),
]
const STEP: float = 8.0
## The steps tried beside a big word, as many as [constant SPOTS] and no further across, so a
## number still reads as its target's: past its ends, then over it, then down over the target's
## body. [constant SPOTS] has most of its steps where such a word is.
const BESIDE_SPOTS: Array[Vector2i] = [
	Vector2i(0, 0),
	Vector2i(5, 0),
	Vector2i(-5, 0),
	Vector2i(6, 0),
	Vector2i(-6, 0),
	Vector2i(0, 5),
	Vector2i(2, 5),
	Vector2i(-2, 5),
	Vector2i(4, 5),
	Vector2i(-4, 5),
	Vector2i(0, 4),
	Vector2i(6, 3),
	Vector2i(-6, 3),
	Vector2i(0, -4),
	Vector2i(3, -4),
	Vector2i(-3, -4),
	Vector2i(6, -4),
	Vector2i(-6, -4),
	Vector2i(0, -5),
	Vector2i(3, -5),
	Vector2i(-3, -5),
	Vector2i(5, -5),
	Vector2i(-5, -5),
	Vector2i(0, -6),
	Vector2i(2, -6),
	Vector2i(-2, -6),
	Vector2i(4, -6),
	Vector2i(-4, -6),
	Vector2i(6, -6),
	Vector2i(-6, -6),
]
## The kinds of [FxText] a number's path keeps clear of, beside every big word ([BigWords]).
const KEPT_CLEAR: Array[StringName] = [&"damage", &"heal", &"name"]
const RISE: float = 9.0
## Two numbers clash when their boxes share more than this share of the smaller box.
const OVERLAP: float = 0.25
## The same of a number and an ability's name, whose letters are small: almost none.
const NAME_OVERLAP: float = 0.05
## Seconds between the points of a path checked for clashes.
const PATH_STEP: float = 1.0 / 60.0
## Pixels kept clear between a number and the edge of the screen (a crit's shake fits inside).
const SCREEN_MARGIN: float = 4.0

## How many arcs were worked out ([Arc]), ever: a test sees one a placing by this, however many
## steps and sides the placing tries (the second side is the first turned about).
static var arcs_made: int = 0
## How many steps were tried, ever.
static var steps_tried: int = 0
## The moments of a path, in seconds from its start: each PATH_STEP after the one before, added up
## as a clock would, as far as the longest life asked about. Made once.
static var _offsets: PackedFloat64Array = [0.0]


## Starts [param number] (not yet shown, and with no sway: a number has none) at the first step
## from [param base] whose path is clear of the numbers, abilities' names and big words in
## [param showing], moving up at
## [param leap] and sideways at [param drift] the way its step leans ([param lean] for a step
## straight up). While [param target] (the target's feet) is in [param view] (the part of the
## world on screen), the path is kept inside it too.
## The steps are those beside a big word if [param beside].
## False when no step is clear: the number is then not to be shown.
static func place(
	number: FxText,
	base: Vector2,
	leap: float,
	drift: float,
	lean: float,
	target: Vector2,
	view: Rect2,
	showing: Array[FxText],
	beside: bool = false
) -> bool:
	var inside: Rect2 = view.grow(-SCREEN_MARGIN)
	var keep_on_screen: bool = inside.has_point(target)
	var offsets: PackedFloat64Array = _moments(number.life)
	# A path is the moments before the end of the number's life; keeping it on screen looks at the
	# moment of its end as well, when a moment falls on it.
	var count: int = 0
	while offsets[count] < number.life:
		count += 1
	var kept: int = count
	while offsets[kept] <= number.life:
		kept += 1
	# The paths of the numbers showing do not depend on the spot tried: worked out once.
	var paths: Array[Array] = []
	var lengths: PackedInt32Array = []
	var bounds: Array[Rect2] = []
	var shares: PackedFloat64Array = []
	var stills: Array[FxText] = []
	for other: FxText in showing:
		if other == number or not (other.big or KEPT_CLEAR.has(other.kind)):
			continue
		if other.is_still():
			stills.append(other)
			continue
		var boxes: Array[Rect2] = other.rects_ahead(offsets, count)
		var length: int = mini(boxes.size(), count)
		if length > 0:
			paths.append(boxes)
			lengths.append(length)
			bounds.append(other.bounds_ahead(length))
			shares.append(_share(other))
	var arcs: Dictionary[float, Arc] = {}
	var anchor: Vector2 = base
	for spot: Vector2i in BESIDE_SPOTS if beside else SPOTS:
		steps_tried += 1
		var side: float = signf(spot.x) if spot.x != 0 else lean
		number.velocity = Vector2(drift * side, -leap)
		if not arcs.has(side):
			arcs[side] = (
				Arc.turned(arcs[-side])
				if arcs.has(-side)
				else Arc.new(number, offsets, count, kept)
			)
		var arc: Arc = arcs[side]
		anchor = base + Vector2(spot.x * STEP, -spot.y * RISE)
		if keep_on_screen:
			anchor = number.position_from(anchor, number.age) + _shift_inside(arc, anchor, inside)
		if (
			not _on_still(arc, anchor, stills)
			and not _clashes(arc, anchor, paths, lengths, bounds, shares)
		):
			# Its anchor is its place from now on: where it is drawn, on whole pixels.
			number.start(anchor)
			number.start(number.position)
			return true
	number.start(anchor)  # where the last step tried left it, as a number placed nowhere is
	return false


## How far a number's arc carries it from its anchor at each moment of its path, drifting one
## way, and the furthest of that while its box keeps one size (it shows a size larger as it
## appears): from those, the edges of a path from any anchor are had without going along it.
class Arc:
	extends RefCounted
	## [method FxText.moved_at] at each moment, the last of them the moment of the life's end
	## when one falls on it.
	var moved: PackedVector2Array = []
	## Each run of moments through which the box keeps one size: the first moment after it, the
	## box ([method FxText.box_at]) and its area.
	var ends: PackedInt32Array = []
	var boxes: Array[Rect2] = []
	var areas: PackedFloat64Array = []
	## The moments of the path itself.
	var count: int = 0
	## Per run, the least and the most of [member moved] (x and y apart) over its moments of the
	## path, and over those with the moment of the life's end.
	var path_low: PackedVector2Array = []
	var path_high: PackedVector2Array = []
	var kept_low: PackedVector2Array = []
	var kept_high: PackedVector2Array = []

	## The arc of [param other] drifting the other way: its moves turned about, its boxes the
	## same. A drift's move across is its speed times the time, so the other way's is exactly
	## that move negated.
	static func turned(other: Arc) -> Arc:
		var made := Arc.new(null, PackedFloat64Array(), other.count, 0)
		made.ends = other.ends
		made.boxes = other.boxes
		made.areas = other.areas
		made.moved = other.moved.duplicate()
		for index: int in made.moved.size():
			made.moved[index].x = -made.moved[index].x
		made.path_low = _turned(other.path_high, other.path_low)
		made.path_high = _turned(other.path_low, other.path_high)
		made.kept_low = _turned(other.kept_high, other.kept_low)
		made.kept_high = _turned(other.kept_low, other.kept_high)
		return made

	## The least (or the most) of moves turned about: the most (or the least) across of the
	## moves, negated, [param down]'s own up and down.
	static func _turned(across: PackedVector2Array, down: PackedVector2Array) -> PackedVector2Array:
		var made: PackedVector2Array = []
		for index: int in across.size():
			made.append(Vector2(-across[index].x, down[index].y))
		return made

	func _init(number: FxText, offsets: PackedFloat64Array, in_path: int, kept: int) -> void:
		count = in_path
		if number == null:
			return  # turned from another
		NumberPlace.arcs_made += 1
		# FxText.moved_at and box_at, worked out here as they are there: a box changes only with
		# the font's size, so it is asked for only then.
		var velocity: Vector2 = number.velocity
		var gravity: float = number.gravity
		var size: int = -1
		var run: int = -1
		var path_from := Vector2(INF, INF)
		var path_to := Vector2(-INF, -INF)
		var kept_from := Vector2(INF, INF)
		var kept_to := Vector2(-INF, -INF)
		for index: int in kept:
			var at_age: float = offsets[index]
			var by: Vector2 = velocity * at_age + Vector2(0, 0.5 * gravity * at_age * at_age)
			var size_now: int = number.size_at(at_age)
			if size_now != size:
				size = size_now
				var box: Rect2 = number.box_at(at_age)
				if boxes.is_empty() or box != boxes[run]:
					if run >= 0:
						_close(run, path_from, path_to, kept_from, kept_to)
					boxes.append(box)
					areas.append(box.get_area())
					ends.append(index)
					path_low.append(Vector2.ZERO)
					path_high.append(Vector2.ZERO)
					kept_low.append(Vector2.ZERO)
					kept_high.append(Vector2.ZERO)
					run += 1
					path_from = Vector2(INF, INF)
					path_to = Vector2(-INF, -INF)
					kept_from = Vector2(INF, INF)
					kept_to = Vector2(-INF, -INF)
			moved.append(by)
			ends[run] = index + 1
			kept_from = kept_from.min(by)
			kept_to = kept_to.max(by)
			if index < in_path:
				path_from = path_from.min(by)
				path_to = path_to.max(by)
		if run >= 0:
			_close(run, path_from, path_to, kept_from, kept_to)

	## Keeps the least and the most of run [param run]'s moves.
	func _close(
		run: int, path_from: Vector2, path_to: Vector2, kept_from: Vector2, kept_to: Vector2
	) -> void:
		path_low[run] = path_from
		path_high[run] = path_to
		kept_low[run] = kept_from
		kept_high[run] = kept_to


## True when the path of a number on [param arc] from [param anchor] crosses one of [param paths]
## (each another number's boxes at the same moments, the first of [param lengths] of them, with
## its [param bounds]): when a box of its shares more than that one's of [param shares] of the
## smaller of the two with theirs at the same moment.
static func _clashes(
	arc: Arc,
	anchor: Vector2,
	paths: Array[Array],
	lengths: PackedInt32Array,
	bounds: Array[Rect2],
	shares: PackedFloat64Array
) -> bool:
	if paths.is_empty():
		return false
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for run: int in arc.boxes.size():
		if arc.path_low[run].x > arc.path_high[run].x:
			continue  # the moment of the life's end alone: not of the path
		var box: Rect2 = arc.boxes[run]
		low = low.min(box.position + (anchor + arc.path_low[run]).round())
		high = high.max(box.position + (anchor + arc.path_high[run]).round() + box.size)
	var mine := Rect2(low, high - low)
	for k: int in paths.size():
		if not mine.intersects(bounds[k]):
			continue  # no box of one can share anything with a box of the other
		var theirs: Array = paths[k]
		var length: int = mini(arc.count, lengths[k])
		var from: int = 0
		for run: int in arc.boxes.size():
			var corner: Vector2 = arc.boxes[run].position
			var size: Vector2 = arc.boxes[run].size
			var area: float = arc.areas[run]
			for i: int in range(from, mini(arc.ends[run], length)):
				var their_box: Rect2 = theirs[i]
				var smaller: float = minf(area, their_box.get_area())
				if smaller > 0.0:
					var my_box := Rect2(corner + (anchor + arc.moved[i]).round(), size)
					if my_box.intersection(their_box).get_area() / smaller - shares[k] > 0.0:
						return true
			from = arc.ends[run]
	return false


## How many moments of a path pass before [param word] is gone.
static func _moments_left(word: FxText) -> int:
	return ceili((word.life - word.age) / PATH_STEP)


## True when the path of a number on [param arc] from [param anchor] touches the box of one of
## [param words], big words that stand still.
static func _on_still(arc: Arc, anchor: Vector2, words: Array[FxText]) -> bool:
	for word: FxText in words:
		var there: Rect2 = word.still_box()
		var length: int = mini(arc.count, _moments_left(word))
		var from: int = 0
		for run: int in arc.boxes.size():
			var box: Rect2 = arc.boxes[run]
			for i: int in range(from, mini(arc.ends[run], length)):
				var at: Vector2 = box.position + (anchor + arc.moved[i]).round()
				if there.intersects(Rect2(at, box.size)):
					return true
			from = arc.ends[run]
	return false


## The share of the smaller box a number may cover of [param other]: nothing of a big word.
static func _share(other: FxText) -> float:
	if other.big:
		return 0.0
	return NAME_OVERLAP if other.kind == &"name" else OVERLAP


## True when [param words], a big word placed but not yet shown, would share a pixel with one of
## [param others] at some moment while both show, each going its own way, were it [param by] from
## its place (whole pixels). The paths are the ones they keep, so asking for more places works
## none out again.
static func meets(words: FxText, others: Array[FxText], by: Vector2) -> bool:
	var offsets: PackedFloat64Array = _moments(words.life)
	var count: int = 0
	while offsets[count] < words.life:
		count += 1
	var mine: Array[Rect2] = words.rects_ahead(offsets, count)
	for other: FxText in others:
		var theirs: Array[Rect2] = other.rects_ahead(offsets, count)
		var shared: int = mini(mine.size(), theirs.size())
		if shared == 0:
			continue
		var around: Rect2 = other.bounds_ahead(theirs.size())
		around.position -= by  # theirs moved, not each of ours
		if not words.bounds_ahead(mine.size()).intersects(around):
			continue
		for i: int in shared:
			if mine[i].intersects(Rect2(theirs[i].position - by, theirs[i].size)):
				return true
	return false


## True when the path [param number] has left, were it to show [param words] from now and pop
## for them ([method FxText.rects_grown]), touches a big word in [param showing] or shares more
## than OVERLAP of the smaller box with the path of another number there at some moment: a join is
## tried so, measuring no words and changing nothing the number keeps. The others' paths are the
## ones they keep, asked for as far as a placing of a number of this one's life asks.
static func clashes(number: FxText, words: String, showing: Array[FxText]) -> bool:
	var offsets: PackedFloat64Array = _moments(number.life)
	var count: int = 0
	while offsets[count] < number.life:
		count += 1
	var mine: Array[Rect2] = number.rects_grown(words, offsets, count)
	if mine.is_empty():
		return false
	var around: Rect2 = mine[0]
	for box: Rect2 in mine:
		around = around.merge(box)
	for other: FxText in showing:
		var numbered: bool = other.kind == &"damage" or other.kind == &"heal"
		if other == number or not (other.big or numbered):
			continue
		if other.is_still():
			for i: int in mini(mine.size(), _moments_left(other)):
				if other.still_box().intersects(mine[i]):
					return true
			continue
		var theirs: Array[Rect2] = other.rects_ahead(offsets, count)
		var shared: int = mini(mine.size(), theirs.size())
		if shared == 0 or not around.intersects(other.bounds_ahead(mini(theirs.size(), count))):
			continue
		var most: float = _share(other)
		for i: int in shared:
			var smaller: float = minf(mine[i].get_area(), theirs[i].get_area())
			if smaller > 0.0 and mine[i].intersection(theirs[i]).get_area() / smaller > most:
				return true
	return false


## The moments of a path that lasts [param seconds], and one past its end.
static func _moments(seconds: float) -> PackedFloat64Array:
	while _offsets[_offsets.size() - 1] <= seconds:
		_offsets.append(_offsets[_offsets.size() - 1] + PATH_STEP)
	return _offsets


## The move that keeps every box on the path of a number on [param arc] from [param anchor]
## inside [param view], the moment of its life's end with them.
static func _shift_inside(arc: Arc, anchor: Vector2, view: Rect2) -> Vector2:
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	# Rounding and adding keep their order, so the box furthest out is the one the arc has
	# carried furthest: no other need be looked at.
	for run: int in arc.boxes.size():
		var box: Rect2 = arc.boxes[run]
		low = low.min(box.position + (anchor + arc.kept_low[run]).round())
		high = high.max(Rect2(box.position + (anchor + arc.kept_high[run]).round(), box.size).end)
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

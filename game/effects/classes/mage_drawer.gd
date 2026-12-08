class_name MageDrawer
extends ClassDrawer
## The looks of the Mage's abilities: starlight, thin lines, four-pointed stars and rings. Each
## ability's look is a [MageLook] of its own ([MageLance], [MageComet], [MageDarts], [MageRift]),
## which this hands the ability's events and acts to; here is what the four share: where the orb
## at the staff's tip and a fighter's middle are, and lines, rings and stars painted as runs of
## pixels rather than a call a pixel.
##
## A later landing is drawn only if it reached someone: its [LandingBook] keeps the landings
## heard in a sync, whom each reached and the Mage's own shots due, and hands each on as the sync
## settles ([method advance]) or the fight ends ([method fight_over]), whichever is first. A
## fight's end ends what waits on it, but what is under way plays out (a beam, a comet in the
## air, a dart in the air, a cross).

## Where the orb at the staff's tip is, from the feet, toward the Mage's facing.
const ORB: Vector2 = Vector2(5, -29)
## Pixels a unit ring is worked out for, at most, round its edge.
const RING_POINTS: int = 96

## A unit circle's points, worked out once.
var _unit := PackedVector2Array()


func _init() -> void:
	add_look(MageLance.ID, MageLance.new(self))
	add_look(MageComet.ID, MageComet.new(self))
	add_look(MageDarts.ID, MageDarts.new(self))
	add_look(MageRift.ID, MageRift.new(self))
	for i: int in RING_POINTS:
		var angle: float = TAU * i / RING_POINTS
		_unit.append(Vector2(cos(angle), sin(angle)))


func class_id() -> StringName:
	return &"mage"


# --- For the looks ------------------------------------------------------------


## The orb at the staff's tip of a Mage standing at [param feet], facing [param facing].
static func orb(feet: Vector2, facing: float) -> Vector2:
	return feet + Vector2(ORB.x * facing, ORB.y)


## A line of whole pixels from [param from] to [param to] in [param colour], painted as runs
## along its longer way. With [param on] above 0 it is dashed: [param on] pixels lit, then
## [param off] dark, the pattern moved on by [param phase] pixels.
func line(
	from: Vector2, to: Vector2, colour: Color, on: int = 0, off: int = 0, phase: int = 0
) -> void:
	var x0: int = roundi(from.x)
	var y0: int = roundi(from.y)
	var x1: int = roundi(to.x)
	var y1: int = roundi(to.y)
	var wide: int = absi(x1 - x0)
	var tall: int = absi(y1 - y0)
	var steps: int = maxi(wide, tall)
	if steps == 0:
		_put(x0, y0, colour)
		return
	var across: bool = wide >= tall
	var main: Vector2i = Vector2i(x0, x1) if across else Vector2i(y0, y1)
	var minor: Vector2i = Vector2i(y0, y1) if across else Vector2i(x0, x1)
	var step: int = signi(main.y - main.x)
	var lanes: int = absi(minor.y - minor.x)
	var lane_step: int = signi(minor.y - minor.x)
	for j: int in lanes + 1:
		# Steps a to b sit on lane j: those whose share of the minor way rounds to it.
		var a: int = 0 if j == 0 else ceili((j - 0.5) * steps / float(lanes))
		var b: int = steps if j == lanes else ceili((j + 0.5) * steps / float(lanes)) - 1
		var lane: int = minor.x + lane_step * j
		if on <= 0:
			_run(across, lane, main.x + step * a, main.x + step * b, colour)
			continue
		var period: int = on + off
		var k: int = a
		while k <= b:
			var into: int = posmod(k + phase, period)
			if into >= on:
				k += period - into
				continue
			var end: int = mini(b, k + on - into - 1)
			_run(across, lane, main.x + step * k, main.x + step * end, colour)
			k = end + 1


## A ring about [param centre], [param radius] across and down, in [param colour], from a unit
## circle's points worked out once, painted as runs along its rows. With
## [param on] above 0 it is dashed: of every [param on] + [param off] points, [param on] lit,
## the pattern turned by [param turn] radians.
func ring(
	centre: Vector2, radius: Vector2, colour: Color, on: int = 0, off: int = 0, turn: float = 0.0
) -> void:
	var count: int = _unit.size()
	if count == 0 or radius.x < 0.5:
		return
	var step: int = maxi(1, count / maxi(8, ceili((radius.x + radius.y) * 4.0)))
	var period: int = on + off
	var shift: int = roundi(turn / TAU * count / step)
	var have: bool = false
	var row: int = 0
	var first: int = 0
	var last: int = 0
	var i: int = 0
	var n: int = 0
	while i < count:
		var lit: bool = on <= 0 or posmod(n + shift, period) < on
		var point: Vector2 = _unit[i]
		i += step
		n += 1
		if not lit:
			if have:
				_run(true, row, first, last, colour)
				have = false
			continue
		var x: int = roundi(centre.x + point.x * radius.x)
		var y: int = roundi(centre.y + point.y * radius.y)
		if have and y == row and (x == last + 1 or x == last or x == last - 1):
			last = x
			continue
		if have:
			_run(true, row, first, last, colour)
		have = true
		row = y
		first = x
		last = x
	if have:
		_run(true, row, first, last, colour)


## A small star at [param at]: a white middle and arms of [param arm] pixels in [param colour]
## (0 for the middle alone).
func star(at: Vector2, arm: int, colour: Color) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	if arm > 0:
		px_rect(Rect2i(x - arm, y, arm * 2 + 1, 1), colour)
		px_rect(Rect2i(x, y - arm, 1, arm * 2 + 1), colour)
	_put(x, y, Color.WHITE)


## A four-pointed flash at [param at]: white arms [param long] pixels out level and upright (the
## lower one stopping above the floor), arms of [param colour] [param short] out on the slants,
## [param thick] rows wide (1 or 3).
func flash(at: Vector2, long: float, short: float, colour: Color, thick: int = 1) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	var arm: int = roundi(long)
	if arm <= 0:
		return
	var low: int = mini(y + arm, roundi(_floor()) - 1)
	var half: int = 1 if thick >= 3 else 0
	px_rect(Rect2i(x - arm, y - half, arm * 2 + 1, half * 2 + 1), Color.WHITE)
	px_rect(Rect2i(x - half, y - arm, half * 2 + 1, maxi(low - (y - arm) + 1, 1)), Color.WHITE)
	var slant: int = roundi(short)
	for i: int in range(1, slant + 1):
		_put(x - i, y - i, colour)
		_put(x + i, y - i, colour)
		if y + i < low:
			_put(x - i, y + i, colour)
			_put(x + i, y + i, colour)


# --- Inside -------------------------------------------------------------------


## A laying of one of the four, and the end of a status of theirs, are their look's too.
func _on_sim_event(event: SimEvent) -> void:
	match event.kind:
		SimEvent.Kind.EFFECT_LAID:
			var by: AbilityLook = _looks.get(event.ability_id)
			if by != null and _world.character(event.source_id) != null:
				by.laid(event)
		SimEvent.Kind.STATUS_ENDED:
			if _looks.has(event.ability_id):
				_looks[event.ability_id].status_ended(event)
	super(event)

class_name FxQuest
extends RefCounted
## What a found quest shows round its prop, each a node of the world's [FxPool] under
## the [code]quest_reveal[/code] budget: the pool of light behind it ([Light]), the mark over
## it saying which microskill it wants ([Mark]), the glints and motes a fine or a grand one is
## dressed in ([Dressing]) and the glint that runs along a lid or a wire once ([Run]).
## [QuestReveal] makes them, places them and lets them go; each stays until it is told to go,
## moves from its own age and makes nothing in a frame.


## The pool of light on the prop: a dome of three steps on the floor behind it, growing over
## [constant GROW] seconds and shrinking away over [constant FADE] once let go. It lies under
## every fighter and leaves the prop's own shape dark, so the black figure stands out against it.
class Light:
	extends FxMove
	const GROW: float = 0.4
	const FADE: float = 0.6
	## A step's reach as a share of the whole, and how strong each step is laid on.
	const STEPS: Array[float] = [1.0, 0.7, 0.42]
	const STRENGTH: float = 0.17
	## The dome's height as a share of its half width.
	const TALL: float = 0.85

	var colour: Color = Color.WHITE
	## Half its width once grown, in pixels.
	var full: float = 0.0
	## The room's walls, which it stops at, in world pixels.
	var walls: Vector2 = Vector2(-INF, INF)
	## The prop's own pixels ([method QuestProp.shape]), which it leaves dark.
	var shape: Array[PackedVector2Array] = []

	var _fading: float = -1.0
	var _drawn: float = -1.0

	func _init() -> void:
		name = "QuestLight"
		lie_low()

	## Half its width now, in whole pixels.
	func across() -> float:
		var share: float = clampf(age / GROW, 0.0, 1.0)
		share = 1.0 - (1.0 - share) * (1.0 - share)
		if _fading >= 0.0:
			share *= clampf(1.0 - _fading / FADE, 0.0, 1.0)
		return roundf(full * share)

	## Lets it fade away from now.
	func let_go() -> void:
		if _fading < 0.0:
			_fading = 0.0

	func is_fading() -> bool:
		return _fading >= 0.0

	## Shows it whole at once.
	func settle() -> void:
		age = maxf(age, GROW)
		queue_redraw()

	func advance(delta: float) -> bool:
		age += delta
		if _fading >= 0.0:
			_fading += delta
			if _fading >= FADE:
				return false
		if across() != _drawn:
			queue_redraw()
		return true

	func _draw() -> void:
		_begin_draw()
		_drawn = across()
		var tint := Color(colour, STRENGTH)
		for step: float in STEPS:
			var wide: float = roundf(_drawn * step)
			var rows: int = roundi(wide * TALL)
			for row: int in rows:
				var half: float = _half(wide, rows, row)
				if half >= 1.0:
					_row(row, half, tint)

	## One row of the dome, [param row] pixels up from the floor, but for the prop's own pixels.
	func _row(row: int, half: float, tint: Color) -> void:
		var at: float = maxf(-half, walls.x - position.x)
		var end: float = minf(half, walls.y - position.x)
		if row < shape.size():
			for run: Vector2 in shape[row]:
				if run.x >= end:
					break
				if run.x > at:
					_block(Vector2(at, -row - 1.0), Vector2(run.x - at, 1.0), tint)
				at = maxf(at, run.y)
		if end > at:
			_block(Vector2(at, -row - 1.0), Vector2(end - at, 1.0), tint)


## The mark over the prop: the picture of the microskill it wants on a small plate, bobbing. With a
## living hero who has it the plate is lit gold; with none it is grey, a bar through the picture.
class Mark:
	extends FxMove
	const SHEET: String = "res://assets/sprites/props/quest_mark.png"
	const LIT: StringName = &"lit"
	const GREY: StringName = &"grey"
	const BAR: StringName = &"bar"
	## Where the picture's top left lies on the plate.
	const PICTURE_AT: Vector2 = Vector2(2, 2)
	## The colours the picture is drawn in, lit and grey.
	const LIT_TINT: StringName = UiColours.GOLD
	const GREY_TINT: StringName = UiColours.SOFT
	## How far it bobs, in pixels, and the seconds a bob takes.
	const BOB: float = 2.0
	const BOB_SECONDS: float = 1.8

	## The microskill wanted, and the picture of it that is drawn.
	var skill: StringName
	var picture: Texture2D
	## Where the tip of its plate rests at the bottom of a bob.
	var rest: Vector2 = Vector2.ZERO
	## True with a living hero who has the skill.
	var able: bool = false:
		set(value):
			if able != value:
				able = value
				queue_redraw()

	var _sheet: PixelSheet = PixelSheet.load_sheet(SHEET)

	func _init(wanted: StringName, phase: float) -> void:
		name = "QuestMark"
		skill = wanted
		picture = UiIcon.picture(wanted)
		age = phase * BOB_SECONDS

	## The plate drawn now, and whether the bar is drawn through its picture.
	func plate() -> StringName:
		return LIT if able else GREY

	## Its height, from the tip of its plate to its top.
	func height() -> float:
		return float(_sheet.size.y) if _sheet != null else 0.0

	func advance(delta: float) -> bool:
		age = fposmod(age + delta, BOB_SECONDS)
		var up: float = roundf(BOB * 0.5 * (1.0 - cos(age / BOB_SECONDS * TAU)))
		position = rest - Vector2(0.0, up)
		return true

	func _draw() -> void:
		if _sheet == null or picture == null:
			return
		var corner := -Vector2(_sheet.pivot) - Vector2(0, 1)
		draw_texture(_sheet.part(plate()), corner)
		var tint: StringName = LIT_TINT if able else GREY_TINT
		draw_texture(picture, corner + PICTURE_AT, UiColours.colour(tint))
		if not able:
			draw_texture(_sheet.part(BAR), corner)


## What a fine or a grand quest's prop wears from its find until it is done: slow glints on its
## edge, pale for a fine one and gold for a grand one, and round a grand one a slow ring of motes.
class Dressing:
	extends FxMove
	## A glint swells once in this many seconds; the share of them it is small, big, small again.
	const GLINT_SECONDS: float = 2.4
	const SWELL: Vector3 = Vector3(0.08, 0.2, 0.28)
	## The ring's motes, the seconds one takes to go round, and its half width and height.
	const MOTES: int = 9
	const RING_SECONDS: float = 6.0
	const RING: Vector2 = Vector2(19, 6)
	const RING_RAISE: float = 7.0
	## How often it is drawn again, a second.
	const STEPS: float = 12.0

	## Where its glints shine, from the prop's foot.
	var spots: PackedVector2Array = []
	var colour: Color = Color.WHITE
	var hot: Color = Color.WHITE
	## True for the ring of motes too.
	var ringed: bool = false
	## The prop's own pixels, as [member Light.shape]: a mote behind one is hidden.
	var shape: Array[PackedVector2Array] = []

	var _step: int = -1

	func _init() -> void:
		name = "QuestDressing"

	func advance(delta: float) -> bool:
		age += delta
		var step: int = floori(age * STEPS)
		if step != _step:
			_step = step
			queue_redraw()
		return true

	func _draw() -> void:
		_begin_draw()
		for i: int in spots.size():
			_glint(spots[i], fposmod(age / GLINT_SECONDS + float(i) / spots.size(), 1.0))
		if ringed:
			for i: int in MOTES:
				_mote(TAU * (age / RING_SECONDS + float(i) / MOTES), i)

	func _glint(at: Vector2, share: float) -> void:
		if share >= SWELL.z:
			return
		if share >= SWELL.x and share < SWELL.y:
			_block(at + Vector2(-2, 0), Vector2(5, 1), colour)
			_block(at + Vector2(0, -2), Vector2(1, 5), colour)
		else:
			_block(at + Vector2(-1, 0), Vector2(3, 1), colour)
			_block(at + Vector2(0, -1), Vector2(1, 3), colour)
		_block(at, Vector2.ONE, hot)

	func _mote(angle: float, i: int) -> void:
		var at := Vector2(cos(angle) * RING.x, sin(angle) * RING.y - RING_RAISE).round()
		var behind: bool = sin(angle) < 0.0
		var row: int = -int(at.y) - 1
		if behind and row >= 0 and row < shape.size():
			for run: Vector2 in shape[row]:
				if at.x >= run.x and at.x < run.y:
					return
		var big: bool = i % 3 == 0 and not behind
		_block(at, Vector2.ONE * (2.0 if big else 1.0), hot if big else colour)


## A glint running along a line once: a bright head with a short tail.
class Run:
	extends FxMove
	const TAIL: int = 5

	var from: Vector2 = Vector2.ZERO
	var to: Vector2 = Vector2.ZERO
	var life: float = 0.5
	var colour: Color = Color.WHITE

	func _init() -> void:
		name = "QuestGlint"

	## Where its head is now, from its own place.
	func head() -> Vector2:
		return from.lerp(to, clampf(age / life, 0.0, 1.0)).round()

	func advance(delta: float) -> bool:
		age += delta
		queue_redraw()
		return age < life

	func _draw() -> void:
		_begin_draw()
		var at: Vector2 = head()
		var back: Vector2 = (from - to).sign()
		for i: int in range(1, TAIL + 1):
			var tail: Vector2 = at + back * i
			if (tail - from).dot(back) <= 0.0:
				_block(tail, Vector2.ONE, colour)
		_block(at + Vector2(0, -1), Vector2(1, 3), Color.WHITE)
		_block(at + Vector2(-1, 0), Vector2(3, 1), Color.WHITE)

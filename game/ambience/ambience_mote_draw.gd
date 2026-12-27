class_name AmbienceMoteDraw
extends RefCounted
## Draws for [AmbienceLevel]: its props, and the small things that move on it ([AmbienceMote]),
## those lit like the world (dust, drips, critters) and those that shine over the darkness
## (embers, glints).

## An ember's colours: hot for the first share of its life, then the fire's own.
const HOT_SHARE: float = 0.35


## The motes lit like the world, onto [param canvas], [param time] seconds into the level's run:
## dust and flecks in their own colours, drips in [param tone]'s light (the area's).
static func lit(
	canvas: CanvasItem, motes: Array[AmbienceMote], time: float, tone: DeepglowTone
) -> void:
	var critters: PixelSheet = PixelSheet.load_sheet(AmbienceLevel.DIR + "critters.png")
	var step: int = floori(time * 8.0)
	var one: Vector2 = Vector2.ONE
	for mote: AmbienceMote in motes:
		var kind: StringName = mote.kind
		# Dust first: most motes are dust.
		if kind == &"dust":
			if mote.wide > 1:
				_mist(canvas, mote)
			else:
				canvas.draw_rect(Rect2(mote.position.round(), one), mote.colour)
		elif kind == &"fleck":
			canvas.draw_rect(Rect2(mote.position.round(), one), mote.colour)
		elif kind == &"drip":
			var swell: bool = mote.age < AmbienceMotion.DRIP_SWELL * 0.5
			var drop := Vector2(1, 1 if swell else 2)
			canvas.draw_rect(Rect2(mote.position.round(), drop), tone.colour)
		elif kind == &"splash":
			canvas.draw_rect(Rect2(mote.position.round(), one), tone.colour)
		elif kind == &"beetle":
			var beetle: Texture2D = critters.part(&"beetle_%d" % (step % 2))
			var at: Vector2 = mote.position.round()
			flipped(canvas, beetle, at + Vector2(-4, -7), mote.velocity.x < 0.0)
		elif kind == &"moth":
			var moth: Texture2D = critters.part(&"moth_%d" % ((step + 1) % 2))
			canvas.draw_texture(moth, mote.position.round() - Vector2(4, 4))


## A streak of mist: it draws itself out from its middle, lies, and draws in again, a shorter one
## over it, each a pixel high.
static func _mist(canvas: CanvasItem, mote: AmbienceMote) -> void:
	var long: float = roundf(mote.wide * minf(sin(mote.progress() * PI) * 1.6, 1.0))
	if long < 2.0:
		return
	var from: Vector2 = mote.position.round() + Vector2(floorf((mote.wide - long) * 0.5), 0.0)
	canvas.draw_rect(Rect2(from, Vector2(long, 1.0)), mote.colour)
	if long >= 8.0:
		var over := Vector2(floorf(long * 0.25), -1.0)
		canvas.draw_rect(Rect2(from + over, Vector2(floorf(long * 0.4), 1.0)), mote.colour)


## The candles the party has lit, onto [param canvas]: a flame two pixels high over each wick of
## [param wicks], a third now and then, [param time] seconds into the level's run.
static func candles(
	canvas: CanvasItem, wicks: PackedVector2Array, time: float, tone: DeepglowTone
) -> void:
	for i: int in wicks.size():
		var tall: float = 2.0 if sin(time * 7.0 + i * 2.3) > -0.4 else 1.0
		canvas.draw_rect(Rect2(wicks[i] - Vector2(0.0, tall), Vector2(1.0, tall)), tone.colour)
		canvas.draw_rect(Rect2(wicks[i], Vector2.ONE), tone.hot)


## The motes that shine on their own, onto [param canvas]: a fire's embers, hot as they leave it.
static func glow(canvas: CanvasItem, motes: Array[AmbienceMote]) -> void:
	var sparkle: PixelSheet = PixelSheet.load_sheet(AmbienceLevel.DIR + "sparkle.png")
	var ember: Color = Deepglow.colour(&"ember")
	var ember_hot: Color = Deepglow.colour(&"ember_hot")
	for mote: AmbienceMote in motes:
		match mote.kind:
			&"ember":
				var color: Color = ember if mote.progress() > HOT_SHARE else ember_hot
				canvas.draw_rect(Rect2(mote.position.round(), Vector2.ONE), color)
			&"glint":
				var big: bool = mote.progress() > 0.3 and mote.progress() < 0.7
				var part: Texture2D = sparkle.part(&"big" if big else &"small")
				canvas.draw_texture(part, mote.position - Vector2(3, 3))


## [param texture] of [param shown] where it is drawn, on [param canvas]; and, for a thing that
## reaches from ceiling to floor, its shaft repeated down to its foot, under both.
static func prop(canvas: CanvasItem, shown: AmbienceProp, texture: Texture2D) -> void:
	if shown.foot != null:
		var step: float = texture.get_height()
		var foot_at := Vector2(shown.drawn_at.x, shown.rect.end.y - shown.foot.get_height())
		var y: float = shown.drawn_at.y + step
		while shown.shaft != null and y < foot_at.y:
			canvas.draw_texture(shown.shaft, Vector2(shown.drawn_at.x, y))
			y += step
		canvas.draw_texture(shown.foot, foot_at)
	flipped(canvas, texture, shown.drawn_at, shown.flip)


## [param texture] at [param at] on [param canvas], mirrored if [param flip].
static func flipped(canvas: CanvasItem, texture: Texture2D, at: Vector2, flip: bool) -> void:
	canvas.draw_texture_rect(texture, box_of(texture, at, flip), false)


## The rectangle [param texture] is drawn into at [param at]. A width below nothing mirrors it
## where it is: Godot takes the position as the left edge all the same.
static func box_of(texture: Texture2D, at: Vector2, flip: bool) -> Rect2:
	var size := Vector2(texture.get_size())
	return Rect2(at, Vector2(-size.x if flip else size.x, size.y))

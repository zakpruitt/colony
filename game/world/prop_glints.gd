class_name PropGlints
extends Node2D
## The glints on props waiting out of the party's light: the ambience's sparkle at a prop's top
## corner, drawn over the darkness and over the black on what the party has not seen, slowly
## swelling and fading, so a prop waiting in the dark reads from across the level. In the
## party's light a prop has none.
##
## Whoever shows the props ([QuestProps], [SideProps]) makes one as its child and calls
## [method pulse] once a frame with the props that may glint, and may give a prop the colours its
## glint shines in ([method set_tone]); one given none shines in the sparkle's own. The owner
## has its tone forgotten ([method forget]) when it takes the prop away.

## The glint's sheet, and its pulse: seconds for one swell, and the share of it spent small, big,
## small again (the rest dark).
const SHEET: String = "res://assets/sprites/ambience/sparkle.png"
const PERIOD: float = 2.0
const PULSE: Vector3 = Vector3(0.3, 0.6, 0.85)

var _world: World
## The props last pulsed, by their owner's key.
var _props: Dictionary[Vector2i, Sprite2D] = {}
## Seconds of the pulse; and per prop, the part showing now.
var _time: float = 0.0
var _parts: Dictionary[Vector2i, StringName] = {}
## The parts being worked out, kept between pulses so a frame makes no new table.
var _next: Dictionary[Vector2i, StringName] = {}
## The colours given to props, by their owner's key: the tips of a glint in the colour, its heart
## in the hot shade.
var _tones: Dictionary[Vector2i, DeepglowTone] = {}
## The props with no glint for now, by their owner's key.
var _hushed: Dictionary[Vector2i, bool] = {}
## Each sparkle part's pixels, its heart's and its tips', worked out once.
var _hearts: Dictionary[StringName, PackedVector2Array] = {}
var _tips: Dictionary[StringName, PackedVector2Array] = {}


## Call once, in the tree, before the first pulse.
func setup(world: World) -> void:
	_world = world
	name = "Glints"
	z_index = AmbienceDarkness.HINTS_Z
	z_as_relative = false


## Gives the prop pulsed under [param key] a glint in [param tone].
func set_tone(key: Vector2i, tone: DeepglowTone) -> void:
	_tones[key] = tone


## Forgets the tone of the prop under [param key]: its owner has taken it away.
func forget(key: Vector2i) -> void:
	_tones.erase(key)
	_hushed.erase(key)


## Holds back the glint of the prop pulsed under [param key], or with [param on] false no longer.
func hush(key: Vector2i, on: bool) -> void:
	if on:
		_hushed[key] = true
	else:
		_hushed.erase(key)


## The keys of the props given a tone and not yet forgotten ([method forget]).
func toned() -> Array[Vector2i]:
	var keys: Array[Vector2i] = []
	keys.assign(_tones.keys())
	return keys


## The colours given to the prop under [param key], or null.
func tone_of(key: Vector2i) -> DeepglowTone:
	return _tones.get(key, null)


## The colour of the heart of the glint of the prop under [param key]: its tone's hot shade, or
## transparent if it was given none.
func colour_of(key: Vector2i) -> Color:
	var tone: DeepglowTone = _tones.get(key, null)
	return tone.hot if tone != null else Color.TRANSPARENT


## The sparkle part glinting now on the prop pulsed under [param key] ([code]&"small"[/code] or
## [code]&"big"[/code]), or [code]&""[/code] when it has none: in the party's light, between two
## pulses, or no such prop.
func part(key: Vector2i) -> StringName:
	return _parts.get(key, &"")


## True when [param waiting] is out of the party's light, as far as the Beacon has it reach, so it
## carries a glint (which may be between two pulses).
func in_the_dark(waiting: Sprite2D) -> bool:
	if waiting == null or _world.ambience == null:
		return false
	var light: Vector2 = _world.ambience.party_light_position
	var reach: float = Ambience.PARTY_RADIUS * _world.ambience.beacon.torch_scale()
	return _glint_at(waiting).distance_to(light) > reach


## The glints of those of [param props] out of the party's light, pulsing; moved on by
## [param delta] seconds.
func pulse(delta: float, props: Dictionary[Vector2i, Sprite2D]) -> void:
	_props = props
	_time = fposmod(_time + delta, PERIOD * 64.0)
	if props.is_empty() and _parts.is_empty():
		return
	_next.clear()
	for key: Vector2i in props:
		if _hushed.has(key) or not in_the_dark(props[key]):
			continue
		# Each prop's pulse starts at its own point, so two in view do not swell together.
		var phase: float = fposmod(_time / PERIOD + 0.37 * (key.x * 7 + key.y), 1.0)
		if phase < PULSE.x or (phase >= PULSE.y and phase < PULSE.z):
			_next[key] = &"small"
		elif phase < PULSE.y:
			_next[key] = &"big"
	if _next != _parts:
		var last: Dictionary[Vector2i, StringName] = _parts
		_parts = _next
		_next = last
		queue_redraw()


## Where a prop's glint shines: on the top corner of its pixels, toward the back of the chamber.
static func _glint_at(waiting: Sprite2D) -> Vector2:
	var box: Rect2i = SpriteBounds.opaque(waiting.texture as AtlasTexture)
	var corner := Vector2(box.end.x - 2, box.position.y + 1)
	return waiting.position + waiting.offset + corner


func _draw() -> void:
	var sparkle: PixelSheet = PixelSheet.load_sheet(SHEET)
	if sparkle == null:
		return
	for key: Vector2i in _parts:
		var waiting: Sprite2D = _props.get(key, null)
		if waiting == null or not is_instance_valid(waiting):
			continue
		var at: Vector2 = _glint_at(waiting) - (Vector2(sparkle.size) / 2.0).floor()
		var tone: DeepglowTone = _tones.get(key, null)
		if tone == null:
			draw_texture(sparkle.part(_parts[key]), at)
			continue
		_learn(sparkle, _parts[key])
		for spot: Vector2 in _tips[_parts[key]]:
			draw_rect(Rect2(at + spot, Vector2.ONE), tone.colour)
		for spot: Vector2 in _hearts[_parts[key]]:
			draw_rect(Rect2(at + spot, Vector2.ONE), tone.hot)


## Finds the pixels of [param sparkle]'s part [param part_name] once: its white ones are its heart.
func _learn(sparkle: PixelSheet, part_name: StringName) -> void:
	if _hearts.has(part_name):
		return
	var atlas: AtlasTexture = sparkle.part(part_name)
	var image: Image = SpriteBounds.image_of(atlas.atlas)
	var region := Rect2i(atlas.region)
	var hearts: PackedVector2Array = []
	var tips: PackedVector2Array = []
	_hearts[part_name] = hearts
	_tips[part_name] = tips
	if image == null:
		return
	for y: int in region.size.y:
		for x: int in region.size.x:
			var colour: Color = image.get_pixelv(region.position + Vector2i(x, y))
			if colour.a <= 0.0:
				continue
			if colour.is_equal_approx(Color.WHITE):
				hearts.append(Vector2(x, y))
			else:
				tips.append(Vector2(x, y))
	_hearts[part_name] = hearts
	_tips[part_name] = tips

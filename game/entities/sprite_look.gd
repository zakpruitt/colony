class_name SpriteLook
extends RefCounted
## How a [CharacterSprite] is coloured over its pose: the wash of the statuses it bears, the
## light of an action's wind-up, a hit's white, how whole it is drawn and, on a Deepglow sheet,
## its place over the dark and a hero's rim.
##
## It holds the material the figure is drawn with, and hands a look to it, to the ribbon's and
## to the extras' only when the look is not the one they have, and only while the sprite shows:
## a look given out of sight is kept and handed as it shows again ([method show_due]).
##
## A hero's colourway ([member colourway]) is put on all at once as it is set: the figure's parts
## drawn from a copy of its sheet in the colourway's colours (made once a sheet and colourway,
## [method dyed]), its rim, its life, ribbon and extras in them, and its material's hue turned.
## Nothing is done for it a frame.
##
## So is a hero's hat ([member hat]): [member crowned] pins it to the head's crown, dyed in the
## colours the hero is drawn in and rimmed as the figure is, and dresses it again as those change.
##
## So is a hero's skin ([member skin]): its parts are drawn from the skin's sheet
## ([method HeroLooks.sheet_for]), which keeps the class's rig, and its floor is found on that
## sheet's hulls; no node is made or freed, and the moves, ribbon and extras are the class's.
##
## So is a pose of its class's sheet of poses ([member pose], [HeroPoses]): the parts are drawn from
## the figure in that pose, in the colours and the light the hero has. Each is dressed as the figure
## is, so holding one only hands over textures. In the light of another area they are dressed one a
## frame ([method light_next]): all of them at once take longer than a frame has.
##
## And a hero's effect ([member effect], [HeroEffects]), on its [member beat]: the figure's
## material (which its parts, life and hat draw in), its ribbon's and its extras' wear it, set
## once as it changes; the shader moves it.

## How many sheets have been copied in a colourway's colours in this process.
static var dyed_made: int = 0
static var _dyed: Dictionary[String, PixelSheet] = {}
## How many times a figure's parts were handed their rimmed textures ([method draw_rim]) in this
## process: once a change of looks, never on a still frame.
static var rims_drawn: int = 0

## How many times a status's or a wind-up's look was handed to the shaders: once a change, none
## while the sprite is out of sight.
var writes: int = 0
## The material the figure is drawn with.
var figure: ShaderMaterial
## The ribbon's copy of [member figure], which lights its material from lower down; null for none.
var cloth: ShaderMaterial
## A hero's idle extras, drawn in a material of their own; null for none.
var sparks: CanvasItem
## The colour a hero's rim lifts its edges to; transparent for a sprite with no rim.
var rim: Color = Color.TRANSPARENT
## The light a hero's top edges catch: the area's; black for none.
var top: Color = Color.BLACK
## A hero's ribbon, which takes its colourway's colours; null for none.
var ribbon: HeroCloth
## The path of the baked sheet the figure is drawn from, a hero's skin's while it wears one: what
## [SpriteBounds] keeps the figure's box and reach by, asked for on every frame of a guardian's
## fight. Set as the figure is built and as its skin changes.
var sheet_path: String = ""
## The class of a hero's figure; &"" for any other sprite.
var hero_class: StringName = &""
## The colourway the hero wears (a cosmetic's id), &"" for its class's own colours. Set by
## [WorldCast]; any sprite but a hero's ignores it.
var colourway: StringName = &"":
	set = _wear
## The hat the hero wears (a cosmetic's id), &"" for none. Set by [WorldCast] and the Looks page;
## any sprite but a hero's ignores it.
var hat: StringName = &"":
	set = _put_on_hat
## The effect the hero wears (a cosmetic's id), &"" for none. Set by [WorldCast] and the Looks
## page; any sprite but a hero's ignores it.
var effect: StringName = &"":
	set = _put_on_effect
## The skin the hero wears (a cosmetic's id), &"" for its class's own figure. Set by [WorldCast]
## and the Looks page; any sprite but a hero's ignores it.
var skin: StringName = &"":
	set = _put_on_skin
## The pose the figure is drawn in, &"" for the figure itself: what a pose its class has not got
## comes to. Set by [method CharacterSprite.hold_pose], which rests the parts as
## [member drawn_sheet] has them.
var pose: StringName = &"":
	set = _hold
## The sheet the parts are drawn from: the figure's, its class's own or its skin's, in its pose.
var drawn_sheet: PixelSheet
## The hero's beat in its effect, in cycles ([method HeroEffects.beat_of], by its place in the
## party), so two heroes in one effect are out of step.
var beat: float = 0.0:
	set = _set_beat
## The hat on the head: its node and its box.
var crowned: HeroHat = HeroHat.new()

var _sheet: PixelSheet
## The colours the hero is drawn in, while it wears a colourway (null before one is put on), and
## what its rim was last drawn on: its parts, the area whose light its top catches and its life.
var _tone: DeepglowTone
var _parts: Dictionary[StringName, Sprite2D] = {}
var _area: StringName = &""
var _life: HeroLife
## The poses that have yet to be drawn in the light of that area, and whether the one held last had
## to be, which was this hero's turn ([method light_next]).
var _unlit: Array[StringName] = []
var _had_to_be: bool = false
var _sprite: Node2D
var _mirror: Node2D
## Rests the sprite's parts as the sheet it is given has them.
var _rest: Callable
## True when a status's or a wind-up's look was given while out of sight and not yet handed.
var _due: bool = false
## The flash last handed to the shaders.
var _flash: float = 0.0
var _tint_share: float = 0.0
var _tint: Color = Color.WHITE
var _fade: float = 1.0
var _glow: float = 0.0
var _glow_colour: Color = Color.WHITE


## Makes the material of [param sprite], drawn from [param sheet] under [param mirror], with no
## look on; [param rest] rests its parts as another sheet has them.
func setup(sprite: Node2D, sheet: PixelSheet, mirror: Node2D, rest: Callable) -> void:
	_sheet = sheet
	drawn_sheet = sheet
	_sprite = sprite
	_mirror = mirror
	_rest = rest
	figure = ShaderMaterial.new()
	figure.shader = CharacterSprite.FLASH_SHADER
	figure.set_shader_parameter("flash", 0.0)
	# The looks' starting values, which set_status and set_glow compare against.
	figure.set_shader_parameter("tint", _tint)
	figure.set_shader_parameter("tint_share", _tint_share)
	figure.set_shader_parameter("glow_color", _glow_colour)
	figure.set_shader_parameter("glow", _glow)
	figure.set_shader_parameter("keep_dark", is_deepglow())  # a status keeps it dark
	figure.set_shader_parameter("champion_share", 0.0)


## True when the sheet is a Deepglow sheet: it is drawn over the darkness, and its colours glow.
func is_deepglow() -> bool:
	return _sheet != null and _sheet.palette == PixelSheet.DEEPGLOW


## Washes the character toward [param tint] by [param share] (0 for none) and draws it
## at [param fade] of its opacity (1 for whole), for the statuses it bears.
## Its shaders are written only when the look changes.
func set_status(tint: Color, share: float, fade: float) -> void:
	if fade != _fade:
		_fade = fade
		_mirror.modulate.a = fade
	if tint == _tint and share == _tint_share:
		return
	_tint = tint
	_tint_share = share
	if _kept():
		return
	_hand(&"tint", tint)
	_hand(&"tint_share", share)
	writes += 1


## Lights the character toward [param color] by [param amount] (0 for none), while it
## winds up an action. Its shaders are written only when the glow changes.
func set_glow(color: Color, amount: float) -> void:
	if color == _glow_colour and amount == _glow:
		return
	_glow = amount
	_glow_colour = color
	if _kept():
		return
	_hand(&"glow_color", color)
	_hand(&"glow", amount)
	writes += 1


## Takes the lit lines of the figure, its ribbon and its extras [param share] of the way to
## [param color] (0 for none): a champion's, in its crown's gold. Set as it is crowned and as it
## is not.
func set_champion(color: Color, share: float) -> void:
	_hand(&"champion_gold", color)
	_hand(&"champion_share", share)


## Hands the shaders the look given while the sprite was out of sight, if any: it shows again.
func show_due() -> void:
	if not _due:
		return
	_due = false
	_hand(&"tint", _tint)
	_hand(&"tint_share", _tint_share)
	_hand(&"glow_color", _glow_colour)
	_hand(&"glow", _glow)
	writes += 1


## How far the character is washed toward a status's colour, from 0 to 1.
func shown_tint() -> float:
	return _tint_share


## How far it is lit by an action's wind-up, from 0 to 1.
func shown_glow() -> float:
	return _glow


## Hands the shaders [param flash] (1 for solid white) when it is not what they have.
func show_flash(flash: float) -> void:
	if flash != _flash:
		_flash = flash
		_hand(&"flash", flash)


## A Deepglow character is drawn over the cave's darkness, which would dim its one bright colour,
## and under the veil; [param sprite] and every node down to its [param parts] are in the picture
## of what glows.
func shine(sprite: Node2D, rig: Node2D, parts: Dictionary[StringName, Sprite2D]) -> void:
	sprite.z_index = World.DEEPGLOW_Z
	sprite.z_as_relative = false
	var drawn: Array[CanvasItem] = [sprite, _mirror, rig]
	for part: Sprite2D in parts.values():
		drawn.append(part)
	for item: CanvasItem in drawn:
		item.visibility_layer |= WorldGlow.LAYER


## Gives each of [param parts] its texture rimmed in [member rim] and the top light of
## [param area] (empty for none), and [param life] (null for none) the same textures.
## A hero in a colourway draws from its sheet in the colourway's colours ([method dyed]).
## With [param at_once] false only the pose it is in is drawn in that light now: each of the others
## waits until [method light_next] draws it, or until it is held.
func draw_rim(
	parts: Dictionary[StringName, Sprite2D], area: StringName, life: HeroLife, at_once: bool = true
) -> void:
	_parts = parts
	_area = area
	_life = life
	top = Color.BLACK if area.is_empty() else Deepglow.ramp(area)[DeepglowRim.CAVE_STEP]
	var poses: Dictionary[StringName, PixelSheet] = HeroPoses.of(hero_class, _sheet)
	_unlit.clear()
	for other: StringName in poses:
		if other == pose:
			continue
		if at_once:
			_draw_from(poses[other])  # for its copies, made here and found when it is held
		else:
			_unlit.append(other)
	drawn_sheet = poses[pose]
	_draw_from(drawn_sheet)
	rims_drawn += 1
	_crown_with_hat()


## Draws the next of the poses that wait for the area's light in it, for its copies. If one has just
## had to be, for being held, that was the one. False with none left. [JourneyView] asks one hero a
## frame.
func light_next() -> bool:
	if _had_to_be:
		_had_to_be = false
		return true
	if _unlit.is_empty():
		return false
	_draw_from(HeroPoses.of(hero_class, _sheet)[_unlit.pop_front()])
	_draw_from(drawn_sheet)
	return true


## Gives the parts, and the life, their textures from [param sheet], the figure's in one of its
## poses, in the colours worn and the light its top edges catch.
func _draw_from(sheet: PixelSheet) -> void:
	var worn: PixelSheet = sheet
	if not colourway.is_empty():
		worn = dyed(sheet, HeroLooks.class_tone(hero_class), _tone)
	var rimmed: Dictionary[StringName, Texture2D] = DeepglowRim.parts(worn, rim, top)
	for key: StringName in _parts:
		_parts[key].texture = rimmed[key]
	if _life != null:
		_life.dress(rimmed, sheet)


## [param sheet] with every pixel in [param from]'s three colours in [param to]'s instead, the
## colour for the colour, the hot for the hot and the dim for the dim; made once for each sheet
## and set of colours, then kept. No pixel's alpha changes, and the copy is named for the sheet,
## so [SpriteBounds] answers for it as for the sheet.
static func dyed(sheet: PixelSheet, from: DeepglowTone, to: DeepglowTone) -> PixelSheet:
	var first: AtlasTexture = sheet.part(StringName(sheet.part_names[0]))
	var path: String = first.atlas.resource_path
	var key: String = (
		"%s %s %s %s"
		% [path, to.colour.to_html(false), to.hot.to_html(false), to.dim.to_html(false)]
	)
	if _dyed.has(key):
		return _dyed[key]
	var image: Image = SpriteBounds.image_of(first.atlas)
	if image == null:
		return sheet
	# A copy: a headless renderer hands out the image it keeps for the sheet itself.
	image = image.duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	var bytes: PackedByteArray = image.get_data()
	var olds: Array[Color] = [from.colour, from.hot, from.dim]
	var news: Array[Color] = [to.colour, to.hot, to.dim]
	var old_keys: PackedInt32Array = []
	for colour: Color in olds:
		old_keys.append(colour.to_rgba32() >> 8)
	for at: int in range(0, bytes.size(), 4):
		var found: int = old_keys.find((bytes[at] << 16) | (bytes[at + 1] << 8) | bytes[at + 2])
		if found < 0:
			continue
		bytes[at] = news[found].r8
		bytes[at + 1] = news[found].g8
		bytes[at + 2] = news[found].b8
	image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, bytes)
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	texture.set_path_cache(path)
	var made: PixelSheet = DyedSheet.new(sheet, texture, key)
	dyed_made += 1
	_dyed[key] = made
	return made


## Puts on colourway [param id] (&"" for the class's own colours) at once: the parts, the rim,
## the life, the ribbon, the extras and the material's hue.
func _wear(id: StringName) -> void:
	if id == colourway:
		return
	colourway = id
	if hero_class.is_empty() or _parts.is_empty():
		return
	_tone = HeroLooks.tone_for(hero_class, id)
	rim = _tone.colour
	if _life != null:
		_life.dye(_tone)
	draw_rim(_parts, _area, _life)
	var turn: float = HeroLooks.turn_of(hero_class, id)
	HeroMaterial.turn(figure, turn)
	if cloth != null:
		HeroMaterial.turn(cloth, turn)
	if ribbon != null:
		ribbon.dye(_tone)
	var extras: HeroSparks = sparks as HeroSparks
	if extras != null:
		HeroMaterial.turn(extras.material as ShaderMaterial, turn)
		extras.dye(_tone)


## Puts on skin [param id] (&"" takes it off) at once: the parts drawn from its sheet in the
## colours worn, the floor found on its hulls and the hat moved to its crown.
func _put_on_skin(id: StringName) -> void:
	if id == skin:
		return
	skin = id
	if hero_class.is_empty() or _parts.is_empty():
		return
	var path: StringName = HeroLooks.sheet_for(hero_class, id)
	var sheet: PixelSheet = PixelSheet.load_sheet(path) if ResourceLoader.exists(path) else null
	if sheet == null or sheet == _sheet:
		return
	# Let go of for the change: the box kept for the skin's sheet is read off the figure itself.
	var held: StringName = pose
	pose = &""
	_sheet = sheet
	sheet_path = path
	draw_rim(_parts, _area, _life)
	pose = held
	_rest.call(drawn_sheet)


## Draws the hero in pose [param id] at once, or in none if its class has not got it.
func _hold(id: StringName) -> void:
	if id == pose:
		return
	var poses: Dictionary[StringName, PixelSheet] = HeroPoses.of(hero_class, _sheet)
	var known: StringName = id if poses.has(id) else &""
	if known == pose:
		return
	# The figure's box is read off its parts the first time it is asked for, and kept.
	SpriteBounds.box_of(_sprite as CharacterSprite)
	pose = known
	drawn_sheet = poses[known]
	_draw_from(drawn_sheet)
	if _unlit.has(known):
		_unlit.erase(known)
		_had_to_be = true


## Puts on effect [param id] (&"" takes it off) at once.
func _put_on_effect(id: StringName) -> void:
	if id == effect:
		return
	effect = id
	_wear_effect()


func _set_beat(value: float) -> void:
	if value == beat:
		return
	beat = value
	if not effect.is_empty():
		_wear_effect()


## Has every material the hero is drawn in wear [member effect] on [member beat].
func _wear_effect() -> void:
	if hero_class.is_empty():
		return
	var kind: HeroEffects.Kind = HeroEffects.of(effect)
	HeroEffects.wear(figure, kind, beat)
	if cloth != null:
		HeroEffects.wear(cloth, kind, beat)
	if sparks != null:
		HeroEffects.wear(sparks.material as ShaderMaterial, kind, beat)


## Puts on hat [param id] (&"" takes it off) at once, in the colours the hero is drawn in.
func _put_on_hat(id: StringName) -> void:
	if id == hat:
		return
	hat = id
	if hero_class.is_empty() or _parts.is_empty():
		return
	_crown_with_hat()


## Puts [member hat] on the head and dresses it.
func _crown_with_hat() -> void:
	var head: Sprite2D = _parts.get(HeroHat.HEAD, null)
	crowned.put_on(head, _sheet, hat)
	if crowned.node != null:
		crowned.dress(_worn_tone(), rim, top)


## The colours the hero is drawn in: its colourway's, or its sheet's class's.
func _worn_tone() -> DeepglowTone:
	if _tone == null or colourway.is_empty():
		return HeroLooks.class_tone(hero_class)
	return _tone


## True, noting the look as due, when the sprite is out of sight: nothing is handed until it shows.
func _kept() -> bool:
	if _sprite.visible:
		return false
	_due = true
	return true


## Sets [param parameter] of the figure's shader, and of its ribbon's and extras', to
## [param value].
func _hand(parameter: StringName, value: Variant) -> void:
	figure.set_shader_parameter(parameter, value)
	if cloth != null:
		cloth.set_shader_parameter(parameter, value)
	# A hit's white stays on the figure: a spark that has left it does not flash.
	if sparks != null and parameter != &"flash":
		(sparks.material as ShaderMaterial).set_shader_parameter(parameter, value)


## A sheet's copy in other colours: the same parts, pivots and eyes over another texture.
class DyedSheet:
	extends PixelSheet

	## Which sheet and colours it was dyed from and to: its texture keeps the sheet's path, so
	## what keeps copies by path ([DeepglowRim]) tells them apart by this.
	var dye: String

	func _init(source: PixelSheet, texture: Texture2D, dyed_as: String) -> void:
		dye = dyed_as
		category = source.category
		size = source.size
		pivot = source.pivot
		part_names = source.part_names
		palette = source.palette
		_texture = texture
		for part_name: String in part_names:
			var key := StringName(part_name)
			var region := AtlasTexture.new()
			region.atlas = texture
			region.region = source.part(key).region
			_parts[key] = region
			_part_pivots[key] = source.part_pivot(key)
			var seen: Array[Vector2i] = source.eyes(key)
			if not seen.is_empty():
				_eyes[key] = seen

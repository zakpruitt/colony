class_name HeroPortrait
extends RefCounted
## A class's picture in the windows and the frame: the head of its figure, cut from its hero
## sheet ([method CharacterSprite.for_hero]'s), so a figure drawn anew shows there with nothing
## cropped by hand. A Deepglow figure is cut with its edge rim, so a head keeps its outline in a
## dark box. A hero in a colourway ([HeroLooks]) is cut the same, from its sheet in the
## colourway's colours, and one in a hat with the hat on its crown. One in a skin is cut by the
## same rule from the skin's sheet ([method HeroLooks.sheet_for]). One in an effect wears it over
## the picture ([method look_of]): the picture is the same, its material moves it.

const SIZE: int = 16
## How many rows over its sheet's canvas a picture may be cut from: the most a hat may rise.
const ROOM: int = 12
## How many rows under its eyes' lowest a picture in a hat holds.
const UNDER_EYES: int = 2
## What parts what a picture is worn in ([method worn_by]): the colourway before it, the hat after;
## and, after the skin's mark, the skin.
const HAT_MARK: String = "+"
const SKIN_MARK: String = "@"
## The Deepglow colours a figure's black is drawn in; every other colour is its class's.
const DARK_COLOURS: Array[StringName] = [&"fill", &"mid"]
## By sheet's class, what names its hero more than a face in the middle would and stands too far to
## one side to be held with it, on the sheet's canvas: the Lamplighter's lamp and the curl of the
## Shepherd's crook.
const NAMED_BY: Dictionary[StringName, Rect2i] = {
	&"lamplighter": Rect2i(23, 3, 5, 8),
	&"shepherd": Rect2i(19, 0, 9, 6),
}

## Per sheet's class id, per colourway (&"" for its own colours), its picture.
static var _figures: Dictionary[StringName, Dictionary] = {}
static var _made: Dictionary[StringName, Dictionary] = {}


## The head of the figure of class [param class_id]'s sheet at rest (a hero's: the class it looks
## like), cut in what [param worn] names, which the hero's own class wears ([method worn_by]): a
## colourway (&"" for the sheet's own colours), a hat after [constant HAT_MARK] and a skin after
## [constant SKIN_MARK]. Made once a sheet and what it wears.
## Its parts are laid over one another in the sheet's order, and the [constant SIZE] square
## centred on the head part's opaque pixels is the picture: moved, where that cuts some, to hold
## every pixel of the head in the class's colours (a hood's tip, its edge), or centred on them
## across a side they overfill, then to hold what else names its hero ([constant NAMED_BY]), then
## its eyes, wherever they are drawn (a snail's, on their stalks over its head), and kept inside the
## canvas. In a hat, laid on its crown, the square is moved again to hold the hat's top row and the
## head down to [constant UNDER_EYES] rows under its eyes (the eyes winning where both do not fit),
## the hat's columns and then the eyes', inside the canvas and the [constant ROOM] over it. Null
## when the class has no sheet.
static func of(class_id: StringName, worn: StringName = &"") -> Texture2D:
	if not _made.has(class_id):
		_made[class_id] = {}
	var kept: Dictionary = _made[class_id]
	if not kept.has(worn):
		kept[worn] = _cut(class_id, worn)
	var made: Texture2D = kept[worn]
	return made


## What [param hero]'s class wears in [param looks] that its picture shows: its colourway, its
## hat after [constant HAT_MARK] and its skin after [constant SKIN_MARK]; &"" with none of them,
## or null looks.
static func worn_by(hero: Hero, looks: HeroLooks) -> StringName:
	if looks == null:
		return &""
	var hat: StringName = looks.hat_of(hero.class_id)
	var skin: StringName = looks.skin_of(hero.class_id)
	var worn: String = looks.colourway_of(hero.class_id)
	if not hat.is_empty():
		worn += HAT_MARK + hat
	if not skin.is_empty():
		worn += SKIN_MARK + skin
	return StringName(worn)


## The material a picture of [param hero] is drawn in: the one of the effect its class wears in
## [param looks] ([method HeroEffects.for_picture], shared by every picture in it); null for none.
static func look_of(hero: Hero, looks: HeroLooks) -> ShaderMaterial:
	if looks == null or hero == null:
		return null
	return HeroEffects.for_picture(HeroEffects.of(looks.effect_of(hero.class_id)))


## Gives [param shown] the portrait of [param hero] in what [param looks] has it wear, and the
## material of its effect.
static func dress(shown: TextureRect, hero: Hero, looks: HeroLooks) -> void:
	shown.texture = of(hero.def().look(), worn_by(hero, looks))
	shown.material = look_of(hero, looks)


## Has [param world]'s looks redraw [param shown], a row of portraits of the heroes of
## [param party] whose ids are [param ids] (the same places), as a class's colourway changes.
## Returns those looks, or null with no world.
static func follow(
	world: World, shown: Array[TextureRect], ids: Array[int], party: Party
) -> HeroLooks:
	if world == null:
		return null
	world.looks.changed.connect(
		func(_class_id: StringName) -> void: _dress(shown, ids, party, world.looks)
	)
	return world.looks


## Gives each of [param shown] the portrait of the hero of [param party] at its place in
## [param ids], in what [param looks] has it wear.
static func _dress(
	shown: Array[TextureRect], ids: Array[int], party: Party, looks: HeroLooks
) -> void:
	for i: int in mini(shown.size(), ids.size()):
		var hero: Hero = party.hero(ids[i])
		if hero != null and is_instance_valid(shown[i]):
			dress(shown[i], hero, looks)


## The whole figure of class [param class_id] in what [param worn] names, cut to its pixels, as the
## away report shows it ([AwayBanner]); made the first time it is asked for in that and kept.
static func full_picture(class_id: StringName, worn: StringName) -> Texture2D:
	if not _figures.has(class_id):
		_figures[class_id] = {}
	var kept: Dictionary = _figures[class_id]
	if not kept.has(worn):
		kept[worn] = _cut(class_id, worn, true)
	return kept[worn]


static func _cut(class_id: StringName, wearing: StringName = &"", whole: bool = false) -> Texture2D:
	var skinned: PackedStringArray = String(wearing).split(SKIN_MARK)
	var named: PackedStringArray = skinned[0].split(HAT_MARK)
	var worn := StringName(named[0])
	var hat: StringName = StringName(named[1]) if named.size() > 1 else &""
	var skin: StringName = StringName(skinned[1]) if skinned.size() > 1 else &""
	var path: String = HeroLooks.sheet_for(class_id, skin)
	if not ResourceLoader.exists(path):
		return null
	var sheet: PixelSheet = PixelSheet.load_sheet(path)
	if sheet == null or sheet.part_names.is_empty():
		return null
	var source: Image = SpriteBounds.image_of(sheet.part(StringName(sheet.part_names[0])).atlas)
	if source == null:
		return null
	source.convert(Image.FORMAT_RGBA8)
	var drawn: Image = _rimmed(sheet, class_id, worn, source)
	var figure: Image = Image.create_empty(
		sheet.size.x, sheet.size.y + ROOM, false, Image.FORMAT_RGBA8
	)
	for part_name: String in sheet.part_names:
		var region := Rect2i(sheet.part(StringName(part_name)).region)
		figure.blend_rect(drawn, region, Vector2i(0, ROOM))
	var crown: Vector2i = HeroHat.crown_of(path)
	var hatted: Rect2i = Rect2i()
	if not hat.is_empty() and crown != -Vector2i.ONE:
		hatted = _put_hat(figure, crown, hat, HeroLooks.tone_for(class_id, worn))
	if whole:
		return ImageTexture.create_from_image(figure.get_region(figure.get_used_rect()))
	var corner: Vector2i = (sheet.size - Vector2i(SIZE, SIZE)) / 2
	if sheet.has_part(&"head"):
		var head: AtlasTexture = sheet.part(&"head")
		var opaque: Rect2i = SpriteBounds.opaque(head)
		if opaque.size != Vector2i.ZERO:
			corner = opaque.position + (opaque.size - Vector2i(SIZE, SIZE)) / 2
		var lit: Rect2i = _coloured(source, Rect2i(head.region))
		var named_by: Rect2i = NAMED_BY.get(class_id, Rect2i())
		var eyes: Rect2i = _eyes(sheet, lit)
		corner = _over(_over(_over(corner, lit), named_by), eyes)
		if hatted.size != Vector2i.ZERO:
			corner.x = _hold(corner.x, hatted.position.x, hatted.size.x)
			corner.x = _hold(corner.x, eyes.position.x, eyes.size.x)
			corner.y = mini(corner.y, hatted.position.y)
			corner.y = maxi(corner.y, eyes.end.y + UNDER_EYES - SIZE)
	var highest: int = -ROOM if hatted.size != Vector2i.ZERO else 0
	corner = corner.clamp(Vector2i(0, highest), sheet.size - Vector2i(SIZE, SIZE))
	var cut := Rect2i(corner + Vector2i(0, ROOM), Vector2i(SIZE, SIZE))
	return ImageTexture.create_from_image(figure.get_region(cut))


## Lays hat [param hat] over [param figure] (its canvas [constant ROOM] rows down) on
## [param crown], in [param tone] with its edge rim, as the figure is drawn. Returns the box of
## its pixels in the sheet's canvas; empty when it has none.
static func _put_hat(figure: Image, crown: Vector2i, hat: StringName, tone: DeepglowTone) -> Rect2i:
	var sheet: PixelSheet = HeroHat.sheet_of(hat)
	var drawn: AtlasTexture = HeroHat.picture(hat, tone, tone.colour, Color.BLACK) as AtlasTexture
	if sheet == null or drawn == null:
		return Rect2i()
	var image: Image = SpriteBounds.image_of(drawn.atlas)
	if image == null:
		return Rect2i()
	image.convert(Image.FORMAT_RGBA8)
	var at: Vector2i = crown - sheet.pivot
	figure.blend_rect(image, Rect2i(drawn.region), at + Vector2i(0, ROOM))
	var opaque: Rect2i = SpriteBounds.opaque(drawn)
	return Rect2i(opaque.position + at, opaque.size)


## The box of [param sheet]'s eyes, as its sheet lists them: its head part's, or, with none on
## that, every other part's; with none at all, [param lit], the head's pixels in its class's
## colours (goggles, a visor).
static func _eyes(sheet: PixelSheet, lit: Rect2i) -> Rect2i:
	var listed: Array[Vector2i] = sheet.eyes(&"head")
	if listed.is_empty():
		for part_name: String in sheet.part_names:
			listed.append_array(sheet.eyes(StringName(part_name)))
	if listed.is_empty():
		return lit
	var low: Vector2i = listed[0]
	var high: Vector2i = listed[0]
	for eye: Vector2i in listed:
		low = low.min(eye)
		high = high.max(eye)
	return Rect2i(low, high - low + Vector2i.ONE)


## The pixels [param sheet]'s figure is drawn with: on a Deepglow sheet, its parts in colourway
## [param worn]'s colours (&"" for the class's) with their edge rim and no area's top light
## ([DeepglowRim]); else [param source], the sheet's own.
static func _rimmed(
	sheet: PixelSheet, class_id: StringName, worn: StringName, source: Image
) -> Image:
	if sheet.palette != PixelSheet.DEEPGLOW:
		return source
	var tone: DeepglowTone = HeroLooks.tone_for(class_id, worn)
	var drawn: PixelSheet = sheet
	if not worn.is_empty():
		drawn = SpriteLook.dyed(sheet, HeroLooks.class_tone(class_id), tone)
	var rimmed: Dictionary[StringName, Texture2D] = DeepglowRim.parts(
		drawn, tone.colour, Color.BLACK
	)
	var part: AtlasTexture = rimmed[StringName(sheet.part_names[0])] as AtlasTexture
	var image: Image = SpriteBounds.image_of(part.atlas)
	if image == null:
		return source
	image.convert(Image.FORMAT_RGBA8)
	return image


## The square's corner, moved from [param corner] as little as it takes to hold [param box], or
## centred on it across a side it overfills; as it is for an empty box.
static func _over(corner: Vector2i, box: Rect2i) -> Vector2i:
	if box.size == Vector2i.ZERO:
		return corner
	return Vector2i(
		_hold(corner.x, box.position.x, box.size.x), _hold(corner.y, box.position.y, box.size.y)
	)


## Where a side of the square starts, moved from [param start] as little as it takes to hold
## the span from [param from] [param length] long; centred on a span longer than the square.
static func _hold(start: int, from: int, length: int) -> int:
	if length > SIZE:
		return from + (length - SIZE) / 2
	return clampi(start, from + length - SIZE, from)


## The box, within [param region] of [param image], around its pixels in a class's colours: those
## not drawn in the Deepglow sheets' black ([constant DARK_COLOURS]).
static func _coloured(image: Image, region: Rect2i) -> Rect2i:
	var dark: Array[String] = []
	for colour_name: StringName in DARK_COLOURS:
		dark.append(Deepglow.colour(colour_name).to_html(false))
	var low := Vector2i(region.size)
	var high := Vector2i(-1, -1)
	for y: int in region.size.y:
		for x: int in region.size.x:
			var colour: Color = image.get_pixel(region.position.x + x, region.position.y + y)
			if colour.a < 0.5 or colour.to_html(false) in dark:
				continue
			low = Vector2i(mini(low.x, x), mini(low.y, y))
			high = Vector2i(maxi(high.x, x), maxi(high.y, y))
	return Rect2i(low, high - low + Vector2i.ONE) if high.x >= 0 else Rect2i()

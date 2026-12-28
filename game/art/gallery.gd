class_name Gallery
extends Control
## Shows every baked sheet under assets/sprites/ so a person can judge the art: each part at 4x,
## the parts composed at 4x and at 1x, on a mid-dark background, with the sheet's name. A hat is
## shown besides on every class's figure of its own, on its crown in the class's colours, at
## [constant WORN_ZOOM]; every hero's figure in each effect ([HeroEffects]), at work; and a skin
## beside its class's own figure. The parts of a class's sheet of poses are composed a pose at a
## time, each on the class's figure ([HeroPoses]). A pet's parts are its poses: its composed picture
## is its first, and it is shown besides at the Knight's heels, at 4x and at 1x, to judge it beside
## a hero.
## Run: python tools/dev.py shot --scene=res://game/art/gallery.tscn --name=gallery

const SPRITES_DIR: String = "res://assets/sprites"
## How much bigger than 1x each part is drawn.
const ZOOM: int = 4
const GAP: int = 6
const FONT_SIZE: int = 8
## How much bigger than 1x a hat on a figure is drawn.
const WORN_ZOOM: int = 2

var _shown: PackedStringArray = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = UiColours.colour(UiColours.MID)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, GAP)
	scroll.add_child(margin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", GAP * 2)
	margin.add_child(rows)

	for png_path: String in _find_sheets(SPRITES_DIR):
		var sheet: PixelSheet = PixelSheet.load_sheet(png_path)
		if sheet != null:
			rows.add_child(_sheet_row(png_path, sheet))
			_shown.append(png_path)
	if _shown.is_empty():
		rows.add_child(_label("No baked sheets under %s yet." % SPRITES_DIR))


## The baked PNGs this gallery is showing, as res:// paths.
func shown_sheets() -> PackedStringArray:
	return _shown


func _sheet_row(png_path: String, sheet: PixelSheet) -> Control:
	var row := VBoxContainer.new()
	var title: String = png_path.trim_prefix(SPRITES_DIR + "/").get_basename()
	row.add_child(_label("%s  (%s, %dx%d)" % [title, sheet.category, sheet.size.x, sheet.size.y]))
	var cells := HFlowContainer.new()
	cells.add_theme_constant_override("h_separation", GAP)
	cells.add_theme_constant_override("v_separation", GAP)
	row.add_child(cells)
	for part_name: String in sheet.part_names:
		var picture: Control = _picture(sheet, [StringName(part_name)], ZOOM)
		cells.add_child(_cell(picture, part_name))
	var all_parts: Array[StringName] = []
	for part_name: String in MonsterFrames.shown(sheet.part_names, 0):
		all_parts.append(StringName(part_name))
	var pet: bool = png_path.get_base_dir() == PetDef.SHEETS_DIR
	if pet:
		all_parts = [StringName(sheet.part_names[0])]
	var portrait: Texture2D = null
	if png_path.get_base_dir() == CharacterSprite.MONSTERS_DIR:
		portrait = MonsterPortrait.texture(StringName(png_path.get_file().get_basename()))
	var posed: StringName = HeroLooks.class_posed_by(png_path)
	if not posed.is_empty():
		_add_poses(cells, posed)
	elif portrait != null:
		cells.add_child(_cell(_layers(sheet.size * ZOOM, [portrait]), "composed"))
		cells.add_child(_cell(_layers(sheet.size, [portrait]), "1x"))
	else:
		cells.add_child(_cell(_picture(sheet, all_parts, ZOOM), "composed"))
		cells.add_child(_cell(_picture(sheet, all_parts, 1), "1x"))
	var skin: StringName = HeroLooks.skin_drawn_by(png_path)
	if skin.is_empty() and not HeroLooks.class_drawn_by(png_path).is_empty():
		for effect: StringName in HeroEffects.KINDS:
			var worn: Control = _picture(sheet, all_parts, ZOOM)
			for layer: Node in worn.get_children():
				(layer as CanvasItem).material = HeroEffects.for_picture(HeroEffects.of(effect))
			cells.add_child(_cell(worn, "in %s" % Content.cosmetic(effect).display_name))
	if not skin.is_empty():
		var class_id: StringName = Content.cosmetic(skin).hero_class
		var own: PixelSheet = PixelSheet.load_sheet(HeroLooks.sheet_for(class_id, &""))
		var own_parts: Array[StringName] = []
		for part_name: String in own.part_names:
			own_parts.append(StringName(part_name))
		cells.add_child(_cell(_picture(own, own_parts, ZOOM), "the %s's own" % class_id))
	if pet:
		cells.add_child(_cell(_at_heels(sheet, ZOOM), "at the knight's heels"))
		cells.add_child(_cell(_at_heels(sheet, 1), "1x"))
	if png_path.get_base_dir() == CosmeticDef.HATS_DIR:
		var hat: StringName = StringName(png_path.get_file().get_basename())
		for class_id: StringName in Content.hero_class_ids():
			if Content.hero_class(class_id).look() == class_id:
				cells.add_child(_cell(_worn(hat, class_id), "on the %s" % class_id))
	return row


## Adds to [param cells] each pose of class [param class_id], on its figure at rest.
func _add_poses(cells: Control, class_id: StringName) -> void:
	var figure: PixelSheet = PixelSheet.load_sheet(HeroLooks.sheet_for(class_id, &""))
	var parts: Array[StringName] = []
	for part_name: String in figure.part_names:
		parts.append(StringName(part_name))
	var poses: Dictionary[StringName, PixelSheet] = HeroPoses.of(class_id, figure)
	for pose: StringName in poses:
		if not pose.is_empty():
			cells.add_child(_cell(_picture(poses[pose], parts, ZOOM), "%s, composed" % pose))
			cells.add_child(_cell(_picture(poses[pose], parts, 1), "1x"))


## Hat [param hat] on the crown of class [param class_id]'s figure at rest, in the class's
## colours, at [constant WORN_ZOOM], with the room over the canvas a hat may rise into.
func _worn(hat: StringName, class_id: StringName) -> Control:
	var hero: PixelSheet = PixelSheet.load_sheet(HeroLooks.sheet_for(class_id, &""))
	var drawn: PixelSheet = HeroHat.sheet_of(hat)
	var room: int = HeroPortrait.ROOM
	var canvas: Control = _layers((hero.size + Vector2i(0, room)) * WORN_ZOOM, [])
	var parts: Array[Texture2D] = []
	for part_name: String in hero.part_names:
		parts.append(hero.part(StringName(part_name)))
	var figure: Control = _layers(hero.size * WORN_ZOOM, parts)
	figure.position = Vector2(0, room * WORN_ZOOM)
	canvas.add_child(figure)
	var tone: DeepglowTone = HeroLooks.class_tone(class_id)
	var crown: Vector2i = HeroHat.crown_of(hero.part(HeroHat.HEAD).atlas.resource_path)
	var picture: Texture2D = HeroHat.picture(hat, tone, tone.colour, Color.BLACK)
	var on: Control = _layers(drawn.size * WORN_ZOOM, [picture])
	on.position = Vector2((crown - drawn.pivot + Vector2i(0, room)) * WORN_ZOOM)
	canvas.add_child(on)
	return canvas


## Pet [param sheet]'s first pose a little behind the Knight's figure at rest, their feet on one
## floor, scaled by [param zoom].
func _at_heels(sheet: PixelSheet, zoom: int) -> Control:
	var hero: PixelSheet = PixelSheet.load_sheet(HeroLooks.sheet_for(&"knight", &""))
	var parts: Array[StringName] = []
	for part_name: String in hero.part_names:
		parts.append(StringName(part_name))
	var height: int = maxi(hero.size.y, sheet.size.y)
	var canvas: Control = _layers(Vector2i(hero.size.x + sheet.size.x, height) * zoom, [])
	var figure: Control = _picture(hero, parts, zoom)
	figure.position = Vector2(sheet.size.x, height - hero.size.y) * zoom
	canvas.add_child(figure)
	var pet: Control = _picture(sheet, [StringName(sheet.part_names[0])], zoom)
	pet.position = Vector2(0, height - sheet.size.y) * zoom
	canvas.add_child(pet)
	return canvas


## The given parts stacked in order on one canvas, scaled by [param zoom].
func _picture(sheet: PixelSheet, parts: Array[StringName], zoom: int) -> Control:
	var textures: Array[Texture2D] = []
	for part_name: StringName in parts:
		textures.append(sheet.part(part_name))
	return _layers(sheet.size * zoom, textures)


## [param textures] stacked in order on one canvas of [param pixels]. A monster's composed
## picture is one layer: its [MonsterPortrait], as the world draws it standing still.
func _layers(pixels: Vector2i, textures: Array[Texture2D]) -> Control:
	var canvas := Control.new()
	canvas.custom_minimum_size = Vector2(pixels)
	for texture: Texture2D in textures:
		var layer := TextureRect.new()
		layer.texture = texture
		layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		layer.stretch_mode = TextureRect.STRETCH_SCALE
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		layer.size = canvas.custom_minimum_size
		canvas.add_child(layer)
	return canvas


func _cell(picture: Control, caption: String) -> Control:
	var cell := VBoxContainer.new()
	cell.add_child(picture)
	cell.add_child(_label(caption))
	return cell


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", UiColours.colour(UiColours.BONE))
	return label


func _find_sheets(dir: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() == "json":
			var png_path: String = dir.path_join(file.get_basename() + ".png")
			if ResourceLoader.exists(png_path):
				found.append(png_path)
	for sub: String in DirAccess.get_directories_at(dir):
		found.append_array(_find_sheets(dir.path_join(sub)))
	found.sort()
	return found

class_name TallyParts
extends RefCounted
## What a [TallyWindow] is built from, kept apart from what it counts and shows: a hero's row
## ([method hero_row]), an ability's line ([method ability_line]), the crown over a leader's
## portrait and the scene shown while there is nothing to count ([Waiting]).

const Landscape = preload("res://game/ui/windows/hero_landscape.gd")


## Hero [param hero]'s row for a tally: its clickable line, in [param roster], and under it the
## indented box its abilities open in. [param looks] dresses the portrait.
static func hero_row(hero: Hero, looks: HeroLooks, roster: VBoxContainer) -> Row:
	var made := Row.new()
	made.line = TallyWindow.HeroLine.new()
	made.line.name = "Hero%d" % hero.id
	roster.add_child(made.line)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 5)
	made.line.add_child(row)
	made.portrait = TextureRect.new()
	made.portrait.name = "Portrait%d" % hero.id
	made.portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.portrait.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	made.portrait.custom_minimum_size = TallyWindow.PORTRAIT
	made.portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	HeroPortrait.dress(made.portrait, hero, looks)
	row.add_child(made.portrait)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 4)
	row.add_child(column)
	var words := HBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override(&"separation", 6)
	column.add_child(words)
	made.name = UiText.label(hero.def().display_name, ClassTint.of(hero), true)
	made.name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(made.name)
	made.value = UiText.label("0", UiColours.FAINT)
	made.value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	made.value.custom_minimum_size.x = UiText.width(TallyWindow.LONGEST_NUMBER)
	words.add_child(made.value)
	made.share = UiText.label("0%", UiColours.SOFT, true)
	made.share.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	made.share.custom_minimum_size.x = UiText.width("100%", true)
	words.add_child(made.share)
	# The line stands in a holder of its height, so a row with no line keeps its height.
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size.y = TallyWindow.BAR_HEIGHT
	column.add_child(holder)
	made.bar = UiBar.new(ClassTint.of(hero), &"", TallyWindow.BAR_HEIGHT)
	made.bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	made.bar.visible = false
	holder.add_child(made.bar)
	var indent := MarginContainer.new()
	indent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	indent.add_theme_constant_override(&"margin_left", TallyWindow.INDENT)
	indent.add_theme_constant_override(&"margin_bottom", 3)
	indent.visible = false
	roster.add_child(indent)
	made.box = VBoxContainer.new()
	made.box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.box.add_theme_constant_override(&"separation", 1)
	indent.add_child(made.box)
	return made


## One ability's line: its name in a column [param name_width] wide, its number right-aligned,
## and a thin bar of [param fraction] in the dim of the UI colour [param tint].
static func ability_line(
	named: String, amount: int, fraction: float, tint: StringName, name_width: int
) -> Control:
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 6)
	var label: Label = UiText.label(named, UiColours.SOFT)
	label.custom_minimum_size.x = name_width
	line.add_child(label)
	var value: Label = UiText.label(UiFormat.group_thousands(amount), UiColours.BONE)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.custom_minimum_size.x = UiText.width(TallyWindow.LONGEST_NUMBER)
	line.add_child(value)
	var bar: UiBar = TallyWindow.class_bar(tint, TallyWindow.ABILITY_BAR_HEIGHT)
	bar.fraction = fraction
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(bar)
	return line


## A small gold crown over [param portrait], drawn in its own draw: the row leads the tally.
static func draw_crown(portrait: TextureRect) -> void:
	var gold: Color = UiColours.colour(UiColours.GOLD)
	portrait.draw_rect(Rect2(4, -2, 9, 3), gold)
	for x: int in [4, 8, 12]:
		portrait.draw_rect(Rect2(x, -4, 1, 2), gold)
	portrait.draw_rect(Rect2(4, 1, 9, 1), UiColours.colour(UiColours.FILL))


## A hero's row as made: what the window keeps of it.
class Row:
	extends RefCounted
	var line: TallyWindow.HeroLine
	var portrait: TextureRect
	var name: Label
	var value: Label
	var share: Label
	var bar: UiBar
	var box: VBoxContainer


## What stands in the rows' place while there is nothing to count: a blade planted in a ridge,
## and a line of words under it ([method say]).
class Waiting:
	extends VBoxContainer
	## The line of words under the scene.
	var label: Label

	func _init() -> void:
		name = "Waiting"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		alignment = BoxContainer.ALIGNMENT_CENTER
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size.x = 92
		var scene := Landscape.new(UiColours.SOFT, 1)
		scene.custom_minimum_size.y = 68
		var relic := Control.new()
		relic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		relic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		relic.draw.connect(_draw_relic.bind(relic))
		scene.add_child(relic)
		add_child(scene)
		label = UiText.label("", UiColours.SOFT)
		label.custom_minimum_size.x = custom_minimum_size.x
		label.size_flags_horizontal = Control.SIZE_FILL  # centred under the scene's blade
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(label)

	## Words the line under the scene. The label keeps the width its column gives it, which centres
	## the words.
	func say(words: String) -> void:
		if label.text != words:
			label.text = words

	## The blade stays planted in the ridge while the party has nothing to count.
	func _draw_relic(scene: Control) -> void:
		var x: int = floori(scene.size.x / 2.0) - 2
		var y: int = 12
		var dark: Color = UiColours.colour(UiColours.FILL)
		var pale: Color = UiColours.colour(UiColours.BONE)
		var steel: Color = UiColours.colour(UiColours.SOFT)
		scene.draw_rect(Rect2(x, y, 4, 10), dark)
		scene.draw_rect(Rect2(x - 1, y, 6, 4), steel)
		scene.draw_rect(Rect2(x - 8, y + 10, 20, 4), dark)
		scene.draw_rect(Rect2(x - 6, y + 10, 16, 2), pale)
		scene.draw_rect(Rect2(x - 2, y + 14, 8, 22), dark)
		scene.draw_rect(Rect2(x, y + 14, 4, 22), steel)
		scene.draw_rect(Rect2(x, y + 14, 2, 22), pale)
		for i: int in 6:
			scene.draw_rect(Rect2(x - 6 - 2 * i, y + 34 + 2 * i, 16 + 4 * i, 2), dark)
		scene.draw_rect(Rect2(x - 4, y + 34, 10, 2), steel)

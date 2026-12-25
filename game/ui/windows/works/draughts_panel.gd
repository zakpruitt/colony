class_name DraughtsPanel
extends VBoxContainer
## The draughts ([Draughts]) on the Camp's Works tab ([WorksTab]): the heading [code]Draughts[/code]
## with the tonics in store beside it, drawn as a workshop's store is ([WorkshopRows]), and at its
## right the one running, its bar and its real time left ([code]Keen draught, 1 h 12 min
## left[/code]), or no bar and [code]None poured[/code] in [code]soft[/code]; then a row a draught
## in [method Content.draught_ids] order, in two columns as the upgrade rows lie, down the left
## first: its picture, its name in bold over what it gives ([method DraughtWords.gives_for]), and a
## button with its price ([PourButton]), gold while the store holds it, whose tooltip says what is
## missing while it does not; under the rows, only while one runs, in [code]soft[/code], that
## pouring another ends it. No row moves as a draught starts or ends or the store changes.
##
## A press asks [method Draughts.pour], once a tick, only while the panel shows. With none running
## one press pours; with one running the first press words its button [constant OVER] for
## [constant ARM_SECONDS] and a second press in that time pours, once it has been shown a
## frame; a press anywhere else, the time passing or the store falling short puts it back. A
## pour heard fresh while the panel shows glints its row (its name in [code]white[/code]) and
## rolls the heading's words to the new ones; a stale one, or one heard hidden, moves nothing.
## It words only when [method refresh] is called, and only what changed: the time left once a
## real minute.

## What the row's button and its panel are known by.
const ID: StringName = &"draughts"
const TITLE: String = "Draughts"
const NONE: String = "None poured"
## A running draught's button asks before it pours over it.
const OVER: String = "Pour over?"
const ENDS: String = "Pouring another ends the one running."
## Seconds a button asks before it is put back.
const ARM_SECONDS: float = 3.0
## UI pixels between the parts, across a column and between the two, and a row's least height.
const GAP: int = 4
const COLUMN_WIDE: int = ShopRow.WIDTH
const COLUMN_GAP: int = 12
const ROW_TALL: int = 36
## UI pixels across a picture (twice its own size), and the room a row's button stands in.
const PICTURE_WIDE: int = 32
const BUTTON_WIDE: int = 84
## Seconds a row glints, and the heading's words roll; how far they roll, in UI pixels.
const GLINT_SECONDS: float = UiBar.GLINT_SECONDS
const ROLL_SECONDS: float = ShopRow.STEP_SECONDS
const ROLL: float = ShopRow.ROLL

var heading: Label
## The draught running and its time left, or [constant NONE], at the heading's right.
var running_label: Label
## What is left of the draught running, in its colour, between the heading's words; hidden with
## none.
var bar: UiBar
## Each draught's picture, name, what it gives and button, in [method Content.draught_ids] order.
var pictures: Array[TextureRect] = []
var name_labels: Array[Label] = []
var gives_labels: Array[Label] = []
var pour_buttons: Array[PourButton] = []
## The picture and the number of the material the draughts are poured from.
var store_icon: TextureRect
var store_label: Label
var ends_label: Label

var _simulation: Simulation
var _world: World
var _ids: Array[StringName] = []
## The room between the heading's words, laid out whether or not [member bar] shows in it.
var _bar_room: HBoxContainer
## The hairline over [member ends_label], clear while that is hidden.
var _foot_rule: ColorRect
var _shown: ShownValues = ShownValues.new()
## The tick a pour was last asked on: a second press that tick asks nothing.
var _poured_on: int = -1
## The row whose button asks [constant OVER], and seconds it has left; -1 for none.
var _armed: int = -1
var _arm_left: float = 0.0
## True once the button that asks has been shown a frame: a press before that pours nothing.
var _arm_shown: bool = false
## The row glinting and seconds left of it; seconds left of the roll and the words it rolls from.
var _glint_row: int = -1
var _glint: float = 0.0
var _roll: float = 0.0
var _roll_from: String = ""


## A draught's button: its price as the Camp's other prices are drawn ([PriceButton]), the
## material's picture and the number of its [PricePart] centred as one, or its text alone while it
## has any. A price held is in the button's own colour; one lacking is [code]bone[/code].
class PourButton:
	extends UiButton

	var part: PricePart
	## What the last draw gave the price: its number and colour, its picture's place and tint; ""
	## and no area while the text shows. Tests read them.
	var words_drawn: String = ""
	var ink_drawn: Color
	var icon_drawn: Rect2 = Rect2()
	var tint_drawn: Color

	## Shows [param asked]. Draws again only on a change.
	func show_price(asked: PricePart) -> void:
		if part != null and part.words == asked.words and part.state == asked.state:
			return
		part = asked
		queue_redraw()

	func _draw() -> void:
		super._draw()
		words_drawn = ""
		icon_drawn = Rect2()
		if part == null or not text.is_empty():
			return
		var held: bool = part.state == PricePart.State.HELD
		ink_drawn = text_drawn if held else UiColours.colour(UiColours.BONE)
		tint_drawn = ICON_OFF if held and disabled else Color.WHITE
		var picture: Texture2D = TradeWords.icon(part.id)
		var pictured: Vector2 = picture.get_size() if picture != null else Vector2.ZERO
		var wide: float = pictured.x + PriceButton.ICON_GAP + part.words_wide
		# The picture stands on the number's baseline.
		var base := Vector2(
			floorf((size.x - wide) / 2.0),
			floorf((size.y - UiText.LINE_HEIGHT) / 2.0) + UiText.ASCENT + sunk_drawn
		)
		if picture != null:
			icon_drawn = Rect2(base - Vector2(0.0, pictured.y), pictured)
			draw_texture_rect(picture, icon_drawn, false, tint_drawn)
		base.x += pictured.x + PriceButton.ICON_GAP
		draw_string(
			UiText.font(), base, part.words, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, ink_drawn
		)
		words_drawn = part.words


func _init() -> void:
	name = "DraughtsPanel"
	set_process_input(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)


## Call once: the panel shows [param simulation]'s draughts; an event is fresh by [param world]'s
## clock (null: every one is).
func setup(simulation: Simulation, world: World) -> void:
	_simulation = simulation
	_world = world
	_ids = Content.draught_ids()
	var top: HBoxContainer = _line(self, "Heading")
	heading = WindowText.label("Name", TITLE, UiColours.BONE, true)
	top.add_child(heading)
	top.add_theme_constant_override(&"separation", WorkshopPanel.BAR_GAP)
	var store: HBoxContainer = _line(top, "Store")
	store.add_theme_constant_override(&"separation", WorkshopRows.PART_GAP)
	store_icon = _picture(store, TradeWords.icon(_material()))
	if store_icon.texture != null:
		store_icon.custom_minimum_size = store_icon.texture.get_size() * WorkshopRows.ICON_SCALE
	store_label = _label(store, "Count", UiColours.BONE)
	_bar_room = _line(top, "BarRoom")
	_bar_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar = WorkshopPanel.heading_bar(_bar_room)
	running_label = _label(top, "Running", UiColours.SOFT)
	running_label.draw.connect(_draw_roll)
	var columns := HBoxContainer.new()
	columns.name = "Columns"
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns.add_theme_constant_override(&"separation", COLUMN_GAP)
	add_child(columns)
	var left: int = ceili(_ids.size() / 2.0)
	for side: String in ["Left", "Right"]:
		var column := VBoxContainer.new()
		column.name = side
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.custom_minimum_size.x = COLUMN_WIDE
		column.add_theme_constant_override(&"separation", GAP)
		columns.add_child(column)
	for i: int in _ids.size():
		var column: VBoxContainer = columns.get_child(0 if i < left else 1)
		if column.get_child_count() > 0:
			_rule(column)
		_make_row(column, i)
	_foot_rule = _rule(self)
	var foot: HBoxContainer = _line(self, "Foot")
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.custom_minimum_size.y = UiText.LINE_HEIGHT
	ends_label = _label(foot, "Ends", UiColours.SOFT)
	WindowText.set_text(ends_label, ENDS)
	refresh()


func fit_height(large: bool) -> void:
	add_theme_constant_override(&"separation", 10 if large else GAP)
	bar.custom_minimum_size.y = WorkshopPanel.LARGE_BAR if large else WorkshopPanel.BAR_TALL
	var wide: int = 48 if large else PICTURE_WIDE
	for picture: TextureRect in pictures:
		picture.custom_minimum_size = Vector2(wide, wide)


## Gives each button its tooltip.
func add_tips(tips: UiTip) -> void:
	for i: int in pour_buttons.size():
		tips.attach(pour_buttons[i], _pour_tip.bind(i), "", _missing.bind(i))


## Brings the panel up to date with the simulation, wording only what changed. Returns whether
## it worded anything.
func refresh() -> bool:
	if _simulation == null:
		return false
	var draughts: Draughts = _simulation.draughts
	var running: StringName = draughts.running()
	bar.visible = running != &""
	if bar.visible:
		bar.fill = DraughtWords.colour_of(running)
		bar.fraction = CampProgress.in_pixels(CampProgress.draught(draughts), _bar_room.size.x)
	if _armed >= 0 and (running == &"" or not draughts.can_pour(_ids[_armed])):
		_set_armed(-1)
	_shown.begin()
	_shown.see(running)
	_shown.see(DraughtWords.minutes_left(draughts.ticks_left()) if running != &"" else -1)
	_shown.see(_armed)
	for id: StringName in _ids:
		_shown.see(draughts.can_pour(id))
		_shown.see(_works_material(Content.draught(id).material))
	if not _shown.changed():
		return false
	_word(running)
	return true


## Runs the ask, the glint and the roll on by [param delta] seconds; hidden, all three stop.
func advance(delta: float) -> void:
	if _armed < 0 and _glint <= 0.0 and _roll <= 0.0:
		return
	var seen: bool = is_visible_in_tree()
	if _armed >= 0:
		_arm_left = maxf(_arm_left - delta, 0.0) if seen else 0.0
		_arm_shown = seen
		if _arm_left <= 0.0:
			_disarm()
	var glinted: bool = _glint > 0.0
	_glint = maxf(_glint - delta, 0.0) if seen else 0.0
	if glinted and _glint <= 0.0 and _glint_row >= 0:
		WindowText.set_colour(name_labels[_glint_row], UiColours.BONE)
	if _roll > 0.0:
		_roll = maxf(_roll - delta, 0.0) if seen else 0.0
		_roll_on()


## True while a row glints for a pour.
func glinting() -> bool:
	return _glint > 0.0


## True while the heading's words roll to the draught poured.
func rolling() -> bool:
	return _roll > 0.0


## The draught whose button asks [constant OVER]; &"" for none.
func armed() -> StringName:
	return _ids[_armed] if _armed >= 0 else &""


## Hears a [constant SimEvent.Kind.DRAUGHT_POURED]: fresh and seen, its row glints and the
## heading's words roll.
func hear(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.DRAUGHT_POURED or not is_visible_in_tree():
		return
	if _world != null and not _world.may_animate(event):
		return
	if event.source_id < 0 or event.source_id >= _ids.size():
		return
	if _glint_row >= 0 and _glint_row != event.source_id:
		WindowText.set_colour(name_labels[_glint_row], UiColours.BONE)
	_glint_row = event.source_id
	_glint = GLINT_SECONDS
	WindowText.set_colour(name_labels[_glint_row], UiColours.WHITE)
	_roll_from = running_label.text
	_roll = ROLL_SECONDS
	_roll_on()


# --- Parts ---------------------------------------------------------------------


func _make_row(column: VBoxContainer, index: int) -> void:
	var def: DraughtDef = Content.draught(_ids[index])
	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.name = String(def.id).to_pascal_case()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 2)
	column.add_child(box)
	var row: HBoxContainer = _line(box, "Row")
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size.y = ROW_TALL
	row.add_theme_constant_override(&"separation", GAP)
	var picture: TextureRect = _picture(row, DraughtWords.picture(def.id))
	picture.custom_minimum_size = Vector2(PICTURE_WIDE, PICTURE_WIDE)
	pictures.append(picture)
	var words := VBoxContainer.new()
	words.name = "Words"
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override(&"separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	var called: Label = WindowText.label("Name", def.display_name, UiColours.BONE, true)
	words.add_child(called)
	name_labels.append(called)
	var gives: Label = _label(words, "Gives", UiColours.SOFT)
	WindowText.set_text(gives, DraughtWords.gives_for(def))
	gives_labels.append(gives)
	# A button sizes itself to its words as it enters the tree: its room is a holder's.
	var holder := Control.new()
	holder.name = "Right"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(BUTTON_WIDE, UiTheme.BUTTON_HEIGHT)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(holder)
	var button := PourButton.new()
	button.name = "Pour"
	button.pressed.connect(_ask.bind(index))
	holder.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pour_buttons.append(button)


## A line of parts added to [param holder].
func _line(holder: Control, line_name: String) -> HBoxContainer:
	var made := HBoxContainer.new()
	made.name = line_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(made)
	return made


## An empty label in [param colour] added to [param holder].
func _label(holder: Control, label_name: String, colour: StringName) -> Label:
	var made: Label = WindowText.label(label_name, "", colour)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(made)
	return made


## A picture of [param texture] added to [param holder], whole pixels at whatever size it is given.
func _picture(holder: Control, texture: Texture2D) -> TextureRect:
	var made := TextureRect.new()
	made.name = "Picture"
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_SCALE
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.texture = texture
	holder.add_child(made)
	return made


## A one-pixel [code]edge[/code] hairline across [param holder], added to it.
func _rule(holder: Control) -> ColorRect:
	var line := ColorRect.new()
	line.color = UiColours.colour(UiColours.EDGE)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size.y = 1
	holder.add_child(line)
	return line


# --- Showing -------------------------------------------------------------------


func _word(running: StringName) -> void:
	var draughts: Draughts = _simulation.draughts
	if running == &"":
		WindowText.set_text(running_label, NONE)
		WindowText.set_colour(running_label, UiColours.SOFT)
	else:
		var def: DraughtDef = Content.draught(running)
		var left: String = DraughtWords.left(draughts.ticks_left())
		WindowText.set_text(running_label, "%s, %s left" % [def.display_name, left])
		WindowText.set_colour(running_label, UiColours.BONE)
	ends_label.visible = running != &""
	_foot_rule.self_modulate.a = 1.0 if ends_label.visible else 0.0
	for i: int in _ids.size():
		var def: DraughtDef = Content.draught(_ids[i])
		var can: bool = draughts.can_pour(def.id)
		var button: PourButton = pour_buttons[i]
		var held: int = _works_material(def.material)
		var stands: PricePart.State = PricePart.state_of(held, def.price, false)
		button.show_price(PricePart.new(def.material, stands, held, def.price))
		var words: String = OVER if i == _armed else ""
		if button.text != words:
			button.text = words
		button.disabled = not can
		button.offers = can
	WindowText.set_text(
		store_label, DraughtWords.amount_of(_material(), _works_material(_material()))
	)


## The material the draughts are poured from: the first's.
func _material() -> StringName:
	return Content.draught(_ids[0]).material if not _ids.is_empty() else &""


func _works_material(material_id: StringName) -> int:
	return _simulation.works.material(material_id)


# --- Asking --------------------------------------------------------------------


## A press of row [param index]'s button: with none running it pours; with one running it asks
## first, and pours on a second press while it asks.
func _ask(index: int) -> void:
	var draughts: Draughts = _simulation.draughts
	var id: StringName = _ids[index]
	if not is_visible_in_tree() or not draughts.can_pour(id):
		return
	if draughts.running() != &"" and _armed != index:
		_set_armed(index)
		refresh()
		return
	if _armed == index and not _arm_shown:
		return
	var tick: int = _simulation.tick
	if _poured_on == tick:
		return
	_poured_on = tick
	_disarm()
	draughts.pour(id)


## Puts the button that asks back to its price.
func _disarm() -> void:
	if _armed < 0:
		return
	_set_armed(-1)
	refresh()


## Row [param index]'s button asks, for [constant ARM_SECONDS], not yet shown; -1: none asks.
func _set_armed(index: int) -> void:
	_armed = index
	_arm_left = ARM_SECONDS if index >= 0 else 0.0
	_arm_shown = false
	set_process_input(index >= 0)


## While a button asks, a press of the mouse anywhere but on it puts it back; a press on another
## draught's button then asks for that one.
func _input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if _armed < 0 or press == null or not press.pressed:
		return
	if press.button_index != MOUSE_BUTTON_LEFT and press.button_index != MOUSE_BUTTON_RIGHT:
		return
	var button: UiButton = pour_buttons[_armed]
	var local := button.make_input_local(press) as InputEventMouseButton
	if not Rect2(Vector2.ZERO, button.size).has_point(local.position):
		_disarm()


func _pour_tip(index: int) -> String:
	var def: DraughtDef = Content.draught(_ids[index])
	return (
		"Pour the %s for %s: %s for the whole party. One runs at a time."
		% [
			def.display_name.to_lower(),
			DraughtWords.price(def),
			UiFormat.lower_first(DraughtWords.gives_for(def))
		]
	)


## What the store lacks for row [param index]'s draught: [code]Needs 4 more tonics.[/code]; "" for
## nothing.
func _missing(index: int) -> String:
	var def: DraughtDef = Content.draught(_ids[index])
	var short: int = def.price - _works_material(def.material)
	return "%s." % DraughtWords.needs(def.material, short) if short > 0 else ""


## Draws the heading's words again for the roll's next frame: while they roll, their own words
## give way to the two rolling ([method _draw_roll]).
func _roll_on() -> void:
	running_label.visible_characters = 0 if _roll > 0.0 else -1
	running_label.queue_redraw()


## The words rolled from rise and fade as the new ones rise into their place.
func _draw_roll() -> void:
	if _roll <= 0.0:
		return
	var share: float = 1.0 - _roll / ROLL_SECONDS
	var ink: Color = UiColours.colour(UiColours.BONE)
	var font: FontFile = UiText.font()
	var right: float = running_label.size.x
	var from := Vector2(right - UiText.width(_roll_from), UiText.ASCENT - share * ROLL)
	running_label.draw_string(
		font, from, _roll_from, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, Color(ink, 1.0 - share)
	)
	var to_words: String = running_label.text
	var to := Vector2(right - UiText.width(to_words), UiText.ASCENT + (1.0 - share) * ROLL)
	running_label.draw_string(
		font, to, to_words, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, Color(ink, share)
	)

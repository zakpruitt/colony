class_name WorkshopRows
extends VBoxContainer
## A workshop as named rows, the left of its [WorkshopPanel]: each begins with its name in
## [code]faint[/code], and what it says begins at one edge they share. From the top:
## [code]Makes[/code], the recipe in pictures, an amount the party is short of in [code]soft[/code]
## after what it holds ([code]3/150[/code]), and how often a batch comes; the batch in hand, named
## for what the workshop does ([code]Firing[/code]) or, with none, by its [method
## WorkshopPanel.rest_word], its bar and the time left, or why there is none; [code]Queue[/code],
## the slots ([QueueSlots]), their count and the buttons; [code]In store[/code], what it has made;
## [code]Looks[/code], a thin bar toward the next change of how the workshop looks and the batches
## left until it, or a tick alone once every one is earned. One not built yet has
## [code]Makes[/code], where a built one has it, and under it [code]For[/code], what is made of its
## product ([method uses]).
##
## It words only when [method word] is called; the panel does so only on a change.

const NOTHING: String = "nothing queued"
## Why no batch is in hand once nothing takes what the workshop makes.
const UNWANTED: String = "nothing takes %s now"
## The batches left until the workshop looks another way.
const MORE_LOOK: String = "%d more batches change how it looks"
const LAST_LOOK: String = "1 more batch changes how it looks"
## UI pixels between a row's name and what it says, between two parts of a row and between the two
## buttons.
const NAME_GAP: int = 8
const PART_GAP: int = 8
const RECIPE_GAP: int = 3
const BUTTON_GAP: int = 4
## Times its own size an 8-pixel icon is drawn.
const ICON_SCALE: float = 2.0

## The rows' names and what each says, from the top.
var names: Array[Label] = []
var contents: Array[HBoxContainer] = []
## The recipe's numbers, in order: each input of [member WorkshopDef.inputs]' amount, then how many
## a batch makes.
var recipe_labels: Array[Label] = []
## The icons of the inputs, then of what a batch makes.
var icons: Array[TextureRect] = []
var time_label: Label
## The name of the batch's row.
var doing_label: Label
var bar: UiBar
## The time left of the batch in hand, or why there is none.
var left_label: Label
var slots: QueueSlots
var held_label: Label
var queue_button: UiButton
## Queues as many batches as fit and can be paid for; shown for two or more.
var fill_button: UiButton
var store_icon: TextureRect
var store_label: Label
## The bar toward the next mark of use, and the tick in its place once every one is earned.
var mark_bar: UiBar
var all_marks: CheckMark
var made_label: Label

var _simulation: Simulation
var _def: WorkshopDef
## Where each input comes from ([method source_of]), found once: a tooltip up asks for what a batch
## needs every frame.
var _sources: Dictionary[StringName, String] = {}
## The words of [method _needs], and the input short and by how much that they were made for.
var _needs_words: String = ""
var _needs_input: StringName = &""
var _needs_short: int = 0
## The parts only a workshop not built shows: the hairline and the row saying what its product is
## for; none when nothing asks for it.
var _unbuilt: Array[Control] = []
## Takes the height of the rows a workshop not built does not show.
var _rest: Control


func _init(simulation: Simulation, def: WorkshopDef) -> void:
	_simulation = simulation
	_def = def
	for input: StringName in def.inputs:
		_sources[input] = source_of(input)
	name = "Rows"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override(&"separation", 0)
	_make_recipe(_row("Makes"))
	_make_batch(_row(WorkshopPanel.IDLE))
	doing_label = names[1]
	_make_queue(_row("Queue"))
	var store: HBoxContainer = _row("In store")
	store_icon = _icon(store, def.output)
	store_label = WorkshopPanel.add_label(store, "Store", UiColours.BONE)
	_make_marks(_row("Looks"))
	# One edge for what every row says: past the widest name any of them can have.
	var wide: float = UiText.width(def.working)
	for named: Label in names:
		wide = maxf(wide, UiText.width(named.text))
	for named: Label in names:
		named.custom_minimum_size.x = wide
	_make_uses(wide)
	_rest = WorkshopPanel.filler()
	_rest.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rest.size_flags_stretch_ratio = names.size() - (1 if _unbuilt.is_empty() else 2)
	_rest.visible = false
	add_child(_rest)


func fit_height(large: bool) -> void:
	bar.custom_minimum_size.y = WorkshopPanel.LARGE_BAR if large else WorkshopPanel.BAR_TALL
	slots.fit_height(large)


## Gives the icons, the slots and the marks their tooltips.
func add_tips(tips: UiTip) -> void:
	var i: int = 0
	for resource: StringName in _def.inputs:
		var from: Callable = ResourceIcon.where_from.bind(_simulation, resource)
		tips.attach(icons[i], from, ResourceIcon.title(resource))
		i += 1
	tips.attach(icons[i], made_by(_def), _output_title())
	tips.attach(store_icon, made_by(_def), _output_title())
	for slot: int in slots.boxes.size():
		tips.attach(slots.boxes[slot], _slot_tip.bind(slot))
	tips.attach(contents[-1], _mark_tip)


## Words the rows for a workshop at [param level] whose queue has room and resources for
## [param room] batches more; at level 0, not built, the recipe at the first level's time and
## what its product is for.
func word(level: int, room: int) -> void:
	_show_rows(level > 0)
	var i: int = 0
	for resource: StringName in _def.inputs:
		var has: int = _simulation.party.resource(resource)
		word_amount(recipe_labels[i], resource, has, _def.inputs[resource])
		i += 1
	WindowText.set_text(time_label, "every %s" % WorkshopPanel.batch_time(_def, maxi(level, 1)))
	if level <= 0:
		return
	var works: Works = _simulation.works
	var held: int = works.held(_def.id)
	var holds: int = _def.level_holds[level - 1]
	WindowText.set_text(
		doing_label, _def.working if held > 0 else WorkshopPanel.rest_word(_wanted())
	)
	WindowText.set_text(left_label, _left_text(held))
	WindowText.set_colour(left_label, UiColours.BONE if held > 0 else UiColours.SOFT)
	slots.show_queue(held, holds, _def.level_holds[-1])
	WindowText.set_text(held_label, "%d of %d" % [held, holds])
	var can: bool = works.can_queue(_def.id)
	queue_button.disabled = not can
	queue_button.offers = can
	fill_button.visible = room >= 2
	fill_button.offers = room >= 2
	if room >= 2 and fill_button.text != WorkshopPanel.FILL % room:
		fill_button.text = WorkshopPanel.FILL % room
		WindowText.fit_button(fill_button)
	var store: int = works.material(_def.output)
	WindowText.set_text(store_label, TradeWords.amount(_def.output, store))
	_word_marks(works.fired(_def.id))


## What the next batch needs while one is in hand and the queue has room, for the batch button's
## tooltip; "" while it needs nothing, and while none is in hand, as the batch's row then says it.
func next_needs() -> String:
	var held: int = _simulation.works.held(_def.id)
	var level: int = _simulation.works.level(_def.id)
	if held <= 0 or held >= _def.level_holds[level - 1]:
		return ""
	return _needs()


## Words [param amount], [param asked] of [param resource] in a recipe, as a price's part is worded
## ([PricePart]), in [code]soft[/code] while [param has] is under it.
static func word_amount(amount: Label, resource: StringName, has: int, asked: int) -> void:
	var stands: PricePart.State = PricePart.state_of(has, asked)
	var short: bool = stands == PricePart.State.LACKING
	WindowText.set_colour(amount, UiColours.SOFT if short else UiColours.BONE)
	WindowText.set_text(amount, PricePart.new(resource, stands, has, asked).words)


## What asks for what [param def] makes: [code]draughts and the Elder Tree[/code], the draughts
## when any is poured from it, then each great work raised with it by its name; "" for nothing.
static func uses(def: WorkshopDef) -> String:
	var asking: Array[String] = []
	for id: StringName in Content.draught_ids():
		if Content.draught(id).material == def.output:
			asking.append(UiFormat.lower_first(DraughtsPanel.TITLE))
			break
	for id: StringName in Content.great_work_ids():
		var work: GreatWorkDef = Content.great_work(id)
		if work.material == def.output:
			asking.append(UiFormat.lower_first(work.display_name))
	if asking.size() < 2:
		return "".join(asking)
	return "%s and %s" % [", ".join(asking.slice(0, -1)), asking[-1]]


## Where a batch's input [param input] comes from, inside a sentence: the workshop that makes it
## ([code]the kiln[/code]), or the area it is found in ([code]Mossy Hollow[/code]).
static func source_of(input: StringName) -> String:
	for id: StringName in Content.workshop_ids():
		var shop: WorkshopDef = Content.workshop(id)
		if shop.output == input:
			return "the %s" % shop.display_name.to_lower()
	return ResourceIcon.in_sentence(Content.area_of_resource(input))


## Where what [param def] makes comes from: [code]Tonics come from the apothecary.[/code]
static func made_by(def: WorkshopDef) -> String:
	var made: MaterialDef = Content.material(def.output)
	# A word with no plural of its own ("firebrick") takes "comes".
	var verb: String = "comes" if made.plural == made.display_name.to_lower() else "come"
	return "%s %s from the %s." % [UiFormat.capital(made.plural), verb, def.display_name.to_lower()]


# --- Parts ---------------------------------------------------------------------


## Shows every row of a workshop [param built], or the recipe's and what its product is for.
func _show_rows(built: bool) -> void:
	for i: int in range(1, _rest.get_index()):
		var part: Control = get_child(i) as Control
		part.visible = built != _unbuilt.has(part)
	_rest.visible = not built


## A row called [param row_name], a hairline over every one but the first; returns what holds what
## it says.
func _row(row_name: String) -> HBoxContainer:
	if not names.is_empty():
		WorkshopPanel.add_rule(self)
	var line: HBoxContainer = _named_line(row_name)
	names.append(line.get_child(0) as Label)
	var content := HBoxContainer.new()
	content.name = "Content"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override(&"separation", PART_GAP)
	line.add_child(content)
	contents.append(content)
	return content


## A line begun with [param row_name].
func _named_line(row_name: String) -> HBoxContainer:
	var line: HBoxContainer = WorkshopPanel.add_line(self, row_name.to_pascal_case())
	line.add_theme_constant_override(&"separation", NAME_GAP)
	var named: Label = WorkshopPanel.add_label(line, "Name", UiColours.FAINT)
	WindowText.set_text(named, row_name)
	return line


## The row saying what the product is for, its name [param wide] across: apart from [member names]
## and [member contents], which are a built workshop's.
func _make_uses(wide: float) -> void:
	var said: String = uses(_def)
	if said.is_empty():
		return
	_unbuilt.append(WorkshopPanel.add_rule(self))
	var line: HBoxContainer = _named_line("For")
	(line.get_child(0) as Label).custom_minimum_size.x = wide
	WindowText.set_text(WorkshopPanel.add_label(line, "Uses", UiColours.BONE), said)
	_unbuilt.append(line)


func _make_recipe(row: HBoxContainer) -> void:
	row.add_theme_constant_override(&"separation", RECIPE_GAP)
	for resource: StringName in _def.inputs:
		if not icons.is_empty():
			WindowText.set_text(WorkshopPanel.add_label(row, "Plus", UiColours.SOFT), "+")
		icons.append(_icon(row, resource))
		var amount: Label = WorkshopPanel.add_label(row, "Amount", UiColours.BONE)
		WindowText.set_text(amount, UiFormat.group_thousands(_def.inputs[resource]))
		recipe_labels.append(amount)
	WindowText.set_text(WorkshopPanel.add_label(row, "Arrow", UiColours.FAINT), ">")
	icons.append(_icon(row, _def.output))
	var made: Label = WorkshopPanel.add_label(row, "Makes", UiColours.BONE)
	WindowText.set_text(made, UiFormat.group_thousands(_def.amount))
	recipe_labels.append(made)
	time_label = WorkshopPanel.add_label(row, "Time", UiColours.SOFT)


func _make_batch(row: HBoxContainer) -> void:
	bar = UiBar.new(CampProgress.light_of(_def), &"", WorkshopPanel.BAR_TALL)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	left_label = WorkshopPanel.add_label(row, "Left", UiColours.BONE)


func _make_queue(row: HBoxContainer) -> void:
	slots = QueueSlots.new()
	slots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slots.tint = CampProgress.light_of(_def)
	slots.show_queue(0, 0, _def.level_holds[-1])
	row.add_child(slots)
	held_label = WorkshopPanel.add_label(row, "Held", UiColours.BONE)
	var buttons := HBoxContainer.new()
	buttons.name = "Buttons"
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buttons.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	buttons.add_theme_constant_override(&"separation", BUTTON_GAP)
	row.add_child(buttons)
	queue_button = WindowText.button("QueueButton", WorkshopPanel.QUEUE)
	queue_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buttons.add_child(queue_button)
	# A place of its own, always laid out: a button that comes and goes in the row would move the
	# first, and stand a frame over it and take its click.
	var aside := Control.new()
	aside.name = "Aside"
	aside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aside.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buttons.add_child(aside)
	fill_button = WindowText.button("FillButton", WorkshopPanel.FILL % _def.level_holds[-1])
	# As the engine measures a button's words, with the space after the last letter.
	aside.custom_minimum_size = fill_button.size + Vector2(UiText.SPACING, 0.0)
	aside.add_child(fill_button)


func _make_marks(row: HBoxContainer) -> void:
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	mark_bar = UiBar.new(UiColours.SOFT)
	mark_bar.thin = true
	mark_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mark_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mark_bar)
	all_marks = CheckMark.new()
	row.add_child(all_marks)
	made_label = WorkshopPanel.add_label(row, "Made", UiColours.SOFT)


## The icon of [param thing], a resource or a material, in [param row]: it hears the mouse, for
## its tooltip.
static func _icon(row: HBoxContainer, thing: StringName) -> TextureRect:
	var made := TextureRect.new()
	made.name = "Icon"
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	made.texture = TradeWords.icon(thing)
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_SCALE
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if made.texture != null:
		made.custom_minimum_size = made.texture.get_size() * ICON_SCALE
	row.add_child(made)
	return made


# --- Words ---------------------------------------------------------------------


## True while something still takes what the workshop makes.
func _wanted() -> bool:
	return MaterialRules.has_use(_simulation.works, _def.output)


## The time left of the batch in hand while [param held] are held; with none, that nothing takes
## what it makes, what a batch needs, or that nothing is queued.
func _left_text(held: int) -> String:
	if held > 0:
		return WorkshopPanel.countdown(_simulation.works.ticks_left(_def.id))
	if not _wanted():
		return UNWANTED % Content.material(_def.output).plural
	var needs: String = _needs()
	return needs if not needs.is_empty() else NOTHING


## The first input the party is short of for a batch and where it comes from:
## [code]needs 40 more clay, from the Claypits[/code]; "" for none. Worded again only when that
## input or the amount short changes.
func _needs() -> String:
	for resource: StringName in _def.inputs:
		var short: int = _def.inputs[resource] - _simulation.party.resource(resource)
		if short > 0:
			if resource != _needs_input or short != _needs_short:
				_needs_input = resource
				_needs_short = short
				var amount: String = UiFormat.group_thousands(short)
				var named: String = TradeWords.named(resource, short)
				_needs_words = "needs %s more %s, from %s" % [amount, named, _sources[resource]]
			return _needs_words
	return ""


func _word_marks(fired: int) -> void:
	var next: int = CampProgress.next_mark(_def, fired)
	mark_bar.visible = next >= 0
	made_label.visible = next >= 0
	all_marks.visible = next < 0
	if next < 0:
		return
	mark_bar.fraction = CampProgress.mark(_def, fired)
	var left: int = next - fired
	WindowText.set_text(made_label, LAST_LOOK if left == 1 else MORE_LOOK % left)


func _output_title() -> String:
	return UiFormat.capital(Content.material(_def.output).plural)


## A locked slot names the level that opens it; any other tells the queue.
func _slot_tip(slot: int) -> String:
	var level: int = maxi(_simulation.works.level(_def.id), 1)
	var holds: int = _def.level_holds[level - 1]
	if slot >= holds:
		for i: int in range(level, _def.levels()):
			if _def.level_holds[i] > slot:
				return "Opens at level %d, %s." % [i + 1, _def.level_names[i]]
	var said: String = "%d of %d batches held." % [_simulation.works.held(_def.id), holds]
	var most: int = _def.level_holds[-1]
	return said if holds >= most else "%s Later levels hold %d." % [said, most]


func _mark_tip() -> String:
	var fired: int = _simulation.works.fired(_def.id)
	var next: int = CampProgress.next_mark(_def, fired)
	if next < 0:
		return "It has every look it can earn."
	var left: int = next - fired
	var batches: String = "1 more batch" if left == 1 else "%d more batches" % left
	return "%s until it looks different in the Camp." % batches

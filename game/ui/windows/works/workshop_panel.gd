class_name WorkshopPanel
extends VBoxContainer
## One workshop of [Works] on the Camp's Works tab ([WorksTab]), worded from its [WorkshopDef].
## Before its area ([member WorkshopDef.opened_by]) is open it shows the workshop's name in
## [code]faint[/code] and the area that opens it. After, in two columns of [constant COLUMN_WIDE]
## as the upgrade rows lie: at the left, from the top, a heading with the level built at its
## right; the recipe ([code]40 clay + 150 embers > 10 firebrick[/code], each resource's icon
## before its amount, an amount the party is short of in [code]soft[/code] with what it holds
## after it) and the real time a batch takes now; the state (not built, [code]Idle[/code] in
## [code]gold[/code] if ready, or the batch countdown), and under it a bar for the batch in hand;
## the [constant QUEUE] button, a second that fills the queue ([member fill_button]) and the
## queue as slots ([QueueSlots]), with why the first is off between them; and the store and the
## batches made at its foot, a thin bar to the next mark of use between them. At the right, one
## row a level, a tick for each built and the next one's price.
##
## Its buttons ask [method Works.queue] and [method Works.build], once a tick however often they
## are pressed, and only while they offer and it shows. It words only when [method refresh] is
## called and only what changed: the countdown once a real minute. A batch made heard fresh while
## it shows flashes the store's line [code]white[/code]; a level built heard fresh rolls the
## level's name to the new one. A stale event, or one heard while it is hidden, moves nothing, and
## a flash or roll still running as it hides stops at once.

const QUEUE: String = "Queue a batch"
## The button that queues [code]%d[/code] at once.
const FILL: String = "Queue %d"
const FILL_TIP: String = "Fills the queue as far as its room and what the party holds allow."
## The tallness of a panel's bar, in UI pixels.
const BAR_TALL: int = 6
const LARGE_BAR: int = 12
## UI pixels between a heading's words and the bar between them.
const BAR_GAP: int = 12
## Why the button is off when no cause the panel knows applies.
const CANNOT: String = "Cannot queue a batch now"
## UI pixels between the panel's parts, and the least height of a level's row.
const GAP: int = 6
## UI pixels across each of the two columns, and between them: as the upgrade rows lie.
const COLUMN_WIDE: int = ShopRow.WIDTH
const COLUMN_GAP: int = 12
const LEVEL_TALL: int = 28
## UI pixels across a level's name, and its price button.
const NAME_WIDE: int = 78
const PRICE_WIDE: int = 106
## Seconds the store's line flashes, and the level's name rolls; how far it rolls, in UI pixels.
const FLASH_SECONDS: float = UiBar.GLINT_SECONDS
const ROLL_SECONDS: float = ShopRow.STEP_SECONDS
const ROLL: float = ShopRow.ROLL

## The workshop shown.
var id: StringName
var heading: Label
var level_label: Label
## The recipe's words, in order: for each input of [member WorkshopDef.inputs] its amount, then
## what the party holds of it (shown only while it is short); then what a batch makes.
var recipe_labels: Array[Label] = []
var time_label: Label
var state_label: Label
var queue_button: UiButton
## Queues as many batches as fit and can be paid for; shown for two or more.
var fill_button: UiButton
var slots: QueueSlots
## The batch in hand, and the batches made toward the next mark of use.
var bar: UiBar
var mark_bar: UiBar
var reason_label: Label
## One row a level, its parts named [code]Name[/code], [code]Gives[/code] and [code]Check[/code].
var level_rows: Array[Control] = []
## The next level's price button where it stands; null at every other level.
var level_buttons: Array[PriceButton] = []
var store_label: Label
var made_label: Label
## What it will do, while its area is closed.
var coming: ComingCard

var _simulation: Simulation
var _world: World
var _def: WorkshopDef
## The workshop's place in [method Content.workshop_ids]: the [code]source_id[/code] of its events.
var _place: int = -1
## The left column (heading, recipe, state, button, foot) and the right (the levels).
var _left: VBoxContainer
var _right: VBoxContainer
## The parts shown only once the workshop can be built.
var _opened: Array[Control] = []
## Each level's price button and tick, made once.
var _all_marks: CheckMark
var _pictures: Array[WorkPicture] = []
var _prices: Array[PriceButton] = []
var _ticks: Array[CheckMark] = []
var _shown: ShownValues = ShownValues.new()
## The tick a batch or a level was last asked on: a second press that tick asks nothing.
var _queued_on: int = -1
var _built_on: int = -1
## Seconds of the store's flash and the name's roll left, and the name it rolls from.
var _flash: float = 0.0
var _roll: float = 0.0
var _roll_from: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)


## Call once: the panel shows [param simulation]'s workshop [param workshop_id]; an event is
## fresh by [param world]'s clock (null: every one is).
func setup(simulation: Simulation, world: World, workshop_id: StringName) -> void:
	_simulation = simulation
	_world = world
	id = workshop_id
	name = "%sPanel" % String(workshop_id).to_pascal_case()
	_def = Content.workshop(workshop_id)
	_place = Content.workshop_ids().find(workshop_id)
	_make_columns()
	var top: HBoxContainer = _line("Heading")
	heading = WindowText.label("Name", _def.display_name, UiColours.BONE, true)
	top.add_child(heading)
	top.add_child(_filler())
	level_label = _label(top, "Level", UiColours.SOFT)
	level_label.draw.connect(_draw_roll)
	_make_recipe()
	_make_coming()
	var state: HBoxContainer = _line("State")
	state_label = _label(state, "State", UiColours.SOFT)
	var light: StringName = CampProgress.light_of(_def)
	bar = UiBar.new(light, &"", BAR_TALL)
	_left.add_child(bar)
	_make_queue()
	_make_levels()
	_opened.append(_rule(_left))
	var foot: HBoxContainer = _line("Foot")
	store_label = _label(foot, "Store", UiColours.BONE)
	mark_bar = heading_bar(foot)
	mark_bar.thin = true
	mark_bar.fill = UiColours.SOFT
	_all_marks = CheckMark.new()
	foot.add_child(_all_marks)
	mark_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	made_label = _label(foot, "Made", UiColours.SOFT)
	slots.tint = light
	refresh()


func fit_height(large: bool) -> void:
	bar.custom_minimum_size.y = LARGE_BAR if large else BAR_TALL
	_left.add_theme_constant_override(&"separation", 12 if large else GAP)
	slots.fit_height(large)
	for picture: WorkPicture in _pictures:
		picture.visible = large


## Gives the batch button and each level's price their tooltips.
func add_tips(tips: UiTip) -> void:
	tips.attach(queue_button, _queue_tip)
	tips.attach(fill_button, FILL_TIP)
	tips.attach(slots, _slots_tip)
	tips.attach(mark_bar, _mark_tip)
	for i: int in _prices.size():
		tips.attach(_prices[i], _price_tip.bind(i))


## Brings the panel up to date with the simulation, wording only what changed. Returns whether
## it worded anything.
func refresh() -> bool:
	if _simulation == null:
		return false
	if bar.visible:
		var share: float = maxf(CampProgress.batch(_simulation.works, id), 0.0)
		bar.fraction = CampProgress.in_pixels(share, bar.size.x)
	return _word()


## How many batches could be queued now: the room left in the queue, held to what the party can
## pay for.
func can_fill() -> int:
	var level: int = _simulation.works.level(id)
	if level <= 0:
		return 0
	var count: int = _def.level_holds[level - 1] - _simulation.works.held(id)
	for resource: StringName in _def.inputs:
		count = mini(count, _simulation.party.resource(resource) / _def.inputs[resource])
	return maxi(count, 0)


## Runs the store's flash and the name's roll on by [param delta] seconds; hidden, both stop.
func advance(delta: float) -> void:
	if _flash <= 0.0 and _roll <= 0.0:
		return
	var seen: bool = is_visible_in_tree()
	_flash = maxf(_flash - delta, 0.0) if seen else 0.0
	_roll = maxf(_roll - delta, 0.0) if seen else 0.0
	WindowText.set_colour(store_label, UiColours.WHITE if _flash > 0.0 else UiColours.BONE)
	_roll_on()


## True while the store's line flashes.
func flashing() -> bool:
	return _flash > 0.0


## True while the level's name rolls to a new one.
func rolling() -> bool:
	return _roll > 0.0


## The level's name a roll running rolls from; "" while none rolls.
func rolled_from() -> String:
	return _roll_from if _roll > 0.0 else ""


# --- Words ---------------------------------------------------------------------


## What [param def] does: [code]Fires clay and embers into firebrick.[/code]
static func does_text(def: WorkshopDef) -> String:
	var parts: Array[String] = []
	for resource: StringName in def.inputs:
		parts.append(ResourceIcon.named(resource, def.inputs[resource]))
	return "%s %s into %s." % [def.works, " and ".join(parts), Content.material(def.output).plural]


## The line before [param def]'s area is open: [code]Opens with Ember Deep[/code].
static func opens_text(def: WorkshopDef) -> String:
	return "Opens with %s" % ResourceIcon.in_sentence(def.opened_by)


## What level [param level] (1 or more) of [param def] gives over the one before:
## [code]Holds 2 batches[/code], [code]A batch takes 1:30[/code]; the first
## [code]Fires one batch at a time[/code], in the workshop's own word.
static func gives_text(def: WorkshopDef, level: int) -> String:
	if level <= 1:
		return "%s one batch at a time" % def.works
	var holds: int = def.level_holds[level - 1]
	if holds != def.level_holds[level - 2]:
		return "Holds %d batches" % holds
	return "A batch takes %s" % batch_time(def, level)


## The real time a batch takes at [param level] (1 or more): [code]2:00[/code].
static func batch_time(def: WorkshopDef, level: int) -> String:
	return UiFormat.hours_minutes(GamePace.real_of_ticks(def.batch_ticks(level)))


## [param def]'s state while [param held] batches are held, the one in hand [param left] ticks
## from done: [code]Idle[/code], [code]Firing a batch, done in 0:48, 1 more waiting[/code].
static func state_text(def: WorkshopDef, held: int, left: int) -> String:
	if held <= 0:
		return "Idle"
	var doing: String = (
		"%s a batch, done in %s"
		% [def.working, UiFormat.hours_minutes(GamePace.real_of_ticks(left))]
	)
	return doing if held == 1 else "%s, %d more waiting" % [doing, held - 1]


## The batches [param def] has made, [param count]: [code]Batches brewed: 12[/code].
static func made_text(def: WorkshopDef, count: int) -> String:
	return "Batches %s: %s" % [def.worked, UiFormat.group_thousands(count)]


# --- Parts ---------------------------------------------------------------------


func _make_recipe() -> void:
	var recipe: HBoxContainer = _line("Recipe")
	recipe.add_theme_constant_override(&"separation", 4)
	var first: bool = true
	for resource: StringName in _def.inputs:
		if not first:
			WindowText.set_text(_label(recipe, "Plus", UiColours.SOFT), "+")
		first = false
		var icon: TextureRect = ResourceIcon.rect(resource)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		recipe.add_child(icon)
		var amount: int = _def.inputs[resource]
		var said: Label = _label(recipe, "Amount", UiColours.BONE)
		WindowText.set_text(said, "%d %s" % [amount, ResourceIcon.named(resource, amount)])
		recipe_labels.append(said)
		recipe_labels.append(_label(recipe, "Have", UiColours.FAINT))
	WindowText.set_text(_label(recipe, "Arrow", UiColours.FAINT), ">")
	var made: Label = _label(recipe, "Makes", UiColours.BONE)
	WindowText.set_text(made, "%d %s" % [_def.amount, Content.material(_def.output).plural])
	recipe_labels.append(made)
	recipe.add_child(_filler())
	time_label = _label(recipe, "Time", UiColours.SOFT)


func _make_queue() -> void:
	var box := VBoxContainer.new()
	box.name = "Queue"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 2)
	_left.add_child(box)
	_opened.append(box)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(line)
	queue_button = WindowText.button("QueueButton", QUEUE)
	queue_button.pressed.connect(_ask_queue)
	line.add_child(queue_button)
	# A place of their own, always laid out: a button new to the row would stand a frame over the
	# first, and take a click meant for it. The two never show together.
	var aside: Control = _filler()
	aside.name = "Aside"
	line.add_child(aside)
	fill_button = WindowText.button("FillButton", FILL % 4)
	fill_button.pressed.connect(_ask_fill)
	aside.add_child(fill_button)
	reason_label = _label(aside, "Reason", UiColours.SOFT)
	reason_label.position.y = floorf((UiTheme.BUTTON_HEIGHT - UiText.LINE_HEIGHT) / 2.0)
	slots = QueueSlots.new()
	slots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(slots)


func _make_levels() -> void:
	var levels := VBoxContainer.new()
	levels.name = "Levels"
	levels.size_flags_vertical = Control.SIZE_EXPAND_FILL
	levels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	levels.add_theme_constant_override(&"separation", 0)
	_right.add_child(levels)
	_opened.append(_right)
	for i: int in _def.levels():
		if i > 0:
			_rule(levels)
		var row := HBoxContainer.new()
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.name = "Level%d" % (i + 1)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.custom_minimum_size.y = LEVEL_TALL
		levels.add_child(row)
		var look: CampWorkshop.Row = CampWorkshop.row_of(id)
		if look != null:
			var sheet: PixelSheet = PixelSheet.load_sheet(String(look.sheet))
			var texture: Texture2D = sheet.part(StringName("%s_%d" % [look.looks, i + 1]))
			var picture := WorkPicture.new(texture, 1, look.light)
			picture.over = [sheet.part(look.lit)]
			row.add_child(picture)
			_pictures.append(picture)
		var named: Label = _label(row, "Name", UiColours.BONE)
		WindowText.set_text(named, _def.level_names[i])
		named.custom_minimum_size.x = NAME_WIDE
		named.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var gives: Label = _label(row, "Gives", UiColours.SOFT)
		WindowText.set_text(gives, gives_text(_def, i + 1))
		gives.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gives.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		# A button sizes itself to its words as it enters the tree: the price's room is a holder's.
		var right := Control.new()
		right.name = "Right"
		right.mouse_filter = Control.MOUSE_FILTER_IGNORE
		right.custom_minimum_size = Vector2(PRICE_WIDE, UiTheme.BUTTON_HEIGHT)
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(right)
		var tick := CheckMark.new()
		tick.position = Vector2(
			PRICE_WIDE - CheckMark.SIZE.x, floorf((UiTheme.BUTTON_HEIGHT - CheckMark.SIZE.y) / 2.0)
		)
		right.add_child(tick)
		_ticks.append(tick)
		var price := PriceButton.new()
		price.name = "Price"
		price.add_theme_font_override(&"font", UiText.font())
		price.text = UiFormat.group_thousands(_def.level_gold[i])
		price.pressed.connect(_ask_build.bind(i))
		right.add_child(price)
		price.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_prices.append(price)
		level_rows.append(row)
		level_buttons.append(null)


## The card of what it will do, between its name and what opens it.
func _make_coming() -> void:
	var look: CampWorkshop.Row = CampWorkshop.row_of(id)
	var parts: Array[StringName] = [StringName("%s_1" % look.looks)]
	coming = ComingCard.new(ComingCard.looks_of(look.sheet, parts), "", does_text(_def))
	_left.add_child(coming)


## The two columns, side by side, each [constant COLUMN_WIDE] across.
func _make_columns() -> void:
	var columns := HBoxContainer.new()
	columns.name = "Columns"
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns.add_theme_constant_override(&"separation", COLUMN_GAP)
	add_child(columns)
	for side: String in ["Left", "Right"]:
		var column := VBoxContainer.new()
		column.name = side
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.custom_minimum_size.x = COLUMN_WIDE
		column.add_theme_constant_override(&"separation", GAP)
		columns.add_child(column)
	_left = columns.get_child(0)
	_right = columns.get_child(1)


## A line of the left column, added to it.
func _line(line_name: String) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.name = line_name
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(line)
	if line_name != "Heading" and line_name != "State":
		_opened.append(line)
	return line


## An empty label in [param colour] added to [param holder].
func _label(holder: Control, label_name: String, colour: StringName) -> Label:
	var made: Label = WindowText.label(label_name, "", colour)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(made)
	return made


## A bar taking the room between the words of [param line], a panel's heading.
static func heading_bar(line: HBoxContainer) -> UiBar:
	line.add_theme_constant_override(&"separation", BAR_GAP)
	var made := UiBar.new(UiColours.BONE, &"", BAR_TALL)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(made)
	return made


## What takes the room between a line's left and its right.
func _filler() -> Control:
	var made := Control.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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


## Words the panel, when what it shows changed; returns whether it did.
func _word() -> bool:
	var works: Works = _simulation.works
	var open: bool = _simulation.expedition.travel.is_open(_def.opened_by)
	var level: int = works.level(id)
	var held: int = works.held(id)
	_shown.begin()
	_shown.see(open)
	_shown.see(level)
	_shown.see(held)
	# The countdown says whole real minutes: it is seen at that grain.
	_shown.see(floori(GamePace.real_of_ticks(works.ticks_left(id)) / 60.0) if held > 0 else -1)
	for resource: StringName in _def.inputs:
		var has: int = _simulation.party.resource(resource)
		_shown.see(has if has < _def.inputs[resource] else -1)
	_shown.see(works.can_queue(id))
	_shown.see(can_fill())
	_shown.see(works.can_build(id))
	_shown.see(_saved(level))
	_shown.see(works.material(_def.output))
	_shown.see(works.fired(id))
	if not _shown.changed():
		return false
	WindowText.set_colour(heading, UiColours.BONE if open else UiColours.FAINT)
	for part: Control in _opened:
		part.visible = open
	coming.visible = not open
	# Open, the column's lines share its height; closed, they stand together at its top.
	for part: Control in [heading.get_parent(), state_label.get_parent()]:
		part.size_flags_vertical = Control.SIZE_EXPAND_FILL if open else Control.SIZE_FILL
	level_label.visible = open and level > 0
	bar.visible = open and level > 0
	mark_bar.visible = open and level > 0
	slots.visible = level > 0
	if not open:
		WindowText.set_text(state_label, opens_text(_def))
		WindowText.set_colour(state_label, UiColours.SOFT)
		return true
	if level > 0:
		WindowText.set_text(level_label, "level %d of %d" % [level, _def.levels()])
	_word_recipe(level)
	_word_state(level, held)
	_word_levels(level)
	var store: int = works.material(_def.output)
	var plural: String = Content.material(_def.output).plural
	WindowText.set_text(store_label, "In store: %s %s" % [UiFormat.group_thousands(store), plural])
	WindowText.set_text(made_label, made_text(_def, works.fired(id)))
	var marked: float = CampProgress.mark(_def, works.fired(id))
	mark_bar.fraction = marked if marked >= 0.0 else 1.0
	_all_marks.visible = level > 0 and marked < 0.0
	if level > 0:
		slots.show_queue(held, _def.level_holds[level - 1], _def.level_holds[-1])
	return true


func _word_recipe(level: int) -> void:
	var i: int = 0
	for resource: StringName in _def.inputs:
		var has: int = _simulation.party.resource(resource)
		var short: bool = has < _def.inputs[resource]
		WindowText.set_colour(recipe_labels[i], UiColours.SOFT if short else UiColours.BONE)
		var have: Label = recipe_labels[i + 1]
		have.visible = short
		if short:
			WindowText.set_text(have, "(have %s)" % UiFormat.group_thousands(has))
		i += 2
	WindowText.set_text(time_label, batch_time(_def, maxi(level, 1)))


func _word_state(level: int, held: int) -> void:
	var works: Works = _simulation.works
	var can: bool = works.can_queue(id)
	if level <= 0:
		WindowText.set_text(state_label, "Not built")
		WindowText.set_colour(state_label, UiColours.SOFT)
	else:
		# The slots beside the button show the rest of the queue.
		var doing: String = state_text(_def, mini(held, 1), works.ticks_left(id))
		WindowText.set_text(state_label, doing)
		WindowText.set_colour(state_label, UiColours.GOLD if held <= 0 and can else UiColours.BONE)
	queue_button.disabled = not can
	queue_button.offers = can
	var room: int = can_fill()
	fill_button.visible = room >= 2
	fill_button.offers = room >= 2
	if room >= 2 and fill_button.text != FILL % room:
		fill_button.text = FILL % room
		WindowText.fit_button(fill_button)
	reason_label.visible = not can
	if not can:
		WindowText.set_text(reason_label, _reason(level, held))


## Why a batch cannot be queued: not built, full, the first input the party is short of, or
## [constant CANNOT].
func _reason(level: int, held: int) -> String:
	var called: String = _def.display_name.to_lower()
	if level <= 0:
		return "Build the %s first" % called
	if held >= _def.level_holds[level - 1]:
		return "The %s is full" % called
	for resource: StringName in _def.inputs:
		var short: int = _def.inputs[resource] - _simulation.party.resource(resource)
		if short > 0:
			return (
				"Needs %s more %s"
				% [UiFormat.group_thousands(short), ResourceIcon.named(resource, short)]
			)
	return CANNOT


func _word_levels(level: int) -> void:
	var can: bool = _simulation.works.can_build(id)
	for i: int in _prices.size():
		_ticks[i].visible = i < level
		var next: bool = i == level
		_prices[i].visible = next
		_prices[i].disabled = not (next and can)
		_prices[i].offers = next and can
		_prices[i].show_saved(_saved(level) if next else -1)
		level_buttons[i] = _prices[i] if next else null


## How much of level [param level] + 1's price is held, in pixels of its button's bar; -1 once it
## is, or while there is no next level.
func _saved(level: int) -> int:
	if level >= _def.levels() or _simulation.party.gold >= _def.level_gold[level]:
		return -1
	return PriceButton.saved_pixels(_simulation.party.gold, _def.level_gold[level], PRICE_WIDE)


# --- Asking --------------------------------------------------------------------


func _ask_queue() -> void:
	var tick: int = _simulation.tick
	if _queued_on == tick or not is_visible_in_tree() or not _simulation.works.can_queue(id):
		return
	_queued_on = tick
	_simulation.works.queue(id)


func _ask_fill() -> void:
	var tick: int = _simulation.tick
	if _queued_on == tick or not is_visible_in_tree():
		return
	_queued_on = tick
	for i: int in can_fill():
		_simulation.works.queue(id)


func _ask_build(index: int) -> void:
	var works: Works = _simulation.works
	var tick: int = _simulation.tick
	if _built_on == tick or not is_visible_in_tree():
		return
	if index != works.level(id) or not works.can_build(id):
		return
	_built_on = tick
	works.build(id)


func _queue_tip() -> String:
	var parts := PackedStringArray()
	for resource: StringName in _def.inputs:
		var amount: int = _def.inputs[resource]
		parts.append("%d %s" % [amount, ResourceIcon.named(resource, amount)])
	var plural: String = Content.material(_def.output).plural
	# The batches do what the workshop does: "Fires" said of many is "fire".
	var verb: String = _def.works.to_lower().trim_suffix("s")
	return (
		"Pay %s for a batch of %d %s. Batches wait their turn and %s one at a time."
		% [" and ".join(parts), _def.amount, plural, verb]
	)


func _slots_tip() -> String:
	var level: int = _simulation.works.level(id)
	var holds: int = _def.level_holds[maxi(level, 1) - 1]
	var said: String = "%d of %d batches held." % [_simulation.works.held(id), holds]
	var most: int = _def.level_holds[-1]
	return said if holds >= most else "%s Later levels hold %d." % [said, most]


func _mark_tip() -> String:
	var fired: int = _simulation.works.fired(id)
	var next: int = CampProgress.next_mark(_def, fired)
	if next < 0:
		return "Every mark of use is earned: they show on the workshop in the scene."
	return "%d more batches until its next mark of use shows in the scene." % (next - fired)


func _price_tip(index: int) -> String:
	return (
		"Build the %s for %s gold: %s."
		% [
			_def.level_names[index],
			UiFormat.group_thousands(_def.level_gold[index]),
			UiFormat.lower_first(gives_text(_def, index + 1))
		]
	)


# --- Heard ---------------------------------------------------------------------


## Hears a [constant SimEvent.Kind.BATCH_FIRED] or [constant SimEvent.Kind.WORKSHOP_BUILT]: this
## workshop's, fresh and seen, flashes or rolls.
func hear(event: SimEvent) -> void:
	if event.source_id != _place or not is_visible_in_tree():
		return
	if _world != null and not _world.may_animate(event):
		return
	if event.kind == SimEvent.Kind.BATCH_FIRED:
		_flash = FLASH_SECONDS
		WindowText.set_colour(store_label, UiColours.WHITE)
	elif event.kind == SimEvent.Kind.WORKSHOP_BUILT:
		_roll_from = level_label.text if level_label.visible else ""
		_roll = ROLL_SECONDS
		_roll_on()


## Draws the level's name again for the roll's next frame: while it rolls, its own words give way
## to the two names rolling ([method _draw_roll]).
func _roll_on() -> void:
	level_label.visible_characters = 0 if _roll > 0.0 else -1
	level_label.queue_redraw()


## The name rolled from rises and fades as the new one rises into its place.
func _draw_roll() -> void:
	if _roll <= 0.0:
		return
	var share: float = 1.0 - _roll / ROLL_SECONDS
	var ink: Color = UiColours.colour(UiColours.SOFT)
	var font: FontFile = UiText.font()
	var right: float = level_label.size.x
	var from := Vector2(right - UiText.width(_roll_from), UiText.ASCENT - share * ROLL)
	level_label.draw_string(
		font, from, _roll_from, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, Color(ink, 1.0 - share)
	)
	var to_words: String = level_label.text
	var to := Vector2(right - UiText.width(to_words), UiText.ASCENT + (1.0 - share) * ROLL)
	level_label.draw_string(
		font, to, to_words, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, Color(ink, share)
	)

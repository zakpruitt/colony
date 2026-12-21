class_name WorksTab
extends VBoxContainer
## The Camp window's Works tab: the kiln, the first workshop of [Works]. Before the kiln's area
## ([member WorkshopDef.opened_by]) is open it shows the kiln's name in [code]faint[/code] and
## the area that opens it. After, in two columns of [constant COLUMN_WIDE] as the upgrade rows
## lie: at the left, from the top, a heading with the level built at its right; the recipe
## ([code]400 clay + 150 embers > 10 firebrick[/code], each resource's icon before its amount,
## an amount the party is short of in [code]soft[/code] with what it holds after it) and
## the real time a batch takes now; the state (not built, [code]Idle[/code] in [code]gold[/code],
## or the batch firing's countdown) with the batches held against what the level holds; the
## [constant QUEUE] button, and under it why it is off; and the store and the batches fired at
## its foot. At the right, one row a level, a tick for each built and the next one's price.
##
## Once the kiln is built, under both columns and as wide as them, the Beacon ([GreatWorkDef]):
## its heading with the stages built at its right, one row a stage (its name, its line in
## [code]soft[/code], a tick once built, the next one's button worded with its price, the price
## of those after in [code]faint[/code]), and under them how far the store is from the next
## stage in the kiln's batches ([method beacon_text]).
##
## Its buttons ask [method Works.queue], [method Works.build] and [method Works.raise], once a
## tick however often they are pressed, and only while they offer. It words only while it shows
## ([method refresh], called every frame then), and only what changed: the countdown once a real
## minute. A batch fired heard fresh while it shows flashes the store's line [code]white[/code];
## a level built heard fresh rolls the level's name to the new one. A stale event, or one heard
## while it is hidden, moves nothing, and a flash or roll still running as it hides stops at once.

const QUEUE: String = "Queue a batch"
## Why the button is off when no cause the tab knows applies.
const CANNOT: String = "Cannot queue a batch now"
## The one workshop the tab shows.
const KILN: StringName = &"kiln"
## The great work under the kiln, paid for in what the kiln makes.
const BEACON: StringName = &"beacon"
## UI pixels between the tab's parts, and the least height of a level's row.
const GAP: int = 6
## UI pixels across each of the two columns, and between them: as the upgrade rows lie.
const COLUMN_WIDE: int = ShopRow.WIDTH
const COLUMN_GAP: int = 12
const LEVEL_TALL: int = 28
## The Beacon's rows, tighter than the levels' so the large room shows all of the tab, and the
## UI pixels between its parts.
const STAGE_TALL: int = UiTheme.BUTTON_HEIGHT
const BEACON_GAP: int = 4
## UI pixels across a level's name, and its price button.
const NAME_WIDE: int = 110
const PRICE_WIDE: int = 106
## Seconds the store's line flashes, and the level's name rolls; how far it rolls, in UI pixels.
const FLASH_SECONDS: float = UiBar.GLINT_SECONDS
const ROLL_SECONDS: float = ShopRow.STEP_SECONDS
const ROLL: float = ShopRow.ROLL

var heading: Label
var level_label: Label
## The recipe's words, in order: for each input of [member WorkshopDef.inputs] its amount, then
## what the party holds of it (shown only while it is short); then what a batch makes.
var recipe_labels: Array[Label] = []
var time_label: Label
var state_label: Label
var held_label: Label
var queue_button: UiButton
var reason_label: Label
## One row a level, its parts named [code]Name[/code], [code]Gives[/code] and [code]Check[/code].
var level_rows: Array[Control] = []
## The next level's price button where it stands; null at every other level.
var level_buttons: Array[PriceButton] = []
var store_label: Label
var fired_label: Label
## The Beacon's heading and the stages built at its right; one row a stage, its parts named
## [code]Name[/code], [code]Line[/code], [code]Check[/code], [code]Raise[/code] and
## [code]Later[/code]; the next stage's button where it stands (null at every other); and the
## line under the rows saying how far the store is from the next stage.
var beacon_heading: Label
var beacon_stage_label: Label
var stage_rows: Array[Control] = []
var stage_buttons: Array[UiButton] = []
var beacon_line: Label
## How many times the tab worded itself: a frame where nothing it shows changed adds none.
var worded: int = 0

var _simulation: Simulation
var _world: World
var _def: WorkshopDef
## The kiln's place in [method Content.workshop_ids]: the [code]source_id[/code] of its events.
var _place: int = -1
## The left column (heading, recipe, state, button, foot) and the right (the levels).
var _left: VBoxContainer
var _right: VBoxContainer
## The parts shown only once the kiln can be built.
var _opened: Array[Control] = []
## Each level's price button and tick, made once.
var _prices: Array[PriceButton] = []
var _ticks: Array[CheckMark] = []
var _shown: ShownValues = ShownValues.new()
## The tick a batch or a level was last asked on: a second press that tick asks nothing.
var _queued_on: int = -1
var _built_on: int = -1
## The Beacon, and everything of it on the tab: shown only once the kiln is built.
var _great: GreatWorkDef
var _beacon_box: VBoxContainer
## Each stage's button, tick and faint price, made once.
var _raises: Array[UiButton] = []
var _stage_ticks: Array[CheckMark] = []
var _laters: Array[Label] = []
var _raised_on: int = -1
## Seconds of the store's flash and the name's roll left, and the name it rolls from.
var _flash: float = 0.0
var _roll: float = 0.0
var _roll_from: String = ""


func _init() -> void:
	name = "WorksTab"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)


## Call once: the tab shows [param simulation]'s kiln across [param width] UI pixels; an event is
## fresh by [param world]'s clock (null: every one is).
func setup(simulation: Simulation, world: World, width: float) -> void:
	_simulation = simulation
	_world = world
	_def = Content.workshop(KILN)
	_place = Content.workshop_ids().find(KILN)
	fit_width(width)
	_make_columns()
	var top: HBoxContainer = _line("Heading")
	heading = WindowText.label("Name", _def.display_name, UiColours.BONE, true)
	top.add_child(heading)
	top.add_child(_filler())
	level_label = _label(top, "Level", UiColours.SOFT)
	level_label.draw.connect(_draw_roll)
	_make_recipe()
	var state: HBoxContainer = _line("State")
	state_label = _label(state, "State", UiColours.SOFT)
	state.add_child(_filler())
	held_label = _label(state, "Held", UiColours.SOFT)
	_make_queue()
	_make_levels()
	_opened.append(_rule(_left))
	var foot: HBoxContainer = _line("Foot")
	store_label = _label(foot, "Store", UiColours.BONE)
	foot.add_child(_filler())
	fired_label = _label(foot, "Fired", UiColours.SOFT)
	_make_beacon()
	_word()


## Gives the batch button and each level's price their tooltips.
func add_tips(tips: UiTip) -> void:
	tips.attach(queue_button, _queue_tip)
	for i: int in _prices.size():
		tips.attach(_prices[i], _price_tip.bind(i))


## Brings the tab up to date with the simulation. Called every frame it shows; it words only
## what changed.
func refresh() -> void:
	if _simulation != null:
		_word()


## Lays the tab out across [param width] UI pixels.
func fit_width(width: float) -> void:
	if custom_minimum_size.x != width:
		custom_minimum_size.x = width


## Runs the store's flash and the name's roll on by [param delta] seconds; hidden, both stop.
## Called every frame by the Camp, open or not.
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


## What waits at the camp's works, as the Camp button counts it and the away report tells it:
## [param idle] is set to each built workshop standing idle that could take a batch, and
## [param payable] to each great work whose next stage could be paid, both in content order.
static func waiting(works: Works, idle: Array[StringName], payable: Array[StringName]) -> void:
	idle.clear()
	for id: StringName in Content.workshop_ids():
		if works.idle(id) and works.can_queue(id):
			idle.append(id)
	payable.clear()
	for id: StringName in Content.great_work_ids():
		if works.can_raise(id):
			payable.append(id)


# --- Words ---------------------------------------------------------------------


## The line before the kiln's area is open: [code]Opens with Ember Deep[/code].
static func opens_text(def: WorkshopDef) -> String:
	return "Opens with %s" % PlaceText.area_name(def.opened_by)


## What level [param level] (1 or more) of [param def] gives over the one before:
## [code]Holds 2 batches[/code], [code]A batch takes 1:30[/code]; the first fires one at a time.
static func gives_text(def: WorkshopDef, level: int) -> String:
	if level <= 1:
		return "Fires one batch at a time"
	var holds: int = def.level_holds[level - 1]
	if holds != def.level_holds[level - 2]:
		return "Holds %d batches" % holds
	return "A batch takes %s" % batch_time(def, level)


## The real time a batch takes at [param level] (1 or more): [code]2:00[/code].
static func batch_time(def: WorkshopDef, level: int) -> String:
	return UiFormat.hours_minutes(GamePace.real_of_ticks(def.batch_ticks(level)))


## The state while [param held] batches are held, the one firing [param left] ticks from done:
## [code]Idle[/code], [code]Firing a batch, done in 0:48, 1 more waiting[/code].
static func state_text(held: int, left: int) -> String:
	if held <= 0:
		return "Idle"
	var firing: String = (
		"Firing a batch, done in %s" % UiFormat.hours_minutes(GamePace.real_of_ticks(left))
	)
	return firing if held == 1 else "%s, %d more waiting" % [firing, held - 1]


## Stage [param index]'s (from 0) price in its material: [code]60 firebrick[/code].
static func stage_price(def: GreatWorkDef, index: int) -> String:
	var price: int = def.stage_prices[index]
	return "%s %s" % [UiFormat.group_thousands(price), Content.material(def.material).plural]


## How far a store of [param has] is from stage [param index]'s price, the kiln making
## [param batch] a batch: [code]Have 30 of 60 firebrick. 3 more batches.[/code], or
## [code]Ready to build.[/code] once it can be paid.
static func beacon_text(def: GreatWorkDef, index: int, has: int, batch: int) -> String:
	var price: int = def.stage_prices[index]
	if has >= price:
		return "Ready to build."
	var batches: int = ceili(float(price - has) / maxi(batch, 1))
	return (
		"Have %s of %s. %d more %s."
		% [
			UiFormat.group_thousands(has),
			stage_price(def, index),
			batches,
			"batch" if batches == 1 else "batches"
		]
	)


# --- Parts ---------------------------------------------------------------------


## The Beacon under the two columns and as wide as both: a hairline, its heading with the stages
## built at its right, a row a stage and the line under them.
func _make_beacon() -> void:
	_great = Content.great_work(BEACON)
	_beacon_box = VBoxContainer.new()
	_beacon_box.name = "Beacon"
	_beacon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beacon_box.add_theme_constant_override(&"separation", BEACON_GAP)
	add_child(_beacon_box)
	_rule(_beacon_box)
	var top := HBoxContainer.new()
	top.name = "BeaconHeading"
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beacon_box.add_child(top)
	beacon_heading = WindowText.label("Name", _great.display_name, UiColours.BONE, true)
	top.add_child(beacon_heading)
	top.add_child(_filler())
	beacon_stage_label = _label(top, "Stage", UiColours.SOFT)
	var stages := VBoxContainer.new()
	stages.name = "Stages"
	stages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stages.add_theme_constant_override(&"separation", 0)
	_beacon_box.add_child(stages)
	for i: int in _great.stages():
		if i > 0:
			_rule(stages)
		_make_stage(stages, i)
	beacon_line = _label(_beacon_box, "Line", UiColours.SOFT)


## Stage [param index]'s row, added to [param holder].
func _make_stage(holder: Control, index: int) -> void:
	var row := HBoxContainer.new()
	row.name = "Stage%d" % (index + 1)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.custom_minimum_size.y = STAGE_TALL
	holder.add_child(row)
	var named: Label = _label(row, "Name", UiColours.BONE)
	WindowText.set_text(named, _great.stage_names[index])
	named.custom_minimum_size.x = NAME_WIDE
	var line: Label = _label(row, "Line", UiColours.SOFT)
	WindowText.set_text(line, _great.stage_lines[index])
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A button sizes itself to its words as it enters the tree: its room is a holder's.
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
	_stage_ticks.append(tick)
	var later: Label = WindowText.label("Later", stage_price(_great, index), UiColours.FAINT)
	later.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	later.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	right.add_child(later)
	later.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_laters.append(later)
	var raise := UiButton.new(stage_price(_great, index))
	raise.name = "Raise"
	raise.add_theme_font_override(&"font", UiText.font())
	raise.pressed.connect(_ask_raise.bind(index))
	right.add_child(raise)
	raise.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raises.append(raise)
	stage_rows.append(row)
	stage_buttons.append(null)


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
	reason_label = _label(box, "Reason", UiColours.SOFT)


func _make_levels() -> void:
	var levels := VBoxContainer.new()
	levels.name = "Levels"
	levels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	levels.add_theme_constant_override(&"separation", 0)
	_right.add_child(levels)
	_opened.append(_right)
	for i: int in _def.levels():
		if i > 0:
			_rule(levels)
		var row := HBoxContainer.new()
		row.name = "Level%d" % (i + 1)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.custom_minimum_size.y = LEVEL_TALL
		levels.add_child(row)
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


## The two columns, side by side, each [constant COLUMN_WIDE] across.
func _make_columns() -> void:
	var columns := HBoxContainer.new()
	columns.name = "Columns"
	columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns.add_theme_constant_override(&"separation", COLUMN_GAP)
	add_child(columns)
	for side: String in ["Left", "Right"]:
		var column := VBoxContainer.new()
		column.name = side
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.custom_minimum_size.x = COLUMN_WIDE
		column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		column.add_theme_constant_override(&"separation", GAP)
		columns.add_child(column)
	_left = columns.get_child(0)
	_right = columns.get_child(1)


## A line of the left column, added to it.
func _line(line_name: String) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.name = line_name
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


## Words the tab, when what it shows changed.
func _word() -> void:
	var works: Works = _simulation.works
	var open: bool = _simulation.expedition.travel.is_open(_def.opened_by)
	var level: int = works.level(KILN)
	var held: int = works.held(KILN)
	_shown.begin()
	_shown.see(open)
	_shown.see(level)
	_shown.see(held)
	# The countdown says whole real minutes: it is seen at that grain.
	_shown.see(floori(GamePace.real_of_ticks(works.ticks_left(KILN)) / 60.0) if held > 0 else -1)
	for resource: StringName in _def.inputs:
		var has: int = _simulation.party.resource(resource)
		_shown.see(has if has < _def.inputs[resource] else -1)
	_shown.see(works.can_queue(KILN))
	_shown.see(works.can_build(KILN))
	_shown.see(works.material(_def.output))
	_shown.see(works.fired(KILN))
	_shown.see(works.stage(BEACON))
	_shown.see(works.material(_great.material))
	_shown.see(works.can_raise(BEACON))
	if not _shown.changed():
		return
	worded += 1
	WindowText.set_colour(heading, UiColours.BONE if open else UiColours.FAINT)
	for part: Control in _opened:
		part.visible = open
	_beacon_box.visible = open and level > 0
	if _beacon_box.visible:
		_word_beacon()
	level_label.visible = open and level > 0
	held_label.visible = open and level > 0
	if not open:
		WindowText.set_text(state_label, opens_text(_def))
		WindowText.set_colour(state_label, UiColours.SOFT)
		return
	if level > 0:
		WindowText.set_text(level_label, _def.level_names[level - 1])
		WindowText.set_text(held_label, "%d / %d" % [held, _def.level_holds[level - 1]])
	_word_recipe(level)
	_word_state(level, held)
	_word_levels(level)
	var store: int = works.material(_def.output)
	var plural: String = Content.material(_def.output).plural
	WindowText.set_text(store_label, "In store: %s %s" % [UiFormat.group_thousands(store), plural])
	WindowText.set_text(
		fired_label, "Batches fired: %s" % UiFormat.group_thousands(works.fired(KILN))
	)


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
	if level <= 0:
		WindowText.set_text(state_label, "Not built")
		WindowText.set_colour(state_label, UiColours.SOFT)
	else:
		WindowText.set_text(state_label, state_text(held, works.ticks_left(KILN)))
		WindowText.set_colour(state_label, UiColours.GOLD if held <= 0 else UiColours.BONE)
	var can: bool = works.can_queue(KILN)
	queue_button.disabled = not can
	queue_button.offers = can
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
	var can: bool = _simulation.works.can_build(KILN)
	for i: int in _prices.size():
		_ticks[i].visible = i < level
		var next: bool = i == level
		_prices[i].visible = next
		_prices[i].disabled = not (next and can)
		_prices[i].offers = next and can
		level_buttons[i] = _prices[i] if next else null


func _word_beacon() -> void:
	var works: Works = _simulation.works
	var stage: int = works.stage(BEACON)
	var stages: int = _great.stages()
	WindowText.set_text(beacon_stage_label, "stage %d of %d" % [stage, stages])
	var can: bool = works.can_raise(BEACON)
	for i: int in stages:
		_stage_ticks[i].visible = i < stage
		var next: bool = i == stage
		_raises[i].visible = next
		_raises[i].disabled = not (next and can)
		_raises[i].offers = next and can
		_laters[i].visible = i > stage
		stage_buttons[i] = _raises[i] if next else null
	beacon_line.visible = stage < stages
	if stage < stages:
		var has: int = works.material(_great.material)
		WindowText.set_text(beacon_line, beacon_text(_great, stage, has, _def.amount))


# --- Asking --------------------------------------------------------------------


func _ask_raise(index: int) -> void:
	var works: Works = _simulation.works
	var tick: int = _simulation.tick
	if _raised_on == tick or not is_visible_in_tree():
		return
	if index != works.stage(BEACON) or not works.can_raise(BEACON):
		return
	_raised_on = tick
	works.raise(BEACON)


func _ask_queue() -> void:
	var tick: int = _simulation.tick
	if _queued_on == tick or not is_visible_in_tree() or not _simulation.works.can_queue(KILN):
		return
	_queued_on = tick
	_simulation.works.queue(KILN)


func _ask_build(index: int) -> void:
	var works: Works = _simulation.works
	var tick: int = _simulation.tick
	if _built_on == tick or not is_visible_in_tree():
		return
	if index != works.level(KILN) or not works.can_build(KILN):
		return
	_built_on = tick
	works.build(KILN)


func _queue_tip() -> String:
	var parts := PackedStringArray()
	for resource: StringName in _def.inputs:
		var amount: int = _def.inputs[resource]
		parts.append("%d %s" % [amount, ResourceIcon.named(resource, amount)])
	var plural: String = Content.material(_def.output).plural
	return (
		"Pay %s for a batch of %d %s. Batches wait their turn and fire one at a time."
		% [" and ".join(parts), _def.amount, plural]
	)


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


## Hears a [constant SimEvent.Kind.BATCH_FIRED] or [constant SimEvent.Kind.WORKSHOP_BUILT], as
## the Camp passes it on from its own listener: the kiln's, fresh and seen, flashes or rolls.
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

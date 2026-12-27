class_name WorkshopPanel
extends VBoxContainer
## One workshop of [Works] on the Camp's Works tab ([WorksTab]), worded from its [WorkshopDef], in
## two columns of [constant COLUMN_WIDE] as the upgrade rows lie: at the left, under its name, what
## the workshop is at; at the right, under the level built, one row a level, a tick for each built,
## the next one's price and those beyond it [code]faint[/code]. The left is its named rows
## ([WorkshopRows]), of which one not built has the recipe and what its product is for. Before its
## area ([member WorkshopDef.opened_by]) is open it is what the workshop will do ([WorkshopPlan]),
## the name is [code]faint[/code] and no level shows.
##
## Its buttons ask [method Works.queue] and [method Works.build], once a tick however often they
## are pressed, and only while they offer and it shows. It words only when [method refresh] is
## called and only what changed: the countdown once a real minute. A batch made heard fresh while
## it shows flashes the store's words [code]white[/code]; a level built heard fresh rolls the
## level's name to the new one. A stale event, or one heard while it is hidden, moves nothing, and
## a flash or roll still running as it hides stops at once.

const IDLE: String = "Idle"
const DONE: String = "Done"
const QUEUE: String = "Queue a batch"
## The button that queues [code]%d[/code] at once.
const FILL: String = "Queue %d"
const FILL_TIP: String = "Fills the queue as far as its room and what the party holds allow."
## The tallness of a panel's bar, in UI pixels.
const BAR_TALL: int = 6
const LARGE_BAR: int = 12
## UI pixels between a heading's words and the bar between them.
const BAR_GAP: int = 12
## UI pixels between the panel's parts, and the least height of a level's row.
const GAP: int = 6
## UI pixels across each of the two columns, and between them: as the upgrade rows lie.
const COLUMN_WIDE: int = ShopRow.WIDTH
const COLUMN_GAP: int = 12
const LEVEL_TALL: int = 28
## UI pixels across a level's name, and its price button.
const NAME_WIDE: int = 78
const PRICE_WIDE: int = 106
## Seconds the store's words flash, and the level's name rolls; how far it rolls, in UI pixels.
const FLASH_SECONDS: float = UiBar.GLINT_SECONDS
const ROLL_SECONDS: float = ShopRow.STEP_SECONDS
const ROLL: float = ShopRow.ROLL

## The workshop shown.
var id: StringName
var heading: Label
var level_label: Label
## What it says while the workshop's area is closed, and its rows once that is open.
var plan: WorkshopPlan
var rows: WorkshopRows
## The plan's line saying what opens the workshop's area, and its card of what it will do.
var state_label: Label
var coming: ComingCard
## The rows' batch button.
var queue_button: UiButton
## Queues as many batches as fit and can be paid for; shown for two or more.
var fill_button: UiButton
var slots: QueueSlots
## The batch in hand, and the batches made toward the next mark of use.
var bar: UiBar
var mark_bar: UiBar
## One row a level, its parts named [code]Name[/code], [code]Gives[/code] and [code]Check[/code].
var level_rows: Array[Control] = []
## The next level's price button where it stands; null at every other level.
var level_buttons: Array[PriceButton] = []

var _simulation: Simulation
var _world: World
var _def: WorkshopDef
## The workshop's place in [method Content.workshop_ids]: the [code]source_id[/code] of its events.
var _place: int = -1
## The left column and the right (the levels).
var _left: VBoxContainer
var _right: VBoxContainer
var _heading: HBoxContainer
## The line over the levels, saying which is built; not shown before one is.
var _standing: HBoxContainer
## Each level's picture, beside its name where there is height for it.
var _pictures: Array[WorkPicture] = []
## Each level's price button and tick, made once.
var _prices: Array[PriceButton] = []
var _names: Array[Label] = []
var _gives: Array[Label] = []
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
	_heading = add_line(_left, "Heading")
	heading = WindowText.label("Name", _def.display_name, UiColours.BONE, true)
	_heading.add_child(heading)
	_standing = add_line(_right, "Standing")
	level_label = add_label(_standing, "Level", UiColours.SOFT)
	level_label.draw.connect(_draw_roll)
	plan = WorkshopPlan.new(_def, _left)
	state_label = plan.state_label
	coming = plan.coming
	rows = WorkshopRows.new(simulation, _def)
	# The heading and the rows share the column's height as so many equal lines.
	rows.size_flags_stretch_ratio = rows.names.size()
	_left.add_child(rows)
	queue_button = rows.queue_button
	queue_button.pressed.connect(_ask_queue)
	fill_button = rows.fill_button
	fill_button.pressed.connect(_ask_fill)
	slots = rows.slots
	bar = rows.bar
	mark_bar = rows.mark_bar
	_make_levels()
	refresh()


func fit_height(large: bool) -> void:
	rows.fit_height(large)
	for column: VBoxContainer in [_left, _right]:
		column.add_theme_constant_override(&"separation", 12 if large else GAP)
	for picture: WorkPicture in _pictures:
		picture.visible = large


## Gives the batch buttons, the rows and each level's price their tooltips.
func add_tips(tips: UiTip) -> void:
	tips.attach(queue_button, _queue_tip, "", rows.next_needs)
	tips.attach(fill_button, FILL_TIP)
	rows.add_tips(tips)
	for i: int in _prices.size():
		tips.attach(_prices[i], _price_tip.bind(i))


## Brings the panel up to date with the simulation, wording only what changed. Returns whether
## it worded anything.
func refresh() -> bool:
	if _simulation == null:
		return false
	if rows.visible:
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
	WindowText.set_colour(rows.store_label, UiColours.WHITE if _flash > 0.0 else UiColours.BONE)
	_roll_on()


## True while the store's words flash.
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


## The line before [param def]'s area is open: [code]Opens when the Bone Lord falls[/code], the
## guardian whose fall opens that area.
static func opens_text(def: WorkshopDef) -> String:
	return ShopRow.opens_when(Content.area(def.opened_by).opened_by)


## What level [param level] (1 or more) of [param def] gives over the one before:
## [code]Holds 2 batches[/code], [code]A batch takes 1 h 30 min[/code]; the first
## [code]Fires one batch at a time[/code], in the workshop's own word.
static func gives_text(def: WorkshopDef, level: int) -> String:
	if level <= 1:
		return "%s one batch at a time" % def.works
	var holds: int = def.level_holds[level - 1]
	if holds != def.level_holds[level - 2]:
		return "Holds %d batches" % holds
	return "A batch takes %s" % batch_time(def, level)


## The real time a batch takes at [param level] (1 or more): [code]2 h[/code].
static func batch_time(def: WorkshopDef, level: int) -> String:
	return UiFormat.duration(GamePace.real_of_ticks(def.batch_ticks(level)), false)


## [param ticks] left of a batch in real time, worded as the tab's row of tiles words it.
static func countdown(ticks: int) -> String:
	return UiFormat.duration(GamePace.real_of_ticks(ticks), true)


## What a built workshop with no batch in hand reads: [code]Idle[/code], or [code]Done[/code]
## when what it makes is not [param wanted] any more ([method MaterialRules.has_use]).
static func rest_word(wanted: bool) -> String:
	return IDLE if wanted else DONE


## [param def]'s state while [param held] batches are held, the one in hand [param left] ticks
## from done: [code]Firing a batch, done in 48 min, 1 more waiting[/code], or with none its
## [method rest_word] as its product is [param wanted].
static func state_text(def: WorkshopDef, held: int, left: int, wanted: bool = true) -> String:
	if held <= 0:
		return rest_word(wanted)
	var doing: String = "%s a batch, done in %s" % [def.working, countdown(left)]
	return doing if held == 1 else "%s, %d more waiting" % [doing, held - 1]


# --- Parts ---------------------------------------------------------------------


func _make_levels() -> void:
	var levels := VBoxContainer.new()
	levels.name = "Levels"
	levels.size_flags_vertical = Control.SIZE_EXPAND_FILL
	levels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	levels.add_theme_constant_override(&"separation", 0)
	# As the rows beside them, so the line over the levels stands level with the heading.
	levels.size_flags_stretch_ratio = rows.names.size()
	_right.add_child(levels)
	for i: int in _def.levels():
		if i > 0:
			add_rule(levels)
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
		var named: Label = add_label(row, "Name", UiColours.BONE)
		WindowText.set_text(named, _def.level_names[i])
		named.custom_minimum_size.x = NAME_WIDE
		named.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var gives: Label = add_label(row, "Gives", UiColours.SOFT)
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
		_names.append(named)
		_gives.append(gives)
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


## A line called [param line_name] added to [param holder], taking its share of the height.
static func add_line(holder: Control, line_name: String) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.name = line_name
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(line)
	return line


## An empty label in [param colour] added to [param holder].
static func add_label(holder: Control, label_name: String, colour: StringName) -> Label:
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
static func filler() -> Control:
	var made := Control.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return made


## A one-pixel [code]edge[/code] hairline across [param holder], added to it.
static func add_rule(holder: Control) -> ColorRect:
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
	# The countdown is seen at the grain it is worded at.
	var left: int = works.ticks_left(id)
	_shown.see(UiFormat.minutes_up(GamePace.real_of_ticks(left)) if held > 0 else -1)
	for resource: StringName in _def.inputs:
		var has: int = _simulation.party.resource(resource)
		_shown.see(has if has < _def.inputs[resource] else -1)
	_shown.see(works.can_queue(id))
	var room: int = can_fill()
	_shown.see(room)
	_shown.see(works.can_build(id))
	_shown.see(_saved(level))
	_shown.see(works.material(_def.output))
	_shown.see(works.fired(id))
	_shown.see(MaterialRules.has_use(_simulation.works, _def.output))
	if not _shown.changed():
		return false
	WindowText.set_colour(heading, UiColours.BONE if open else UiColours.FAINT)
	_heading.size_flags_vertical = Control.SIZE_EXPAND_FILL if open else Control.SIZE_FILL
	var built: bool = open and level > 0
	plan.show_closed(not open)
	rows.visible = open
	_right.visible = open
	_standing.visible = built
	if not open:
		return true
	_word_levels(level)
	if built:
		WindowText.set_text(level_label, "level %d of %d" % [level, _def.levels()])
	rows.word(level, room)
	return true


func _word_levels(level: int) -> void:
	var can: bool = _simulation.works.can_build(id)
	var saved: int = _saved(level)
	for i: int in _prices.size():
		_ticks[i].visible = i < level
		var next: bool = i == level
		WindowText.set_colour(_names[i], UiColours.BONE if i <= level else UiColours.FAINT)
		WindowText.set_colour(_gives[i], UiColours.SOFT if i <= level else UiColours.FAINT)
		_prices[i].visible = next
		_prices[i].disabled = not (next and can)
		_prices[i].offers = next and can
		_prices[i].show_saved(saved if next else -1)
		_prices[i].show_gold_lacking(next and saved >= 0)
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
		WindowText.set_colour(rows.store_label, UiColours.WHITE)
	elif event.kind == SimEvent.Kind.WORKSHOP_BUILT:
		_roll_from = level_label.text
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

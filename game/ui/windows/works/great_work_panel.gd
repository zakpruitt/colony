class_name GreatWorkPanel
extends VBoxContainer
## One great work ([GreatWorkDef]) on the Camp's Works tab ([WorksTab]), alone there: its heading
## with the count at right, one column per stage (its name, its line in [code]soft[/code], a
## tick once built, the next one's button with its price as a draught's button has it
## ([DraughtsPanel.PourButton]), the price of those after in [code]faint[/code] with no button), and
## under them how many batches of its maker, the workshop whose [member WorkshopDef.output] is its
## material, the next stage still takes ([method line_text]; nothing once it can be paid), then,
## while no great work is begun, that beginning one brings the trader ([constant TRADER_LINE]).
##
## Its button asks [method Works.raise], once a tick however often it is pressed, and only while
## it offers and the panel shows. It words only when [method refresh] is called, and only what
## changed.

## UI pixels between the stages of the track and across a price button.
const GAP: int = 4
## Said under the track while no great work is begun.
const TRADER_LINE: String = "A trader comes to the Camp once a great work is begun."
const PRICE_WIDE: int = WorkshopPanel.PRICE_WIDE

## The great work shown.
var id: StringName
## The heading and the stages built at its right; one column a stage, its parts named
## [code]Name[/code], [code]Line[/code], [code]Check[/code], [code]Raise[/code] and
## [code]Later[/code]; the next stage's button where it stands (null at every other); and the
## line under the track.
var heading: Label
var stage_label: Label
var stage_rows: Array[Control] = []
var stage_buttons: Array[UiButton] = []
var line: Label
## The store against the next stage's price, on its part of the track; full once
## the last is built.
var bar: UiBar

var _steps: Array[UiBar] = []
var _pictures: Array[WorkPicture] = []
var _simulation: Simulation
var _def: GreatWorkDef
## The workshop that makes its material; null when none does.
var _maker: WorkshopDef
## Each stage's button, tick and faint price, made once.
var _raises: Array[DraughtsPanel.PourButton] = []
var _ticks: Array[CheckMark] = []
var _laters: Array[LaterPrice] = []
var _raised_on: int = -1
var _shown: ShownValues = ShownValues.new()


## The price of a stage that is not next: what its button will show, faint, where it will stand.
class LaterPrice:
	extends Control

	var part: PricePart

	func _init(price: PricePart) -> void:
		name = "Later"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		part = price

	func _draw() -> void:
		var faint: Color = UiColours.colour(UiColours.FAINT)
		DraughtsPanel.PourButton.paint_middle(self, part, 0, faint, true)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)


## Call once: the panel shows [param simulation]'s great work [param great_work_id].
func setup(simulation: Simulation, great_work_id: StringName) -> void:
	_simulation = simulation
	id = great_work_id
	name = "%sPanel" % String(great_work_id).to_pascal_case()
	_def = Content.great_work(great_work_id)
	_maker = maker(_def)
	var top := HBoxContainer.new()
	top.name = "Heading"
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	heading = WindowText.label("Name", _def.display_name, UiColours.BONE, true)
	top.add_child(heading)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_label = _label(top, "Stage", UiColours.SOFT)
	var stages := HBoxContainer.new()
	stages.name = "Stages"
	stages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stages.add_theme_constant_override(&"separation", GAP)
	add_child(stages)
	for i: int in _def.stages():
		_make_stage(stages, i)
	line = _label(self, "Line", UiColours.SOFT)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	refresh()


func fit_height(large: bool) -> void:
	for picture: WorkPicture in _pictures:
		picture.visible = large
	for step: UiBar in _steps:
		step.custom_minimum_size.y = WorkshopPanel.LARGE_BAR if large else WorkshopPanel.BAR_TALL


## Gives each stage's button its tooltip.
func add_tips(tips: UiTip) -> void:
	for i: int in _raises.size():
		tips.attach(_raises[i], price_text(_def, i))


## Brings the panel up to date with the simulation, wording only what changed. Returns whether
## it worded anything.
func refresh() -> bool:
	if _simulation == null:
		return false
	var works: Works = _simulation.works
	_shown.begin()
	var built: int = works.stage(id)
	_shown.see(built)
	if built < _def.stages():
		_shown.see(mini(works.material(_def.material), _def.stage_prices[built]))
	_shown.see(works.can_raise(id))
	_shown.see(works.great.any())
	if not _shown.changed():
		return false
	_word()
	return true


## The workshop whose output is [param def]'s material, the first in content order; null when
## none makes it.
static func maker(def: GreatWorkDef) -> WorkshopDef:
	for workshop_id: StringName in Content.workshop_ids():
		var workshop: WorkshopDef = Content.workshop(workshop_id)
		if workshop.output == def.material:
			return workshop
	return null


## True once [param def] can be seen in [param works]: its maker is built.
static func seen(def: GreatWorkDef, works: Works) -> bool:
	return MaterialRules.maker_of(works, def.material) != &""


## Stage [param index]'s (from 0) price in its material: [code]60 firebrick[/code].
static func stage_price(def: GreatWorkDef, index: int) -> String:
	return TradeWords.amount(def.material, def.stage_prices[index])


## Stage [param index]'s price and the workshop it comes from: [code]300 firebrick, from the
## kiln[/code]; the price alone when none makes it.
static func price_text(def: GreatWorkDef, index: int) -> String:
	var price: String = stage_price(def, index)
	var made_by: WorkshopDef = maker(def)
	if made_by == null:
		return price
	return "%s, from the %s" % [price, made_by.display_name.to_lower()]


## How far a store of [param has] is from stage [param index]'s price, its maker making
## [param batch] a batch: [code]3 more batches.[/code]; "" once it can be paid.
static func line_text(def: GreatWorkDef, index: int, has: int, batch: int) -> String:
	var price: int = def.stage_prices[index]
	if has >= price:
		return ""
	var batches: int = ceili(float(price - has) / maxi(batch, 1))
	return "%d more %s." % [batches, "batch" if batches == 1 else "batches"]


## Each column carries one segment of the track. The stage art shares a baseline
## so even the height of a stage shows the climb.
func _make_stage(holder: Control, index: int) -> void:
	var row := VBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.name = "Stage%d" % (index + 1)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", GAP)
	holder.add_child(row)
	if CampGreatWork.SHEETS.has(id):
		var sheet: PixelSheet = PixelSheet.load_sheet(CampGreatWork.SHEETS[id])
		var texture: Texture2D = sheet.part(StringName("stage_%d" % (index + 1)))
		var picture := WorkPicture.new(texture, 2, CampGreatWork.lamp_of(id, index + 1))
		row.add_child(picture)
		_pictures.append(picture)
	var step := UiBar.new(UiColours.BONE, &"", WorkshopPanel.BAR_TALL)
	row.add_child(step)
	_steps.append(step)
	var named: Label = WindowText.label("Name", _def.stage_names[index], UiColours.BONE, true)
	named.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(named)
	var said: Label = _label(row, "Line", UiColours.SOFT)
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	WindowText.set_text(said, _def.stage_lines[index])
	# A button sizes itself to its words as it enters the tree: its room is a holder's.
	var right := Control.new()
	right.name = "Right"
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.custom_minimum_size = Vector2(PRICE_WIDE, UiTheme.BUTTON_HEIGHT)
	right.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_child(right)
	var tick := CheckMark.new()
	tick.position = Vector2(
		floorf((PRICE_WIDE - CheckMark.SIZE.x) / 2.0),
		floorf((UiTheme.BUTTON_HEIGHT - CheckMark.SIZE.y) / 2.0)
	)
	right.add_child(tick)
	_ticks.append(tick)
	var price: int = _def.stage_prices[index]
	var stands: PricePart.State = PricePart.State.HELD
	var later := LaterPrice.new(
		DraughtsPanel.PourButton.price_of(_def.material, stands, price, price)
	)
	right.add_child(later)
	later.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_laters.append(later)
	var raise := DraughtsPanel.PourButton.new()
	raise.name = "Raise"
	raise.pressed.connect(_ask_raise.bind(index))
	right.add_child(raise)
	raise.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raises.append(raise)
	stage_rows.append(row)
	stage_buttons.append(null)


## An empty label in [param colour] added to [param holder].
func _label(holder: Control, label_name: String, colour: StringName) -> Label:
	var made: Label = WindowText.label(label_name, "", colour)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(made)
	return made


func _word() -> void:
	var works: Works = _simulation.works
	var stage: int = works.stage(id)
	var stages: int = _def.stages()
	WindowText.set_text(stage_label, "stage %d of %d" % [stage, stages])
	var can: bool = works.can_raise(id)
	bar = _steps[mini(stage, stages - 1)]
	for i: int in stages:
		if i < _pictures.size():
			_pictures[i].self_modulate = UiColours.colour(
				UiColours.WHITE if i <= stage else UiColours.SOFT
			)
		var step: UiBar = _steps[i]
		step.fill = UiColours.GOLD if i == stage else UiColours.BONE
		step.track = UiColours.EDGE if i == stage else UiColours.MID
		step.fraction = CampProgress.stage(works, id) if i == stage else float(i < stage)
		_ticks[i].visible = i < stage
		var next: bool = i == stage
		_raises[i].visible = next
		_raises[i].disabled = not (next and can)
		_raises[i].offers = next and can
		_laters[i].visible = i > stage
		stage_buttons[i] = _raises[i] if next else null
	line.visible = stage < stages
	if stage < stages:
		var has: int = works.material(_def.material)
		var price: int = _def.stage_prices[stage]
		var stands: PricePart.State = PricePart.state_of(has, price)
		_raises[stage].show_price(
			DraughtsPanel.PourButton.price_of(_def.material, stands, has, price)
		)
		var batch: int = _maker.amount if _maker != null else 0
		var said: String = line_text(_def, stage, has, batch)
		if not works.great.any():
			said = TRADER_LINE if said.is_empty() else "%s %s" % [said, TRADER_LINE]
		WindowText.set_text(line, said)


func _ask_raise(index: int) -> void:
	var works: Works = _simulation.works
	var tick: int = _simulation.tick
	if _raised_on == tick or not is_visible_in_tree():
		return
	if index != works.stage(id) or not works.can_raise(id):
		return
	_raised_on = tick
	works.raise(id)

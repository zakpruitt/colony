class_name WorkshopPlan
extends RefCounted
## What a [WorkshopPanel] says of a workshop that is not built, as lines of its left column. Its
## area closed: the card of what it will do and the area that opens it. Open: the recipe
## ([code]40 clay + 150 embers > 10 firebrick[/code], an amount the party is short of in
## [code]soft[/code] with what it holds after it) and the real time a batch would take, the batch
## button, off, with why, and the store and the batches made.

const NOT_BUILT: String = "Not built"

## What it will do, while its area is closed.
var coming: ComingCard
## The recipe's words, in order: for each input of [member WorkshopDef.inputs] its amount, then
## what the party holds of it (shown only while it is short); then what a batch makes.
var recipe_labels: Array[Label] = []
var time_label: Label
var state_label: Label
var queue_button: UiButton
var reason_label: Label
var store_label: Label
var made_label: Label

var _def: WorkshopDef
var _left: VBoxContainer
var _state: HBoxContainer
## The lines shown only while the workshop could be built.
var _open_lines: Array[Control] = []


## Adds [param def]'s lines to [param left].
func _init(def: WorkshopDef, left: VBoxContainer) -> void:
	_def = def
	_left = left
	_make_recipe()
	var look: CampWorkshop.Row = CampWorkshop.row_of(def.id)
	var parts: Array[StringName] = [StringName("%s_1" % look.looks)]
	coming = ComingCard.new(
		ComingCard.looks_of(look.sheet, parts), "", WorkshopPanel.does_text(def)
	)
	left.add_child(coming)
	_state = _line("State")
	state_label = WorkshopPanel.add_label(_state, "State", UiColours.SOFT)
	var asking: HBoxContainer = _line("Asking")
	asking.size_flags_vertical = Control.SIZE_FILL
	queue_button = WindowText.button("QueueButton", WorkshopPanel.QUEUE)
	queue_button.disabled = true
	asking.add_child(queue_button)
	reason_label = WorkshopPanel.add_label(asking, "Reason", UiColours.SOFT)
	WindowText.set_text(reason_label, "Build the %s first" % def.display_name.to_lower())
	var rule: ColorRect = WorkshopPanel.add_rule(left)
	var foot: HBoxContainer = _line("Foot")
	foot.add_theme_constant_override(&"separation", WorkshopPanel.BAR_GAP)
	store_label = WorkshopPanel.add_label(foot, "Store", UiColours.BONE)
	made_label = WorkshopPanel.add_label(foot, "Made", UiColours.SOFT)
	_open_lines.append_array([asking, rule, foot])


## Shows the lines of a workshop not built, its area [param open] or closed; none once it is
## [param built].
func show_lines(open: bool, built: bool) -> void:
	coming.visible = not open
	_state.visible = not built
	# Open, the column's lines share its height; closed, they stand together at its top.
	_state.size_flags_vertical = Control.SIZE_EXPAND_FILL if open else Control.SIZE_FILL
	for line: Control in _open_lines:
		line.visible = open and not built


## Words the lines of a closed workshop.
func word_closed() -> void:
	WindowText.set_text(state_label, WorkshopPanel.opens_text(_def))


## Words the lines of a workshop that could be built, from what [param simulation] holds.
func word_open(simulation: Simulation) -> void:
	WindowText.set_text(state_label, NOT_BUILT)
	var i: int = 0
	for resource: StringName in _def.inputs:
		var has: int = simulation.party.resource(resource)
		WorkshopRows.word_amount(recipe_labels[i], recipe_labels[i + 1], has, _def.inputs[resource])
		i += 2
	var store: String = UiFormat.group_thousands(simulation.works.material(_def.output))
	var plural: String = Content.material(_def.output).plural
	WindowText.set_text(store_label, "In store: %s %s" % [store, plural])
	WindowText.set_text(made_label, WorkshopPanel.made_text(_def, simulation.works.fired(_def.id)))


func _make_recipe() -> void:
	var recipe: HBoxContainer = _line("Recipe")
	_open_lines.append(recipe)
	recipe.add_theme_constant_override(&"separation", 4)
	for resource: StringName in _def.inputs:
		if not recipe_labels.is_empty():
			WindowText.set_text(WorkshopPanel.add_label(recipe, "Plus", UiColours.SOFT), "+")
		var icon: TextureRect = ResourceIcon.rect(resource)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		recipe.add_child(icon)
		var amount: int = _def.inputs[resource]
		var said: Label = WorkshopPanel.add_label(recipe, "Amount", UiColours.BONE)
		WindowText.set_text(said, "%d %s" % [amount, ResourceIcon.named(resource, amount)])
		recipe_labels.append(said)
		recipe_labels.append(WorkshopPanel.add_label(recipe, "Have", UiColours.FAINT))
	WindowText.set_text(WorkshopPanel.add_label(recipe, "Arrow", UiColours.FAINT), ">")
	var made: Label = WorkshopPanel.add_label(recipe, "Makes", UiColours.BONE)
	WindowText.set_text(made, "%d %s" % [_def.amount, Content.material(_def.output).plural])
	recipe_labels.append(made)
	recipe.add_child(WorkshopPanel.filler())
	time_label = WorkshopPanel.add_label(recipe, "Time", UiColours.SOFT)
	WindowText.set_text(time_label, WorkshopPanel.batch_time(_def, 1))


func _line(line_name: String) -> HBoxContainer:
	return WorkshopPanel.add_line(_left, line_name)

class_name WorksTab
extends VBoxContainer
## The Camp window's Works tab: every work of the camp, one at a time. On top a row of quiet
## buttons, a button a work ([method works_offered]): the workshops in the order of the Camp's strip
## ([constant CampReadings.WORKSHOPS]), then the great works in [method Content.great_work_ids]
## order, a great work only once it can be seen ([method GreatWorkPanel.seen]), and between them
## the draughts ([DraughtsPanel]) once
## they are offered ([method DraughtWords.offered]). The work showing is underlined as the open tab
## is; a workshop whose area is not open is [code]faint[/code], and still chosen by a click. A work
## that waits ([method waiting]) carries the gold tag a tab's button does, with 1. Under the row, a
## hairline and the chosen work's panel alone: a [WorkshopPanel], the [DraughtsPanel] or a
## [GreatWorkPanel].
##
## It opens ([method opening]) on the first work that waits, else the work it last showed, else
## the first workshop whose area is open, else the first. It words only while it shows
## ([method refresh], called every frame then), only the panel showing, and only what changed.

## A button of the row chose [param work_id].
signal row_chose(work_id: StringName)

## UI pixels between the row and the panel, and between the row's buttons.
const GAP: int = 6
const ROW_GAP: int = 12
## Leave space for the Beacon pictures, two lines per benefit and the work selector.
const PICTURE_ROOM: float = 252.0
## UI pixels a tag stands in from its button's right. It stands level with the button's top: what
## the tab scrolls in cuts off anything higher.
const PIN_IN: float = 6.0

## The row's buttons, as [method works_offered] has them.
var work_buttons: Array[UiButton] = []
## How many times the tab worded a panel: a frame where nothing it shows changed adds none.
var worded: int = 0

var _simulation: Simulation
## Every work, workshops then great works, and its button, tag and panel, in the same order.
var _ids: Array[StringName] = []
var _buttons: Array[UiButton] = []
var _tags: Array[UiBadge] = []
var _panels: Array[Control] = []
var _chosen: StringName = &""
## True once the tab has shown a work: it then opens on that one when nothing waits.
var _showed: bool = false
## What waits, as the Camp last counted it.
var _idle: Array[StringName] = []
var _payable: Array[StringName] = []
var _draughts_wait: bool = false
var _row_shown: ShownValues = ShownValues.new()


func _init() -> void:
	name = "WorksTab"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)


## Call once: the tab shows [param simulation]'s works across [param width] UI pixels; an event is
## fresh by [param world]'s clock (null: every one is).
func setup(simulation: Simulation, world: World, width: float) -> void:
	_simulation = simulation
	fit_width(width)
	var scroll := get_parent() as ScrollContainer
	if scroll != null:
		scroll.resized.connect(_fit_panels.bind(scroll))
	var row := HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", ROW_GAP)
	add_child(row)
	var rule := ColorRect.new()
	rule.color = UiColours.colour(UiColours.EDGE)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.custom_minimum_size.y = 1
	add_child(rule)
	for id: StringName in _workshops():
		var panel := WorkshopPanel.new()
		add_child(panel)
		panel.setup(simulation, world, id)
		_add_work(row, id, Content.workshop(id).display_name, panel)
	var draughts := DraughtsPanel.new()
	add_child(draughts)
	draughts.setup(simulation, world)
	_add_work(row, DraughtsPanel.ID, DraughtsPanel.TITLE, draughts)
	for id: StringName in Content.great_work_ids():
		var panel := GreatWorkPanel.new()
		add_child(panel)
		panel.setup(simulation, id)
		_add_work(row, id, Content.great_work(id).display_name, panel)
	_word_row()
	_show(_first())


## The scroll gives this tab the height left under the scene, including when cascaded.
## Keep the compact minimum until there is room for a third pixel per sprite pixel.
func _fit_panels(scroll: ScrollContainer) -> void:
	var large: bool = scroll.size.y >= PICTURE_ROOM
	for panel: Control in _panels:
		if panel is WorkshopPanel:
			(panel as WorkshopPanel).fit_height(large)
		elif panel is DraughtsPanel:
			(panel as DraughtsPanel).fit_height(large)
		else:
			(panel as GreatWorkPanel).fit_height(large)


## Gives each workshop's batch button and prices their tooltips.
func add_tips(tips: UiTip) -> void:
	for panel: Control in _panels:
		if panel is WorkshopPanel:
			(panel as WorkshopPanel).add_tips(tips)
		elif panel is DraughtsPanel:
			(panel as DraughtsPanel).add_tips(tips)


## Brings the row and the panel showing up to date with the simulation. Called every frame it
## shows; it words only what changed.
func refresh() -> void:
	if _simulation == null:
		return
	_word_row()
	var at: int = _ids.find(_chosen)
	if not _buttons[at].visible:
		_show(_first())
		at = _ids.find(_chosen)
	var panel: Control = _panels[at]
	var changed: bool = false
	if panel is WorkshopPanel:
		changed = (panel as WorkshopPanel).refresh()
	elif panel is DraughtsPanel:
		changed = (panel as DraughtsPanel).refresh()
	else:
		changed = (panel as GreatWorkPanel).refresh()
	if changed:
		worded += 1


## Lays the tab out across [param width] UI pixels.
func fit_width(width: float) -> void:
	if custom_minimum_size.x != width:
		custom_minimum_size.x = width


## Runs the workshops' flashes and rolls and the tags' pulses on by [param delta] seconds. Called
## every frame by the Camp, open or not.
func advance(delta: float) -> void:
	for panel: Control in _panels:
		if panel is WorkshopPanel:
			(panel as WorkshopPanel).advance(delta)
		elif panel is DraughtsPanel:
			(panel as DraughtsPanel).advance(delta)
	if not is_visible_in_tree():
		return
	for i: int in _tags.size():
		var tag: UiBadge = _tags[i]
		if not tag.visible:
			continue
		var at := Vector2(_buttons[i].size.x - PIN_IN, 0.0)
		if tag.position != at:
			tag.position = at
		tag.advance(delta)


## Hears a [constant SimEvent.Kind.BATCH_FIRED] or [constant SimEvent.Kind.WORKSHOP_BUILT], as
## the Camp passes it on from its own listener: the panel of the workshop it is of hears it. A
## [constant SimEvent.Kind.DRAUGHT_POURED] is the draughts panel's.
func hear(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.DRAUGHT_POURED:
		draughts_panel().hear(event)
		return
	if event.kind != SimEvent.Kind.BATCH_FIRED and event.kind != SimEvent.Kind.WORKSHOP_BUILT:
		return
	var workshops: Array[StringName] = Content.workshop_ids()
	if event.source_id < 0 or event.source_id >= workshops.size():
		return
	(_panels[_ids.find(workshops[event.source_id])] as WorkshopPanel).hear(event)


## The works the row offers, in its order: workshop ids, then great work ids. The draughts
## ([constant DraughtsPanel.ID]) stand between, once offered.
func works_offered() -> Array[StringName]:
	var offered: Array[StringName] = []
	offered.assign(_workshops())
	if DraughtWords.offered(_simulation.works):
		offered.append(DraughtsPanel.ID)
	for id: StringName in Content.great_work_ids():
		if GreatWorkPanel.seen(Content.great_work(id), _simulation.works):
			offered.append(id)
	return offered


## The work showing.
func chosen() -> StringName:
	return _chosen


## Shows [param work_id]'s panel; nothing for one not offered.
func choose(work_id: StringName) -> void:
	if not works_offered().has(work_id):
		return
	_show(work_id)
	_showed = true


## Chooses the work to show as the tab opens: the first that waits, else the one it last showed,
## else the first workshop whose area is open, else the first. The Camp calls it.
func opening() -> void:
	var offered: Array[StringName] = works_offered()
	for id: StringName in offered:
		if _waits(id):
			choose(id)
			return
	if not _showed or not offered.has(_chosen):
		_show(_first())
	_showed = true


## Notes what waits, as the Camp counts it ([method waiting]): each work in [param idle] or
## [param payable] carries a tag with 1, and the draughts too while [param draughts_wait]
## ([method DraughtWords.waits]).
func mark(idle: Array[StringName], payable: Array[StringName], draughts_wait: bool = false) -> void:
	_idle.assign(idle)
	_payable.assign(payable)
	_draughts_wait = draughts_wait
	for i: int in _ids.size():
		var waits: bool = _waits(_ids[i])
		_tags[i].count = 1
		if _tags[i].visible != waits:
			_tags[i].visible = waits


## The panel of workshop [param workshop_id]; null for none.
func workshop_panel(workshop_id: StringName) -> WorkshopPanel:
	var at: int = _ids.find(workshop_id)
	return _panels[at] as WorkshopPanel if at >= 0 else null


## The draughts' panel.
func draughts_panel() -> DraughtsPanel:
	return _panels[_ids.find(DraughtsPanel.ID)] as DraughtsPanel


## The panel of great work [param great_work_id]; null for none.
func great_work_panel(great_work_id: StringName) -> GreatWorkPanel:
	var at: int = _ids.find(great_work_id)
	return _panels[at] as GreatWorkPanel if at >= 0 else null


## The tag on [param work_id]'s button; null for none.
func tag_of(work_id: StringName) -> UiBadge:
	var at: int = _ids.find(work_id)
	return _tags[at] if at >= 0 else null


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


## Every workshop: those of the strip in its order, then any other.
static func _workshops() -> Array[StringName]:
	var ids: Array[StringName] = CampReadings.WORKSHOPS.duplicate()
	for id: StringName in Content.workshop_ids():
		if not ids.has(id):
			ids.append(id)
	return ids


func _add_work(row: HBoxContainer, id: StringName, called: String, panel: Control) -> void:
	var button := UiButton.new(called)
	button.quiet = true
	button.name = "%sWork" % String(id).to_pascal_case()
	button.pressed.connect(_on_row_pressed.bind(id))
	row.add_child(button)
	var tag := UiBadge.new()
	tag.name = "Tag"
	button.add_child(tag)
	panel.visible = false
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ids.append(id)
	_buttons.append(button)
	_tags.append(tag)
	_panels.append(panel)


## True when [param work_id] waits, as last marked.
func _waits(work_id: StringName) -> bool:
	if work_id == DraughtsPanel.ID:
		return _draughts_wait
	return _idle.has(work_id) or _payable.has(work_id)


func _on_row_pressed(work_id: StringName) -> void:
	choose(work_id)
	row_chose.emit(work_id)


## Shows only [param work_id]'s panel and underlines only its button.
func _show(work_id: StringName) -> void:
	_chosen = work_id
	for i: int in _ids.size():
		var shown: bool = _ids[i] == work_id
		_buttons[i].lit = shown
		if _panels[i].visible != shown:
			_panels[i].visible = shown


## The first workshop whose area is open, else the first, in content order: the first to open.
func _first() -> StringName:
	for id: StringName in Content.workshop_ids():
		if _simulation.expedition.travel.is_open(Content.workshop(id).opened_by):
			return id
	return Content.workshop_ids()[0]


## Shows the buttons of the works offered, a workshop whose area is not open in faint, when
## either changed: every workshop's, and the draughts' and a great work's once offered or seen.
func _word_row() -> void:
	_row_shown.begin()
	for i: int in _ids.size():
		_row_shown.see(_open_or_seen(i))
	if not _row_shown.changed():
		return
	work_buttons.clear()
	for i: int in _ids.size():
		var workshop: bool = _panels[i] is WorkshopPanel
		var on: bool = workshop or _open_or_seen(i)
		_buttons[i].visible = on
		if on:
			work_buttons.append(_buttons[i])
		if workshop:
			WindowText.set_colour(_buttons[i], &"" if _open_or_seen(i) else UiColours.FAINT)


## For work [param index]: a workshop's area is open, the draughts are offered, or a great work
## can be seen.
func _open_or_seen(index: int) -> bool:
	var panel: Control = _panels[index]
	if panel is DraughtsPanel:
		return DraughtWords.offered(_simulation.works)
	if panel is GreatWorkPanel:
		return GreatWorkPanel.seen(Content.great_work(_ids[index]), _simulation.works)
	var def: WorkshopDef = Content.workshop(_ids[index])
	return _simulation.expedition.travel.is_open(def.opened_by)

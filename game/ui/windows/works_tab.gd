class_name WorksTab
extends VBoxContainer
## The Camp window's Works tab: every work of the camp, one at a time, its panel alone: a
## [WorkshopPanel], the [DraughtsPanel] or a [GreatWorkPanel]. The tiles of the Camp's strip
## ([CampStrip]) choose it. A work with no tile of its own is named in the heading of the works it
## belongs with ([method named_with], [WorkNames]).
##
## It opens ([method opening]) on the first work that waits ([method waiting]), else the work it
## last showed, else the first workshop whose area is open, else the first. It words only while it
## shows ([method refresh], called every frame then), only the panel showing, and only what changed.

## A name in a heading chose [param work_id].
signal name_chose(work_id: StringName)

## UI pixels of height from which the works' pictures show.
const PICTURE_ROOM: float = 228.0

## How many times the tab worded a panel: a frame where nothing it shows changed adds none.
var worded: int = 0

var _simulation: Simulation
## Every work, workshops then great works, and its panel, in the same order.
var _ids: Array[StringName] = []
var _panels: Array[Control] = []
## The names in a panel's heading, by its work; the draughts have none.
var _names: Dictionary[StringName, WorkNames] = {}
var _chosen: StringName = &""
## True once the tab has shown a work: it then opens on that one when nothing waits.
var _showed: bool = false
## What waits, as the Camp last counted it.
var _idle: Array[StringName] = []
var _payable: Array[StringName] = []
var _draughts_wait: bool = false
var _names_shown: ShownValues = ShownValues.new()


func _init() -> void:
	name = "WorksTab"
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Call once: the tab shows [param simulation]'s works across [param width] UI pixels; an event is
## fresh by [param world]'s clock (null: every one is).
func setup(simulation: Simulation, world: World, width: float) -> void:
	_simulation = simulation
	fit_width(width)
	var scroll := get_parent() as ScrollContainer
	if scroll != null:
		scroll.resized.connect(_fit_panels.bind(scroll))
	var workshops: Dictionary[StringName, String] = {}
	for id: StringName in _workshops():
		workshops[id] = Content.workshop(id).display_name
	for id: StringName in workshops:
		var panel := WorkshopPanel.new()
		_add_work(id, panel)
		panel.setup(simulation, world, id)
		_name_in(id, panel.heading, workshops)
	var draughts := DraughtsPanel.new()
	_add_work(DraughtsPanel.ID, draughts)
	draughts.setup(simulation, world)
	var great: Dictionary[StringName, String] = {}
	for id: StringName in Content.great_work_ids():
		great[id] = Content.great_work(id).display_name
	for id: StringName in great:
		var panel := GreatWorkPanel.new()
		_add_work(id, panel)
		panel.setup(simulation, id)
		_name_in(id, panel.heading, great)
	_show(_first())
	_word_names()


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


## Brings the names and the panel showing up to date with the simulation. Called every frame it
## shows; it words only what changed.
func refresh() -> void:
	if _simulation == null:
		return
	if not _offered(_chosen):
		_show(_first())
	_word_names()
	var panel: Control = _panels[_ids.find(_chosen)]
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


## Runs the workshops' flashes and rolls and the names' tags on by [param delta] seconds. Called
## every frame by the Camp, open or not.
func advance(delta: float) -> void:
	for panel: Control in _panels:
		if panel is WorkshopPanel:
			(panel as WorkshopPanel).advance(delta)
		elif panel is DraughtsPanel:
			(panel as DraughtsPanel).advance(delta)
	if not is_visible_in_tree():
		return
	if _names.has(_chosen):
		_names[_chosen].advance(delta)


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


## The works that can be shown, in order: workshop ids, then great work ids. The draughts
## ([constant DraughtsPanel.ID]) stand between, once offered.
func works_offered() -> Array[StringName]:
	return _ids.filter(_offered)


## The works named together in the heading of [param work_id]'s panel, as the strip has no tile for
## each: the great works seen, which share one, and every workshop while any is closed, as a
## closed one has none. Empty where the panel's own name will do.
func named_with(work_id: StringName) -> Array[StringName]:
	var named: Array[StringName] = []
	if Content.great_work_ids().has(work_id):
		for id: StringName in Content.great_work_ids():
			if _open_or_seen(id):
				named.append(id)
	elif Content.workshop_ids().has(work_id) and not _closed().is_empty():
		named = _workshops()
	if named.size() < 2:
		named.clear()
	return named


## The work showing.
func chosen() -> StringName:
	return _chosen


## Shows [param work_id]'s panel; nothing for one not offered.
func choose(work_id: StringName) -> void:
	if not _offered(work_id):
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
## [param payable], and the draughts while [param draughts_wait] ([method DraughtWords.waits]).
func mark(idle: Array[StringName], payable: Array[StringName], draughts_wait: bool = false) -> void:
	_idle.assign(idle)
	_payable.assign(payable)
	_draughts_wait = draughts_wait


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


## The names in the heading of [param work_id]'s panel; null for none.
func names_of(work_id: StringName) -> WorkNames:
	return _names.get(work_id, null)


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


func _add_work(id: StringName, panel: Control) -> void:
	add_child(panel)
	panel.visible = false
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ids.append(id)
	_panels.append(panel)


## Gives [param heading], of work [param id]'s panel, the names of the works [param called].
func _name_in(id: StringName, heading: Label, called: Dictionary[StringName, String]) -> void:
	var names := WorkNames.new(heading, called)
	heading.add_sibling(names)
	names.picked.connect(_on_name_picked)
	_names[id] = names


## True when [param work_id] waits, as last marked.
func _waits(work_id: StringName) -> bool:
	if work_id == DraughtsPanel.ID:
		return _draughts_wait
	return _idle.has(work_id) or _payable.has(work_id)


func _on_name_picked(work_id: StringName) -> void:
	choose(work_id)
	name_chose.emit(work_id)


## Shows only [param work_id]'s panel.
func _show(work_id: StringName) -> void:
	_chosen = work_id
	for i: int in _ids.size():
		var shown: bool = _ids[i] == work_id
		if _panels[i].visible != shown:
			_panels[i].visible = shown


## The first workshop whose area is open, else the first, in content order: the first to open.
func _first() -> StringName:
	for id: StringName in Content.workshop_ids():
		if _open_or_seen(id):
			return id
	return Content.workshop_ids()[0]


## The workshops whose area is not open.
func _closed() -> Array[StringName]:
	var closed: Array[StringName] = []
	for id: StringName in Content.workshop_ids():
		if not _open_or_seen(id):
			closed.append(id)
	return closed


## Words the names in the heading of the work showing, when any of them changed.
func _word_names() -> void:
	if not _names.has(_chosen):
		return
	_names_shown.begin()
	_names_shown.see(_chosen)
	for id: StringName in _ids:
		_names_shown.see(_open_or_seen(id))
		_names_shown.see(_waits(id))
	if _names_shown.changed():
		_names[_chosen].word(named_with(_chosen), _chosen, _closed(), _ids.filter(_waits))


## True when [param work_id] can be shown: any workshop, and what is not one once it can be seen.
func _offered(work_id: StringName) -> bool:
	return _ids.has(work_id) and (Content.workshop_ids().has(work_id) or _open_or_seen(work_id))


## True once workshop [param work_id]'s area is open, the draughts are offered or the great work
## can be seen.
func _open_or_seen(work_id: StringName) -> bool:
	if work_id == DraughtsPanel.ID:
		return DraughtWords.offered(_simulation.works)
	if Content.workshop_ids().has(work_id):
		return _simulation.expedition.travel.is_open(Content.workshop(work_id).opened_by)
	return GreatWorkPanel.seen(Content.great_work(work_id), _simulation.works)

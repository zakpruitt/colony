class_name TallyWindow
extends WindowContent
## The party tally as a window on the UI layer, in the manner of a damage meter: tabs for Damage,
## Healing and Taken; under them the Last fight / Session switch, and on a line of its own under
## that what the span holds ([method TallyText.show_caption]), never read as one more choice; then
## a row per hero going down, in formation order (they follow a change of the four; a portrait is
## the class the hero looks like): portrait, name, number ([method TallyText.count_row]) and
## share over a class-coloured bar scaled to the largest ([TallyParts] makes the rows). Every
## joint leader wears a crown. While nothing is counted, a picture and a line stand for the rows
## and the caption ([method TallyText.empty_words]) unless a hero's line is open. Under them the
## session span lists quests, the skills' ranks and side paths, and scrolls past its room.
##
## Clicking a hero's line opens its abilities under it, indented, each with a thin bar: the open
## tab's measure by what dealt or gave it ("Whirlwind 412", "Strikes 950"), largest first. A
## second click closes it. [kbd]Q[/kbd] and [kbd]E[/kbd] change tab while the tally is the front
## window ([WindowKeys] hears them); the tabs' tooltips say so.
##
## The counting is a [Tally] fed every event the world tells of, open or not, from the moment the
## HUD is made: the time the game was closed is played before that, and adds nothing. A sleep with
## the game open is part of the session: [Main] keeps the [Tally] through it, counting, and the
## window made after goes on with it ([method take_up]). It changes nothing in the simulation. Its
## [StatusBook] also gives the hero frames their statuses ([method TallyText.status_line]).

## The window's id and title (its key is its entry's, in [WindowBook]).
const ID: StringName = &"tally"
const TITLE: String = "Party tally"
## The tab names, in [enum Tally.Measure] order, and the switch's, in [enum Tally.Span] order.
const TAB_NAMES: Array[String] = ["Damage", "Healing", "Taken"]
const SPAN_NAMES: Array[String] = ["Last fight", "Session"]
## The tooltips of the tabs and the switch, in those orders. Events carry a blow's whole size.
const TAB_TIPS: Array[String] = [
	"Damage each hero dealt to monsters, overkill on a killing blow included.",
	"Health each hero gave back to the party, not counting healing past full health.",
	"Damage each hero took from monsters and sprung traps, overkill on a last blow included.",
]
const SPAN_TIPS: Array[String] = [
	"Count only the last fight, or the one under way.",
	"Count everything since the game was opened or loaded.",
]
## The most ability lines an open hero shows; past it, the smallest are summed as "Others".
const BY_ABILITY_LINES: int = 6
## What an open line shows on the Taken tab, which is not counted by ability.
const TAKEN_NOTE: String = "Not counted by ability."
const ROW_TIP: String = "Click to see this hero's numbers by ability."
## UI pixels: the portrait's box, the heroes' lines' height, the abilities' bars' height, how far
## the abilities are indented, and the widest number the tally shows.
const PORTRAIT: Vector2 = Vector2(16, 16)
const BAR_HEIGHT: int = 5
const ABILITY_BAR_HEIGHT: int = 3
const INDENT: int = 12
const LONGEST_NUMBER: String = "99,999,999"
## UI pixels: the width of the fight's line, which wraps.
const WIDTH: int = 200
## Seconds a hero's number takes to roll to a new value.
const ROLL_SECONDS: float = 0.4

## The tally's counting.
var tally: Tally = Tally.new()
## The measure shown, one of [enum Tally.Measure], and the span counted, one of [enum Tally.Span].
var measures: UiChoice = UiChoice.new(_values_of(Tally.Measure.values()))
var spans: UiChoice = UiChoice.new(_values_of(Tally.Span.values()))
## The window's words.
var text: TallyText
## The tab buttons, in [enum Tally.Measure] order; the open one is lit.
var tab_buttons: Array[UiButton] = []
## The span switch's two quiet buttons, in [enum Tally.Span] order; the chosen one is lit.
var span_buttons: Array[UiButton] = []
## Each row's portrait, line, bar, number, share and name, in formation order; the span's caption
## under the switch.
var portraits: Array[TextureRect] = []
var hero_lines: Array[Control] = []
var bars: Array[UiBar] = []
var value_labels: Array[Label] = []
var share_labels: Array[Label] = []
var name_labels: Array[Label] = []
var caption_label: Label
## The open hero's ability lines as shown, top first; each holds its name, its number and a bar.
var ability_lines: Array[Control] = []
## The tooltips, given by [method add_tips]; null until then.
var tip: UiTip

var _roster: VBoxContainer
var _empty: TallyParts.Waiting
var _leaders: Array[bool] = []
var _has_counts: bool = false
var _finish: SimEvent
var _simulation: Simulation
var _looks: HeroLooks
## The tick the session started at.
var _start_tick: int = 0
## What is known of the last fight: its start and end ticks (-1 for none, or while it lasts), its
## place, its monsters' kinds when the battle could be read, and every monster seen in its hits.
var _fight_start: int = -1
var _fight_end: int = -1
var _fight_place: String = ""
## The area and stage the events are in, kept in event order.
var _area: StringName = &""
var _depth: int = 1
var _fight_kinds: Array[StringName] = []
var _fight_monsters: Dictionary[int, bool] = {}
## The hero each row shows, by id.
var _row_ids: Array[int] = []
var _eased: Array[EasedValue] = []
var _goals: Array[float] = []
## The measure and span the numbers were last counted in: a change of either shows them at once.
var _counted: Vector2i = Vector2i(-1, -1)
## What the session has under the rows, which scrolls past the room above the button bar.
var _scroll: ScrollContainer
var _lists: VBoxContainer
var _quest_labels: Array[Label] = []
## The side paths' lines: two for the session, then two for each area.
var _side_labels: Array[Label] = []
## What the quests' lines and the side paths' were last made from.
var _quests_from: ShownValues = ShownValues.new()
var _side_from: ShownValues = ShownValues.new()
## The hero whose line is open, or -1; the box under each hero's line its abilities go in, the
## caption over them and the note shown on the Taken tab.
var _opened: int = -1
var _ability_boxes: Array[VBoxContainer] = []
## Whose the ability lines are: their box and the class colouring their bars.
var _lines_of: String = ""
var _caption: Label
var _note: Label


func _init() -> void:
	super()
	name = "TallyWindow"
	add_theme_constant_override(&"separation", 3)
	text = TallyText.new(self)
	measures.picked.connect(_on_chosen)
	spans.picked.connect(_on_chosen)


## Call once, before the first advance. [param world] may be null (nothing is counted then).
func setup(simulation: Simulation, world: World) -> void:
	_simulation = simulation
	_looks = HeroPortrait.follow(world, portraits, _row_ids, simulation.party)
	_start_tick = simulation.tick
	tally.start_tick = _start_tick
	_area = simulation.expedition.place
	_depth = simulation.expedition.depth
	tally.side_paths.area = _area
	_build()
	if world != null:
		world.listeners.hear(_on_sim_event)
		_join_fight()
	advance(0.0)


## Goes on with [param kept], the counting of the window before this one, which has heard all that
## happened since. Call after [method setup]. Of a last fight that is over, this window knows
## neither the monsters nor the place, so its amounts go; the fight under way is told whole.
func take_up(kept: Tally) -> void:
	tally = kept
	_start_tick = kept.start_tick
	if _fight_start < 0:
		tally.forget_last_fight()


## Gives the tabs, the switch and each hero's line their tooltips, once, in the tally's window.
func add_tips(tips: UiTip) -> void:
	tip = tips
	var keys: String = "%s change tab." % KeyBook.label(&"tabs")
	for i: int in tab_buttons.size():
		tip.attach(tab_buttons[i], "%s; %s" % [TAB_TIPS[i].trim_suffix("."), keys])
	for i: int in span_buttons.size():
		tip.attach(span_buttons[i], SPAN_TIPS[i])
	for line: Control in hero_lines:
		tip.attach(line, ROW_TIP)


## Brings its lines up to date, eases the lines and rolls the numbers. Called every frame by the
## HUD; tests call it. The lines are worded only when something they show has changed.
func advance(delta: float) -> void:
	if _simulation == null:
		return
	# After this frame's events: the next frame's are heard from here on.
	_area = _simulation.expedition.place
	_depth = _simulation.expedition.depth
	if not is_open():
		return
	if text.changed():
		_refresh()
	text.show_caption(false)
	for i: int in _eased.size():
		_eased[i].advance(_goals[i], delta)
		bars[i].fraction = _eased[i].value
		bars[i].visible = _eased[i].value > 0.0
	text.roll(delta)
	if not _has_counts and not value_labels.is_empty() and value_labels[0].visible:
		_show_empty(not _bars_visible())
	if _finish != null:
		_mark_finish()
		_finish = null


## Opens the line of the hero with id [param hero_id], or closes it if it is open.
func open_hero(hero_id: int) -> void:
	_opened = -1 if _opened == hero_id else hero_id
	if is_open():
		_refresh()


## The hero whose line is open, or -1.
func opened_hero() -> int:
	return _opened


## The fraction of its line the hero's bar is easing toward: its number over the largest number.
func bar_goal(hero_id: int) -> float:
	var index: int = _index(hero_id)
	return _goals[index] if index >= 0 else 0.0


## The fraction of its line the hero's bar shows this frame.
func bar_fraction(hero_id: int) -> float:
	var index: int = _index(hero_id)
	return bars[index].fraction if index >= 0 else 0.0


## The width of the abilities' name column ([method TallyText.ability_name_width]).
func ability_name_width() -> int:
	return TallyText.ability_name_width()


## An ability's bar [param height] UI pixels tall: a tube in [param tint], its hero's class's.
static func class_bar(tint: StringName, height: int) -> UiBar:
	return UiBar.new(tint, &"", height)


static func _values_of(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed


func _shown() -> void:
	if _simulation == null:
		return
	text.changed()
	_counted = Vector2i(-1, -1)
	_refresh()
	text.show_caption(true)
	for i: int in _eased.size():
		_eased[i].snap(_goals[i])
	advance(0.0)


# --- Counting ------------------------------------------------------------------


func _on_sim_event(event: SimEvent) -> void:
	text.observe(event)
	match event.kind:
		SimEvent.Kind.DEPTH_CHANGED, SimEvent.Kind.PARTY_REVIVED:
			_depth = event.amount
		SimEvent.Kind.AREA_CHANGED:
			var ids: Array[StringName] = Content.area_ids()
			if event.amount >= 0 and event.amount < ids.size():
				_area = ids[event.amount]
		SimEvent.Kind.ENCOUNTER_STARTED:
			_finish = null
			_fight_start = event.tick
			_fight_end = -1
			# The fight under way is where the party is; one heard late (the party may have gone
			# on, even to another area) is where the events had it then.
			var battle: Battle = _simulation.expedition.battle
			var current: bool = battle != null and battle.tick == event.tick
			var stage: int = _simulation.expedition.depth if current else _depth
			_fight_place = PlaceText.of(
				_area if not current else _simulation.expedition.place, stage
			)
			_fight_kinds = Tally.kinds_fought(_simulation.expedition, event.amount)
			_fight_monsters.clear()
		SimEvent.Kind.ENCOUNTER_ENDED:
			_fight_end = event.tick
			if is_open():
				_finish = event
		SimEvent.Kind.HERO_FIELDED:
			_follow_party()
		SimEvent.Kind.HIT, SimEvent.Kind.HEALED:
			for id: int in [event.source_id, event.target_id]:
				if id >= Expedition.FIRST_MONSTER_ID:
					_fight_monsters[id] = true


## Made while the party is fighting (the game opened or returned to mid-fight), the tally takes the
## fight under way as begun, from the tick it began, as if it had heard it start.
func _join_fight() -> void:
	var e: Expedition = _simulation.expedition
	var room: LabyrinthChamber = e.chamber()
	if e.state != Expedition.State.FIGHTING or e.battle == null or room == null:
		return
	var began: int = maxi(0, _simulation.tick - e.battle.tick)
	_on_sim_event(SimEvent.new(SimEvent.Kind.ENCOUNTER_STARTED, began, -1, -1, room.index))


# --- Building ------------------------------------------------------------------


func _build() -> void:
	var tabs: HBoxContainer = _button_row("Tabs")
	for i: int in TAB_NAMES.size():
		var tab := UiButton.new(TAB_NAMES[i])
		tab.quiet = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.name = "%sTab" % TAB_NAMES[i]
		tab.pressed.connect(measures.choose.bind(i))
		tabs.add_child(tab)
		tab_buttons.append(tab)
	var rule := ColorRect.new()
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.color = UiColours.colour(UiColours.EDGE)
	rule.custom_minimum_size.y = 1
	add_child(rule)
	var switch: HBoxContainer = _button_row("Spans")
	switch.custom_minimum_size.x = WIDTH
	for i: int in SPAN_NAMES.size():
		var button := UiButton.new(SPAN_NAMES[i])
		button.name = "%sSpan" % SPAN_NAMES[i].replace(" ", "")
		button.quiet = true
		button.pressed.connect(spans.choose.bind(i))
		switch.add_child(button)
		span_buttons.append(button)
	# The caption takes the window's width and never widens it.
	caption_label = UiText.label("", UiColours.SOFT)
	caption_label.name = "Fight"
	caption_label.clip_text = true
	caption_label.add_theme_stylebox_override(&"normal", text.caption_box)
	caption_label.custom_minimum_size.x = WIDTH
	caption_label.resized.connect(text.show_caption.bind(true))
	add_child(caption_label)
	var body: HBoxContainer = _button_row("Party")
	_roster = VBoxContainer.new()
	_roster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roster.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roster.add_theme_constant_override(&"separation", 3)
	body.add_child(_roster)
	_empty = TallyParts.Waiting.new()
	body.add_child(_empty)
	for hero: Hero in _simulation.party.heroes:
		_build_hero(hero)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_lists = VBoxContainer.new()
	_lists.add_theme_constant_override(&"separation", 3)
	_lists.minimum_size_changed.connect(_fit)
	_scroll.add_child(_lists)
	for i: int in _simulation.party.heroes.size() + Content.microskill_ids().size():
		var line: Label = UiText.label("", UiColours.SOFT)
		line.name = "Quests%d" % i
		_lists.add_child(line)
		_quest_labels.append(line)
	for i: int in 2 * (1 + Content.area_ids().size()):
		# What was counted, then what it paid: the gain in gold.
		var line: Label = UiText.label("", UiColours.BONE if i % 2 == 0 else UiColours.GOLD)
		line.name = "SidePaths%d" % i
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = WIDTH
		_lists.add_child(line)
		_side_labels.append(line)
	_caption = UiText.label("", UiColours.SOFT)
	_caption.name = "ByAbility"
	_note = UiText.label(TAKEN_NOTE, UiColours.SOFT)
	_note.name = "TakenNote"
	if not _ability_boxes.is_empty():
		_ability_boxes[0].add_child(_caption)
		_ability_boxes[0].add_child(_note)
	_light()


func _bars_visible() -> bool:
	for bar: UiBar in bars:
		if bar.visible:
			return true
	return false


func _show_empty(empty: bool) -> void:
	var waiting: bool = empty and _index(_opened) < 0
	_empty.visible = waiting
	_roster.visible = not waiting
	caption_label.visible = not waiting
	if empty:
		_empty.say(TallyText.empty_words(self))
	if not value_labels.is_empty() and value_labels[0].visible == empty:
		for i: int in value_labels.size():
			value_labels[i].visible = not empty
			share_labels[i].visible = not empty


func _draw_crown(i: int) -> void:
	if _leaders[i]:
		TallyParts.draw_crown(portraits[i])


func _mark_finish() -> void:
	var layer: UiRoot = _layer()
	if layer == null or layer.moment == null:
		return
	for i: int in _leaders.size():
		if _leaders[i]:
			layer.moment.burst(portraits[i], _finish, true, true)


func _hidden() -> void:
	_finish = null


func _button_row(row_name: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = row_name
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 2)
	add_child(row)
	return row


## Each row shows the hero now going down at its place: its portrait, name and bar's colours.
func _follow_party() -> void:
	var heroes: Array[Hero] = _simulation.party.heroes
	for i: int in mini(heroes.size(), _row_ids.size()):
		var hero: Hero = heroes[i]
		if _row_ids[i] == hero.id:
			continue
		_row_ids[i] = hero.id
		hero_lines[i].name = "Hero%d" % hero.id
		HeroPortrait.dress(portraits[i], hero, _looks)
		name_labels[i].text = hero.def().display_name
		WindowText.set_colour(name_labels[i], ClassTint.of(hero))
		bars[i].fill = ClassTint.of(hero)
		_eased[i].snap(0.0)
		_counted = Vector2i(-1, -1)
	if is_open():
		_refresh()


## A press on row [param row]'s line opens the line of the hero now in it.
func _open_row(row: int) -> void:
	if row < _row_ids.size():
		open_hero(_row_ids[row])


## Hero [param hero]'s line, clickable, and the box its abilities open in under it.
func _build_hero(hero: Hero) -> void:
	var made: TallyParts.Row = TallyParts.hero_row(hero, _looks, _roster)
	made.line.pressed.connect(_open_row.bind(hero_lines.size()))
	made.portrait.draw.connect(_draw_crown.bind(portraits.size()))
	_row_ids.append(hero.id)
	hero_lines.append(made.line)
	_leaders.append(false)
	portraits.append(made.portrait)
	name_labels.append(made.name)
	value_labels.append(made.value)
	share_labels.append(made.share)
	bars.append(made.bar)
	_eased.append(EasedValue.new(HeroFrameView.EASE_SECONDS))
	_goals.append(0.0)
	_ability_boxes.append(made.box)


# --- Showing -------------------------------------------------------------------


## A measure or a span was chosen: its button is lit and the bars ease to it.
func _on_chosen() -> void:
	_light()
	if is_open():
		_refresh()
		text.show_caption(true)


## Lights the open tab and the chosen side of the switch.
func _light() -> void:
	for i: int in tab_buttons.size():
		tab_buttons[i].lit = i == measures.chosen()
	for i: int in span_buttons.size():
		span_buttons[i].lit = i == spans.chosen()


## Brings every line and line goal up to date with the tally. A change of measure or span shows
## the new numbers at once; a number that changes otherwise rolls to its new value.
func _refresh() -> void:
	var heroes: Array[Hero] = _simulation.party.heroes
	var measure: Tally.Measure = measures.chosen() as Tally.Measure
	var span: Tally.Span = spans.chosen() as Tally.Span
	var counted := Vector2i(measure, span)
	var amounts: Array[int] = []
	var largest: int = 0
	for hero: Hero in heroes:
		var amount: int = tally.value(hero.id, measure, span)
		amounts.append(amount)
		largest = maxi(largest, amount)
	_has_counts = largest > 0
	var percents: Array[int] = Tally.percents(amounts)
	for i: int in mini(heroes.size(), name_labels.size()):
		_goals[i] = float(amounts[i]) / largest if largest > 0 else 0.0
		var leading: bool = largest > 0 and amounts[i] == largest
		if _leaders[i] != leading:
			_leaders[i] = leading
			portraits[i].queue_redraw()
		text.count_row(i, amounts[i], counted != _counted)
		WindowText.set_text(share_labels[i], "%d%%" % percents[i])
		(hero_lines[i] as HeroLine).opened = heroes[i].id == _opened
	_counted = counted
	_show_empty(not _has_counts and not _bars_visible())
	TallyText.show_quests(_quest_labels, _quests_from, self)
	_side_from.begin()
	_side_from.see(tally.side_paths.changes)
	_side_from.see(span)
	if _side_from.changed():
		TallyText.show_lines(_side_labels, text.side_path_lines())
	_scroll.visible = _quest_labels[0].visible or _side_labels[0].visible
	_refresh_abilities()
	_fit()


func _fit() -> void:
	_fit_scroll(_scroll, _lists.get_combined_minimum_size().y)


## Shows the open hero's abilities under its line for the open tab, or hides them.
func _refresh_abilities() -> void:
	var heroes: Array[Hero] = _simulation.party.heroes
	var at: int = _index(_opened)
	for i: int in _ability_boxes.size():
		(_ability_boxes[i].get_parent() as Control).visible = i == at
	if at < 0:
		return
	# The caption and the note always stand in a box, the open hero's, so neither is orphaned.
	var box: VBoxContainer = _ability_boxes[at]
	if _caption.get_parent() != box:
		_caption.reparent(box)
		_note.reparent(box)
	box.move_child(_caption, 0)
	box.move_child(_note, 1)
	var measure: Tally.Measure = measures.chosen() as Tally.Measure
	_caption.text = "%s by ability" % TAB_NAMES[measure]
	_note.visible = measure == Tally.Measure.TAKEN
	_note.text = TAKEN_NOTE
	var shown: Array[String] = []
	var amounts: Dictionary[String, int] = {}
	if not _note.visible:
		amounts = tally.by_ability(_opened, measure, spans.chosen() as Tally.Span)
		shown = TallyText.ability_names(amounts)
	if shown.is_empty() and not _note.visible:
		_note.text = "None yet"
		_note.visible = true
	# The lines stay from frame to frame and are only filled in again; they are made afresh only
	# when how many there are, or whose they are, changes (so the window does not refit every
	# frame).
	var tint: StringName = ClassTint.of(heroes[at])
	var whose: String = "%s %s" % [box.get_instance_id(), tint]
	if shown.size() != ability_lines.size() or whose != _lines_of:
		_make_ability_lines(box, shown.size(), tint)
		_lines_of = whose
	var largest: int = 0
	for named: String in shown:
		largest = maxi(largest, amounts[named])
	for i: int in shown.size():
		var labels: Array[Node] = ability_lines[i].find_children("*", "Label", true, false)
		(labels[0] as Label).text = shown[i]
		(labels[1] as Label).text = UiFormat.group_thousands(amounts[shown[i]])
		var bar: UiBar = ability_lines[i].find_children("*", "UiBar", true, false)[0] as UiBar
		bar.fraction = float(amounts[shown[i]]) / largest if largest > 0 else 0.0


## Replaces the ability lines with [param count] new ones in [param box], dim [param tint].
func _make_ability_lines(box: VBoxContainer, count: int, tint: StringName) -> void:
	for line: Control in ability_lines:
		line.get_parent().remove_child(line)
		line.queue_free()
	ability_lines.clear()
	for i: int in count:
		var line: Control = TallyParts.ability_line("", 0, 0.0, tint, ability_name_width())
		box.add_child(line)
		ability_lines.append(line)


func _index(hero_id: int) -> int:
	if _simulation == null or hero_id < 0:
		return -1
	var heroes: Array[Hero] = _simulation.party.heroes
	for i: int in mini(heroes.size(), _goals.size()):
		if heroes[i].id == hero_id:
			return i
	return -1


## A hero's line: a click opens or closes its abilities. It lights under the mouse and while open.
class HeroLine:
	extends PanelContainer

	## A left click.
	signal pressed

	## True while its abilities are open.
	var opened: bool = false:
		set(value):
			if opened != value:
				opened = value
				_restyle()

	var _hovered: bool = false
	var _held: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_restyle()

	func _gui_input(event: InputEvent) -> void:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button == null or button.button_index != MOUSE_BUTTON_LEFT:
			return
		accept_event()
		_held = button.pressed
		_restyle()
		if _held:
			pressed.emit()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_ENTER or what == NOTIFICATION_MOUSE_EXIT:
			_hovered = what == NOTIFICATION_MOUSE_ENTER
			_restyle()
		elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
			_held = false
			_hovered = false
			_restyle()

	## The names of the line's fill and its border: [code]mid[/code] with an [code]edge[/code]
	## border under the mouse and while open, else a panel's fill and no border.
	func box_colours() -> Array[StringName]:
		if _hovered or opened:
			return [UiColours.MID, UiColours.EDGE]
		return [UiColours.FILL, UiColours.FILL]

	func _restyle() -> void:
		var colours: Array[StringName] = box_colours()
		var pad: int = 2 if colours[0] == colours[1] else 1
		var box: StyleBoxFlat = UiTheme.box(colours[0], colours[1], pad, pad)
		var shift: int = 1 if _held else -int(_hovered)
		box.content_margin_top = 3 + shift
		box.content_margin_bottom = 3 - shift
		add_theme_stylebox_override(&"panel", box)

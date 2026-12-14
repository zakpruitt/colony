class_name TallyWindow
extends WindowContent
## The party tally as a window on the UI layer, in the manner of a damage
## meter: the tabs for Damage, Healing and Taken; under them the Last fight / Session switch as
## two quiet buttons with the span's caption in [code]soft[/code] at the right of their row (which
## fight, or the session; cut with [code]...[/code] where it would pass the window, whole in its
## tooltip); then one row per hero going down, in formation
## order (they follow a change of the four; a portrait is the class the hero looks like): its
## 16x16 portrait, its name bold in its class's colour, its number in plain [code]bone[/code]
## right-aligned in a column and its share in [code]soft[/code], over a 2-pixel line in the
## class's colour on [code]mid[/code] as long as the hero's share of the largest. When a number
## changes the line eases over [constant HeroFrameView.EASE_SECONDS] and the number rolls over
## [constant ROLL_SECONDS]; a number of 0 is [code]faint[/code], with no line. Under them the
## session span lists the quests of each hero who has done any, then the side paths: the gates
## and caches opened and what the caches paid, for the session and for each area
## ([method TallyText.side_path_rows]). In a frame where nothing it shows changes it words
## nothing, and a row is drawn again only when what it shows changes.
##
## Clicking a hero's line opens its abilities under it, indented, each with a thin
## bar: the open tab's measure by what dealt or gave it ("Whirlwind 412", "Strikes 950"), largest
## first. A second click closes it.
## [kbd]Q[/kbd] and [kbd]E[/kbd] change tab while the tally is the front window ([WindowKeys]
## hears them); the tabs' tooltips say so.
##
## The counting is a [Tally] fed every event the world tells of, open or not, from the moment the
## HUD is made: after time away the HUD is made only once the replay is over, so the time
## away adds nothing. It changes nothing in the simulation. Its [StatusBook] also gives the hero
## frames their statuses ([method TallyText.status_line]).

## The window's id and title (its key is its entry's, in [WindowBook]).
const ID: StringName = &"tally"
const TITLE: String = "Party tally"
## The tab names, in [enum Tally.Measure] order, and the switch's, in [enum Tally.Span] order.
const TAB_NAMES: Array[String] = ["Damage", "Healing", "Taken"]
const SPAN_NAMES: Array[String] = ["Last fight", "Session"]
## The tooltip of each tab and of each side of the switch, in the same orders.
## A blow's whole size is what the events carry, so Damage and Taken include overkill.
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
const BAR_HEIGHT: int = 2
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
## beside the switch, and the whole of what it says ([method TallyText.fight_text]).
var portraits: Array[TextureRect] = []
var hero_lines: Array[Control] = []
var bars: Array[UiBar] = []
var value_labels: Array[Label] = []
var share_labels: Array[Label] = []
var name_labels: Array[Label] = []
var caption_label: Label
var caption_whole: String = ""
## The open hero's ability lines as shown, top first; each holds its name, its number and a bar.
var ability_lines: Array[Control] = []
## The tooltips, given by [method add_tips]; null until then.
var tip: UiTip

var _simulation: Simulation
## The tick the HUD started counting at: the session's start.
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
## Each row's number as it rolls, the number it rolls to, and the whole number it shows.
var _rolls: Array[EasedValue] = []
var _amounts: Array[int] = []
var _numbers: Array[int] = []
## The measure and span the numbers were last counted in: a change of either shows the new
## numbers at once, where a number that grows rolls.
var _counted: Vector2i = Vector2i(-1, -1)
## What the rows and lines were last made from, and what the caption was.
var _seen: ShownValues = ShownValues.new()
var _caption_from: ShownValues = ShownValues.new()
## The caption's padding: its line as far down its row as the switch's words are on theirs.
var _caption_box: StyleBoxEmpty = StyleBoxEmpty.new()
var _quest_labels: Array[Label] = []
## The side paths' lines: two for the session, then two for each area.
var _side_labels: Array[Label] = []
## What those lines were last made from: the side paths' count of changes, and the span.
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
	_start_tick = simulation.tick
	_area = simulation.expedition.place
	_depth = simulation.expedition.depth
	tally.side_paths.area = _area
	_build()
	if world != null:
		world.listeners.hear(_on_sim_event)
		_join_fight()
	advance(0.0)


## Gives the tabs, the switch and each hero's line their tooltips. Call once, after the tally is in
## its window.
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
	if _changed():
		_refresh()
	if _caption_changed():
		_show_caption()
	for i: int in _eased.size():
		_eased[i].advance(_goals[i], delta)
		bars[i].fraction = _eased[i].value
		_rolls[i].advance(float(_amounts[i]), delta)
		_show_number(i, roundi(_rolls[i].value))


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


## The width of the abilities' name column: the longest ability name in the data, or
## the longest of the other names a line can have, whichever is wider.
func ability_name_width() -> int:
	var widest: int = UiText.width("Others")
	for id: StringName in Content.ability_ids():
		var ability: AbilityDef = Content.ability(id)
		widest = maxi(widest, UiText.width(ability.display_name))
	for named: String in [AbilityCredit.STRIKES, AbilityCredit.HEALS]:
		widest = maxi(widest, UiText.width(named))
	for kind: int in AbilityEffect.Status.size():
		widest = maxi(widest, UiText.width(ShownStatus.status_name(kind)))
	return widest


## An ability's bar [param height] UI pixels tall: a tube in the UI colour [param tint], its
## hero's class's.
static func class_bar(tint: StringName, height: int) -> UiBar:
	return UiBar.new(tint, &"", height)


static func _values_of(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed


func _shown() -> void:
	if _simulation == null:
		return
	_changed()
	_refresh()
	_caption_changed()
	_show_caption()
	for i: int in _eased.size():
		_eased[i].snap(_goals[i])
		bars[i].fraction = _goals[i]
		_snap_number(i)


## True when anything the lines show differs from the last look: the choices, the open hero, the
## heroes and their numbers, their quests and the side paths.
func _changed() -> bool:
	var measure: Tally.Measure = measures.chosen() as Tally.Measure
	var span: Tally.Span = spans.chosen() as Tally.Span
	_seen.begin()
	_seen.see(measures.chosen())
	_seen.see(spans.chosen())
	_seen.see(_opened)
	for hero: Hero in _simulation.party.heroes:
		_seen.see(hero.id)
		_seen.see(tally.value(hero.id, measure, span))
		_seen.see(tally.quests(hero.id))
	_seen.see(tally.side_paths.changes)
	return _seen.changed()


## True when anything the caption says differs from the last look: the span, the fight, its
## monsters and its whole seconds, or the session's.
func _caption_changed() -> bool:
	var span: int = spans.chosen()
	_caption_from.begin()
	_caption_from.see(span)
	_caption_from.see(_fight_start)
	_caption_from.see(_fight_end)
	_caption_from.see(_fight_monsters.size())
	var lasts: int = 0
	if _fight_start >= 0 and _fight_end < 0:
		lasts = roundi(GamePace.real_of_ticks(_simulation.tick - _fight_start))
	_caption_from.see(lasts)
	if span == Tally.Span.SESSION:
		_caption_from.see(tally.fights())
		_caption_from.see(floori(GamePace.real_of_ticks(_simulation.tick - _start_tick)))
	return _caption_from.changed()


## Words the span's caption.
func _show_caption() -> void:
	caption_whole = text.fight_text()
	_fit_caption()


## Shows the caption cut to the room its row leaves it, on the switch's line of words, with the
## whole of it in its tooltip.
func _fit_caption() -> void:
	var top: float = span_buttons[0].name_rect().position.y
	if _caption_box.content_margin_top != top:
		_caption_box.content_margin_top = top
	WindowText.set_text(caption_label, TallyText.cut(caption_whole, caption_label.size.x))
	if tip != null:
		tip.attach(caption_label, caption_whole)


## Shows row [param row]'s number as [param shown]: [code]faint[/code] while the hero has none.
func _show_number(row: int, shown: int) -> void:
	if _numbers[row] == shown:
		return
	_numbers[row] = shown
	value_labels[row].text = UiFormat.group_thousands(shown)
	var none: bool = shown == 0 and _amounts[row] == 0
	WindowText.set_colour(value_labels[row], UiColours.FAINT if none else UiColours.BONE)


## Shows row [param row]'s number at once, as counted.
func _snap_number(row: int) -> void:
	_rolls[row].snap(float(_amounts[row]))
	_show_number(row, _amounts[row])


# --- Counting ------------------------------------------------------------------


func _on_sim_event(event: SimEvent) -> void:
	tally.observe(event)
	match event.kind:
		SimEvent.Kind.DEPTH_CHANGED, SimEvent.Kind.PARTY_REVIVED:
			_depth = event.amount
		SimEvent.Kind.AREA_CHANGED:
			var ids: Array[StringName] = Content.area_ids()
			if event.amount >= 0 and event.amount < ids.size():
				_area = ids[event.amount]
		SimEvent.Kind.ENCOUNTER_STARTED:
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
			_fight_kinds = _battle_kinds(event.amount)
			_fight_monsters.clear()
		SimEvent.Kind.ENCOUNTER_ENDED:
			_fight_end = event.tick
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


## The kinds of monster in the battle in chamber [param chamber_index], if the expedition is still
## fighting there; empty if it is not.
func _battle_kinds(chamber_index: int) -> Array[StringName]:
	var kinds: Array[StringName] = []
	var e: Expedition = _simulation.expedition
	var room: LabyrinthChamber = e.chamber()
	if e.state != Expedition.State.FIGHTING or e.battle == null or room == null:
		return kinds
	if room.index != chamber_index:
		return kinds
	for monster: Combatant in e.battle.monsters:
		kinds.append(monster.def_id)
	return kinds


# --- Building ------------------------------------------------------------------


func _build() -> void:
	var tabs: HBoxContainer = _button_row("Tabs")
	for i: int in TAB_NAMES.size():
		var tab := UiButton.new(TAB_NAMES[i])
		tab.name = "%sTab" % TAB_NAMES[i]
		tab.pressed.connect(measures.choose.bind(i))
		tabs.add_child(tab)
		tab_buttons.append(tab)
	var switch: HBoxContainer = _button_row("Spans")
	switch.custom_minimum_size.x = WIDTH
	for i: int in SPAN_NAMES.size():
		var button := UiButton.new(SPAN_NAMES[i])
		button.name = "%sSpan" % SPAN_NAMES[i].replace(" ", "")
		button.quiet = true
		button.pressed.connect(spans.choose.bind(i))
		switch.add_child(button)
		span_buttons.append(button)
	# The caption takes what the switch leaves of the row and never widens the window.
	caption_label = UiText.label("", UiColours.SOFT)
	caption_label.name = "Fight"
	caption_label.clip_text = true
	caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caption_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	caption_label.add_theme_stylebox_override(&"normal", _caption_box)
	caption_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption_label.size_flags_vertical = Control.SIZE_FILL
	caption_label.resized.connect(_fit_caption)
	switch.add_child(caption_label)
	for hero: Hero in _simulation.party.heroes:
		_build_hero(hero)
	for hero: Hero in _simulation.party.heroes:
		var line: Label = UiText.label("", UiColours.SOFT)
		line.name = "Quests%d" % hero.id
		line.visible = false
		add_child(line)
		_quest_labels.append(line)
	for i: int in 2 * (1 + Content.area_ids().size()):
		# What was counted, then what it paid: the gain in gold.
		var line: Label = UiText.label("", UiColours.BONE if i % 2 == 0 else UiColours.GOLD)
		line.name = "SidePaths%d" % i
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = WIDTH
		line.visible = false
		add_child(line)
		_side_labels.append(line)
	_caption = UiText.label("", UiColours.SOFT)
	_caption.name = "ByAbility"
	_note = UiText.label(TAKEN_NOTE, UiColours.SOFT)
	_note.name = "TakenNote"
	if not _ability_boxes.is_empty():
		_ability_boxes[0].add_child(_caption)
		_ability_boxes[0].add_child(_note)
	_light()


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
		portraits[i].texture = _portrait(hero)
		name_labels[i].text = hero.def().display_name
		WindowText.set_colour(name_labels[i], ClassTint.of(hero))
		bars[i].fill = ClassTint.of(hero)
		_eased[i].snap(0.0)
		_amounts[i] = tally.value(hero.id, measures.chosen() as Tally.Measure, spans.chosen())
		_snap_number(i)
	if is_open():
		_refresh()


## The picture of [param hero]'s row: the class it looks like.
static func _portrait(hero: Hero) -> Texture2D:
	return HeroPortrait.of(hero.def().look())


## A press on row [param row]'s line opens the line of the hero now in it.
func _open_row(row: int) -> void:
	if row < _row_ids.size():
		open_hero(_row_ids[row])


## Hero [param hero]'s line, clickable, and the box its abilities open in under it.
func _build_hero(hero: Hero) -> void:
	var line := HeroLine.new()
	line.name = "Hero%d" % hero.id
	line.pressed.connect(_open_row.bind(hero_lines.size()))
	_row_ids.append(hero.id)
	add_child(line)
	hero_lines.append(line)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 5)
	line.add_child(row)
	var portrait := TextureRect.new()
	portrait.name = "Portrait%d" % hero.id
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	portrait.custom_minimum_size = PORTRAIT
	portrait.texture = _portrait(hero)
	row.add_child(portrait)
	portraits.append(portrait)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 1)
	row.add_child(column)
	var words := HBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override(&"separation", 6)
	column.add_child(words)
	var hero_name: Label = UiText.label(hero.def().display_name, ClassTint.of(hero), true)
	hero_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(hero_name)
	name_labels.append(hero_name)
	var value: Label = UiText.label("0", UiColours.FAINT)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.custom_minimum_size.x = UiText.width(LONGEST_NUMBER)
	words.add_child(value)
	value_labels.append(value)
	var share: Label = UiText.label("0%", UiColours.SOFT)
	share.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	share.custom_minimum_size.x = UiText.width("100%")
	words.add_child(share)
	share_labels.append(share)
	# The line stands in a holder of its height, so a row with no line keeps its height.
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size.y = BAR_HEIGHT
	column.add_child(holder)
	var bar := UiBar.new(ClassTint.of(hero), &"", BAR_HEIGHT)
	bar.thin = true
	bar.custom_minimum_size.y = BAR_HEIGHT
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.visible = false
	holder.add_child(bar)
	bars.append(bar)
	_eased.append(EasedValue.new(HeroFrameView.EASE_SECONDS))
	_goals.append(0.0)
	_rolls.append(EasedValue.new(ROLL_SECONDS))
	_amounts.append(0)
	_numbers.append(0)
	var indent := MarginContainer.new()
	indent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	indent.add_theme_constant_override(&"margin_left", INDENT)
	indent.add_theme_constant_override(&"margin_bottom", 3)
	indent.visible = false
	add_child(indent)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 1)
	indent.add_child(box)
	_ability_boxes.append(box)


## One ability's line: its name, its number right-aligned, and a thin bar of [param fraction]
## in the dim of the UI colour [param tint].
func _ability_line(named: String, amount: int, fraction: float, tint: StringName) -> Control:
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 6)
	var label: Label = UiText.label(named, UiColours.SOFT)
	label.custom_minimum_size.x = ability_name_width()
	line.add_child(label)
	var value: Label = UiText.label(UiFormat.group_thousands(amount), UiColours.BONE)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.custom_minimum_size.x = UiText.width(LONGEST_NUMBER)
	line.add_child(value)
	var bar: UiBar = class_bar(tint, ABILITY_BAR_HEIGHT)
	bar.fraction = fraction
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(bar)
	return line


# --- Showing -------------------------------------------------------------------


## A measure or a span was chosen: its tab or its side of the switch is lit and the bars ease
## to it.
func _on_chosen() -> void:
	_light()
	if is_open():
		_refresh()
		_show_caption()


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
	var percents: Array[int] = Tally.percents(amounts)
	for i: int in mini(heroes.size(), name_labels.size()):
		_goals[i] = float(amounts[i]) / largest if largest > 0 else 0.0
		_amounts[i] = amounts[i]
		if counted != _counted:
			_snap_number(i)
		WindowText.set_text(share_labels[i], "%d%%" % percents[i])
		bars[i].visible = amounts[i] > 0
		(hero_lines[i] as HeroLine).opened = heroes[i].id == _opened
	_counted = counted
	# The quests: the session's, a line for each hero who has done any.
	var shown: int = 0
	for hero: Hero in heroes:
		var count: int = tally.quests(hero.id)
		if count <= 0 or span != Tally.Span.SESSION or shown >= _quest_labels.size():
			continue
		var noun: String = "quest" if count == 1 else "quests"
		_quest_labels[shown].text = "%s: %d %s" % [hero.def().display_name, count, noun]
		shown += 1
	for i: int in _quest_labels.size():
		_quest_labels[i].visible = i < shown
	_side_from.begin()
	_side_from.see(tally.side_paths.changes)
	_side_from.see(span)
	if _side_from.changed():
		var side: Array[String] = text.side_path_lines()
		for i: int in _side_labels.size():
			_side_labels[i].visible = i < side.size()
			if i < side.size():
				_side_labels[i].text = side[i]
	_refresh_abilities()


## Shows the open hero's abilities under its line for the open tab, or hides them.
func _refresh_abilities() -> void:
	var heroes: Array[Hero] = _simulation.party.heroes
	var at: int = _index(_opened)
	for i: int in _ability_boxes.size():
		(_ability_boxes[i].get_parent() as Control).visible = i == at
	if at < 0:
		return
	# The caption and the note are kept in a box always (they are never orphaned), moved to the
	# open hero's.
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


## Replaces the ability lines with [param count] new ones in [param box], with bars in the dim
## of the UI colour [param tint].
func _make_ability_lines(box: VBoxContainer, count: int, tint: StringName) -> void:
	for line: Control in ability_lines:
		line.get_parent().remove_child(line)
		line.queue_free()
	ability_lines.clear()
	for i: int in count:
		var line: Control = _ability_line("", 0, 0.0, tint)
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

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_restyle()

	func _gui_input(event: InputEvent) -> void:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button == null or button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
			return
		accept_event()
		pressed.emit()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_ENTER or what == NOTIFICATION_MOUSE_EXIT:
			_hovered = what == NOTIFICATION_MOUSE_ENTER
			_restyle()

	## The names of the line's fill and its border: [code]mid[/code] with an [code]edge[/code]
	## border under the mouse and while open, else a panel's fill and no border.
	func box_colours() -> Array[StringName]:
		if _hovered or opened:
			return [UiColours.MID, UiColours.EDGE]
		return [UiColours.FILL, UiColours.FILL]

	func _restyle() -> void:
		var colours: Array[StringName] = box_colours()
		# An open line is a pixel roomier than a closed one; under the mouse it keeps its room.
		var pad: int = 2 if opened or colours[0] == colours[1] else 1
		var box: StyleBoxFlat = UiTheme.box(colours[0], colours[1], pad, pad)
		add_theme_stylebox_override(&"panel", box)

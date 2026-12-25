class_name PetsTab
extends VBoxContainer
## The Camp window's Pets tab: a row ([PetRow]) for each pet in [method Content.pet_ids] order,
## an [code]edge[/code] hairline between rows, and at its foot how many are found
## ([code]1 of 3 found[/code]). A found pet's button takes it along with the party
## ([method Pets.field]) or sends it back; while the party is in a fight that began without that
## pet, the button's tooltip says it helps from the next fight on, as a fight keeps the pet it
## began with. A pet not found is a hint: its row names the area of its first drop and, once the
## party has opened that area, says it is a rare drop there, its tooltip which monsters drop it
## and how rarely.
##
## It hears the world's [constant SimEvent.Kind.PET_FOUND] and [constant SimEvent.Kind.PET_FIELDED]
## itself and words its rows the moment one is heard, open or not, and every frame it shows
## ([method refresh]) only when what they show changed. A pet found while the tab is not showing
## is new ([method unseen]) until the tab shows; a tab made from a save has nothing new. The words
## round a find (the banner's, the journal's, the away report's) are its statics.

## UI pixels between a row and the hairline under it (none: a row's height is its room, as an
## upgrade row's is), and above the foot.
const ROW_GAP: int = 0
const FOOT_GAP: int = 6
## What a pet taken along in a fight that began without it does.
const NEXT_FIGHT: String = "helps from the next fight on, as a fight keeps the pet it began with"

## The rows, in [method Content.pet_ids] order.
var rows: Array[PetRow] = []
var moment: UiMoment
## How many are found.
var foot: Label

var _progress: UiBar
var _complete: CheckMark
var _simulation: Simulation
var _world: World
var _tip: UiTip
## The pets found while the tab was not showing, by id.
var _unseen: Dictionary[StringName, bool] = {}
## What the rows were last worded from.
var _worded_from: ShownValues = ShownValues.new()


func _init() -> void:
	name = "PetsTab"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", ROW_GAP)


## Call once: the tab shows [param simulation]'s pets across [param width] UI pixels, and hears
## [param world]'s events (null: none).
func setup(simulation: Simulation, world: World, width: float) -> void:
	_simulation = simulation
	_world = world
	custom_minimum_size.x = width
	for id: StringName in Content.pet_ids():
		if not rows.is_empty():
			add_child(_rule())
		var row := PetRow.new(id)
		row.button.pressed.connect(_press.bind(id))
		add_child(row)
		rows.append(row)
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.custom_minimum_size.y = FOOT_GAP - ROW_GAP
	add_child(spacer)
	add_child(_rule())
	foot = WindowText.label("Found", "", UiColours.SOFT)
	var summary := HBoxContainer.new()
	summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summary.add_theme_constant_override(&"separation", 10)
	add_child(summary)
	summary.add_child(foot)
	_progress = UiBar.new(UiColours.SOFT)
	_progress.thin = true
	_progress.custom_minimum_size.x = 96
	_progress.track = UiColours.EDGE
	_progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	summary.add_child(_progress)
	_complete = CheckMark.new()
	summary.add_child(_complete)
	if world != null:
		world.listeners.hear(_on_sim_event, [SimEvent.Kind.PET_FOUND, SimEvent.Kind.PET_FIELDED])
	_word()


## Gives each row's button and each row its tooltip.
func add_tips(tips: UiTip) -> void:
	_tip = tips
	for row: PetRow in rows:
		_tip.attach(row.button, _button_tip.bind(row.pet_id))
		_tip.attach(row, _row_tip.bind(row.pet_id))


## Brings the rows up to date with the simulation, and forgets what was new: the tab shows.
## Called every frame it shows; it words only what changed.
func refresh() -> void:
	if _simulation == null:
		return
	_unseen.clear()
	_word()


## The row of pet [param id], or null.
func row_of(id: StringName) -> PetRow:
	for row: PetRow in rows:
		if row.pet_id == id:
			return row
	return null


## How many pets were found since the tab last showed.
func unseen() -> int:
	return _unseen.size()


# --- Words ---------------------------------------------------------------------


## [param found] of [param total] pets found: [code]1 of 3 found[/code].
static func found_text(found: int, total: int) -> String:
	return "%d of %d found" % [found, total]


## Where to look for pet [param pet]: [code]Something small lives in Mossy Hollow[/code] or, with
## that area [param open] to the party, how it is found: [code]A rare drop in Mossy Hollow[/code].
static func hint_text(pet: StringName, open: bool) -> String:
	var hint: String = "A rare drop in %s" if open else "Something small lives in %s"
	return hint % ResourceIcon.in_sentence(area_of(pet))


## The area of pet [param pet]'s first drop, or &"".
static func area_of(pet: StringName) -> StringName:
	var def: PetDef = Content.pet(pet)
	if def == null or def.monsters.is_empty():
		return &""
	for id: StringName in Content.area_ids():
		var area: AreaDef = Content.area(id)
		if area.guardian == def.monsters[0] or area.monsters.has(def.monsters[0]):
			return id
	return &""


## Monster [param monster] in a sentence: an area's guardian is [code]the Slime King[/code],
## any other [code]a Slime[/code] or [code]an Ogre[/code].
static func dropper(monster: StringName) -> String:
	var def: MonsterDef = Content.monster(monster)
	if def == null:
		return "a monster"
	for id: StringName in Content.area_ids():
		if Content.area(id).guardian == monster:
			return "the %s" % def.display_name
	return UiFormat.with_article(def.display_name)


## Each monster that drops pet [param pet] and how rarely, a line each:
## [code]Wraith: 1 in 1,000[/code].
static func drops_text(pet: StringName) -> String:
	var def: PetDef = Content.pet(pet)
	var lines := PackedStringArray()
	for i: int in def.monsters.size():
		var monster: MonsterDef = Content.monster(def.monsters[i])
		var odds: String = UiFormat.group_thousands(def.one_in[i])
		lines.append("%s: 1 in %s" % [monster.display_name, odds])
	return "\n".join(lines)


## The banner's line under a find of a pet [param monster] dropped:
## [code]It dropped from a Slime. Take it along at Camp.[/code]
static func banner_line(monster: StringName) -> String:
	return "It dropped from %s. Take it along at Camp." % dropper(monster)


## The journal's line for pet [param pet] found, dropped by [param monster]:
## [code]A Slime dropped Gloop![/code]
static func journal_line(pet: StringName, monster: StringName) -> String:
	var who: String = UiFormat.capital(dropper(monster))
	return "%s dropped %s!" % [who, Content.pet(pet).display_name]


## The away report's line for pet [param pet] found, dropped by [param monster]:
## [code]Found Wick, dropped by a Wraith[/code].
static func away_line(pet: StringName, monster: StringName) -> String:
	return "Found %s, dropped by %s" % [Content.pet(pet).display_name, dropper(monster)]


## The pet a [constant SimEvent.Kind.PET_FOUND] tells of, or &"".
static func pet_of(event: SimEvent) -> StringName:
	var ids: Array[StringName] = Content.pet_ids()
	return ids[event.target_id] if event.target_id >= 0 and event.target_id < ids.size() else &""


## The kind of monster that dropped the pet a [constant SimEvent.Kind.PET_FOUND] tells of, or &"".
static func dropper_of(event: SimEvent) -> StringName:
	var ids: Array[StringName] = Content.monster_ids()
	return ids[event.amount] if event.amount >= 0 and event.amount < ids.size() else &""


# --- Rows ----------------------------------------------------------------------


## Words every row and the foot, when what they show changed.
func _word() -> void:
	var pets: Pets = _simulation.pets
	var travel: AreaTravel = _simulation.expedition.travel
	_worded_from.begin()
	for row: PetRow in rows:
		_worded_from.see(pets.has(row.pet_id))
		_worded_from.see(pets.fielded == row.pet_id)
		_worded_from.see(travel.is_open(row.area))
	if not _worded_from.changed():
		return
	for row: PetRow in rows:
		var id: StringName = row.pet_id
		row.show_pet(pets.has(id), pets.fielded == id, travel.is_open(row.area))
	var found: int = pets.found().size()
	WindowText.set_text(foot, found_text(found, rows.size()))
	_progress.fraction = float(found) / rows.size()
	_complete.visible = found == rows.size()


func _press(id: StringName) -> void:
	var pets: Pets = _simulation.pets
	if not pets.has(id):
		return
	pets.field(&"" if pets.fielded == id else id)


## A found pet's button's tooltip: what a click does, whom it sends back, and, in a fight that
## began without the pet, that it helps from the next fight on.
func _button_tip(id: StringName) -> String:
	var named: String = Content.pet(id).display_name
	var fielded: StringName = _simulation.pets.fielded
	var going: bool = fielded == id
	var take: String = "Take %s down with the party" % named
	if not going and not fielded.is_empty():
		take += ", in place of %s" % Content.pet(fielded).display_name
	var battle: Battle = _simulation.expedition.battle
	if battle != null and (battle.pet == null or battle.pet.def.id != id):
		if going:
			return (
				"%s goes down with the party and %s. Click to send it back." % [named, NEXT_FIGHT]
			)
		return "%s. It %s." % [take, NEXT_FIGHT]
	if going:
		return "%s goes down with the party. Click to send it back to Camp." % named
	return take + "."


## A row's tooltip: a found pet's own line, or its row's hint for one not found and, once the
## party has opened its area, which monsters drop it and how rarely.
func _row_tip(id: StringName) -> String:
	if _simulation.pets.has(id):
		return Content.pet(id).description
	var open: bool = _simulation.expedition.travel.is_open(area_of(id))
	var hint: String = hint_text(id, open) + "."
	if not open:
		return hint
	return "%s\n%s" % [hint, drops_text(id)]


func _on_sim_event(event: SimEvent) -> void:
	if event.kind == SimEvent.Kind.PET_FOUND and not is_visible_in_tree():
		var pet: StringName = pet_of(event)
		if not pet.is_empty():
			_unseen[pet] = true
	_word()
	if moment != null and is_visible_in_tree() and _world.may_animate(event):
		var row: PetRow = row_of(pet_of(event))
		if row != null:
			moment.burst(row.icon, event)


## A one-pixel [code]edge[/code] hairline across the tab.
func _rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = UiColours.colour(UiColours.EDGE)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size.y = 1
	return line

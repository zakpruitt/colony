class_name CampBars
extends Control
## The bars standing in the camp's scene ([CampScene]) on the ground at the foot of what they
## measure: each workshop's batch in hand and each great work's next stage, each with its words
## under it, how long the trader stays, and the trip of each hero out, over the time its seat
## already says. It covers nothing and takes no mouse.

## UI pixels across a bar, its height, and from the ground to it and to the words under it.
const WIDE: float = 48.0
const SEAT_WIDE: float = 28.0
const TALL: int = 3
const DROP: float = 3.0
const WORDS_DROP: float = 8.0

## Each workshop's and great work's bar and words, by id, and each seat's bar.
var bars: Dictionary[StringName, UiBar] = {}
var words: Dictionary[StringName, Label] = {}
var seats: Array[UiBar] = []

var _simulation: Simulation
var _scene: CampScene
var _seen: Dictionary[StringName, ShownValues] = {}


func _init() -> void:
	name = "CampBars"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(simulation: Simulation, scene: CampScene) -> void:
	_simulation = simulation
	_scene = scene
	for workshop_id: StringName in scene.workshops:
		_add(workshop_id, CampProgress.light_of(Content.workshop(workshop_id)))
	for work: CampGreatWork in scene.great_works:
		_add(work.id, work.light)
	_add(CampTrader.SPOT, CampTrader.LIGHT)
	for seat: int in CampScene.SEATS:
		seats.append(_bar(UiColours.BONE, SEAT_WIDE))


## Shows each bar as the simulation has it now.
func refresh() -> void:
	var works: Works = _simulation.works
	for id: StringName in _scene.workshops:
		var share: float = CampProgress.batch(works, id)
		_show(id, share)
		if share < 0.0:
			continue
		var seen: ShownValues = _seen[id]
		seen.begin()
		seen.see(CampStrip.minutes(works.ticks_left(id)))
		if seen.changed():
			var left: float = GamePace.real_of_ticks(works.ticks_left(id))
			_word(id, UiFormat.hours_minutes(left))
	for work: CampGreatWork in _scene.great_works:
		_refresh_great_work(work.id, works)
	_refresh_trader()
	for seat: int in seats.size():
		var hero: Hero = _scene.hero_at(seat)
		var out: bool = (
			hero != null and _simulation.gathering.state_of(hero.id) == Gathering.State.OUT
		)
		if seats[seat].visible != out:
			seats[seat].visible = out
		if out:
			var gone: float = CampProgress.trip(_simulation.gathering, hero.id)
			seats[seat].fill = ClassTint.of(hero)
			seats[seat].fraction = CampProgress.in_pixels(gone, SEAT_WIDE)


## Stands every bar at the foot of what it measures, for the pan now.
func place() -> void:
	for id: StringName in bars:
		var foot: Vector2 = _scene.place_of(id)
		bars[id].position = foot + Vector2(-WIDE / 2.0, DROP)
		_place_words(id)
	for seat: int in seats.size():
		var feet: Vector2 = _scene.place_of(CampScene.SEAT_SPOTS[seat])
		seats[seat].position = feet + Vector2(-SEAT_WIDE / 2.0, DROP)


func _refresh_great_work(id: StringName, works: Works) -> void:
	var def: GreatWorkDef = Content.great_work(id)
	var stands: bool = GreatWorkPanel.seen(def, works)
	var share: float = CampProgress.stage(works, id) if stands else CampProgress.NONE
	_show(id, share)
	if share < 0.0:
		return
	var held: int = works.material(def.material)
	var seen: ShownValues = _seen[id]
	seen.begin()
	seen.see(held)
	seen.see(works.stage(id))
	if seen.changed():
		_word(id, "%d / %d" % [held, def.stage_prices[works.stage(id)]])


func _refresh_trader() -> void:
	var trader: Trader = _simulation.trader
	var id: StringName = CampTrader.SPOT
	_show(id, TradeWords.time_share(trader) if trader.is_here() else CampProgress.NONE)
	if not trader.is_here():
		return
	var seen: ShownValues = _seen[id]
	seen.begin()
	seen.see(CampStrip.minutes(trader.ticks_left()))
	if seen.changed():
		_word(id, UiFormat.hours_minutes(GamePace.real_of_ticks(trader.ticks_left())))


func _show(id: StringName, share: float) -> void:
	var shown: bool = share >= 0.0
	if bars[id].visible != shown:
		bars[id].visible = shown
		words[id].visible = shown
	if shown:
		bars[id].fraction = CampProgress.in_pixels(share, WIDE)


func _word(id: StringName, said: String) -> void:
	WindowText.set_text(words[id], said)
	_place_words(id)


func _place_words(id: StringName) -> void:
	var half: float = floorf(WindowText.ink(words[id]) / 2.0)
	words[id].position = _scene.place_of(id) + Vector2(-half, WORDS_DROP)


func _add(id: StringName, colour: StringName) -> void:
	bars[id] = _bar(colour, WIDE)
	var label: Label = WindowText.label("Words", "", UiColours.SOFT)
	label.visible = false
	add_child(label)
	words[id] = label
	_seen[id] = ShownValues.new()


func _bar(colour: StringName, wide: float) -> UiBar:
	var made := UiBar.new(colour, &"", TALL)
	made.thin = true
	made.track = UiColours.FILL
	made.size = Vector2(wide, TALL)
	made.visible = false
	add_child(made)
	return made

class_name CampBars
extends Control
## The bars standing in the camp's scene ([CampScene]) on the ground at the foot of what they
## measure: each workshop's batch in hand, each great work's next stage, how long the trader stays,
## and the trip of each hero out, over the time its seat says. Their numbers are the strip's to
## tell ([CampStrip]) and their tips'. It covers nothing and takes no mouse.

## UI pixels across a bar, its height, and from the ground to it.
const WIDE: float = 48.0
const SEAT_WIDE: float = 28.0
const TALL: int = 3
const DROP: float = 3.0

## The bar of each workshop, great work and the trader, by id, and each seat's.
var bars: Dictionary[StringName, UiBar] = {}
var seats: Array[UiBar] = []

var _simulation: Simulation
var _scene: CampScene


func _init() -> void:
	name = "CampBars"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(simulation: Simulation, scene: CampScene) -> void:
	_simulation = simulation
	_scene = scene
	for workshop_id: StringName in scene.workshops:
		bars[workshop_id] = _bar(CampProgress.light_of(Content.workshop(workshop_id)), WIDE)
	for work: CampGreatWork in scene.great_works:
		bars[work.id] = _bar(work.light, WIDE)
	bars[CampTrader.SPOT] = _bar(CampTrader.LIGHT, WIDE)
	for seat: int in CampScene.SEATS:
		seats.append(_bar(UiColours.BONE, SEAT_WIDE))


## Shows each bar as the simulation has it now.
func refresh() -> void:
	var works: Works = _simulation.works
	for id: StringName in _scene.workshops:
		_show(id, CampProgress.batch(works, id))
	for work: CampGreatWork in _scene.great_works:
		var stands: bool = GreatWorkPanel.seen(Content.great_work(work.id), works)
		_show(work.id, CampProgress.stage(works, work.id) if stands else CampProgress.NONE)
	var trader: Trader = _simulation.trader
	var here: bool = trader.is_here()
	_show(CampTrader.SPOT, TradeWords.time_share(trader) if here else CampProgress.NONE)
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
	for seat: int in seats.size():
		var feet: Vector2 = _scene.place_of(CampScene.SEAT_SPOTS[seat])
		seats[seat].position = feet + Vector2(-SEAT_WIDE / 2.0, DROP)


func _show(id: StringName, share: float) -> void:
	var shown: bool = share >= 0.0
	if bars[id].visible != shown:
		bars[id].visible = shown
	if shown:
		bars[id].fraction = CampProgress.in_pixels(share, WIDE)


func _bar(colour: StringName, wide: float) -> UiBar:
	var made := UiBar.new(colour, &"", TALL)
	made.thin = true
	made.track = UiColours.FILL
	made.size = Vector2(wide, TALL)
	made.visible = false
	add_child(made)
	return made

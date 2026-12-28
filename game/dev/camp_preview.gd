extends Node
## A development scene: the game with the Camp open over it and a full camp: as many heroes as it
## has seats for, two of them out gathering (a pennant at the seat of each, one at the fire and one
## by the kiln) and a third back with a sack at its feet. Three pets are found, the first going
## down, so two laze by the fire; every area's guardian is beaten, so the board is up and all the
## trophies stand; and the trader is here.
##
## Every [constant PHASE] seconds it moves on to the next of eight looks, so a shot each phase
## shows each:
## 1. the Upgrades tab, the camp at the fire;
## 2. the Heroes tab with everybody;
## 3. the same with the sending panel open for the first at rest, the third's haul collected;
## 4. the Works tab on the next of its works ([constant WORKS]) with nobody at camp, the camp
##    looking at it;
## 5. a hero at the fire saying a line ([CampTalk]);
## 6. another answering it;
## 7. the camp looked along to its middle;
## 8. and to its end.
## Everything in the camp is built further with each round of them ([constant STAGES]): from nothing
## in the first to its last rank, level and stage in the fifth.
##
## Run it with [code]godot --path . res://game/dev/camp_preview.tscn[/code], or shoot it with
## [code]python tools/dev.py shot --scene=res://game/dev/camp_preview.tscn --seconds=2
## --count=40[/code] (add [code]--ui-room=960x540[/code] for the small room): each shot is taken in
## the middle of a look.

## How many are recruited onto the bench: the first the game lists of those no new game starts with,
## in play or not.
const BENCH: int = CampScene.SEATS
## Who of the bench is out, and who is back.
const OUT: Array[int] = [1, 6]
const BACK: int = 2
## How many rounds of looks there are, each with everything built further than in the one before.
const STAGES: int = 5
## Seconds each look stays, and how many there are.
const PHASE: float = 2.0
const LOOKS: int = 8
## Their level, so the tooltips read as a late game's.
const LEVEL: int = 40
## The trip of those out and of the one back, the time the first have left and the haul each
## brings.
const TRIP_AREA: StringName = &"claypits"
const TRIP: StringName = &"short_trip"
const LEFT_SECONDS: float = 4320.0
const HAUL: int = 60
## Batches a workshop has fired at its last level: every finish earned.
const WELL_USED: int = 400
## A batch's ticks left while a workshop works in the preview, and the trader's: longer than it
## runs.
const LONG_TICKS: int = 1_000_000
## Firebrick in store in the preview: short of every stage but the first two.
const FIREBRICK: int = 30
## The works the Works tab shows, in turn.
const WORKS: Array[StringName] = [&"kiln", &"apothecary", &"draughts", &"beacon", &"elder_tree"]
## The pets found, the first going down with the party.
const PETS: Array[StringName] = [&"gloop", &"wick", &"singe"]
## The line said in the talking look, answered in the next.
const LINE: StringName = &"any_the_pot"
## A name, not words a player reads: the help's check of window names reads every plain string.
const NO_SAVE_PATH: StringName = &"user://camp_preview_no_save_%d.json"

var main: Main
var _time: float = -PHASE / 2.0
var _away: Array[Hero] = []
var _phase: int = -1


func _ready() -> void:
	main = (load("res://game/main.tscn") as PackedScene).instantiate() as Main
	main.name = "Main"
	# A store on a file that does not exist makes Main start a new game rather than load the
	# player's; it is dropped before Main could ever write.
	main.save_store = SaveStore.new(String(NO_SAVE_PATH) % OS.get_process_id())
	add_child(main)
	main.save_store = null
	var sim: Simulation = main.simulation
	var others: Array[StringName] = Content.hero_class_ids().filter(
		func(id: StringName) -> bool: return not Party.STARTING_CLASSES.has(id)
	)
	for class_id: StringName in others.slice(0, BENCH):
		sim.party.artifacts.append(class_id)
		var def: HeroClassDef = Content.hero_class(class_id)
		sim.party.gold = def.recruit_gold
		if def.recruit_resource != &"":
			sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
		sim.roster.recruit(class_id)
		sim.step()
	sim.drain_events()
	for hero: Hero in sim.party.roster():
		hero.level = LEVEL
	_give_trips()
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
		sim.expedition.travel.guardians_beaten[area] = true
	sim.pets.restore(PETS, PETS[0])
	var taken: Array[bool] = [false, false, false]
	sim.trader.restore(true, LONG_TICKS, Content.trade_ids().slice(0, Trader.PLACES), taken)
	main.ui.windows.open_window(ShopWindow.ID)


func _process(delta: float) -> void:
	_time += delta
	var phase: int = int(maxf(_time, 0.0) / PHASE)
	if phase == _phase:
		return
	_phase = phase
	_build(phase / LOOKS % STAGES)
	var shop: ShopWindow = main.hud.shop
	if not _away.is_empty():
		main.simulation.party.bench.append_array(_away)
		_away.clear()
	_give_trips()
	shop.advance(0.0)
	match phase % LOOKS:
		0:
			_look_along(0.0)
		1:
			shop.set_page(ShopWindow.Page.HEROES)
		2:
			shop.set_page(ShopWindow.Page.HEROES)
			main.simulation.gathering.collect(main.simulation.party.bench[BACK].id)
			main.simulation.step()
			shop.advance(0.0)
			shop.heroes.bench_cards[0].trip_button.pressed.emit()
		3:
			var work: StringName = WORKS[phase / LOOKS % WORKS.size()]
			shop.show_work(work)
			shop.campsite.show_spot(work)
			_away.append_array(main.simulation.party.bench)
			main.simulation.party.bench.clear()
		4:
			_look_along(0.0)
			shop.campsite.talk.say(0, Content.camp_talk(LINE).words)
		5:
			shop.campsite.talk.say(BACK, Content.camp_talk(LINE).reply)
		6:
			_look_along(0.5)
		7:
			_look_along(1.0)


## Two out and the third back, whatever became of their trips.
func _give_trips() -> void:
	var gathering: Gathering = main.simulation.gathering
	var bench: Array[Hero] = main.simulation.party.bench
	for i: int in OUT:
		var left: int = GamePace.ticks_in(LEFT_SECONDS)
		gathering.restore(bench[i].id, TRIP_AREA, TRIP, left, HAUL, false)
	gathering.restore(bench[BACK].id, TRIP_AREA, TRIP, 0, HAUL, true)


## Everything built as far as round [param stage]: the upgrades, the workshops, each with a batch in
## hand once it stands but at its third level, and the great works.
func _build(stage: int) -> void:
	var sim: Simulation = main.simulation
	for id: StringName in Content.upgrade_ids():
		var top: int = Content.upgrade(id).max_rank
		var ranks: Array[int] = [0, 1, ceili(top / 2.0), ceili(top / 2.0), top]
		sim.upgrades.set_rank(id, ranks[stage])
	for id: StringName in Content.workshop_ids():
		var held: int = 0 if stage == 0 or stage == 3 else 1
		sim.works.restore_workshop(id, stage, held, LONG_TICKS, WELL_USED if stage == 4 else 0)
	for id: StringName in Content.great_work_ids():
		sim.works.great.restore(id, mini(stage, Content.great_work(id).stages()))
	sim.works.restore_material(&"firebrick", FIREBRICK)


## The Upgrades tab under the camp looked along [param share] of the way.
func _look_along(share: float) -> void:
	var shop: ShopWindow = main.hud.shop
	shop.set_page(ShopWindow.Page.UPGRADES)
	shop.campsite.pan_to(shop.campsite.pan_room() * share)

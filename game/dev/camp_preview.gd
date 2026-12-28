extends Node
## A development scene: the game with the Camp open over it, three heroes recruited onto the
## bench: the first standing at the fire, the second out gathering (a pennant at its seat) and the
## third back with a sack at its feet. Every [constant PHASE] seconds it moves on to the next of
## six looks, so a shot each phase shows each: the camp with them on the Upgrades tab, the Heroes
## tab with the first one's sending panel open, the camp with no one, the first saying a line
## ([CampTalk]), the third answering it, and the camp looked along to its trophies. Three pets are
## found, the first going down, so two laze by the fire, and every area's guardian is beaten, so
## all four trophies stand.
## Every upgrade goes from none owned to rank 1 to its top with them, a step a phase
## ([constant RANKS]). The kiln stands at the next of its four levels each phase, firing for the
## first four phases and idle for the next four, then with all its finish earned
## ([constant WELL_USED]). The Beacon stands at the next of its five states each phase (the
## plot, then its four stages), with [constant FIREBRICK] in store; the apothecary stands at the
## kiln's level, brewing while the kiln fires, its marks as the kiln's. The camp with no one shows
## the Works tab, on the next of its works ([constant WORKS]) each time, the camp looking at it.
##
## Run it with [code]godot --path . res://game/dev/camp_preview.tscn[/code], or shoot it with
## [code]python tools/dev.py shot --scene=res://game/dev/camp_preview.tscn --seconds=2
## --count=6[/code] (add [code]--ui-room=960x540[/code] for the small room).

## How many are recruited onto the bench: the first in play that no new game starts with.
const BENCH: int = 3
## Every upgrade's rank in each phase, in turn: -1 for its top.
const RANKS: Array[int] = [0, 1, -1]
## Seconds each look stays.
const PHASE: float = 2.0
## Their level, so the tooltips read as a late game's.
const LEVEL: int = 40
## The trip of the one out and of the one back, the time the first has left and the haul each
## brings.
const TRIP_AREA: StringName = &"claypits"
const TRIP: StringName = &"short_trip"
const LEFT_SECONDS: float = 4320.0
const HAUL: int = 60
## A name, not words a player reads: the help's check of window names reads every plain string.
## Batches fired from the ninth phase on: every finish earned.
const WELL_USED: int = 400
## A batch's ticks left while the kiln fires in the preview: longer than it runs.
const FIRING_TICKS: int = 1_000_000
## Firebrick in store in the preview: short of every stage but the first two.
const FIREBRICK: int = 30
## The works the Works tab shows, in turn.
const WORKS: Array[StringName] = [&"kiln", &"apothecary", &"draughts", &"beacon", &"elder_tree"]
## The pets found, the first going down with the party.
const PETS: Array[StringName] = [&"gloop", &"wick", &"singe"]
## The line said in the talking look, answered in the next.
const LINE: StringName = &"any_the_pot"
## How many looks there are.
const LOOKS: int = 6
const NO_SAVE_PATH: StringName = &"user://camp_preview_no_save_%d.json"

var main: Main
var _time: float = 0.0
var _away: Array[Hero] = []
var _look: int = -1


func _ready() -> void:
	main = (load("res://game/main.tscn") as PackedScene).instantiate() as Main
	main.name = "Main"
	# A store on a file that does not exist makes Main start a new game rather than load the
	# player's; it is dropped before Main could ever write.
	main.save_store = SaveStore.new(String(NO_SAVE_PATH) % OS.get_process_id())
	add_child(main)
	main.save_store = null
	var sim: Simulation = main.simulation
	var others: Array[StringName] = Content.classes_in_play().filter(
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
	var out: int = sim.party.bench[1].id
	var back: int = sim.party.bench[2].id
	sim.gathering.restore(out, TRIP_AREA, TRIP, GamePace.ticks_in(LEFT_SECONDS), HAUL, false)
	sim.gathering.restore(back, TRIP_AREA, TRIP, 0, HAUL, true)
	sim.expedition.travel.open[&"ember_deep"] = true
	sim.expedition.travel.open[&"old_crypt"] = true
	sim.pets.restore(PETS, PETS[0])
	for area: StringName in Content.area_ids():
		sim.expedition.travel.guardians_beaten[area] = true
	main.ui.windows.open_window(ShopWindow.ID)


func _process(delta: float) -> void:
	_time += delta
	var phase: int = int(_time / PHASE)
	var rank: int = RANKS[phase % RANKS.size()]
	for id: StringName in Content.upgrade_ids():
		main.simulation.upgrades.set_rank(id, Content.upgrade(id).max_rank if rank < 0 else rank)
	var held: int = 1 if (phase / 4) % 2 == 0 else 0
	var fired: int = WELL_USED if phase >= 8 else 0
	main.simulation.works.restore_workshop(&"kiln", phase % 4 + 1, held, FIRING_TICKS, fired)
	main.simulation.works.restore_workshop(&"apothecary", phase % 4 + 1, held, FIRING_TICKS, fired)
	main.simulation.works.great.restore(&"beacon", phase % 5)
	main.simulation.works.restore_material(&"firebrick", FIREBRICK)
	var look: int = phase % LOOKS
	if look == _look:
		return
	_look = look
	var party: Party = main.simulation.party
	var shop: ShopWindow = main.hud.shop
	if look != 2 and not _away.is_empty():
		party.bench.append_array(_away)
		_away.clear()
		shop.advance(0.0)
	if look >= 3:
		_talk(look)
	elif look == 0:
		shop.set_page(ShopWindow.Page.UPGRADES)
		shop.campsite.pan_to(0.0)
	elif look == 1:
		shop.set_page(ShopWindow.Page.HEROES)
		shop.advance(0.0)
		var first: RosterCard = shop.heroes.bench_cards[0]
		first.trip_button.pressed.emit()
	elif _away.is_empty():
		var work: StringName = WORKS[(phase / 3) % WORKS.size()]
		shop.show_work(work)
		shop.campsite.show_spot(work)
		_away.append_array(party.bench)
		party.bench.clear()


## The talking looks: the first at the fire says [constant LINE], then the third answers it; then
## the camp looks along to the trophies.
func _talk(look: int) -> void:
	var shop: ShopWindow = main.hud.shop
	shop.set_page(ShopWindow.Page.UPGRADES)
	var line: CampTalkDef = Content.camp_talk(LINE)
	if look == 3:
		shop.campsite.pan_to(0.0)
		shop.campsite.talk.say(0, line.words)
	elif look == 4:
		shop.campsite.talk.say(2, line.reply)
	else:
		shop.campsite.pan_to(float(CampSpots.at(&"trophy_0") + CampSpots.at(&"trophy_3")) / 2.0)

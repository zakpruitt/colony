extends Node
## A development scene: the game with the Camp open over it, four heroes recruited onto the
## bench and standing at the fire. Every [constant PHASE] seconds the bench is taken away or given
## back, so a shot each phase shows the camp with four at the fire and with no one; and every
## upgrade goes from none owned to rank 1 to its top, a step a phase ([constant RANKS]).
##
## Run it with [code]godot --path . res://game/dev/camp_preview.tscn[/code], or shoot it with
## [code]python tools/dev.py shot --scene=res://game/dev/camp_preview.tscn --seconds=2
## --count=6[/code] (add [code]--ui-room=960x540[/code] for the small room).

## The four recruited onto the bench, in order.
const BENCH: Array[StringName] = [&"ranger", &"bard", &"tinker", &"witch_doctor"]
## Every upgrade's rank in each phase, in turn: -1 for its top.
const RANKS: Array[int] = [0, 1, -1]
## Seconds the bench stays, then stays away.
const PHASE: float = 2.0
## Their level, so the tooltips read as a late game's.
const LEVEL: int = 40
## A name, not words a player reads: the help's check of window names reads every plain string.
const NO_SAVE_PATH: StringName = &"user://camp_preview_no_save_%d.json"

var main: Main
var _time: float = 0.0
var _away: Array[Hero] = []


func _ready() -> void:
	main = (load("res://game/main.tscn") as PackedScene).instantiate() as Main
	main.name = "Main"
	# A store on a file that does not exist makes Main start a new game rather than load the
	# player's; it is dropped before Main could ever write.
	main.save_store = SaveStore.new(String(NO_SAVE_PATH) % OS.get_process_id())
	add_child(main)
	main.save_store = null
	var sim: Simulation = main.simulation
	for class_id: StringName in BENCH:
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
	main.ui.windows.open_window(ShopWindow.ID)


func _process(delta: float) -> void:
	_time += delta
	var phase: int = int(_time / PHASE)
	var showing: bool = phase % 2 == 0
	var party: Party = main.simulation.party
	var rank: int = RANKS[phase % RANKS.size()]
	for id: StringName in Content.upgrade_ids():
		main.simulation.upgrades.set_rank(id, Content.upgrade(id).max_rank if rank < 0 else rank)
	if showing and not _away.is_empty():
		party.bench.append_array(_away)
		_away.clear()
	elif not showing and _away.is_empty() and not party.bench.is_empty():
		_away.append_array(party.bench)
		party.bench.clear()

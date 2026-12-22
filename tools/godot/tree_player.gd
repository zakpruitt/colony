class_name TreePlayer
extends RefCounted
## The Elder Tree as the --works player ([RoundPlayer]) waters it, and what it counted. Of every
## tonic the store takes in it sets half aside for the tree's next stage, up to that stage's
## price, and raises the stage at the look that finds the price set aside. A draught is poured
## only from the rest.

const TREE: StringName = &"elder_tree"

## False under --no-tree and --no-round: nothing is set aside or raised.
var playing: bool = true
## The real hours each stage was raised, null until it is.
var stages: Array = []
## The tonics given to the tree.
var given: int = 0
## Half tonics set aside for the next stage.
var _halves: int = 0


func _init(plays: bool) -> void:
	playing = plays
	stages.resize(Content.great_work(TREE).stages())


## Sets aside the tree's share of [param count] tonics taken in.
func save_from(count: int) -> void:
	if playing:
		_halves += count


## The tonics set aside for [param sim]'s next stage; 0 with none left.
func aside(sim: Simulation) -> int:
	var price: int = _price(sim)
	return mini(_halves / 2, price) if playing and price > 0 else 0


## Asks for the next stage when its price is set aside and held.
func play(sim: Simulation) -> void:
	var price: int = _price(sim)
	if price > 0 and aside(sim) >= price and sim.works.can_raise(TREE):
		sim.works.raise(TREE)


## Counts [param event], heard at [param hours] real hours.
func hear(event: SimEvent, hours: float) -> void:
	if event.kind != SimEvent.Kind.GREAT_WORK_RAISED:
		return
	if Content.great_work_ids()[event.source_id] != TREE:
		return
	stages[event.amount - 1] = hours
	var price: int = Content.great_work(TREE).stage_prices[event.amount - 1]
	given += price
	_halves -= price * 2


func tell(summary: Dictionary) -> void:
	summary["tree_stages"] = stages
	summary["tree_tonics"] = given


## The next stage's price; 0 once every stage is raised.
static func _price(sim: Simulation) -> int:
	var def: GreatWorkDef = Content.great_work(TREE)
	var stage: int = sim.works.stage(TREE)
	return def.stage_prices[stage] if stage < def.stages() else 0

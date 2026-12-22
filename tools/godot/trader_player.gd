class_name TraderPlayer
extends RefCounted
## The camp's trader as the --works player ([RoundPlayer]) deals with him at each look, and what
## it counted. It takes an offer that gives a material when what is left over still covers the
## next batch of every built workshop, the next draught, and nine tenths of the gold; firebrick
## it gives only once every great work is finished; and an offer that gives a resource or gold
## only out of more than [constant PLENTY].

## A resource above this is left over.
const PLENTY: int = 1000

## False under --no-trader and --no-round: no trade.
var playing: bool = true
## The trades taken, by id, those never taken left out.
var trades: Dictionary[String, int] = {}
## What he gave of each material, by id, and the gold.
var materials: Dictionary[String, int] = {}
## What he was given of each material, by id.
var paid: Dictionary[String, int] = {}
var gold: int = 0
## A great work this player never raises (--no-tree): nothing is kept back for it. Empty for none.
var never: StringName = &""


func _init(plays: bool) -> void:
	playing = plays
	for id: StringName in Content.material_ids():
		materials[String(id)] = 0
		paid[String(id)] = 0


## Asks for each offer worth taking.
func play(sim: Simulation) -> void:
	if not playing:
		return
	for place: int in Trader.PLACES:
		if sim.trader.can_trade(place) and _worth_it(sim, sim.trader.offer_at(place)):
			sim.trader.trade(place)


func hear(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.TRADE_DONE:
		return
	var def: TradeDef = Content.trade(Content.trade_ids()[event.target_id])
	trades[String(def.id)] = trades.get(String(def.id), 0) + 1
	if Content.material(def.wants) != null:
		paid[String(def.wants)] += def.wants_count
	if def.gives == TradeDef.GOLD:
		gold += event.amount
	elif Content.material(def.gives) != null:
		materials[String(def.gives)] += event.amount


func tell(summary: Dictionary) -> void:
	summary["trades"] = trades
	summary["trade_materials"] = materials
	summary["trade_paid"] = paid
	summary["trade_gold"] = gold


func _worth_it(sim: Simulation, id: StringName) -> bool:
	var def: TradeDef = Content.trade(id)
	var held: int = sim.trader.held(def.wants)
	var left: int = held - sim.trader.wants_of(id)
	if def.wants == TradeDef.GOLD:
		return left >= held * 0.9
	if Content.material(def.gives) == null:
		return held > PLENTY
	if Content.material(def.wants) == null:
		for shop: StringName in Content.workshop_ids():
			var needs: int = Content.workshop(shop).inputs.get(def.wants, 0)
			if sim.works.level(shop) > 0 and left < needs:
				return false
		return true
	return not _kept_back(sim, def.wants, left)


## True when material [param wants], [param left] of it after a trade, is kept back: a great work
## this player raises still takes it, or the next draught would not be covered.
func _kept_back(sim: Simulation, wants: StringName, left: int) -> bool:
	for work: StringName in Content.great_work_ids():
		var great: GreatWorkDef = Content.great_work(work)
		if work != never and great.material == wants and sim.works.stage(work) < great.stages():
			return true
	for draught: StringName in Content.draught_ids():
		var poured: DraughtDef = Content.draught(draught)
		if poured.material == wants and left < poured.price:
			return true
	return false

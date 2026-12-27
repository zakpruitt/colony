class_name GuardianBook
extends RefCounted
## What the heroes took in the guardian fights a run of run_sim.gd won, by the guardian's id.

## By id: "won" (fights), "taken" (damage that got through) and "by_signature" (the part of it
## dealt by an ability or by a status the guardian left).
var won: Dictionary[String, Dictionary] = {}
var _credit: AbilityCredit = AbilityCredit.new()
## The guardian being fought and what was taken so far, "" and nothing outside such a fight.
var _id: String = ""
var _taken: int = 0
var _by_signature: int = 0


## Hears [param event], drained with [param battle] as the step left it.
func hear(event: SimEvent, battle: Battle) -> void:
	_credit.observe(event)
	match event.kind:
		SimEvent.Kind.ENCOUNTER_STARTED:
			_id = ""
			_taken = 0
			_by_signature = 0
			if battle != null and Content.monster(battle.monsters[0].def_id).guardian:
				_id = String(battle.monsters[0].def_id)
		SimEvent.Kind.HIT:
			if _id == "" or event.target_id >= Expedition.FIRST_MONSTER_ID:
				return
			_taken += event.amount
			if _credit.key() != "":
				_by_signature += event.amount
		SimEvent.Kind.ENCOUNTER_ENDED:
			if _id != "" and event.flag:
				var row: Dictionary = won.get(_id, {"won": 0, "taken": 0, "by_signature": 0})
				row["won"] += 1
				row["taken"] += _taken
				row["by_signature"] += _by_signature
				won[_id] = row
			_id = ""

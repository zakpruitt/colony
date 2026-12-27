class_name MaterialRules
extends RefCounted
## Two things of a workshop's material ([MaterialDef]) that the trader, the notice board and the
## screen all ask: who makes it now, and whether anything still takes it.


## The first built workshop of [param works], in [method Content.workshop_ids], that makes material
## [param material_id]; &"" when none does.
static func maker_of(works: Works, material_id: StringName) -> StringName:
	for id: StringName in Content.workshop_ids():
		if Content.workshop(id).output == material_id and works.level(id) > 0:
			return id
	return &""


## False for a material that only great works take, once [param works] has finished every one that
## takes it.
static func has_use(works: Works, material_id: StringName) -> bool:
	for id: StringName in Content.draught_ids():
		if Content.draught(id).material == material_id:
			return true
	var taken_by_any: bool = false
	for id: StringName in Content.great_work_ids():
		var def: GreatWorkDef = Content.great_work(id)
		if def.material != material_id:
			continue
		taken_by_any = true
		if works.stage(id) < def.stages():
			return true
	return not taken_by_any

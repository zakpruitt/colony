class_name GreatWorks
extends RefCounted
## The stages built of each great work ([GreatWorkDef]), held by [Works] as [member Works.great].
## Raising, and paying for it from the store, is the works' command; this only keeps the count.
## Nothing outside the class writes a stage but [method restore].

## The stages built, by id; none built is no entry.
var _built: Dictionary[StringName, int] = {}


## The stages of great work [param great_work_id] built: 0 to its last.
func stage(great_work_id: StringName) -> int:
	return _built.get(great_work_id, 0)


## Sets great work [param great_work_id] to [param built] stages, as raising or a save
## ([WorksSave], already checked) gives them; 0 or less is none.
func restore(great_work_id: StringName, built: int) -> void:
	if built <= 0:
		_built.erase(great_work_id)
	else:
		_built[great_work_id] = built


## True once a stage of any great work is built.
func any() -> bool:
	return not _built.is_empty()


## The great works built in id order, each [code][id, stage][/code], for the state hash.
func hash_parts() -> Array:
	var ids: Array[StringName] = []
	ids.assign(_built.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	var parts: Array = []
	for id: StringName in ids:
		parts.append([id, _built[id]])
	return parts

class_name WeakGuardians
extends RefCounted
## The four guardians made weak enough that a young party beats them, and calm (no fury), for a
## test whose subject is not a guardian's strength but which needs one beaten in its time (a run
## that must get past the first guardian, a party that must win). Without fury they are no
## guardians to a fight ([method Combatant.is_guardian]): every stun holds them, as it does any
## monster, and deeper down their damage grows by [constant Combatant.DEPTH_GROWTH] a level.
##
## [method lower] sets them in the shared definitions until the test ends (GUT's
## [code]end_test[/code], after its [code]after_each[/code] and before anything else runs: the
## next test's [code]before_each[/code], the script's [code]after_all[/code], the next script's
## [code]before_all[/code]), so a failing test puts them back too. A [code]before_all[/code] that
## lowers them calls [method restore] itself.

## Each guardian's health and damage while lowered: what the game gave them until guardians
## became walls.
const WEAK: Dictionary[StringName, Vector2i] = {
	&"slime_king": Vector2i(4_500, 30),
	&"clay_colossus": Vector2i(3_500, 90),
	&"bone_lord": Vector2i(4_000, 40),
	&"deep_maw": Vector2i(6_500, 80),
}

## The data's own numbers while lowered, by id: a copy of each definition.
static var _kept: Dictionary[StringName, MonsterDef] = {}


## Sets every guardian to its numbers in [constant WEAK], until [param runner] (the test's
## [code]gut[/code]) ends the test.
static func lower(runner: Node) -> void:
	if _kept.is_empty():
		runner.connect(&"end_test", restore, CONNECT_ONE_SHOT)
	for id: StringName in WEAK:
		var def: MonsterDef = Content.monster(id)
		if not _kept.has(id):
			_kept[id] = def.duplicate() as MonsterDef
		_weaken(id, def)


## A copy of guardian [param id]'s definition with its numbers in [constant WEAK], the data's
## own left as they are.
static func made_weak(id: StringName) -> MonsterDef:
	var def: MonsterDef = Content.monster(id).duplicate() as MonsterDef
	_weaken(id, def)
	return def


## Puts back the data's own numbers, if [method lower] changed them.
static func restore() -> void:
	for id: StringName in _kept:
		var def: MonsterDef = Content.monster(id)
		def.max_health = _kept[id].max_health
		def.damage = _kept[id].damage
		def.fury = _kept[id].fury
	_kept.clear()


static func _weaken(id: StringName, def: MonsterDef) -> void:
	def.max_health = WEAK[id].x
	def.damage = WEAK[id].y
	def.fury = 0.0

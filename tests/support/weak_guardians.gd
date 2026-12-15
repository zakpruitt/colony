class_name WeakGuardians
extends RefCounted
## The four guardians made weak enough that a young party beats them, for a test whose subject is
## not a guardian's strength but which needs one beaten in its time (a run that must get past the
## first guardian, a party that must win). [method lower] sets them in the shared definitions
## until the next test starts, whichever script it is in, so a failing test still puts them back.

## Each guardian's health and damage while lowered: what the game gave them until guardians
## became walls.
const WEAK: Dictionary[StringName, Vector2i] = {
	&"slime_king": Vector2i(4_500, 30),
	&"clay_colossus": Vector2i(3_500, 90),
	&"bone_lord": Vector2i(4_000, 40),
	&"deep_maw": Vector2i(6_500, 80),
}

## The data's own numbers while lowered, by id.
static var _kept: Dictionary[StringName, Vector2i] = {}


## Sets every guardian to its numbers in [constant WEAK], until [param runner] (the test's
## [code]gut[/code]) starts its next test.
static func lower(runner: Node) -> void:
	if _kept.is_empty():
		var put_back: Callable = func(_test_name: String) -> void: restore()
		runner.connect(&"start_test", put_back, CONNECT_ONE_SHOT)
	for id: StringName in WEAK:
		var def: MonsterDef = Content.monster(id)
		if not _kept.has(id):
			_kept[id] = Vector2i(def.max_health, def.damage)
		def.max_health = WEAK[id].x
		def.damage = WEAK[id].y


## A copy of guardian [param id]'s definition with its numbers in [constant WEAK], the data's
## own left as they are.
static func made_weak(id: StringName) -> MonsterDef:
	var def: MonsterDef = Content.monster(id).duplicate() as MonsterDef
	def.max_health = WEAK[id].x
	def.damage = WEAK[id].y
	return def


## Puts back the data's own numbers, if [method lower] changed them.
static func restore() -> void:
	for id: StringName in _kept:
		var def: MonsterDef = Content.monster(id)
		def.max_health = _kept[id].x
		def.damage = _kept[id].y
	_kept.clear()

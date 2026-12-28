class_name CountedStrike
extends RefCounted
## A class's own strike that counts the objects made while it works ([method of]): from its first
## call on, whatever else the test's world makes meanwhile.

## Over the class's script: what [Bolts] calls of a strike, and what draws it and its canvas.
const CODE: String = """
	extends "res://game/effects/classes/%s_strike.gd"

	var made: int = 0
	var drawings: int = 0


	func begin(event: SimEvent, flight: int) -> bool:
		var before: int = CountedStrike.objects()
		var shown: bool = super(event, flight)
		made += CountedStrike.objects() - before - 1
		return shown


	func launch(event: SimEvent) -> bool:
		var before: int = CountedStrike.objects()
		var shown: bool = super(event)
		made += CountedStrike.objects() - before - 1
		return shown


	func land(event: SimEvent) -> void:
		var before: int = CountedStrike.objects()
		super(event)
		made += CountedStrike.objects() - before - 1


	func fell(id: int) -> void:
		var before: int = CountedStrike.objects()
		super(id)
		made += CountedStrike.objects() - before - 1


	func let_go() -> void:
		var before: int = CountedStrike.objects()
		super()
		made += CountedStrike.objects() - before - 1


	func fight_over() -> void:
		var before: int = CountedStrike.objects()
		super()
		made += CountedStrike.objects() - before - 1


	func advance(delta: float, tick: float) -> void:
		var before: int = CountedStrike.objects()
		super(delta, tick)
		made += CountedStrike.objects() - before - 1


	func borrow() -> void:
		var before: int = CountedStrike.objects()
		super()
		made += CountedStrike.objects() - before - 1


	func follow() -> void:
		var before: int = CountedStrike.objects()
		super()
		made += CountedStrike.objects() - before - 1


	func _draw() -> void:
		var before: int = CountedStrike.objects()
		super()
		made += CountedStrike.objects() - before - 1
		drawings += 1
"""
const CANVAS: String = """

	func _draw_%s() -> void:
		var before: int = CountedStrike.objects()
		super()
		made += CountedStrike.objects() - before - 1
		drawings += 1
"""


## The strike of [param class_id], counting, to be put in its place ([method Bolts.put]). Its own
## [param canvas], when it has one, is drawn by the method of that name.
static func of(class_id: StringName, canvas: String = "") -> HeroStrike:
	var script := GDScript.new()
	script.source_code = CODE.dedent() % class_id
	if not canvas.is_empty():
		script.source_code += CANVAS.dedent() % canvas
	if script.reload() != OK:
		return null
	return script.new()


## How many objects have been made since the game began, one for this very question: they are
## numbered in their ids, over the 24 bits that say where each is kept. So one that is let go of
## again counts too, as it does not in [constant Performance.OBJECT_COUNT].
static func objects() -> int:
	return (RefCounted.new().get_instance_id() & 0x7FFFFFFFFFFFFFFF) >> 24

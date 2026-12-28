class_name CharmerDrawer
extends ClassDrawer
## The looks of the Charmer's abilities, all of them its snake's doing: the skin it slips out of, the
## loops round the party, the dance and the meal. Each ability's look is a [CharmerLook] of its own,
## which this hands the ability's events and acts to; here is what the four share: the canvas behind
## the figures ([CharmerBehind]) and the blows struck at the heroes.

var _behind := CharmerBehind.new()


func _init() -> void:
	_book_asks_middles = true
	add_look(CharmerShedSkin.ID, CharmerShedSkin.new(self))
	add_look(CharmerBigSofty.ID, CharmerBigSofty.new(self))
	add_look(CharmerSnakeDance.ID, CharmerSnakeDance.new(self))
	add_look(CharmerSwallowedWhole.ID, CharmerSwallowedWhole.new(self))


func class_id() -> StringName:
	return &"charmer"


func setup(stage: World) -> void:
	super(stage)
	_behind.stand_behind(self)
	add_child(_behind)


func _draw() -> void:
	super()
	_behind.queue_redraw()

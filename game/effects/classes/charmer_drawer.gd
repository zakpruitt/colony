class_name CharmerDrawer
extends ClassDrawer
## The looks of the Charmer's abilities, its snake's doing all of them: the skin it slips out of,
## the loops round the party, the dance and the meal. Each ability's look is a [CharmerLook] of its
## own, which this hands the ability's events and acts to; here is what the four share: the canvas
## behind the figures ([CharmerBehind]) and those of what gives no light ([CharmerUnlit]), where the
## enemies have their eyes and their bodies ([CharmerFaces]) and what of the fight every look hears.

## What of the fight each look hears, whoever's it is: a blow that met nobody, or a shield.
const HEARD: Array[SimEvent.Kind] = [SimEvent.Kind.MISSED]

var faces := CharmerFaces.new(self)

var _behind := CharmerBehind.new()
var _unlit := CharmerUnlit.new()
var _unlit_behind := CharmerUnlit.new()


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
	_unlit.lie_under(self, self, false)
	_unlit_behind.lie_under(self, _behind, true)


## What a move has begun in its wind-up may take a moment to go ([method CharmerLook.goes_out]).
func lost(id: int) -> void:
	_let_go_out(id)
	super(id)


func fight_over() -> void:
	for id: int in _winding:
		_let_go_out(id)
	super()


func _let_go_out(id: int) -> void:
	var winding: Array = _winding.get(id, [])
	for i: int in range(winding.size() - 1, -1, -1):
		var act: Act = winding[i]
		if (act.shown_by as CharmerLook).goes_out(act):
			winding.remove_at(i)


func _on_sim_event(event: SimEvent) -> void:
	super(event)
	if event.kind == SimEvent.Kind.ENCOUNTER_STARTED and _here():
		faces.learn()
	elif event.kind in HEARD and _here() and _world.may_animate(event):
		for id: StringName in _looks:
			(_looks[id] as CharmerLook).heard(event)


## True while a hero of the class is in the party.
func _here() -> bool:
	for hero: Hero in _world.simulation.party.heroes:
		if hero.class_id == class_id():
			return true
	return false


## How often a snake has been laid for a look, in all.
func times_laid() -> int:
	var found: int = 0
	for id: StringName in _looks:
		found += (_looks[id] as CharmerLook).snake.laid
	return found


## Notes [param pixels] of a canvas that lies under what has been noted ([member recorded]).
func note_under(pixels: Dictionary[Vector2i, Color]) -> void:
	if recording:
		recorded.merge(pixels)


## Those that lie further down draw later.
func _draw() -> void:
	super()
	_unlit.follow()
	_behind.queue_redraw()
	_unlit_behind.follow()

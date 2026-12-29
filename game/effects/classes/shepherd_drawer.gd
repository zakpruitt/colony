class_name ShepherdDrawer
extends ClassDrawer
## The looks of the Shepherd's abilities: wool, a bottle of milk, and sheep. Each ability's look is
## a [ShepherdLook] of its own, which this hands the ability's events and acts to; here is what the
## four share: the canvas behind the figures ([ShepherdBehind]), the faces that look out of the wool
## ([ShepherdFace]), the lamb out on an errand ([ShepherdLamb]), the floor it all stands on
## ([ShepherdGround]), and what of the fight the looks hear of.
##
## As a fight begins it reads the eyes of every hero and the size of everybody from their sheets, so
## that nothing is read in the fight.

## What of the fight each look hears, whoever's it is: a blow, one that a shield took, and a heal.
const HEARD: Array[SimEvent.Kind] = [SimEvent.Kind.HIT, SimEvent.Kind.MISSED, SimEvent.Kind.HEALED]
## How many can be in thick wool at once: a second one only where the ability is used again before
## the last wool is gone.
const FACES: int = 2

## The lamb while a look has it out of its place ([method ShepherdErrand.go_on]).
var lamb := ShepherdLamb.new()
var ground: ShepherdGround

var _behind := ShepherdBehind.new()
var _faces: Array[ShepherdFace] = []


func _init() -> void:
	ShepherdPictures.make_ready()
	ShepherdWool.make_ready()
	_book_asks_middles = true
	ground = ShepherdGround.new(self)
	add_look(ShepherdFleece.ID, ShepherdFleece.new(self))
	add_look(ShepherdWarmMilk.ID, ShepherdWarmMilk.new(self))
	add_look(ShepherdCountingSheep.ID, ShepherdCountingSheep.new(self))
	add_look(ShepherdWholeFlock.ID, ShepherdWholeFlock.new(self))


func class_id() -> StringName:
	return &"shepherd"


func setup(stage: World) -> void:
	super(stage)
	_behind.stand_behind(self)
	add_child(_behind)
	lamb.stand_by(self)
	for i: int in FACES:
		_faces.append(ShepherdFace.new())
		_faces[i].stand_over(self)


## Shows the head of fighter [param id] over what is drawn here in this frame, or only the pixels of
## its sheet in [param part].
func show_face(id: int, part: Rect2 = Rect2()) -> void:
	for face: ShepherdFace in _faces:
		if not face._asked or face.of == id:
			face.show_of(id, part)
			return


func advance(delta: float, catching_up: bool) -> void:
	super(delta, catching_up)
	lamb.end_frame()
	for face: ShepherdFace in _faces:
		face.end_frame()


func _on_sim_event(event: SimEvent) -> void:
	super(event)
	if event.kind == SimEvent.Kind.ENCOUNTER_STARTED:
		_read_figures()
	if event.kind == SimEvent.Kind.ABILITY_USED and _looks.has(event.ability_id):
		var look := _looks[event.ability_id] as ShepherdLook
		look.last_uses[event.source_id] = Vector2i(event.tick, event.target_id)
	if event.kind in HEARD and not _acts.is_empty() and _world.may_animate(event):
		for look: AbilityLook in _looks.values():
			(look as ShepherdLook).heard(event)


## Reads the figures of all in the fight that begins, if a hero of the class is in it.
func _read_figures() -> void:
	var battle: Battle = _world.simulation.expedition.battle
	if battle == null or not battle.heroes.any(_is_one):
		return
	for fighter: Combatant in battle.fighters():
		var sprite: CharacterSprite = _world.character(fighter.id)
		if sprite != null:
			SpriteBounds.body_rect(sprite)
	for hero: Combatant in battle.heroes:
		(_looks[ShepherdFleece.ID] as ShepherdLook).eyes_of(hero.id)


func _is_one(hero: Combatant) -> bool:
	return hero.def_id == class_id()


func _draw() -> void:
	super()
	_behind.queue_redraw()

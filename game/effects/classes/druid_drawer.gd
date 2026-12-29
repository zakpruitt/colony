class_name DruidDrawer
extends ClassDrawer
## The looks of the Druid's abilities: what it plants, grows and calls. Each is a [DruidLook] of its
## own, which this hands the ability's events and acts to. Here is what they share: the canvases
## behind the figures ([DruidBehind]), and that each hears of the heals and blows of the fight while
## anything of the drawer's shows.

## What of the fight each look hears, whoever's it is.
const HEARD: Array[SimEvent.Kind] = [SimEvent.Kind.HEALED, SimEvent.Kind.HIT, SimEvent.Kind.MISSED]

var _behind := DruidBehind.new(true)
var _calm := DruidBehind.new(false)


func _init() -> void:
	DruidSeedling.make_ready()
	DruidBarkskin.make_ready()
	DruidOldOak.make_ready()
	DruidGreatStag.make_ready()
	_book_asks_middles = true
	add_look(DruidSeedling.ID, DruidSeedling.new(self))
	add_look(DruidBarkskin.ID, DruidBarkskin.new(self))
	add_look(DruidOldOak.ID, DruidOldOak.new(self))
	add_look(DruidGreatStag.ID, DruidGreatStag.new(self))


func class_id() -> StringName:
	return &"druid"


func setup(stage: World) -> void:
	super(stage)
	for canvas: DruidBehind in [_calm, _behind]:
		canvas.stand_behind(self)
		add_child(canvas)


## The acts showing, oldest first, themselves and no copy: to be read in a frame.
func showing() -> Array[Act]:
	return _acts


func _on_sim_event(event: SimEvent) -> void:
	super(event)
	if event.kind == SimEvent.Kind.ENCOUNTER_STARTED:
		_find_their_crowns()
	elif event.kind in HEARD and not _acts.is_empty() and _world.may_animate(event):
		for ability_id: StringName in _looks:
			(_looks[ability_id] as DruidLook).heard(event)


## Reads where the crown is on the sheet of each hero, if one of the class is in the fight that
## begins, so that nothing is read in it.
func _find_their_crowns() -> void:
	var heroes: Array[Hero] = _world.simulation.party.heroes
	if not heroes.any(func(hero: Hero) -> bool: return hero.class_id == class_id()):
		return
	for hero: Hero in heroes:
		var sprite: CharacterSprite = _world.character(hero.id)
		if sprite != null:
			HeroHat.crown_of(sprite.look.sheet_path)


func _draw() -> void:
	super()
	_behind.queue_redraw()
	_calm.queue_redraw()

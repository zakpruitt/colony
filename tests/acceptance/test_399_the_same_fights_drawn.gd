extends MainFixture
## R4 of specs/399-a-blow-says-what-dealt-it/spec.md: the same fight puts the same on the screen.
## Every class with every node in a long fight, in its own colours and with its ability's skin on,
## and every area's guardian, with a pet beside the party, played a tick a frame. What shows after
## each is on record: the acts and loose sparks of the classes' drawers, the contacts of blows, the
## light casters gather, the dust of the pushed, and every particle, ring, word and number in its
## colour.

const Sparks = preload("res://game/effects/cast_sparks.gd")
## A tick of play, in the real seconds the world moves on by.
const TICK_SECONDS: float = 1.0 / Simulation.TICKS_PER_SECOND / GamePace.RATE
## Ticks a party's long fight and a guardian's are watched for.
const TICKS: int = 900
const GUARDIAN_TICKS: int = 700
## The stage the parties of every node are hard pressed on.
const HARD_STAGE: int = 26

var _reaches: KeptReaches
## Every event the world told of in the fight being watched.
var _told: Array[SimEvent] = []
## Of that fight: the last ability each hero used, the contacts new this tick, the blows and heals
## that did not show as they should, and how many of each showed as they should.
var _uses: Dictionary[int, SimEvent] = {}
var _contacts: Vector2i = Vector2i(-1, 0)
var _amiss: Array[String] = []
var _shown_as: Dictionary[String, int] = {}


## What a sprite's phase and reach come of is the same whatever ran before.
func before_each() -> void:
	super()
	_frame_parts = [&"effects"]
	_reaches = KeptReaches.new()


func after_each() -> void:
	_reaches.give_back()
	super()


func _as_if_first() -> void:
	SpriteBounds.drop_unfinished()
	SpriteBounds._reaches.clear()
	SpriteBounds._uncounted.clear()
	SpriteBounds._stand_ins.clear()
	CharacterSprite._created = 0


## Everything the fight has put on [param main]'s screen, a line for each thing.
func _picture_lines(main: Main, into: PackedStringArray) -> void:
	var world: World = main.world
	into.append("tick %d" % main.simulation.tick)
	for drawer: ClassDrawer in world.class_drawers._list:
		for act: ClassDrawer.Act in drawer.acts():
			into.append(_act_line(act))
		if drawer.sparks() > 0:
			into.append("%s sparks" % drawer.class_id())
			for i: int in drawer.sparks():
				into.append(
					"%s %s" % [drawer._spark_at[i].round(), drawer._spark_colour[i].to_html()]
				)
	var sparks: Sparks = world.class_drawers._sparks
	for flash: Sparks.Flash in sparks.flashes:
		var how: Array[Variant] = [flash.facing > 0.0, flash.healing, flash.heavy]
		var colour: String = flash.palette.colour.to_html()
		var age: String = Recorded.decimal(flash.age, 3)
		into.append(
			"contact %d %s %s %s %s %s %s" % ([flash.target, flash.at.round(), colour, age] + how)
		)
	for light: Sparks.Gather in sparks.gathers:
		var ages: String = Recorded.decimal(light.age, 3) + " " + Recorded.decimal(light.thrown, 3)
		into.append("gathers %d %s %s" % [light.caster, light.ability, ages])
	into.append("dust %s" % [main.effects.ability_effects._dust.keys()])
	for node: FxNode in world.fx._nodes:
		into.append(_effect_line(node))


static func _act_line(act: ClassDrawer.Act) -> String:
	var line: String = "%s %s %d>%d" % [act.ability_id, act.look, act.source, act.target]
	line += " %s %s %s" % [act.shown_by.tone().colour.to_html(), act.from.round(), act.at.round()]
	line += " %s" % Recorded.decimal(act.reach, 1)
	line += " %s/%s" % [Recorded.decimal(act.age, 3), Recorded.decimal(act.life, 3)]
	return line + " %d" % act.end_tick


static func _effect_line(node: FxNode) -> String:
	var at: Vector2 = node.position.round()
	if node is FxParticle:
		var particle: FxParticle = node
		var colour: String = particle.color.to_html()
		return "%s %s %s %d" % [particle.kind, at, colour, particle.current_size()]
	if node is FxText:
		var text: FxText = node
		return "%s '%s' %s %s" % [text.kind, text.text, at, text.color.to_html()]
	if node is FxRing:
		var ring: FxRing = node
		return "ring %s %s %s" % [at, ring.color.to_html(), Recorded.decimal(ring.reach, 1)]
	return "%s %s" % [(node.get_script() as Script).resource_path.get_file(), at]


## Notes how [param event], just told by [param main]'s world, shows if it is a hero's blow or heal.
## One that the use of an ability deals there and then has a contact on whoever it reached, and no
## other makes one; it and what a status of an ability's does are in the colours of the skin the
## ability wears, any other in the hero's own.
func _note_how_shown(event: SimEvent, main: Main) -> void:
	if event.kind == SimEvent.Kind.ABILITY_USED:
		_uses[event.source_id] = event
	var hero: Hero = main.simulation.party.hero(event.source_id)
	var healing: bool = event.kind == SimEvent.Kind.HEALED
	if hero == null or not (healing or event.kind == SimEvent.Kind.HIT):
		return
	var how: String = "a strike's"
	if event.status >= 0:
		how = "a status's"
	elif event.ability_id != &"":
		var use: SimEvent = _uses[hero.id]
		var now: bool = use.tick == event.tick and use.ability_id == event.ability_id
		how = "a use's" if now else "a later landing's"
	var drawer: ClassDrawer = main.world.class_drawers.drawer(hero.class_id)
	var tone: DeepglowTone = drawer.tone()
	if how in ["a use's", "a status's"]:
		tone = drawer._looks[event.ability_id].tone()
	var right: bool = main.effects.ability_effects.hit_colours.of(hero.id).colour == tone.colour
	var fresh: int = 0
	var on_target: bool = false
	for flash: Sparks.Flash in main.world.class_drawers._sparks.flashes:
		if flash.age == 0.0:
			fresh += 1
			on_target = on_target or flash.target == event.target_id and flash.healing == healing
	var before: int = _contacts.y if _contacts.x == event.tick else 0
	_contacts = Vector2i(event.tick, fresh)
	right = right and (on_target if how == "a use's" else fresh == before)
	how += ", in a skin's colours" if tone != drawer.tone() else ""
	if right:
		_shown_as[how] = _shown_as.get(how, 0) + 1
	else:
		_amiss.append("%s: %s" % [how, event_line(event)])


## Plays [param main] for [param ticks] ticks, a tick a frame, and puts what shows after each on
## record as [param what].
func _record_fight(main: Main, ticks: int, what: String) -> void:
	_told.clear()
	_uses.clear()
	_amiss.clear()
	_shown_as.clear()
	main.world.camera._rng.seed = 399  # what flies to a place on the HUD follows its shake
	main.world.sim_event.connect(func(event: SimEvent) -> void: _told.append(event))
	main.world.sim_event.connect(_note_how_shown.bind(main))
	var lines := PackedStringArray()
	for i: int in ticks:
		_frame(main, 1, TICK_SECONDS)
		_picture_lines(main, lines)
	assert_as_recorded(what, "\n".join(lines))
	assert_eq(_amiss.slice(0, 5), [] as Array[String], "%s: %d amiss" % [what, _amiss.size()])


## The game of a full party of [param classes] as its long fight begins, each hero with its
## ability's skin on if [param dressed].
func _long_fight(classes: Array[StringName], dressed: bool) -> Main:
	_as_if_first()
	var main: Main = _main_of(full_party(classes, HARD_STAGE))
	for id: StringName in Content.cosmetic_ids():
		var skin: CosmeticDef = Content.cosmetic(id)
		if dressed and skin.kind == CosmeticDef.Kind.ABILITY_SKIN and classes.has(skin.hero_class):
			wear_colourway(main.simulation, skin.hero_class, id)
	to_a_long_fight(main.simulation)
	_frame(main, 0, TICK_SECONDS)
	return main


func test_r4_every_class_drawn_as_recorded() -> void:
	for classes: Array in class_parties():
		var four: Array[StringName] = []
		four.assign(classes)
		for dressed: bool in [false, true]:
			var main: Main = _long_fight(four, dressed)
			var what: String = " ".join(four) + (", skins on" if dressed else "")
			_record_fight(main, TICKS, what)
			_check_told(main, what)
			if dressed:  # a strike's, a later landing's, and a use's and a status's in both colours
				assert_eq(_shown_as.size(), 6, "%s: every way a blow shows" % what)
			main.free()


## The fight reached what the picture turns on: each ability used, later landings, blows, heals and
## statuses, and blows dodged or absorbed.
func _check_told(main: Main, what: String) -> void:
	var used: Dictionary[StringName, int] = {}
	for event: SimEvent in _of_kind(_told, SimEvent.Kind.ABILITY_USED):
		used[event.ability_id] = used.get(event.ability_id, 0) + 1
	for hero: Hero in main.simulation.party.heroes:
		for ability: StringName in hero.def().abilities:
			var uses: int = used.get(ability, 0)
			assert_gt(uses, 0, "%s: %s used" % [what, ability])
	var least: Dictionary[SimEvent.Kind, int] = {
		SimEvent.Kind.HIT: 200,
		SimEvent.Kind.EFFECT_LANDED: 50,
		SimEvent.Kind.STATUS_BEGAN: 50,
		SimEvent.Kind.HEALED: 10,
		SimEvent.Kind.MISSED: 1,
	}
	for kind: SimEvent.Kind in least:
		var count: int = _of_kind(_told, kind).size()
		assert_gte(count, least[kind], "%s: %s" % [what, SimEvent.Kind.find_key(kind)])


func test_r4_every_guardian_drawn_as_recorded() -> void:
	for area: StringName in Content.area_ids():
		_as_if_first()
		var def: AreaDef = Content.area(area)
		var sim := Simulation.new(4)
		raise_party(sim, def.guardian_level)
		if area != sim.expedition.place:
			sim.expedition.travel.open[area] = true
			sim.set_destination(area, 1)
			while sim.expedition.place != area:
				sim.step()
			while sim.expedition.state == Expedition.State.JOURNEYING:
				sim.step()
		var main: Main = _main_of(sim)
		var pets: Array[StringName] = Content.pet_ids()
		var pet: StringName = pets[Content.area_ids().find(area) % pets.size()]
		main.simulation.pets.give(pet)
		main.simulation.pets.field(pet)
		before_guardian(main.simulation, def.guardian_stage, 0.0, true, true)
		_record_fight(main, GUARDIAN_TICKS, "the guardian of %s, with %s" % [area, pet])
		var used: Dictionary[StringName, bool] = {}
		for event: SimEvent in _of_kind(_told, SimEvent.Kind.ABILITY_USED):
			if event.source_id >= Expedition.FIRST_MONSTER_ID:
				used[event.ability_id] = true
		assert_gt(used.size(), 0, "%s: its guardian used a move (%s)" % [area, used.keys()])
		assert_gt(_of_kind(_told, SimEvent.Kind.PET_ACTED).size(), 2, "%s: %s acted" % [area, pet])
		main.free()

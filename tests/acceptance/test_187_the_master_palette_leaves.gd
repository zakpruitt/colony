extends "res://tests/support/side_path_fixture.gd"
## Acceptance tests for specs/187-the-master-palette-leaves/spec.md. R1 to R3 are the art tool's
## (tools/tests/test_187_one_palette.py); R5 is read and R6 is a clean tree after a bake. Here, R4:
## a mended wanderer's light is the mender's, watched in a stepped run of the quest.

const WANDERER: StringName = &"hurt_wanderer"
const MENDER: StringName = &"mender"
## The particles of a wanderer's mending: its sparkles, its light's columns and motes.
const MENDING_KINDS: Array[StringName] = [&"heal_sparkle", &"light_column"]


## Plays the wanderer's quest for [param sim] to a second past its end, and returns the colours of
## its mending's particles, each once, as HTML.
func _mending_colours(sim: Simulation) -> Dictionary[String, bool]:
	var seen: Dictionary[String, bool] = {}
	_show(sim, 1, true)
	var done: int = -1
	for i: int in LIMIT_TICKS_5_MIN * FRAMES_PER_TICK:
		if _has(_play_frame(), SimEvent.Kind.QUEST_DONE) and done < 0:
			done = i
		for node: Node2D in _world.fx.nodes(&"quest"):
			var bit := node as FxParticle
			if bit != null and MENDING_KINDS.has(bit.kind):
				seen[bit.color.to_html(false)] = true
		if done >= 0 and i > done + 60:
			break
	assert_gte(done, 0, "the wanderer is mended")
	return seen


## Each class's colour, as HTML, by class.
static func _class_colours() -> Dictionary[String, StringName]:
	var found: Dictionary[String, StringName] = {}
	for class_id: StringName in Content.hero_class_ids():
		var tone: DeepglowTone = Deepglow.of_class(class_id)
		for colour: Color in [tone.colour, tone.hot]:
			found[colour.to_html(false)] = class_id
	return found


func _check_mending(sim: Simulation, class_id: StringName, label: String) -> void:
	var tone: DeepglowTone = Deepglow.of_class(class_id)
	var own: Array[String] = [
		tone.colour.to_html(false), tone.hot.to_html(false), Color.WHITE.to_html(false)
	]
	var seen: Dictionary[String, bool] = _mending_colours(sim)
	var classes: Dictionary[String, StringName] = _class_colours()
	assert_true(seen.has(own[0]), "%s: the mending is in the %s's colour" % [label, class_id])
	assert_true(seen.has(own[1]), "%s: and its hot" % label)
	for html: String in seen:
		assert_true(own.has(html), "%s: %s (%s) is the mender's" % [label, html, classes.get(html)])


func test_r4_the_mended_wanderers_light_is_the_menders() -> void:
	var sim: Simulation = _party_short_of(WANDERER)
	assert_not_null(sim, "a wanderer to mend")
	if sim == null:
		return
	assert_eq(sim.party.heroes[CLERIC_PLACE].class_id, &"cleric", "the Cleric mends")
	_check_mending(sim, &"cleric", "a Cleric's mending")

	# A Ranger taught to mend, in the Cleric's place: the party's only mender.
	sim = _party_short_of(WANDERER)
	var ranger: HeroClassDef = Content.hero_class(&"ranger").duplicate() as HeroClassDef
	var skills: Array[StringName] = ranger.microskills.duplicate()
	var levels: Array[int] = ranger.microskill_levels.duplicate()
	skills.append(MENDER)
	levels.append(1)
	ranger.microskills = skills
	ranger.microskill_levels = levels
	var made := Hero.new(sim.party.heroes[CLERIC_PLACE].id, ranger)
	made.upgrades = sim.party.upgrades
	sim.party.heroes[CLERIC_PLACE] = made
	raise(made, QUEST_LEVEL)
	assert_eq(sim.party.heroes_with_microskill(MENDER), [made] as Array[Hero], "only it mends")
	_check_mending(sim, &"ranger", "a Ranger's mending")

	# A wanderer told done by no hero the world knows: its light in bone and white.
	sim = _party_short_of(WANDERER)
	_show(sim, 1, true)
	var index: int = Content.quest_ids().find(WANDERER)
	_world.sim_event.emit(SimEvent.new(SimEvent.Kind.QUEST_DONE, sim.tick, -1, index))
	var seen: Dictionary[String, bool] = {}
	for node: Node2D in _world.fx.nodes(&"quest"):
		var bit := node as FxParticle
		if bit != null and MENDING_KINDS.has(bit.kind):
			seen[bit.color.to_html(false)] = true
	var bone: String = Deepglow.colour(&"bone").to_html(false)
	var white: String = Deepglow.colour(&"white").to_html(false)
	assert_true(seen.has(bone), "no mender known: the light in bone")
	assert_true(seen.has(white), "and white")
	for html: String in seen:
		assert_true(html == bone or html == white, "%s: bone or white only" % html)

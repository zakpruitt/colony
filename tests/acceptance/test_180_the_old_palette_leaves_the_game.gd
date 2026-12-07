extends "res://tests/unit/abilities_on_screen_test_base.gd"
## Acceptance tests for specs/180-the-old-palette-leaves-the-game/spec.md, one per requirement
## R2 to R7 (R8 is tools/tests/test_180_no_palette.py).
##
## Each builds a World on a seeded simulation with the CombatEffects that listen to it, tells the
## world an event (or lets a real battle's rules make it) and reads the colour of what the effects
## made of it: a number's or word's FxText.color, a particle's colour, a bolt's. What is painted
## straight in a _draw (a bar, a tip, the arrow) names its colours in constants, read here.

const GAME: String = "res://game"
## The quests' ids whose done words are for experience; every other pays in gold or a resource.
const XP: QuestDef.Reward = QuestDef.Reward.XP

# --- Helpers -------------------------------------------------------------------


func _ui_colour(colour_name: StringName) -> Color:
	return UiColours.colour(colour_name)


## The colour of hero [param id]'s class.
func _class_colour(id: int) -> Color:
	return Deepglow.of_class(_sim.party.hero(id).def().look()).colour


func _area_light() -> Color:
	return Deepglow.of_area(_sim.expedition.place).colour


## Tells the world an event of [param kind] made here, on this tick, and shows a frame.
func _say(
	kind: SimEvent.Kind, source: int = -1, target: int = -1, amount: int = 0, flag: bool = false
) -> void:
	_tell([SimEvent.new(kind, _sim.tick + _at, source, target, amount, flag)])


## The newest number showing.
func _newest_number() -> FxText:
	var numbers: Array[FxText] = _numbers()
	return numbers[numbers.size() - 1] if not numbers.is_empty() else null


## The word reading [param words] among every text on the effects layer, or null.
func _worded(words: String) -> FxText:
	for child: Node in _world.effects_layer.get_children():
		var text: FxText = child as FxText
		if text != null and text.text == words and not text.is_queued_for_deletion():
			return text
	return null


## The colours of every particle of [param kind] on the effects layer, each once, as html.
func _colours_of_kind(kind: StringName) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for child: Node in _world.effects_layer.get_children():
		var particle: FxParticle = child as FxParticle
		if particle != null and particle.kind == kind:
			found[particle.color.to_html(false)] = true
	return found


func _assert_only(found: Dictionary[String, bool], allowed: Array[Color], what: String) -> void:
	assert_gt(found.size(), 0, "%s: something shows" % what)
	var wanted: Dictionary[String, bool] = {}
	for colour: Color in allowed:
		wanted[colour.to_html(false)] = true
	for colour: String in found:
		assert_true(wanted.has(colour), "%s: #%s is one of its colours" % [what, colour])


func _assert_word(words: String, colour: Color, what: String) -> void:
	var text: FxText = _worded(words)
	assert_not_null(text, "%s: %s shows" % [what, words])
	if text != null:
		assert_eq(text.color, colour, "%s: %s" % [words, what])


## A burning put on [param bearer] by [param source] in a battle of their own, worked once:
## the number it made.
func _burn_number(battle: Battle, source: Combatant, bearer: Combatant) -> FxText:
	BattleStatuses.apply(
		battle, source, bearer, _status(AbilityEffect.Status.BURNING), &"shield_bash"
	)
	_deliver(battle)
	battle.tick += TPS
	BattleStatuses.pulse(battle)
	var worked: Array[SimEvent] = _deliver(battle)
	assert_eq(worked.size(), 1, "the burning worked once")
	var number: FxText = _newest_number()
	BattleStatuses.end(battle, bearer, AbilityEffect.Status.BURNING)
	_deliver(battle)
	return number


## Waits for the frame's draw, so a node's [code]_draw[/code] has recorded what it painted.
func _after_a_draw() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _has_constant(script: Script, constant: String) -> bool:
	return script.get_script_constant_map().has(constant)


# --- R2 ------------------------------------------------------------------------


func test_r2_numbers() -> void:
	var monster: int = _monster()
	assert_ne(monster, -1, "the world shows a monster")
	_say(SimEvent.Kind.HIT, KNIGHT, monster, 7)
	assert_eq(_newest_number().color, _ui_colour(UiColours.WHITE), "a hit on a monster is white")
	_at += 1
	_say(SimEvent.Kind.HIT, ROGUE, monster, 12, true)
	assert_eq(_newest_number().text, "12!", "a critical hit")
	assert_eq(_newest_number().color, _ui_colour(UiColours.GOLD), "is gold")
	for id: int in HERO_IDS:
		_at += 1
		_say(SimEvent.Kind.HIT, monster, id, 3)
		assert_eq(_newest_number().color, _class_colour(id), "a hit on hero %d: its class's" % id)
	assert_ne(_class_colour(KNIGHT), _class_colour(MAGE), "the classes' colours differ")
	_at += 1
	_say(SimEvent.Kind.HEALED, CLERIC, KNIGHT, 9)
	assert_eq(_newest_number().text, "+9", "a heal")
	assert_eq(_newest_number().color, _ui_colour(UiColours.BONE), "is bone")

	# A status's number: the class of the hero who put it there; a monster's stays as above.
	_wait(1.0)
	var battle: Battle = _battle(monster)
	var knight: Combatant = battle.combatant(KNIGHT)
	var foe: Combatant = battle.combatant(monster)
	foe.max_health = 100000
	foe.health = 100000
	var burned: FxText = _burn_number(battle, knight, foe)
	assert_eq(burned.color, _class_colour(KNIGHT), "a knight's burning: the knight's colour")
	var mage: Combatant = battle.combatant(MAGE)
	var scorched: FxText = _burn_number(battle, foe, mage)
	assert_eq(scorched.color, _class_colour(MAGE), "a monster's burning on the mage: the mage's")
	assert_eq(
		_abilities().number_color(SimEvent.new(SimEvent.Kind.HIT, 0), UiColours.WHITE),
		UiColours.WHITE,
		"a number no status made keeps the colour it had"
	)
	assert_eq(FxText.SHADE, UiColours.FILL, "a number's outline and shadow are fill")


# --- R3 ------------------------------------------------------------------------


func test_r3_banners_and_the_guardians_words() -> void:
	var gold: Color = _ui_colour(UiColours.GOLD)
	var white: Color = _ui_colour(UiColours.WHITE)
	var bone: Color = _ui_colour(UiColours.BONE)
	_say(SimEvent.Kind.PARTY_WIPED)
	_assert_word("WIPED", bone, "bone")
	_say(SimEvent.Kind.STABLE_DEPTH_REACHED, -1, -1, 3)
	var stable: Array[FxText] = _texts(&"banner")
	assert_eq(stable.size(), 2, "the words of a stage made safe show")
	assert_true(stable[1].text.ends_with("STABLE"), "they say so")
	assert_eq(stable[1].color, gold, "in gold")
	_say(SimEvent.Kind.GUARDIAN_SLAIN)
	_assert_word("GUARDIAN SLAIN", gold, "gold")

	_say(SimEvent.Kind.LEVEL_UP, -1, ROGUE, 2)
	_assert_only(_colours_of_kind(&"rise"), [gold, white], "the bits that rise with a level")
	_assert_word("LEVEL UP", gold, "gold")

	_say(SimEvent.Kind.REVIVED, CLERIC, KNIGHT)
	var knights: Array[Color] = [white, _class_colour(KNIGHT)]
	_assert_only(_colours_of_kind(&"light"), knights, "a revival's light")
	assert_eq(_colours_of_kind(&"light").size(), 2, "white and the hero's colour, both")
	_assert_only(_colours_of_kind(&"revival_spark"), knights, "a revival's sparks")

	_wait(3.0)
	_say(SimEvent.Kind.REST_STARTED)
	_wait(1.5)
	var zs: Array[FxText] = _texts(&"z")
	assert_gt(zs.size(), 0, "a z drifts up while resting")
	for z: FxText in zs:
		assert_eq(z.color, bone, "the sleeping z is bone")
	_say(SimEvent.Kind.REST_ENDED)

	# A guardian arriving: its name white, the line under it the area's light.
	raise_party(_sim, 12)
	before_guardian(_sim, 5)
	var announced: bool = false
	for i: int in LIMIT_TICKS_3_MIN:
		_frame(1)
		if _texts(&"announce").size() == 2:
			announced = true
			break
	assert_true(announced, "the guardian is announced")
	if not announced:
		return
	var words: Array[FxText] = _texts(&"announce")
	assert_eq(words[0].color, white, "its name is white")
	assert_true(words[1].text.begins_with("GUARDIAN OF"), "the line under it")
	assert_eq(words[1].color, _area_light(), "is the area's light")


# --- R4 ------------------------------------------------------------------------


func test_r4_quests() -> void:
	var gold: Color = _ui_colour(UiColours.GOLD)
	var bone: Color = _ui_colour(UiColours.BONE)
	var skill: String = Content.microskill(Content.microskill_ids()[0]).display_name
	_say(SimEvent.Kind.MICROSKILL_LEARNED, KNIGHT, 0)
	_assert_word("Learned %s" % skill, gold, "something learned is gold")
	_say(SimEvent.Kind.QUEST_MISSED, -1, 0, 0)
	_assert_word("Needs %s" % skill, _ui_colour(UiColours.SOFT), "a miss is soft")
	_say(SimEvent.Kind.QUEST_MISSED, -1, 0, 0, true)
	_assert_word("Sprung!", bone, "a trap sprung is bone")
	_say(SimEvent.Kind.GATE_STARTED, KNIGHT)
	_assert_word(QuestEffects.CALLOUT, gold, "the callout is gold")

	var quests: Array[StringName] = Content.quest_ids()
	var rewards: Dictionary[QuestDef.Reward, bool] = {}
	for index: int in quests.size():
		var def: QuestDef = Content.quest(quests[index])
		rewards[def.reward] = true
		_wait(QuestEffects.DONE_LIFE + 0.5)
		_at += 1
		_say(SimEvent.Kind.QUEST_DONE, KNIGHT, index)
		var words: String = QuestProps.DONE_WORDS.get(quests[index], def.display_name)
		var wanted: Color = bone if def.reward == XP else gold
		_assert_word(words, wanted, "%s: bone for experience, else gold" % quests[index])
	assert_true(rewards.has(XP), "a quest pays in experience")
	assert_gt(rewards.size(), 1, "and one in something else")

	# The working bar, as it is painted.
	_world.quest_props._set_overlay(0.5, "A gate")
	await _after_a_draw()
	var painted: PackedColorArray = _world.quest_props.bar_drawn
	assert_eq(painted.size(), 3, "the working bar is painted")
	if painted.size() == 3:
		assert_eq(painted[0], _ui_colour(UiColours.FILL), "with a fill outline")
		assert_eq(painted[1], _ui_colour(UiColours.FILL), "on fill")
		assert_eq(painted[2], gold, "and gold for what is done, and its name")


# --- R5 ------------------------------------------------------------------------


func test_r5_abilities() -> void:
	var monster: int = _monster()
	assert_ne(monster, -1, "the world shows a monster")
	for id: int in HERO_IDS:
		_tell([_event(SimEvent.Kind.ABILITY_USED, id, monster, 0, &"ignite")])
		var named: int = 0
		for text: FxText in _abilities().texts():
			if text.follow_id == id:
				named += 1
				assert_eq(text.color, _class_colour(id), "hero %d's ability: its class's" % id)
		assert_eq(named, 1, "an ability's name shows over hero %d" % id)
	var tally: Script = TallyWindow
	assert_false(_has_constant(tally, "CLASS_BARS"), "the tally's old colour table is gone")
	assert_false(_has_constant(tally, "OTHER_BAR"), "and its other bar")

	_at += Simulation.TICKS_PER_SECOND
	_say(SimEvent.Kind.MISSED, monster, KNIGHT, 0, true)
	_assert_word("Blocked", _ui_colour(UiColours.BONE), "a ward's word is bone")
	_say(SimEvent.Kind.MISSED, KNIGHT, monster)
	_assert_word("Miss", _ui_colour(UiColours.SOFT), "a miss is soft")

	# The dust of a push: the cave's colours, or soft.
	_abilities()._dust[monster] = 0.5
	_wait(0.4)
	var cave: PackedColorArray = Deepglow.ramp(_sim.expedition.place)
	var dusts: Array[Color] = [_ui_colour(UiColours.SOFT)]
	dusts.append_array(cave)
	_assert_only(_colours_of_kind(&"dust"), dusts, "a push's dust")
	assert_eq(_colours_of_kind(&"dust").size(), 2, "both: the cave's and soft")

	# A bolt: its caster's colour with a white head, heal or not; a monster's, the area's light.
	var rows: Array = [
		[MAGE, monster, false, _class_colour(MAGE), "the mage's bolt"],
		[CLERIC, KNIGHT, true, _class_colour(CLERIC), "the cleric's heal"],
		[monster, KNIGHT, false, _area_light(), "a monster's bolt"],
	]
	for row: Array in rows:
		_at += 1
		_say(SimEvent.Kind.PROJECTILE_LAUNCHED, row[0] as int, row[1] as int, 5, row[2] as bool)
		var bolt: Bolt = (
			_world._bolts[_world._bolts.size() - 1] if _world._bolts.size() > 0 else null
		)
		assert_not_null(bolt, "%s flies" % row[4])
		if bolt != null:
			assert_eq(bolt.color, row[3] as Color, "%s is its caster's colour" % row[4])
			assert_eq(bolt.head_color, _ui_colour(UiColours.WHITE), "%s has a white head" % row[4])


# --- R6 ------------------------------------------------------------------------


func test_r6_the_rest() -> void:
	var fill: Color = _ui_colour(UiColours.FILL)
	var label: Label = autofree(PixelText.label("Hello"))
	assert_eq(label.get_theme_color(&"font_shadow_color"), fill, "PixelText's shadow is fill")
	assert_eq(_colour(label), _ui_colour(UiColours.WHITE), "its words white unless told")

	# The target's arrow and the gate's tip, as they are painted.
	var marker: TargetMarker = add_child_autofree(TargetMarker.new())
	marker._heading = Vector2i.RIGHT
	marker.visible = true
	var tip: GateTip = add_child_autofree(GateTip.new())
	tip._lines = PackedStringArray(["Rusted Gate", "It is shut.", "The Knight can open this"])
	tip._who_from = 2
	tip.place(Rect2(100, 100, 16, 16), Rect2(0, 0, 640, 360))
	await _after_a_draw()
	assert_eq(marker.arrow_drawn, _ui_colour(UiColours.GOLD), "the target marker is gold")
	assert_eq(marker.outline_drawn, fill, "with a fill outline")
	assert_eq(tip.inside_drawn, _ui_colour(UiColours.MID), "the gate's tip is mid inside")
	assert_eq(tip.border_drawn, _ui_colour(UiColours.EDGE), "with an edge border")
	var bone: Color = _ui_colour(UiColours.BONE)
	var wanted := PackedColorArray([bone, bone, _ui_colour(UiColours.SOFT)])
	assert_eq(tip.words_drawn, wanted, "bone words, and soft ones for who opens it")

	var veil: CrossingVeil = autofree(CrossingVeil.new())
	assert_eq(CrossingVeil.INK, UiColours.FILL, "the crossing's veil is fill")
	assert_eq(_colour(veil.title_label), _ui_colour(UiColours.GOLD), "its title gold")

	assert_eq(_world.side_props._draught_light(), _area_light(), "a crack's draught: the area's")
	assert_eq(RosterArrivals.PUFF_COLOUR, UiColours.SOFT, "the recruit's puff is soft")
	_world.arrivals._puff(Vector2(100, 100))
	_assert_only(
		_colours_of_kind(RosterArrivals.PUFF_KIND), [_ui_colour(UiColours.SOFT)], "the puff"
	)

	var colours: HitColours = HitColours.new(null)
	assert_eq(colours.smoke, _ui_colour(UiColours.SOFT), "a burst with no area puffs in soft")
	assert_eq(colours.blank, _ui_colour(UiColours.WHITE), "a sheet with no colours bursts in white")

	# The experience's mote lands in bone, the guardian's later waves in the area's light.
	_fx._mote_arrived(Vector2(50, 50))
	_assert_only(_colours_of_kind(&"flash"), [_ui_colour(UiColours.BONE)], "a mote's landing")


# --- R7 ------------------------------------------------------------------------


func test_r7_the_old_names_go() -> void:
	assert_false(FileAccess.file_exists("%s/art/palette.gd" % GAME), "palette.gd is deleted")
	assert_false(FileAccess.file_exists("%s/art/palette.gd.uid" % GAME), "and its uid")
	assert_true(FileAccess.file_exists("res://assets/style/palette.txt"), "the art's list stays")
	var named := RegEx.new()
	named.compile("\\bPalette\\b")
	var scripts: Dictionary[String, String] = {}
	scripts_in(GAME, scripts)
	assert_gt(scripts.size(), 100, "the game's scripts are read")
	for path: String in scripts:
		var number: int = 0
		for line: String in scripts[path].split("\n"):
			number += 1
			if named.search(line) != null:
				fail_test("%s:%d names Palette" % [path, number])

	var colours: Script = UiColours
	assert_false(_has_constant(colours, "OLD"), "UiColours.OLD is deleted")
	for colour_name: StringName in UiColours.NAMES:
		assert_ne(UiColours.colour(colour_name), Deepglow.MISSING, "%s is a colour" % colour_name)
	assert_ne(UiColours.colour(&"knight"), Deepglow.MISSING, "a class's is a colour")
	assert_ne(UiColours.colour(&"claypits_light"), Deepglow.MISSING, "an area's light is one")
	# Each old name is an error now (Deepglow says so), and shows as magenta.
	for raw: String in FileAccess.get_file_as_string("res://assets/style/palette.txt").split("\n"):
		var fields: PackedStringArray = raw.strip_edges().split(" ", false)
		if fields.size() != 3 or UiColours.NAMES.has(StringName(fields[2])):
			continue
		assert_false(Deepglow.has_colour(StringName(fields[2])), "%s is no UI colour" % fields[2])
	assert_eq(UiColours.colour(&"silver"), Deepglow.MISSING, "an old name shows as magenta")
	assert_push_error("no colour is named 'silver'")

	var scenes: Array[String] = []
	_scenes_in(GAME, scenes)
	assert_gt(scenes.size(), 3, "the game's scenes are found")
	for path: String in scenes:
		var scene: PackedScene = load(path) as PackedScene
		assert_not_null(scene, "%s loads" % path)
		assert_true(scene != null and scene.can_instantiate(), "%s can be made" % path)
	var main: Main = make_main()
	assert_not_null(main, "the main scene is made")
	add_child_autofree(main)
	for i: int in 3:
		await get_tree().process_frame
	assert_not_null(main.world, "and runs")


func _scenes_in(folder: String, into: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".tscn"):
			into.append("%s/%s" % [folder, file])
	for sub: String in DirAccess.get_directories_at(folder):
		_scenes_in("%s/%s" % [folder, sub], into)

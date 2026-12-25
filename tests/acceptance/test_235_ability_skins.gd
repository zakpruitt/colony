extends "res://tests/acceptance/hero_windows_test_base.gd"
## Spec 235, ability skins: one ability of a hero drawn in a tone of its own, everything that
## ability's look paints and nothing else of the hero; kept, not looked up; listed on the Looks
## page, whose list scrolls.

const KNIGHT: StringName = &"knight"
const CLEAVE: StringName = &"cinder_cleave"
const SKYFALL: StringName = &"skyfall"
const DUSKFIRE: StringName = &"cinder_cleave_duskfire"
const VERDIGRIS: StringName = &"knight_verdigris"
const FIRST_FOUR: Array[StringName] = [&"knight", &"rogue", &"mage", &"cleric"]
const LAST_FOUR: Array[StringName] = [&"ranger", &"bard", &"tinker", &"witch_doctor"]
const PRICE: int = 1_100_000
## The least share of the colour wheel between a skin's colour and its class's or a colourway's.
const FAR: float = 60.0 / 360.0
## The scripts whose OLD_IDS no new id may hold.
const OLD_ID_TESTS: Array[String] = [
	"res://tests/acceptance/test_129_the_ranger_moves_over.gd",
	"res://tests/acceptance/test_136_the_tinker_moves_over.gd",
	"res://tests/acceptance/test_137_the_witch_doctor_moves_over.gd",
	"res://tests/acceptance/test_138_the_bard_moves_over.gd",
	"res://tests/acceptance/test_139_the_starters_move_over.gd",
]
## A level with all four abilities, and the ticks a phase of a fight plays.
const LEVEL: int = 30
const PHASE_TICKS: int = 200
## A tick of play, in the real seconds the world moves on by.
const TICK_SECONDS: float = 1.0 / Simulation.TICKS_PER_SECOND / GamePace.RATE
## The Looks page's rows and the room under a heading.
const ROW_TALL: float = 22.0
const UNDER_HEADING: float = 6.0
## The single hero window, full height or limited by the small room.
const WINDOW_TALL: float = 423.0
const WINDOW_SHORT: float = 390.0

# --- Helpers -------------------------------------------------------------------


## Every ability skin, in content order.
static func _skins() -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in Content.cosmetic_ids():
		if Content.cosmetic(id).kind == CosmeticDef.Kind.ABILITY_SKIN:
			found.append(id)
	return found


## The skin of class [param class_id]'s first ability, or &"".
static func _skin_of(class_id: StringName) -> StringName:
	for id: StringName in _skins():
		if Content.cosmetic(id).hero_class == class_id:
			return id
	return &""


## The first ability of class [param class_id] (place 0), or its second (place 1).
static func _ability_at(class_id: StringName, place: int) -> StringName:
	return Content.hero_class(class_id).abilities[place]


## How far apart two colours' hues are, a share of the wheel from 0 to 0.5.
static func _apart(a: Color, b: Color) -> float:
	var turn: float = fposmod(a.h - b.h, 1.0)
	return minf(turn, 1.0 - turn)


## The colours of [param colours] that are none of [param tone]'s three, white or black (the
## Deepglow black, [code]fill[/code], too), as html.
static func _strays(colours: Dictionary, tone: DeepglowTone) -> Array[String]:
	var allowed: Array[Color] = [
		tone.colour, tone.hot, tone.dim, Color.WHITE, Color.BLACK, Deepglow.colour(&"fill")
	]
	var found: Array[String] = []
	for colour: Color in colours:
		if not allowed.has(colour):
			found.append(colour.to_html(false))
	return found


## A party of [param classes] in 1280x720 (their artifacts found, so the save loads as theirs),
## each raised to [param level] and holding every node.
func _party(classes: Array[StringName], level: int = LEVEL) -> Main:
	var simulation := Simulation.new(1)
	for i: int in classes.size():
		stand_in(simulation.party, classes[i], i)
	var main: Main = _main_of(simulation, ROOM_LARGE)
	var held: Array[StringName] = []
	for hero: Hero in main.simulation.party.heroes:
		held.append(hero.class_id)
	assert_eq(held, classes, "setup: the party of %s" % [classes])
	for hero: Hero in main.simulation.party.heroes:
		raise(hero, level)
		hero.set_talents(_every_node(hero.class_id))
	_frame(main)
	return main


## Steps [param main] into a fight whose monsters cannot fall and hit for 1, and returns it.
func _hold_fight(main: Main) -> Battle:
	var battle: Battle = _fight(main)
	if battle == null:
		return null
	for monster: Combatant in battle.monsters:
		monster.max_health = 1_000_000_000
		monster.health = monster.max_health
		monster.damage = 1
	return battle


## Has every hero of [param main] use only the ability in [param place] of its class's four,
## ready now, from those it came into [param battle] with (kept by fighter id in [param held] the
## first time).
func _only(main: Main, battle: Battle, place: int, held: Dictionary[int, Array]) -> void:
	for hero: Hero in main.simulation.party.heroes:
		var fighter: Combatant = battle.combatant(hero.id)
		if not held.has(hero.id):
			held[hero.id] = fighter.abilities.duplicate()
		var keep: StringName = _ability_at(hero.class_id, place)
		var kept: Array[AbilityDef] = []
		for ability: AbilityDef in held[hero.id]:
			if ability.id == keep:
				kept.append(ability)
		fighter.abilities = kept
		fighter.pending_action = null
		fighter.action_ready_tick[keep] = 0


## Plays [param ticks] ticks of [param main], a tick a frame, with every hero's drawer recording,
## and returns every colour each drew, by class.
func _colours_drawn(main: Main, ticks: int) -> Dictionary[StringName, Dictionary]:
	var seen: Dictionary[StringName, Dictionary] = {}
	var drawers: Array[ClassDrawer] = []
	for hero: Hero in main.simulation.party.heroes:
		var drawer: ClassDrawer = main.world.class_drawers.drawer(hero.class_id)
		drawer.clear()
		drawer.recording = true
		drawers.append(drawer)
		seen[hero.class_id] = {}
	for i: int in ticks:
		_frame(main, 1, TICK_SECONDS)
		await get_tree().process_frame
		for drawer: ClassDrawer in drawers:
			var colours: Dictionary = seen[drawer.class_id()]
			for colour: Color in drawer.recorded.values():
				colours[colour] = true
	for drawer: ClassDrawer in drawers:
		drawer.recording = false
	return seen


## Fighter [param id]'s place of [param main]'s first monster.
func _first_monster(main: Main) -> int:
	return main.simulation.expedition.battle.monsters[0].id


## Tells [param main]'s world [param kind] from [param source] at [param target], of
## [param ability], now.
func _tell_world(
	main: Main, kind: SimEvent.Kind, source: int, target: int, ability: StringName
) -> void:
	var event := SimEvent.new(kind, main.simulation.tick, source, target, 5)
	event.ability_id = ability
	main.world.sim_event.emit(event)


## Lets every passing effect of [param main] end, no tick stepped.
func _effects_settle(main: Main) -> void:
	for i: int in 4:
		main.effects.advance(1.0)


## The colours of the sparks of a blow showing in [param main], as a set.
func _blow_sparks(main: Main) -> Dictionary:
	var found: Dictionary = {}
	for node: Node2D in main.world.fx.nodes(&"combat"):
		var particle: FxParticle = node as FxParticle
		if particle != null and particle.kind == &"spark":
			found[particle.color] = true
	return found


## The colour of the name of [param ability] showing over fighter [param id], or magenta.
func _callout(main: Main, id: int, ability: StringName) -> Color:
	var named: String = Content.ability(ability).display_name
	for node: Node2D in main.world.fx.nodes(&"ability_name"):
		var text: FxText = node as FxText
		if text != null and text.follow_id == id and text.text == named:
			return text.color
	return Color.MAGENTA


## Checks a blow, a callout and an ordinary strike and bolt of [param hero] in [param main]: the
## first ability's in [param skin]'s colours, the strike's and the bolt's in [param own]'s.
func _check_kit(main: Main, hero: Hero, skin: DeepglowTone, own: DeepglowTone) -> void:
	var what: String = String(hero.class_id)
	var first: StringName = _ability_at(hero.class_id, 0)
	var monster: int = _first_monster(main)
	_effects_settle(main)
	_tell_world(main, SimEvent.Kind.ABILITY_STARTED, hero.id, monster, first)
	_tell_world(main, SimEvent.Kind.ABILITY_USED, hero.id, monster, first)
	_tell_world(main, SimEvent.Kind.HIT, hero.id, monster, &"")
	var sparks: Dictionary = _blow_sparks(main)
	assert_true(sparks.has(skin.colour), "%s: its ability's blow throws the skin's sparks" % what)
	assert_eq(_strays(sparks, skin), [] as Array[String], "%s: and no other colour" % what)
	assert_eq(_callout(main, hero.id, first), skin.colour, "%s: its callout's name" % what)
	_effects_settle(main)
	var strike := SimEvent.new(SimEvent.Kind.ATTACK_STARTED, main.simulation.tick, hero.id, monster)
	main.world.sim_event.emit(strike)
	_tell_world(main, SimEvent.Kind.HIT, hero.id, monster, &"")
	sparks = _blow_sparks(main)
	assert_true(sparks.has(own.colour), "%s: an ordinary strike's sparks, its own" % what)
	assert_eq(_strays(sparks, own), [] as Array[String], "%s: and no skin's" % what)
	var bolts: Bolts = main.world.bolts
	var before: int = bolts.flying.size()
	var shot := SimEvent.new(
		SimEvent.Kind.PROJECTILE_LAUNCHED, main.simulation.tick, hero.id, monster, 15
	)
	bolts.launch(shot, 0.0)
	assert_eq(bolts.flying.size(), before + 1, "%s: an ordinary bolt flies" % what)
	if bolts.flying.size() == before + 1:
		assert_eq(bolts.flying[before].color, own.colour, "%s: in its own colour" % what)


## Plays a fight of [param classes] with each first ability skinned: what each first ability's
## look paints, its blow and its callout in the skin's colours; its second ability's, its strike
## and its bolt in the hero's.
func _check_classes(classes: Array[StringName]) -> void:
	var main: Main = _party(classes)
	var battle: Battle = _hold_fight(main)
	assert_not_null(battle, "%s: a fight" % [classes])
	if battle == null:
		return
	for class_id: StringName in classes:
		wear_colourway(main.simulation, class_id, _skin_of(class_id))
	_frame(main)
	var held: Dictionary[int, Array] = {}
	_only(main, battle, 0, held)
	var painted: Dictionary[StringName, Dictionary] = await _colours_drawn(main, PHASE_TICKS)
	for hero: Hero in main.simulation.party.heroes:
		var skin: DeepglowTone = Deepglow.of_colourway(_skin_of(hero.class_id))
		var colours: Dictionary = painted[hero.class_id]
		var what: String = "%s's %s" % [hero.class_id, _ability_at(hero.class_id, 0)]
		assert_true(colours.has(skin.colour), "%s: drawn in the skin's colour" % what)
		assert_eq(_strays(colours, skin), [] as Array[String], "%s: in nothing else" % what)
		_check_kit(main, hero, skin, HeroLooks.own_tone(hero.class_id))
	for hero: Hero in main.simulation.party.heroes:
		var fighter: Combatant = battle.combatant(hero.id)
		fighter.health = fighter.max_health / 2  # hurt, so a mending has someone to mend
	_only(main, battle, 1, held)
	painted = await _colours_drawn(main, PHASE_TICKS)
	for hero: Hero in main.simulation.party.heroes:
		var own: DeepglowTone = HeroLooks.own_tone(hero.class_id)
		var colours: Dictionary = painted[hero.class_id]
		var what: String = "%s's %s" % [hero.class_id, _ability_at(hero.class_id, 1)]
		assert_true(colours.has(own.colour), "%s: drawn in the class's colour" % what)
		assert_eq(_strays(colours, own), [] as Array[String], "%s: and no skin's" % what)
	if classes.has(&"ranger"):
		_check_bursts(main)
	main.free()


## The Ranger's bursts in [param main], through colourways put on and taken off: its drawer keeps
## the colours of the tones in use and no tone the looks have left behind.
func _check_bursts(main: Main) -> void:
	var drawer: RangerDrawer = main.world.class_drawers.drawer(&"ranger") as RangerDrawer
	var longshot: StringName = _ability_at(&"ranger", 0)
	for i: int in 6:
		for id: StringName in [&"ranger_autumn", &"ranger_frostpine"]:
			wear_colourway(main.simulation, &"ranger", id, i % 2 == 0)
			_frame(main)
			drawer.burst(Vector2.ZERO, 1, 0.0, drawer.tone())
			drawer.burst(Vector2.ZERO, 1, 0.0, main.world.looks.ability_tone(&"ranger", longshot))
	assert_lte(drawer._bursts.size(), 2, "the ranger's bursts keep only the tones in use")


## The look of the newest act of [param ability] [param drawer] shows, or null.
static func _look_of(drawer: ClassDrawer, ability: StringName) -> AbilityLook:
	var found: AbilityLook = null
	for act: ClassDrawer.Act in drawer.acts():
		if act.ability_id == ability:
			found = act.shown_by
	return found


## The mouse moved onto [param control] (on the UI layer), and the frames that see it.
func _point_at(main: Main, control: Control) -> void:
	mouse_move(main.ui.ui_to_world(control.get_global_rect().get_center()))
	main.hud.advance(STEP)
	await _frames()


## Turns the wheel down [param turns] times over [param control].
func _scroll_down_over(main: Main, control: Control, turns: int) -> void:
	var at: Vector2 = main.ui.ui_to_world(control.get_global_rect().get_center())
	mouse_move(at)
	for i: int in turns:
		mouse_button(at, true, MOUSE_BUTTON_WHEEL_DOWN)
		mouse_button(at, false, MOUSE_BUTTON_WHEEL_DOWN)
	main.hud.advance(STEP)
	await _frames()


## Every colour of [param texture]'s image, as a set.
static func _image_colours(texture: Texture2D) -> Dictionary:
	var found: Dictionary = {}
	if texture == null:
		return found
	var image: Image = texture.get_image()
	for y: int in image.get_height():
		for x: int in image.get_width():
			var colour: Color = image.get_pixel(x, y)
			if colour.a > 0.0:
				colour.a = 1.0
				found[Color(colour.r8 / 255.0, colour.g8 / 255.0, colour.b8 / 255.0)] = true
	return found


## True when [param colours] holds [param colour], to a byte.
static func _holds(colours: Dictionary, colour: Color) -> bool:
	return colours.has(Color(colour.r8 / 255.0, colour.g8 / 255.0, colour.b8 / 255.0))


# --- R1 ------------------------------------------------------------------------


func test_r1_an_ability_skin_is_a_tone_for_one_ability() -> void:
	var skins: Array[StringName] = _skins()
	assert_false(skins.is_empty(), "there are ability skins")
	for id: StringName in skins:
		var def: CosmeticDef = Content.cosmetic(id)
		assert_eq(def.validate(), PackedStringArray(), "%s is usable" % id)
		assert_false(def.hero_class.is_empty(), "%s names its class" % id)
		assert_false(def.ability.is_empty(), "%s names its ability" % id)
		for suffix: String in ["", "_hot", "_dim"]:
			var line: StringName = StringName(String(id) + suffix)
			assert_true(Deepglow.has_colour(line), "%s: the Deepglow list has %s" % [id, line])
	# One whose ability its class does not have is refused.
	var stray: CosmeticDef = Content.cosmetic(DUSKFIRE).duplicate() as CosmeticDef
	if stray != null:
		stray.ability = &"star_lance"
		var said: String = "\n".join(stray.validate())
		assert_string_contains(said, "star_lance is not one of knight's abilities")
	# Worn, it is the tone that ability is drawn in, and that ability's alone.
	var main: Main = _main(ROOM_LARGE)
	var looks: HeroLooks = main.world.looks
	assert_eq(looks.ability_tone(KNIGHT, CLEAVE).colour, Deepglow.colour(KNIGHT), "unworn: own")
	wear_colourway(main.simulation, KNIGHT, DUSKFIRE)
	_frame(main)
	var worn: DeepglowTone = looks.ability_tone(KNIGHT, CLEAVE)
	assert_eq(worn.colour, Deepglow.colour(DUSKFIRE), "worn: the skin's colour")
	assert_eq(worn.hot, Deepglow.colour(&"cinder_cleave_duskfire_hot"), "its hot")
	assert_eq(worn.dim, Deepglow.colour(&"cinder_cleave_duskfire_dim"), "its dim")
	assert_eq(looks.ability_tone(KNIGHT, SKYFALL), looks.tone_of(KNIGHT), "another: the hero's")
	assert_eq(looks.tone_of(KNIGHT).colour, Deepglow.colour(KNIGHT), "the hero keeps its own")


# --- R2 ------------------------------------------------------------------------


func test_r2_eight_skins() -> void:
	var skins: Array[StringName] = _skins()
	assert_eq(skins.size(), 8, "eight ability skins")
	var classes: Array[StringName] = []
	var last_effect: int = -1
	var ids: Array[StringName] = Content.cosmetic_ids()
	for id: StringName in ids:
		if Content.cosmetic(id).kind == CosmeticDef.Kind.EFFECT:
			last_effect = maxi(last_effect, ids.find(id))
	for id: StringName in skins:
		var def: CosmeticDef = Content.cosmetic(id)
		classes.append(def.hero_class)
		assert_eq(def.ability, _ability_at(def.hero_class, 0), "%s: its class's first ability" % id)
		assert_eq(def.price, PRICE, "%s: its price" % id)
		assert_gt(ids.find(id), last_effect, "%s: after the effects" % id)
		var colour: Color = Deepglow.colour(id)
		var others: Array[Color] = [Deepglow.colour(def.hero_class)]
		for other: StringName in ids:
			var each: CosmeticDef = Content.cosmetic(other)
			if each.kind == CosmeticDef.Kind.COLOURWAY and each.hero_class == def.hero_class:
				others.append(Deepglow.colour(other))
		assert_eq(others.size(), 3, "%s: its class and two colourways" % id)
		for other: Color in others:
			assert_gte(_apart(colour, other), FAR, "%s far from %s" % [id, other.to_html(false)])
	classes.sort()
	var every: Array[StringName] = Content.hero_class_ids().duplicate()
	every.sort()
	assert_eq(classes, every, "one for each class")
	# No id holds an old one, alone or joined by an underscore.
	for path: String in OLD_ID_TESTS:
		var script: GDScript = load(path) as GDScript
		var old: Array = script.get_script_constant_map().get("OLD_IDS", [])
		assert_false(old.is_empty(), "setup: %s's old ids" % path.get_file())
		for gone: Variant in old:
			var pattern := RegEx.create_from_string("(^|_)%s(_|$)" % str(gone))
			for id: StringName in skins:
				# Its own word, after the ability's id.
				var own: String = String(id).trim_prefix(String(Content.cosmetic(id).ability) + "_")
				assert_ne(own, String(id), "%s: the ability's id, then its own word" % id)
				assert_null(pattern.search(own), "%s holds the old id %s" % [id, gone])


# --- R3 ------------------------------------------------------------------------


func test_r3_the_ability_wears_it() -> void:
	await _check_classes(FIRST_FOUR)
	await _check_classes(LAST_FOUR)
	# Worn, a colourway put on under it, and taken off, mid-fight.
	var main: Main = _party(FIRST_FOUR)
	var battle: Battle = _hold_fight(main)
	if battle == null:
		return
	var knight: Hero = _hero(main, KNIGHT)
	var drawer: ClassDrawer = main.world.class_drawers.drawer(KNIGHT)
	var monster: int = _first_monster(main)
	var skin: DeepglowTone = Deepglow.of_colourway(DUSKFIRE)
	var verdigris: DeepglowTone = Deepglow.of_colourway(VERDIGRIS)
	var own: DeepglowTone = Deepglow.of_class(KNIGHT)
	var steps: Array[Array] = [
		[DUSKFIRE, true, skin, own],
		[VERDIGRIS, true, skin, verdigris],
		[DUSKFIRE, false, verdigris, verdigris],
		[VERDIGRIS, false, own, own],
	]
	for step: Array in steps:
		var id: StringName = step[0]
		var on: bool = step[1]
		var cleave_tone: DeepglowTone = step[2]
		var other_tone: DeepglowTone = step[3]
		var what: String = "%s %s" % ["on" if on else "off", id]
		wear_colourway(main.simulation, KNIGHT, id, on)
		_frame(main)
		_tell_world(main, SimEvent.Kind.ABILITY_USED, knight.id, monster, CLEAVE)
		_tell_world(main, SimEvent.Kind.ABILITY_USED, knight.id, monster, SKYFALL)
		var cleave: AbilityLook = _look_of(drawer, CLEAVE)
		var skyfall: AbilityLook = _look_of(drawer, SKYFALL)
		assert_not_null(cleave, "%s: a cleave shows" % what)
		assert_not_null(skyfall, "%s: a skyfall shows" % what)
		if cleave == null or skyfall == null:
			return
		assert_eq(cleave.tone().colour, cleave_tone.colour, "%s: Cinder Cleave's" % what)
		assert_eq(cleave.tone().hot, cleave_tone.hot, "%s: its hot" % what)
		assert_eq(skyfall.tone().colour, other_tone.colour, "%s: Skyfall keeps the hero's" % what)
		assert_eq(drawer.tone().colour, other_tone.colour, "%s: the drawer's, the hero's" % what)
		# Its blow, its callout, an ordinary strike and a bolt follow at once.
		_check_kit(main, knight, cleave_tone, other_tone)
	_check_ticks(main)
	main.free()


## Checks the numbers of burning's ticks in [param main]: the Knight's burn, from Cinder Cleave
## in Duskfire, ticks in Duskfire; a Mage's tick on the same monster (its Star Lance's burn,
## which the Knight's stronger one hides) keeps the Mage's own colour, and so does its kit.
func _check_ticks(main: Main) -> void:
	var knight: Hero = _hero(main, KNIGHT)
	var mage: Hero = _hero(main, &"mage")
	var monster: int = _first_monster(main)
	wear_colourway(main.simulation, KNIGHT, DUSKFIRE)
	_frame(main)
	var effects: AbilityEffects = main.effects.ability_effects
	var from: int = main.simulation.tick + 1
	var each: int = Simulation.TICKS_PER_SECOND
	var burn := SimEvent.new(SimEvent.Kind.STATUS_BEGAN, from, knight.id, monster, each * 10)
	burn.status = AbilityEffect.Status.BURNING
	burn.ability_id = CLEAVE
	main.world.sim_event.emit(burn)
	var shown: ShownStatus = effects.credit.statuses.find(monster, AbilityEffect.Status.BURNING)
	assert_eq(shown.source_id if shown != null else -1, knight.id, "setup: the Knight's burn shown")
	var skin: StringName = DUSKFIRE
	var ticks: Array[Array] = [[knight, skin], [mage, &"mage"]]
	for i: int in ticks.size():
		var hero: Hero = ticks[i][0]
		var wanted: StringName = ticks[i][1]
		var tick := SimEvent.new(SimEvent.Kind.HIT, from + each * (i + 1), hero.id, monster, 7)
		main.world.sim_event.emit(tick)
		var what: String = "%s's burn ticking" % hero.class_id
		assert_eq(effects.credit.status, AbilityEffect.Status.BURNING, "setup: %s" % what)
		assert_eq(effects.number_color(tick, UiColours.BONE), wanted, "%s: its number" % what)
		var kit: HitColours.Kit = effects.hit_colours.of(hero.id)
		var own: Color = (
			Deepglow.of_colourway(skin).colour
			if hero == knight
			else Deepglow.of_class(&"mage").colour
		)
		assert_eq(kit.colour, own, "%s: its kit" % what)


# --- R4 ------------------------------------------------------------------------


func test_r4_kept_not_looked_up() -> void:
	var main: Main = _party(FIRST_FOUR)
	var battle: Battle = _hold_fight(main)
	if battle == null:
		return
	for class_id: StringName in FIRST_FOUR:
		wear_colourway(main.simulation, class_id, _skin_of(class_id))
	_frame(main)
	var held: Dictionary[int, Array] = {}
	_only(main, battle, 0, held)
	_frame(main, 1, TICK_SECONDS)
	var looks: HeroLooks = main.world.looks
	var asks: int = looks.ability_asks
	var made: int = looks.tones_made
	var drawn: Dictionary[StringName, int] = {}
	for class_id: StringName in FIRST_FOUR:
		drawn[class_id] = main.world.class_drawers.drawer(class_id).drawn(_ability_at(class_id, 0))
	for i: int in 300:
		_frame(main, 1, TICK_SECONDS)
		await get_tree().process_frame
	var used: int = 0
	for class_id: StringName in FIRST_FOUR:
		var now: int = main.world.class_drawers.drawer(class_id).drawn(_ability_at(class_id, 0))
		used += 1 if now > drawn[class_id] else 0
	assert_eq(used, FIRST_FOUR.size(), "every skinned ability was drawn in the fight")
	assert_eq(looks.ability_asks, asks, "no ability's tone asked for in 300 frames")
	assert_eq(looks.tones_made, made, "no tone made")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_looks_page_lists_them_and_scrolls() -> void:
	for room: Vector2i in [ROOM_LARGE, ROOM_SMALL]:
		var main: Main = _main(room)
		var knight: Hero = _hero(main, KNIGHT)
		var shown: HeroWindow = _open(main, knight, HeroWindow.Page.LOOKS)
		main.hud.advance(STEP)
		await _frames()
		var what: String = "%dx%d" % [room.x, room.y]
		var height: float = WINDOW_TALL if room == ROOM_LARGE else WINDOW_SHORT
		assert_eq(shown.size.y, height, "%s: Looks fits the hero window" % what)
		var page: HeroLooksPage = shown.looks_page
		if room == ROOM_LARGE:
			_check_rows(page)
		await _check_scroll(main, page, what)
		await _check_try_on(main, page)
		# At full height the list ends before its second row can scroll halfway out.
		shown.set_body_height(WINDOW_SHORT - shown.chrome_height())
		await _frames()
		await _check_clipped(main, page, what)
		main.free()


## The headings, the skin's row and the rows' heights on [param page].
func _check_rows(page: HeroLooksPage) -> void:
	var headings: Array[String] = []
	for heading: Label in page.headings:
		headings.append(heading.text)
	var kinds: Array[String] = ["Skins", "Colourways", "Hats", "Effects", "Abilities"]
	assert_eq(headings, kinds, "five headings")
	var row: HeroLooksPage.Row = page.row_of(DUSKFIRE)
	assert_not_null(row, "the knight's skin has a row")
	if row == null:
		return
	assert_eq(row.name_label.text, "Duskfire: Cinder Cleave", "it names the skin and its ability")
	var skin: DeepglowTone = Deepglow.of_colourway(DUSKFIRE)
	assert_eq(row.swatch, [skin.colour, skin.hot, skin.dim] as Array[Color], "its three colours")
	for each: HeroLooksPage.Row in page.rows:
		assert_eq(each.size.y, ROW_TALL, "%s: 22 pixels" % each.id)
	for heading: Label in page.headings:
		var first: HeroLooksPage.Row = null
		for each: HeroLooksPage.Row in page.rows:
			if first == null and each.position.y > heading.position.y:
				first = each
		assert_not_null(first, "%s: a row under it" % heading.text)
		if first != null:
			var under: float = first.position.y - heading.position.y - UiText.LINE_HEIGHT
			assert_eq(under, UNDER_HEADING, "%s: 6 pixels under it" % heading.text)


## The list on [param page] scrolls by the wheel, the figure staying put.
func _check_scroll(main: Main, page: HeroLooksPage, what: String) -> void:
	var list: ScrollContainer = page.list
	assert_not_null(list, "%s: the rows are in a list" % what)
	if list == null or page.figure == null:
		return
	assert_true(list.get_v_scroll_bar().visible, "%s: a scroll bar" % what)
	assert_lte(list.get_global_rect().end.y, page.get_global_rect().end.y + 0.5, "%s: in it" % what)
	var figure_at: Vector2 = page.figure.get_global_transform_with_canvas().origin
	var last: HeroLooksPage.Row = page.rows[page.rows.size() - 1]
	assert_gt(last.get_global_rect().end.y, list.get_global_rect().end.y, "%s: the last unseen")
	await _scroll_down_over(main, page.rows[0], 30)
	assert_gt(list.scroll_vertical, 0, "%s: the wheel scrolls it" % what)
	var shown: Rect2 = list.get_global_rect()
	assert_lte(last.get_global_rect().end.y, shown.end.y + 0.5, "%s: at its foot" % what)
	assert_true(shown.has_point(page.row_of(DUSKFIRE).get_global_rect().get_center()), what)
	var moved: Vector2 = page.figure.get_global_transform_with_canvas().origin
	assert_eq(moved, figure_at, "%s: the figure stays put" % what)


## A row of [param page] answers pointing only where the list shows it: one scrolled half out of
## its top and one wholly out raise no tip and try nothing on from outside the list's box; the
## half that shows does.
func _check_clipped(main: Main, page: HeroLooksPage, what: String) -> void:
	var list: ScrollContainer = page.list
	if list == null or page.rows.size() < 2:
		return
	var half: HeroLooksPage.Row = page.rows[1]
	list.scroll_vertical = 0
	main.hud.advance(STEP)
	await _frames()
	var top: float = half.get_global_rect().position.y - list.get_global_rect().position.y
	list.scroll_vertical = int(top + ROW_TALL / 2.0)
	main.hud.advance(STEP)
	await _frames()
	var box: Rect2 = list.get_global_rect()
	var cut: Rect2 = half.get_global_rect()
	assert_lt(cut.position.y, box.position.y, "%s: setup: half above the list" % what)
	assert_gt(cut.end.y, box.position.y, "%s: setup: half in it" % what)
	var gone: Rect2 = page.rows[0].get_global_rect()
	var tip: UiTip = main.ui.tip
	for spot: Vector2 in [
		Vector2(cut.get_center().x, (cut.position.y + box.position.y) / 2.0), gone.get_center()
	]:
		await _point_at_ui(main, spot)
		assert_null(tip.hovered(), "%s: no tip outside the list at %s" % [what, spot])
		assert_eq(page.trying.text, "", "%s: nothing tried on at %s" % [what, spot])
	await _point_at_ui(main, Vector2(cut.get_center().x, (box.position.y + cut.end.y) / 2.0))
	assert_eq(tip.hovered(), half, "%s: the half that shows answers" % what)
	assert_ne(page.trying.text, "", "%s: and is tried on" % what)
	await _point_at_ui(main, Vector2(2, 2))
	list.scroll_vertical = int(list.get_v_scroll_bar().max_value)
	main.hud.advance(STEP)
	await _frames()


## Puts the mouse at [param at], in UI pixels, on [param main], and tells its tip (which follows
## no mouse in a test).
func _point_at_ui(main: Main, at: Vector2) -> void:
	mouse_move(main.ui.ui_to_world(at))
	main.ui.tip.point_at(at)
	main.hud.advance(STEP)
	await _frames()


## Pointing at the skin's row on [param page] (scrolled to it) tries it on, and the world is
## as it was.
func _check_try_on(main: Main, page: HeroLooksPage) -> void:
	var knight: Hero = _hero(main, KNIGHT)
	var sprite: CharacterSprite = main.world.cast.sprites.get(knight.id, null)
	var drawer: ClassDrawer = main.world.class_drawers.drawer(KNIGHT)
	var figure: CharacterSprite = page.figure
	var impacts: int = figure.moves.impacts
	var row: HeroLooksPage.Row = page.row_of(DUSKFIRE)
	await _point_at(main, row)
	assert_eq(page.trying.text, "Trying on: Duskfire", "the words")
	assert_eq(figure.moves.playing(), Content.ability(CLEAVE).move, "the figure casts it")
	var icon: TextureRect = page.trying_icon
	assert_not_null(icon, "an icon")
	if icon != null:
		assert_true(icon.is_visible_in_tree(), "it shows")
		var colours: Dictionary = _image_colours(icon.texture)
		assert_true(_holds(colours, Deepglow.colour(DUSKFIRE)), "the ability's icon, skinned")
		assert_false(_holds(colours, Deepglow.colour(KNIGHT)), "none of the class's colour")
		var words: Rect2 = page.trying.get_global_rect()
		var beside: Rect2 = icon.get_global_rect()
		assert_lt(absf(beside.get_center().y - words.get_center().y), beside.size.y, "beside")
	for i: int in 180:
		figure.advance(STEP)
	await _frames()
	assert_eq(figure.moves.impacts, impacts + 1, "the cast plays once")
	assert_eq(figure.moves.playing(), &"", "and is over")
	assert_eq(main.world.looks.ability_tone(KNIGHT, CLEAVE).colour, Deepglow.colour(KNIGHT), "")
	assert_eq(main.simulation.wardrobe.worn_on(KNIGHT, CLEAVE), &"", "nothing worn")
	assert_eq(drawer.acts().size(), 0, "nothing drawn in the world")
	if sprite != null:
		assert_eq(sprite.moves.playing(), &"", "the knight in the world does not move")
	mouse_move(main.ui.ui_to_world(Vector2(4, 4)))
	main.hud.advance(STEP)
	await _frames()
	assert_eq(page.trying.text, "", "pointing away ends it")
	if icon != null:
		assert_false(icon.visible, "and its icon")


# --- R6 ------------------------------------------------------------------------


func test_r6_old_saves_load() -> void:
	var sim := Simulation.new(1)
	var saved: Dictionary = _through_json(sim.to_save())
	saved.erase("wardrobe")
	assert_not_null(Simulation.from_save(saved), "a save from before the wardrobe loads")
	wear_colourway(sim, KNIGHT, DUSKFIRE)
	sim.step()
	var loaded: Simulation = Simulation.from_save(_through_json(sim.to_save()))
	assert_not_null(loaded, "a skin worn saves and loads")
	if loaded != null:
		assert_eq(loaded.wardrobe.worn_on(KNIGHT, CLEAVE), DUSKFIRE, "still worn")

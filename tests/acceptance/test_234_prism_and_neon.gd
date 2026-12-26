extends "res://tests/acceptance/hero_windows_test_base.gd"
## Spec 234: two effects any hero can wear over its colourway and under its hat, Prism (its
## colours turning through the wheel) and Neon (a harder, brighter line that flickers like a
## sign), done in the shaders the figure already has; and a hat counted over a head.
## Headless Godot runs no shader: these read the uniforms the shaders are handed, and the shader's
## code for the numbers HeroEffects shares with it. How the effects look is the lane's shots.

const KNIGHT: StringName = &"knight"
const MAGE: StringName = &"mage"
const VERDIGRIS: StringName = &"knight_verdigris"
const PRISM: StringName = &"prism"
const NEON: StringName = &"neon"
const HORNED_HELM: StringName = &"horned_helm"
const EFFECT_PRICE: int = 12_000_000
## The shader's uniforms an effect is worn by.
const UNIFORMS: Array[StringName] = [&"hero_effect", &"effect_beat"]

# --- Helpers -------------------------------------------------------------------


## The materials a hero's figure is drawn in: the figure's (its parts, life and hat draw in it),
## its ribbon's and its idle extras', by name; a missing one is left out.
static func _materials(sprite: CharacterSprite) -> Dictionary[String, ShaderMaterial]:
	var found: Dictionary[String, ShaderMaterial] = {"figure": sprite.look.figure}
	if sprite.look.cloth != null:
		found["ribbon"] = sprite.look.cloth
	if sprite.look.sparks != null:
		found["sparks"] = sprite.look.sparks.material as ShaderMaterial
	return found


## Asserts every material [param sprite] draws in wears [param kind] on [param beat].
func _assert_wears(
	sprite: CharacterSprite, kind: HeroEffects.Kind, beat: float, what: String
) -> void:
	var looks: Dictionary[String, ShaderMaterial] = _materials(sprite)
	assert_eq(looks.size(), 3, "%s: setup: a figure, a ribbon and extras" % what)
	for part: String in looks:
		var look: ShaderMaterial = looks[part]
		assert_eq(HeroEffects.worn(look), kind, "%s: the %s's material wears it" % [what, part])
		if kind != HeroEffects.Kind.NONE:
			var on: Variant = look.get_shader_parameter(UNIFORMS[1])
			assert_true(
				on is float and absf(float(str(on)) - beat) < 0.0001,
				"%s: the %s's beat" % [what, part]
			)


## Every node under [param node], itself first.
static func _nodes_under(node: Node) -> Array[Node]:
	var found: Array[Node] = [node]
	found.append_array(node.find_children("*", "", true, false))
	return found


## The value a constant of the flash shader is given in its code, or NAN when it has none.
static func _shader_constant(constant: String) -> float:
	var code: String = CharacterSprite.FLASH_SHADER.code
	var found := RegEx.create_from_string("const float %s = ([0-9.]+);" % constant).search(code)
	return found.get_string(1).to_float() if found != null else NAN


## Asserts the flash shader declares the effect's uniforms and wears the effects as
## [HeroEffects] says, by the numbers it shares with it.
func _assert_shader_shares(names: Array[String]) -> void:
	var declared: Array[StringName] = []
	for uniform: Dictionary in CharacterSprite.FLASH_SHADER.get_shader_uniform_list():
		var named: String = uniform["name"]
		declared.append(StringName(named))
	for uniform: StringName in UNIFORMS:
		assert_true(uniform in declared, "the flash shader has %s" % uniform)
	for constant: String in names:
		var own: float = (HeroEffects as Script).get_script_constant_map().get(constant, INF)
		assert_eq(_shader_constant(constant), own, "the shader's %s is HeroEffects'" % constant)


## Puts on [param id] for [param class_id] and plays a frame, so the world hears it.
func _wear(main: Main, class_id: StringName, id: StringName, on: bool = true) -> void:
	MainFixture.wear_colourway(main.simulation, class_id, id, on)
	_frame(main)


# --- R1 ------------------------------------------------------------------------


func test_r1_two_effects() -> void:
	var names: Dictionary[StringName, String] = {PRISM: "Prism", NEON: "Neon"}
	var last_hat: int = 0
	for id: StringName in HeroHat.ids():
		last_hat = maxi(last_hat, Content.cosmetic(id).order)
	var orders: Array[int] = []
	for id: StringName in names:
		var def: CosmeticDef = Content.cosmetic(id)
		assert_not_null(def, "%s is content" % id)
		if def == null:
			continue
		assert_eq(def.display_name, names[id], "its name")
		assert_eq(def.kind, CosmeticDef.Kind.EFFECT, "an effect")
		assert_eq(def.hero_class, &"", "for no one class")
		assert_eq(def.price, EFFECT_PRICE, "its price")
		assert_gt(def.order, last_hat, "ordered after the hats")
		assert_eq(def.validate(), PackedStringArray(), "valid")
		orders.append(def.order)
		var sim := Simulation.new(1)
		for class_id: StringName in Content.hero_class_ids():
			assert_true(sim.wardrobe.fits(class_id, id), "%s fits %s" % [id, class_id])
	assert_eq(orders.size(), 2, "both")
	if orders.size() == 2:
		assert_lt(orders[0], orders[1], "Prism, then Neon")
	assert_eq(HeroEffects.of(PRISM), HeroEffects.Kind.PRISM, "Prism's look")
	assert_eq(HeroEffects.of(NEON), HeroEffects.Kind.NEON, "Neon's look")
	var effects: int = 0
	for id: StringName in Content.cosmetic_ids():
		if Content.cosmetic(id).kind == CosmeticDef.Kind.EFFECT:
			effects += 1
			assert_true(HeroEffects.KINDS.has(id), "%s has a look in the view's table" % id)
	assert_eq(effects, 2, "two effects in data/")


# --- R2 ------------------------------------------------------------------------


func test_r2_prism() -> void:
	_assert_shader_shares(["PRISM_SECONDS", "EFFECT_DARK"])
	assert_eq(HeroEffects.PRISM_SECONDS, 8.0, "one turn in 8 seconds")
	var main: Main = _main()
	_frame(main)
	var knight: Hero = _hero(main, KNIGHT)
	var mage: Hero = _hero(main, MAGE)
	var sprite: CharacterSprite = main.world.character(knight.id)
	var other: CharacterSprite = main.world.character(mage.id)
	_assert_wears(sprite, HeroEffects.Kind.NONE, 0.0, "at first")
	var nodes_before: Array[Node] = _nodes_under(sprite)

	_wear(main, KNIGHT, VERDIGRIS)
	_wear(main, KNIGHT, HORNED_HELM)
	_wear(main, KNIGHT, PRISM)
	assert_eq(main.world.looks.effect_of(KNIGHT), PRISM, "the looks have it")
	assert_eq(sprite.look.effect, PRISM, "the world's knight wears it")
	var places: Array[Hero] = main.simulation.party.heroes
	var knight_beat: float = HeroEffects.beat_of(places.find(knight))
	_assert_wears(sprite, HeroEffects.Kind.PRISM, knight_beat, "Prism")
	assert_eq(sprite.look.colourway, VERDIGRIS, "over its colourway")
	var hat: Sprite2D = sprite.look.crowned.node
	assert_not_null(hat, "under its hat")
	if hat != null:
		assert_true(hat.use_parent_material, "the hat draws in the figure's material, so turns")
	var life: CanvasItem = sprite.get_node_or_null("Mirror/Life") as CanvasItem
	assert_not_null(life, "setup: a life")
	if life != null:
		assert_same(life.material, sprite.look.figure, "the drone and eyes draw in the figure's")
	assert_eq(HeroMaterial.worn(sprite.look.figure), HeroMaterial.Kind.MOLTEN, "its material kept")

	_wear(main, MAGE, PRISM)
	var mage_beat: float = HeroEffects.beat_of(places.find(mage))
	_assert_wears(other, HeroEffects.Kind.PRISM, mage_beat, "the mage's Prism")
	assert_ne(knight_beat, mage_beat, "two heroes out of step by their places")

	_wear(main, KNIGHT, NEON)
	_assert_wears(sprite, HeroEffects.Kind.NEON, knight_beat, "changed to Neon")
	_wear(main, KNIGHT, NEON, false)
	_assert_wears(sprite, HeroEffects.Kind.NONE, 0.0, "taken off")
	assert_eq(sprite.look.effect, &"", "nothing worn")
	assert_same(main.world.character(knight.id), sprite, "the same sprite")
	var nodes_now: Array[Node] = _nodes_under(sprite)
	assert_eq(nodes_now.size(), nodes_before.size() + 1, "no node made but the hat's")
	for node: Node in nodes_before:
		assert_true(node in nodes_now, "%s kept, not rebuilt" % node.name)
	# The turn is the shader's: the shader's clock, never a parameter set by a frame.
	var code: String = CharacterSprite.FLASH_SHADER.code
	assert_true(code.contains("effected(shade, TIME)"), "the effect runs on the shader's TIME")
	assert_true(code.contains("t / PRISM_SECONDS"), "Prism turns by it")


# --- R3 ------------------------------------------------------------------------


func test_r3_neon() -> void:
	_assert_shader_shares(
		[
			"NEON_CYCLE",
			"NEON_DIPS_FROM",
			"NEON_DIPS_SPREAD",
			"NEON_SHIFT",
			"NEON_DIP_EVERY",
			"NEON_DIP",
			"NEON_LOW",
			"NEON_GREY",
			"NEON_SATURATE",
			"NEON_BRIGHTEN",
			"NEON_RIM",
		]
	)
	assert_gt(HeroEffects.NEON_SATURATE, 0.0, "pushed toward full saturation")
	assert_gt(HeroEffects.NEON_BRIGHTEN, 1.0, "and brightened")
	assert_gt(HeroEffects.NEON_RIM, HeroEffects.NEON_BRIGHTEN, "its rim lifted further: wider")
	var main: Main = _main()
	_frame(main)
	var places: Array[Hero] = main.simulation.party.heroes
	var beats: Array[float] = []
	for hero: Hero in places:
		_wear(main, hero.class_id, NEON)
		var beat: float = HeroEffects.beat_of(places.find(hero))
		_assert_wears(main.world.character(hero.id), HeroEffects.Kind.NEON, beat, "Neon")
		assert_false(beat in beats, "%s on a beat of its own" % hero.class_id)
		beats.append(beat)

	# Steady for most of a cycle, then two or three quick dips, never dark; each beat its own.
	var cycles: int = 12
	var step: float = 0.005
	var steady: int = 0
	var samples: int = int(cycles * HeroEffects.NEON_CYCLE / step)
	var dip_counts: Array[int] = []
	var lowest: float = 1.0
	var dips: int = 0
	var was_low: bool = false
	for i: int in samples:
		var light: float = HeroEffects.neon_light(i * step, 0.0)
		lowest = minf(lowest, light)
		steady += 1 if light == 1.0 else 0
		if light < 1.0 and not was_low:
			dips += 1
		was_low = light < 1.0
		if (i + 1) % int(HeroEffects.NEON_CYCLE / step) == 0:
			dip_counts.append(dips)
			dips = 0
	assert_gt(lowest, 0.0, "never fully dark")
	assert_gt(float(steady) / samples, 0.85, "steady for most of each cycle")
	for count: int in dip_counts:
		assert_between(count, 2, 3, "two or three dips a cycle: %s" % [dip_counts])
	assert_true(2 in dip_counts and 3 in dip_counts, "two, and three: %s" % [dip_counts])
	var offbeat: bool = false
	for i: int in int(HeroEffects.NEON_CYCLE / step):
		offbeat = (
			offbeat
			or HeroEffects.neon_light(i * step, 0.0) != HeroEffects.neon_light(i * step, beats[1])
		)
	assert_true(offbeat, "another beat dips at other times")


# --- R4 ------------------------------------------------------------------------


func test_r4_what_follows_and_what_stays() -> void:
	var main: Main = _main(ROOM_LARGE)
	_frame(main)
	var knight: Hero = _hero(main, KNIGHT)
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.LOOKS)
	main.hud.advance(STEP)
	_wear(main, KNIGHT, VERDIGRIS)
	_wear(main, KNIGHT, NEON)
	shown.advance(0.0)
	main.hud.advance(STEP)
	var worn: DeepglowTone = Deepglow.of_colourway(VERDIGRIS)

	# What the hero throws keeps the colourway's steady colours.
	var drawer: ClassDrawer = main.world.class_drawers.drawer(KNIGHT)
	assert_eq(drawer.tone().colour, worn.colour, "a drawer's tone, the colourway's")
	assert_eq(drawer.tone().hot, worn.hot, "its hot")
	var effects: CombatEffects = main.effects
	assert_eq(effects.hit_colours.of(knight.id).colour, worn.colour, "a hit kit's colour")
	assert_eq(effects.hit_colours.of(knight.id).dim, worn.dim, "its dim")
	var bolts: Bolts = main.world.bolts
	var before: int = bolts.flying.size()
	bolts.launch(
		SimEvent.new(
			SimEvent.Kind.PROJECTILE_LAUNCHED, main.simulation.tick, knight.id, knight.id, 15
		),
		0.0
	)
	assert_eq(bolts.flying.size(), before + 1, "setup: a bolt in flight")
	if bolts.flying.size() == before + 1:
		assert_eq(bolts.flying[before].color, worn.colour, "a bolt's colour, the colourway's")
	_wear(main, KNIGHT, VERDIGRIS, false)
	assert_eq(drawer.tone().colour, Deepglow.colour(KNIGHT), "with none, the class's own")
	assert_eq(effects.hit_colours.of(knight.id).colour, Deepglow.colour(KNIGHT), "the kit's too")
	shown.advance(0.0)
	main.hud.advance(STEP)

	# Every portrait and the Looks figure wear it.
	var row: int = main.simulation.party.heroes.find(knight)
	var pictures: Dictionary[String, CanvasItem] = {
		"frame": main.hud.frames[row].icon,
		"window": shown.portrait,
		"tally": main.hud.tally.portraits[row],
	}
	for card: RosterCard in main.hud.shop.heroes.field_cards:
		if card.hero_id == knight.id:
			pictures["Camp card"] = card.picture
	assert_eq(pictures.size(), 4, "setup: a Camp card for the knight")
	for where: String in pictures:
		var picture: CanvasItem = pictures[where]
		assert_eq(HeroEffects.worn(picture.material), HeroEffects.Kind.NEON, "the %s's" % where)
	var page: HeroLooksPage = shown.looks_page
	assert_not_null(page.figure, "setup: the Looks figure")
	if page.figure != null:
		assert_eq(page.figure.look.effect, NEON, "the Looks figure wears it")
		assert_eq(HeroEffects.worn(page.figure.look.figure), HeroEffects.Kind.NEON, "its material")
	_wear(main, KNIGHT, NEON, false)
	shown.advance(0.0)
	main.hud.advance(STEP)
	for where: String in pictures:
		var picture: CanvasItem = pictures[where]
		assert_eq(HeroEffects.worn(picture.material), HeroEffects.Kind.NONE, "off: %s" % where)
	if page.figure != null:
		assert_eq(page.figure.look.effect, &"", "and off the Looks figure")
	# The class's tint in words stays the class's.
	assert_eq(ClassTint.of(knight), KNIGHT, "the UI's class-tinted words")


# --- R5 ------------------------------------------------------------------------


func test_r5_calm() -> void:
	# No flash of the whole figure faster than three a second: no 1-second span holds more than
	# three of Neon's dips, whatever the beat; Prism never flashes, its turn moving smoothly.
	var step: float = 0.005
	var per_second: int = int(1.0 / step)
	for beat: float in [0.0, 0.25, 0.5, 0.75]:
		var starts: Array[float] = []
		var was_low: bool = false
		for i: int in int(40.0 / step):
			var low: bool = HeroEffects.neon_light(i * step, beat) < 1.0
			if low and not was_low:
				starts.append(i * step)
			was_low = low
		assert_gt(starts.size(), 10, "setup: dips seen")
		for i: int in range(3, starts.size()):
			assert_gt(starts[i] - starts[i - 3], 1.0, "no four dips in a second, beat %s" % beat)
	var most: float = 0.0
	for i: int in per_second * 16:
		var turned: float = absf(
			HeroEffects.prism_turn((i + 1) * step, 0.0) - HeroEffects.prism_turn(i * step, 0.0)
		)
		most = maxf(most, minf(turned, 1.0 - turned))
	assert_lt(most, 0.01, "Prism turns smoothly: never a jump")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_looks_page_lists_them() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = _hero(main, KNIGHT)
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.LOOKS)
	main.hud.advance(STEP)
	var page: HeroLooksPage = shown.looks_page
	var headings: Array[String] = []
	for heading: Label in page.headings:
		headings.append(heading.text)
	# Spec 235 lists the ability skins after the effects.
	var kinds: Array[String] = ["Skins", "Colourways", "Hats", "Effects", "Abilities"]
	assert_eq(headings, kinds, "Effects after Hats")
	var ids: Array[StringName] = []
	for row: HeroLooksPage.Row in page.rows:
		ids.append(row.id)
	var effects: Array[StringName] = [PRISM, NEON]
	assert_eq(ids.slice(ids.size() - 3, ids.size() - 1), effects, "their rows, before the skin")
	assert_eq(ids.size(), 10, "a skin, two colourways, four hats, two effects and a skin")
	var effects_heading: Label = page.headings[3]
	var last_hat: HeroLooksPage.Row = page.row_of(&"mushroom_cap")
	var swatches: Array[HeroLooksPage.EffectSwatch] = []
	for id: StringName in [PRISM, NEON]:
		var row: HeroLooksPage.Row = page.row_of(id)
		assert_gt(effects_heading.position.y, last_hat.position.y, "the heading after the hats")
		assert_gt(row.position.y, effects_heading.position.y, "%s under it" % id)
		assert_eq(row.name_label.text, Content.cosmetic(id).display_name, "its name")
		assert_eq(row.state.text, UiFormat.group_thousands(EFFECT_PRICE), "its price")
		assert_not_null(row.effect_swatch, "%s's swatch" % id)
		if row.effect_swatch != null:
			swatches.append(row.effect_swatch)
			assert_eq(row.effect_swatch.colours.size(), 3, "three squares")
			assert_eq(row.effect_swatch.kind, HeroEffects.KINDS[id], "showing its own")
	assert_null(page.row_of(&"crown").effect_swatch, "a hat's row has none")
	assert_eq(swatches.size(), 2, "setup: two swatches")
	if swatches.size() != 2:
		return

	# At work in the shader while the page is seen (its list scrolled down to them, spec 235):
	# painted once in the hero's colours, each swatch wears its effect, and nothing is drawn
	# again as it plays.
	page.list.scroll_vertical = int(page.list.get_v_scroll_bar().max_value)
	var tone: DeepglowTone = HeroLooks.own_tone(KNIGHT)
	var draws: Array[int] = [0]
	for i: int in 2:
		main.hud.advance(STEP)
		await get_tree().process_frame
	for swatch: HeroLooksPage.EffectSwatch in swatches:
		var wears: HeroEffects.Kind = HeroEffects.worn(swatch.material)
		var own: HeroEffects.Kind = swatch.kind
		assert_eq(wears, own, "%s wears it" % own)
		var painted: Array[Color] = swatch.colours
		var hers: Array[Color] = [tone.colour, tone.hot, tone.dim]
		assert_eq(painted, hers, "the hero's colours")
		assert_true(swatch.is_visible_in_tree(), "%s at work while seen" % swatch.kind)
		swatch.draw.connect(func() -> void: draws[0] += 1)
	for i: int in 30:
		main.hud.advance(STEP)
		await get_tree().process_frame
	assert_eq(draws[0], 0, "nothing drawn again as they play")

	# Hidden with the page, they stop.
	_click(main, shown.tab_buttons[HeroWindow.Page.HERO])
	main.hud.advance(STEP)
	for swatch: HeroLooksPage.EffectSwatch in swatches:
		assert_false(
			swatch.is_visible_in_tree(), "%s still while the page is not seen" % swatch.kind
		)
	_click(main, shown.tab_buttons[HeroWindow.Page.LOOKS])
	main.hud.advance(STEP)
	for swatch: HeroLooksPage.EffectSwatch in swatches:
		assert_true(swatch.is_visible_in_tree(), "at work again")

	# Pointed at, an effect is tried on the figure over what is worn.
	_wear(main, KNIGHT, VERDIGRIS)
	main.hud.advance(STEP)
	page.try_on(PRISM)
	assert_eq(page.figure.look.effect, PRISM, "tried on")
	assert_eq(page.figure.look.colourway, VERDIGRIS, "over the colourway worn")
	assert_eq(main.world.character(knight.id).look.effect, &"", "the world's knight as it was")
	page.try_on(&"")
	assert_eq(page.figure.look.effect, &"", "off again")
	# The swatches take the colours the hero wears.
	var verdigris: Color = Deepglow.of_colourway(VERDIGRIS).colour
	assert_eq(swatches[0].colours[0], verdigris, "a swatch in the colourway worn")


# --- R7 ------------------------------------------------------------------------


func test_r7_a_hat_counts_over_a_head() -> void:
	var main: Main = _main()
	var battle: Battle = _into_fight(main)
	assert_not_null(battle, "setup: a fight")
	if battle == null:
		return
	_frame(main)
	var knight: Hero = _hero(main, KNIGHT)
	var sprite: CharacterSprite = main.world.character(knight.id)
	var drawer: ClassDrawer = main.world.class_drawers.drawer(KNIGHT)
	var bare: Vector2 = drawer.head_of(knight.id)
	var canvas_top: float = (
		sprite.position.y - roundf(drawer.height_of(knight.id) + SpriteBounds.hover(sprite))
	)
	assert_eq(bare.y, canvas_top, "bare, the head is where it was: the canvas's top")
	var marks: StatusMarks = main.effects.ability_effects.marks
	var bare_box: Rect2 = marks._body_of(knight.id, sprite)
	assert_eq(bare_box, SpriteBounds.body_rect(sprite), "setup: a mark's body, kept")

	_wear(main, KNIGHT, HORNED_HELM)
	var body: Rect2 = SpriteBounds.body_rect(sprite)
	assert_lt(body.position.y, canvas_top, "setup: the helm rises over the canvas")
	var hatted: Vector2 = drawer.head_of(knight.id)
	assert_eq(hatted.y, roundf(body.position.y), "in a hat, over the hat's top")
	assert_lt(hatted.y, bare.y, "higher than bare")
	var marked: Rect2 = marks._body_of(knight.id, sprite)
	assert_eq(marked.position.y, body.position.y, "a mark's kept box dropped: the hat's top")
	assert_eq(marked.size, body.size, "its size")
	_wear(main, KNIGHT, HORNED_HELM, false)
	assert_eq(drawer.head_of(knight.id).y, bare.y, "taken off, as it was")
	marked = marks._body_of(knight.id, sprite)
	assert_eq(marked.position.y, bare_box.position.y, "and the mark's box")
	assert_eq(marked.size, bare_box.size, "its size")


## What rises over an ally's head clears its hat: the Ranger's howl notes and blossoms, the Mage's
## afterglow and the Tinker's readout, on the knight in the tallest hat; bare, where they were.
func test_r7_what_rises_over_a_head_clears_a_hat() -> void:
	var main: Main = _main()
	var battle: Battle = _into_fight(main)
	assert_not_null(battle, "setup: a fight")
	if battle == null:
		return
	_frame(main)
	var knight: Hero = _hero(main, KNIGHT)
	var sprite: CharacterSprite = main.world.character(knight.id)
	var drawers: ClassDrawers = main.world.class_drawers
	var pounce: RangerPounce = drawers.drawer(&"ranger")._looks[RangerPounce.ID]
	var snare: RangerSnare = drawers.drawer(&"ranger")._looks[RangerSnare.ID]
	var rift: MageRift = drawers.drawer(&"mage")._looks[MageRift.ID]
	var scan: TinkerScan = drawers.drawer(&"tinker")._looks[TinkerScan.ID]
	var height: float = drawers.drawer(KNIGHT).height_of(knight.id)
	var canvas_top: float = sprite.position.y - roundf(height + SpriteBounds.hover(sprite))
	assert_eq(pounce.note_over(knight.id).y, canvas_top - 2.0, "bare: a note where it was")
	assert_eq(snare.bloom_over(knight.id).y, canvas_top - 3.0, "a bloom")
	assert_eq(rift.glow_over(knight.id, 0.0).y, canvas_top - 2.0, "a star of the afterglow")
	assert_eq(scan.readout_top(knight.id, 0.0), canvas_top - TinkerScan.READOUT_OVER, "the readout")
	_wear(main, KNIGHT, HORNED_HELM)
	var hat_top: float = roundf(SpriteBounds.body_rect(sprite).position.y)
	assert_lt(hat_top, canvas_top, "setup: the helm rises over the canvas")
	assert_eq(pounce.note_over(knight.id).y, hat_top - 2.0, "a note over the helm")
	assert_eq(snare.bloom_over(knight.id).y, hat_top - 3.0, "a bloom over it")
	assert_eq(rift.glow_over(knight.id, 0.0).y, hat_top - 2.0, "a star over it")
	assert_eq(
		scan.readout_top(knight.id, 0.0), hat_top - TinkerScan.READOUT_OVER, "the readout over it"
	)
	_wear(main, KNIGHT, HORNED_HELM, false)


# --- R8 ------------------------------------------------------------------------


func test_r8_still_costs_nothing_more() -> void:
	var main: Main = _main()
	_frame(main)
	for kind: HeroEffects.Kind in [HeroEffects.Kind.PRISM, HeroEffects.Kind.NEON]:
		HeroEffects.for_picture(kind)  # the pictures' materials, made once for the process
	var heroes: Array[Hero] = main.simulation.party.heroes
	var set_before: int = HeroMaterial.parameters_set
	_wear(main, heroes[0].class_id, PRISM)
	var one: int = HeroMaterial.parameters_set - set_before
	assert_eq(one, 3 * UNIFORMS.size(), "putting one on sets its uniforms once a material")
	for i: int in heroes.size():
		_wear(main, heroes[i].class_id, PRISM if i % 2 == 0 else NEON)
	for i: int in 400:
		_frame(main, 0)
		if main.world.cast.reach_due.is_empty():
			break
	await get_tree().process_frame
	set_before = HeroMaterial.parameters_set
	for i: int in 60:
		_frame(main, 0)
		await get_tree().process_frame
	assert_eq(HeroMaterial.parameters_set, set_before, "no shader parameter set on a still frame")
	for i: int in heroes.size():
		var sprite: CharacterSprite = main.world.character(heroes[i].id)
		var kind: HeroEffects.Kind = HeroEffects.Kind.PRISM if i % 2 == 0 else HeroEffects.Kind.NEON
		assert_eq(HeroEffects.worn(sprite.look.figure), kind, "%s wears it" % heroes[i].class_id)

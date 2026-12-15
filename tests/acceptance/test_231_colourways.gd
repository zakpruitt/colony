extends MainFixture
## Spec 231: a colourway puts a hero in a colour the player chose, in the world, in what it does
## and in its pictures, and costs nothing a frame.

const KNIGHT: StringName = &"knight"
const VERDIGRIS: StringName = &"knight_verdigris"
## The four of a new game, and a colourway for each.
const FOUR: Dictionary[StringName, StringName] = {
	&"knight": &"knight_verdigris",
	&"mage": &"mage_sunfire",
	&"rogue": &"rogue_viper",
	&"cleric": &"cleric_rosewater",
}


func _hero_in_class(main: Main, class_id: StringName) -> Hero:
	for hero: Hero in main.simulation.party.heroes:
		if hero.class_id == class_id:
			return hero
	return null


## Every colour of the pixels each part of [param sprite] draws, as html, by part name.
func _part_colours(sprite: CharacterSprite) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for part: Sprite2D in _sprites_under(sprite):
		var atlas: AtlasTexture = part.texture as AtlasTexture
		if atlas == null:
			continue
		var image: Image = SpriteBounds.image_of(atlas.atlas).get_region(Rect2i(atlas.region))
		image.convert(Image.FORMAT_RGBA8)
		for y: int in image.get_height():
			for x: int in image.get_width():
				var pixel: Color = image.get_pixel(x, y)
				if pixel.a > 0.5:
					found[pixel.to_html(false)] = true
	return found


## The bytes of every part's texture under [param sprite], in order.
func _part_bytes(sprite: CharacterSprite) -> Array[PackedByteArray]:
	var found: Array[PackedByteArray] = []
	for part: Sprite2D in _sprites_under(sprite):
		var atlas: AtlasTexture = part.texture as AtlasTexture
		var image: Image = SpriteBounds.image_of(atlas.atlas).get_region(Rect2i(atlas.region))
		image.convert(Image.FORMAT_RGBA8)
		found.append(image.get_data())
	return found


func _sprites_under(node: Node) -> Array[Sprite2D]:
	var found: Array[Sprite2D] = []
	for child: Node in node.find_children("*", "Sprite2D", true, false):
		found.append(child as Sprite2D)
	return found


func _ribbon_on(sprite: CharacterSprite) -> HeroCloth:
	for child: Node in sprite.get_children():
		if child is HeroCloth:
			return child as HeroCloth
	return null


func _sparks_of(sprite: CharacterSprite) -> HeroSparks:
	for child: Node in sprite.get_children():
		if child is HeroSparks:
			return child as HeroSparks
	return null


func _cloth_colours(cloth: HeroCloth) -> Array[Color]:
	var found: Array[Color] = []
	for pixel: Vector2 in cloth.pixels():
		found.append(cloth.colour_at(Vector2i(pixel)))
	return found


func _tone_names(tone: DeepglowTone) -> Array[String]:
	return [tone.colour.to_html(false), tone.hot.to_html(false), tone.dim.to_html(false)]


## Which of [param tone]'s colour, hot and dim (0, 1, 2) are among [param colours].
func _drawn_in(colours: Dictionary[String, bool], tone: DeepglowTone) -> Array[int]:
	var found: Array[int] = []
	var names: Array[String] = _tone_names(tone)
	for i: int in names.size():
		if colours.has(names[i]):
			found.append(i)
	return found


func _image_colours(texture: Texture2D) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	var image: Image = texture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a > 0.5:
				found[pixel.to_html(false)] = true
	return found


## A main scene whose party holds a tinker and a ranger (a lamp, a drone and a pet) beside the
## knight and the mage.
func _main_with_tinker() -> Main:
	var sim: Simulation = Simulation.new(Main.SIMULATION_SEED, Main.STAGE_SHAPE)
	stand_in(sim.party, &"tinker", MAGE_PLACE)
	for place: int in sim.party.heroes.size():
		if sim.party.heroes[place].class_id == &"rogue":
			stand_in(sim.party, &"ranger", place)
	sim.party.artifacts.assign([&"ranger", &"tinker"])
	return _main_of(sim)


## Asserts that [param sprite] of class [param class_id] shows no pixel in the class's colours
## (its lamp and pet too) and shows colourway [param id]'s.
func _assert_dyed(sprite: CharacterSprite, class_id: StringName, id: StringName) -> void:
	var shown: Dictionary[String, bool] = _part_colours(sprite)
	for colour: String in _tone_names(HeroLooks.class_tone(class_id)):
		assert_false(shown.has(colour), "no %s pixel left in the %s" % [colour, class_id])
	assert_true(shown.has(Deepglow.colour(id).to_html(false)), "%s shows" % id)


# --- Tests ---------------------------------------------------------------------


func test_r1_a_colourways_colours_are_in_the_one_list() -> void:
	var count: int = 0
	for id: StringName in Content.cosmetic_ids():
		if Content.cosmetic(id).kind != CosmeticDef.Kind.COLOURWAY:
			continue
		count += 1
		for suffix: String in ["", "_hot", "_dim"]:
			assert_true(
				Deepglow.has_colour(StringName(id + suffix)), "%s%s is listed" % [id, suffix]
			)
		var base: Color = Deepglow.colour(id)
		var hot: Color = Deepglow.colour(StringName(id + "_hot"))
		var dim: Color = Deepglow.colour(StringName(id + "_dim"))
		var bases: Array[float] = [base.r, base.g, base.b]
		var hots: Array[float] = [hot.r, hot.g, hot.b]
		var dims: Array[float] = [dim.r, dim.g, dim.b]
		for channel: int in 3:
			var made_hot: float = bases[channel] + (1.0 - bases[channel]) * 0.72
			var made_dim: float = bases[channel] * 0.42
			assert_almost_eq(hots[channel], made_hot, 1.0 / 255.0, "%s's hot, as a class's" % id)
			assert_almost_eq(dims[channel], made_dim, 1.0 / 255.0, "%s's dim" % id)
	assert_eq(count, 16, "the sixteen colourways")


func test_r2_one_answer_for_a_heros_colour() -> void:
	# A save that wears one.
	var sim: Simulation = Simulation.new(Main.SIMULATION_SEED, Main.STAGE_SHAPE)
	wear_colourway(sim, KNIGHT, VERDIGRIS)
	run_ticks(sim, 1)
	var loaded: Simulation = Simulation.from_save(_through_json(sim.to_save()))
	var dressed := HeroLooks.new(loaded.wardrobe)
	assert_eq(dressed.colourway_of(KNIGHT), VERDIGRIS, "a loaded save's colourway is worn")
	assert_eq(dressed.tone_of(KNIGHT).colour, Deepglow.colour(VERDIGRIS), "in its colour")
	assert_eq(dressed.tone_of(KNIGHT).dim, Deepglow.colour(&"knight_verdigris_dim"), "its dim")
	assert_eq(dressed.tone_of(&"mage").colour, Deepglow.colour(&"mage"), "the mage its own")
	assert_eq(dressed.colourway_of(&"mage"), &"", "the mage wears none")

	# An event each way, and the signal.
	var fresh: Simulation = Simulation.new(Main.SIMULATION_SEED, Main.STAGE_SHAPE)
	var looks := HeroLooks.new(fresh.wardrobe)
	var told: Array[StringName] = []
	looks.changed.connect(func(class_id: StringName) -> void: told.append(class_id))
	assert_eq(looks.tone_of(KNIGHT).colour, Deepglow.colour(KNIGHT), "the class's own at first")
	wear_colourway(fresh, KNIGHT, VERDIGRIS)
	for event: SimEvent in run_ticks(fresh, 1):
		looks.hear(event)
	assert_eq(told, [KNIGHT] as Array[StringName], "told once, of the knight")
	assert_eq(looks.tone_of(KNIGHT).hot, Deepglow.colour(&"knight_verdigris_hot"), "worn")
	wear_colourway(fresh, KNIGHT, VERDIGRIS, false)
	for event: SimEvent in run_ticks(fresh, 1):
		looks.hear(event)
	assert_eq(told, [KNIGHT, KNIGHT] as Array[StringName], "told again as it is taken off")
	assert_eq(looks.tone_of(KNIGHT).colour, Deepglow.colour(KNIGHT), "the class's own again")
	assert_eq(looks.colourway_of(KNIGHT), &"", "nothing worn")

	# The game's one: the world's, the HUD's, and it hears the world's events.
	var main: Main = _main()
	assert_not_null(main.looks, "the game makes one")
	assert_same(main.world.looks, main.looks, "the world's is the game's")
	assert_same(main.hud.looks, main.looks, "and the HUD's")
	wear_colourway(main.simulation, KNIGHT, VERDIGRIS)
	_frame(main)
	assert_eq(main.looks.colourway_of(KNIGHT), VERDIGRIS, "it follows the game's events")


func test_r3_the_hero_in_the_world_wears_it() -> void:
	var main: Main = _main_with_tinker()
	_frame(main)
	var knight: Hero = _hero_in_class(main, KNIGHT)
	var sprite: CharacterSprite = main.world.character(knight.id)
	var tinker: CharacterSprite = main.world.character(_hero_in_class(main, &"tinker").id)
	var ranger: CharacterSprite = main.world.character(_hero_in_class(main, &"ranger").id)
	var own: DeepglowTone = HeroLooks.class_tone(KNIGHT)
	var worn: DeepglowTone = Deepglow.of_colourway(VERDIGRIS)
	var cloth: HeroCloth = _ribbon_on(sprite)
	var sparks: HeroSparks = _sparks_of(sprite)
	assert_not_null(cloth, "the knight trails a ribbon")
	assert_not_null(sparks, "and has its extras")
	for i: int in 300:
		if sparks.alive() > 0:
			break
		sparks.advance(0.05)
	assert_gt(sparks.alive(), 0, "an extra shows")
	cloth.step(0.016)
	var parts: Array[Sprite2D] = _sprites_under(sprite)
	var bytes_before: Array[PackedByteArray] = _part_bytes(sprite)
	var cloth_before: Array[Color] = _cloth_colours(cloth)
	var sparks_before: PackedColorArray = sparks.colours()
	var tinker_before: Array[PackedByteArray] = _part_bytes(tinker)
	var ranger_before: Array[PackedByteArray] = _part_bytes(ranger)
	var drawn_in: Array[int] = _drawn_in(_part_colours(sprite), own)
	assert_true(drawn_in.has(0), "the knight is drawn in its class's colour")
	assert_eq(sprite.look.rim, own.colour, "its rim is the class's")
	var first_turn: Variant = sprite.look.figure.get_shader_parameter(HeroMaterial.TURN)
	assert_true(first_turn == null or is_zero_approx(first_turn as float), "no hue turned at first")

	wear_colourway(main.simulation, KNIGHT, VERDIGRIS)
	wear_colourway(main.simulation, &"tinker", &"tinker_redline")
	wear_colourway(main.simulation, &"ranger", &"ranger_frostpine")
	_frame(main)
	assert_same(main.world.character(knight.id), sprite, "the same sprite")
	assert_eq(_sprites_under(sprite), parts, "the same parts: no node rebuilt")
	var colours: Dictionary[String, bool] = _part_colours(sprite)
	for colour: String in _tone_names(own):
		assert_false(colours.has(colour), "no pixel left in the knight's %s" % colour)
	assert_eq(_drawn_in(colours, worn), drawn_in, "the colourway's colours, one for one")
	_assert_dyed(tinker, &"tinker", &"tinker_redline")
	_assert_dyed(ranger, &"ranger", &"ranger_frostpine")
	var life: HeroLife = tinker.get_node("Mirror/Life") as HeroLife
	var blades: Color = life.get(&"_colour")
	assert_eq(blades, Deepglow.colour(&"tinker_redline"), "the drone's blades")
	assert_eq(sprite.look.rim, worn.colour, "the rim takes the colourway's colour")
	var cloth_worn: Array[Color] = _cloth_colours(cloth)
	assert_true(cloth_worn.has(worn.hot), "the ribbon starts in the colourway's hot")
	assert_false(cloth_worn.has(own.hot), "and not in the class's")
	for i: int in 600:
		if not sparks.colours().is_empty():
			break
		_frame(main)
	assert_false(sparks.colours().is_empty(), "the extras show something to check")
	for colour: Color in sparks.colours():
		assert_true(
			colour in [worn.colour, worn.hot, worn.dim, Deepglow.colour(&"white")], "an extra"
		)
	var turn: float = HeroLooks.turn_of(KNIGHT, VERDIGRIS)
	assert_gt(turn, 0.0, "a turn of the hue")
	assert_almost_eq(
		fposmod(own.colour.h + turn, 1.0),
		worn.colour.h,
		0.001,
		"from the class's hue to the colourway's"
	)
	for material: ShaderMaterial in [sprite.look.figure, sprite.look.cloth, sparks.material]:
		var turned: float = material.get_shader_parameter(HeroMaterial.TURN)
		assert_almost_eq(turned, turn, 0.0001, "turned")

	wear_colourway(main.simulation, KNIGHT, VERDIGRIS, false)
	wear_colourway(main.simulation, &"tinker", &"tinker_redline", false)
	wear_colourway(main.simulation, &"ranger", &"ranger_frostpine", false)
	_frame(main)
	assert_eq(_part_bytes(sprite), bytes_before, "taken off: the knight's pixels as they were")
	assert_eq(_part_bytes(tinker), tinker_before, "the tinker's")
	assert_eq(_part_bytes(ranger), ranger_before, "the ranger's")
	blades = life.get(&"_colour")
	assert_eq(blades, HeroLooks.class_tone(&"tinker").colour, "the drone's again")
	assert_eq(sprite.look.rim, own.colour, "the rim")
	assert_eq(_cloth_colours(cloth), cloth_before, "the ribbon")
	assert_eq(sparks.colours(), sparks_before, "the extras")
	for material: ShaderMaterial in [sprite.look.figure, sprite.look.cloth, sparks.material]:
		var back: float = material.get_shader_parameter(HeroMaterial.TURN)
		assert_eq(back, 0.0, "no turn")


func test_r4_what_the_hero_does_wears_it() -> void:
	var main: Main = _main()
	_frame(main)
	var knight: Hero = _hero_in_class(main, KNIGHT)
	var drawer: ClassDrawer = main.world.class_drawers.drawer(KNIGHT)
	assert_eq(drawer.tone().colour, Deepglow.colour(KNIGHT), "the drawer's tone, the class's")
	wear_colourway(main.simulation, KNIGHT, VERDIGRIS)
	_frame(main)
	var worn: DeepglowTone = Deepglow.of_colourway(VERDIGRIS)
	assert_eq(drawer.tone().colour, worn.colour, "the tone a drawer hands its looks")
	assert_eq(drawer.tone().hot, worn.hot, "its hot")
	assert_eq(drawer.tone().dim, worn.dim, "its dim")
	var effects: CombatEffects = main.effects
	assert_eq(effects.hit_colours.of(knight.id).colour, worn.colour, "its kit")
	assert_eq(effects.hit_colours.of(knight.id).hot, worn.hot, "its kit's hot")
	main.world.sim_event.emit(
		SimEvent.new(SimEvent.Kind.HIT, main.simulation.tick, -1, knight.id, 3)
	)
	var on_hero: FxText = null
	for text: FxText in effects.texts():
		if text.kind == &"damage" and text.text == "3":
			on_hero = text
	assert_not_null(on_hero, "a number on the knight")
	if on_hero != null:
		assert_eq(on_hero.color, worn.colour, "a blow's number on the hero is its colourway's")
	var mage: Hero = _hero_in_class(main, &"mage")
	assert_eq(effects.hit_colours.of(mage.id).colour, Deepglow.colour(&"mage"), "the mage's own")
	var bolts: Bolts = main.world.bolts
	var before: int = bolts.flying.size()
	for shooter: Hero in [knight, mage]:
		bolts.launch(
			SimEvent.new(
				SimEvent.Kind.PROJECTILE_LAUNCHED, main.simulation.tick, shooter.id, knight.id, 15
			),
			0.0
		)
	assert_eq(bolts.flying.size(), before + 2, "two ordinary bolts in flight")
	if bolts.flying.size() == before + 2:
		var knights: Color = bolts.flying[before].color
		assert_eq(knights, worn.colour, "the knight's ordinary bolt is its colourway's")
		var mages: Color = bolts.flying[before + 1].color
		assert_eq(mages, Deepglow.colour(&"mage"), "the mage's is its class's")
	assert_eq(
		effects.ability_effects.hit_colours.name_of(knight.id), VERDIGRIS, "a callout and a glow"
	)


func test_r5_its_pictures_wear_it() -> void:
	var main: Main = _main()
	_frame(main)
	var knight: Hero = _hero_in_class(main, KNIGHT)
	var own: DeepglowTone = HeroLooks.class_tone(KNIGHT)
	var worn: DeepglowTone = Deepglow.of_colourway(VERDIGRIS)
	var frame: HeroFrameView = main.hud.frames[main.simulation.party.heroes.find(knight)]
	var window: HeroWindow = main.hud.hero_windows.window_of(knight.id)
	var row: int = main.simulation.party.heroes.find(knight)
	var pictures: Array[TextureRect] = [frame.icon, window.portrait, main.hud.tally.portraits[row]]
	for picture: TextureRect in pictures:
		assert_true(_image_colours(picture.texture).has(own.colour.to_html(false)), "class first")
	var class_picture: PackedByteArray = HeroPortrait.of(KNIGHT).get_image().get_data()

	wear_colourway(main.simulation, KNIGHT, VERDIGRIS)
	_frame(main)
	window.advance(0.0)
	for picture: TextureRect in pictures:
		var shown: Dictionary[String, bool] = _image_colours(picture.texture)
		assert_true(shown.has(worn.colour.to_html(false)), "%s wears it" % picture.name)
		assert_false(shown.has(own.colour.to_html(false)), "%s: no class colour" % picture.name)
	var card: RosterCard = null
	for made: RosterCard in main.hud.shop.heroes.field_cards:
		card = made if made.hero_id == knight.id else card
	assert_not_null(card, "the Camp's Heroes tab has the knight's card")
	assert_true(
		_image_colours(card.picture.texture_normal).has(worn.colour.to_html(false)),
		"the camp's card"
	)
	var recruit := RosterCard.for_recruit(KNIGHT, 200.0)
	main.hud.shop.add_child(recruit)
	assert_eq(
		recruit.picture.texture_normal.get_image().get_data(),
		class_picture,
		"a recruit: the class's"
	)
	assert_eq(_colour(frame.name_label), UiColours.colour(KNIGHT), "a class-tinted name keeps it")

	wear_colourway(main.simulation, KNIGHT, VERDIGRIS, false)
	_frame(main)
	window.advance(0.0)
	for picture: TextureRect in pictures:
		assert_eq(picture.texture.get_image().get_data(), class_picture, "taken off: the class's")
	assert_eq(card.picture.texture_normal.get_image().get_data(), class_picture, "the card's too")
	card.free()
	recruit.free()


func test_r6_it_costs_nothing_a_frame() -> void:
	var main: Main = _main()
	_frame(main)
	for class_id: StringName in FOUR:
		wear_colourway(main.simulation, class_id, FOUR[class_id])
	_frame(main)
	# Until every sheet's reach is measured ahead, which plays copies of its sprites.
	for i: int in 400:
		_frame(main, 0)
		if main.world.cast.reach_due.is_empty():
			break
	assert_eq(main.world.cast.reach_due, [] as Array[String], "every reach measured")
	await get_tree().process_frame
	var set_before: int = HeroMaterial.parameters_set
	var images_before: int = SpriteLook.dyed_made + DeepglowRim.made + HeroLife.made
	for i: int in 60:
		_frame(main, 0)
		await get_tree().process_frame
	assert_eq(HeroMaterial.parameters_set, set_before, "no shader parameter set on a still frame")
	assert_eq(
		SpriteLook.dyed_made + DeepglowRim.made + HeroLife.made, images_before, "no image built"
	)
	for class_id: StringName in FOUR:
		var sprite: CharacterSprite = main.world.character(_hero_in_class(main, class_id).id)
		assert_eq(sprite.look.colourway, FOUR[class_id], "%s wears it" % class_id)

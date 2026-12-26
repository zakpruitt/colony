extends "res://tests/acceptance/hero_windows_test_base.gd"
## Spec 236: a skin is a class's figure drawn anew on the class's rig, worn wherever the hero is
## drawn or measured, asked of one place (HeroLooks.sheet_of), listed first on the Looks page, and
## costing nothing on a still frame.

const KNIGHT: StringName = &"knight"
const MAGE: StringName = &"mage"
const WARDEN: StringName = &"knight_warden"
const STARGAZER: StringName = &"mage_stargazer"
## The first two skins and their classes; every skin in the data is held to the same rules.
const SKINS: Dictionary[StringName, StringName] = {
	&"knight_warden": &"knight",
	&"mage_stargazer": &"mage",
}
const SKIN_PRICE: int = 5_800_000
const VERDIGRIS: StringName = &"knight_verdigris"
const WIDE_BRIM: StringName = &"wide_brim"
## The parts a skin redraws, and those it keeps as its class drew them.
const REDRAWN: Array[StringName] = [&"head", &"weapon"]
const KEPT: Array[StringName] = [&"body", &"arm"]
## Spec 038's guardian fight: the Slime King on stage 5, the party on its left.
const GUARDIAN_SEED: int = 1
const GUARDIAN_DEPTH: int = 5
const GUARDIAN_LEVEL: int = 40
## The spec 233 tests, whose helpers find a hat's place on a head and a picture's lit colours.
const HATS_233: GDScript = preload("res://tests/acceptance/test_233_hats.gd")
## The spec 130 tests, whose search for where a picture was cut from a figure this one shares.
const DEEPGLOW_130: GDScript = preload(
	"res://tests/acceptance/test_130_the_eight_heroes_in_deepglow.gd"
)

## The reaches measured, and those still to be counted, as the test found them.
var _reaches_kept: Dictionary[String, float] = {}
var _uncounted_kept: Dictionary[String, bool] = {}
var _stand_ins_kept: Dictionary[String, String] = {}


func before_each() -> void:
	super()
	_reaches_kept = SpriteBounds._reaches.duplicate()
	_uncounted_kept = SpriteBounds._uncounted.duplicate()
	_stand_ins_kept = SpriteBounds._stand_ins.duplicate()


func after_each() -> void:
	SpriteBounds.drop_unfinished()
	SpriteBounds._reaches.assign(_reaches_kept)
	SpriteBounds._uncounted.assign(_uncounted_kept)
	SpriteBounds._stand_ins.assign(_stand_ins_kept)
	super()


# --- Helpers -------------------------------------------------------------------


## Every skin in the data, in the order the page lists them.
static func _every_skin() -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in Content.cosmetic_ids():
		if Content.cosmetic(id).kind == CosmeticDef.Kind.SKIN:
			found.append(id)
	return found


## The sheet of skin [param id], as its definition names it.
static func _skin_sheet(id: StringName) -> String:
	return Content.cosmetic(id).skin_sheet()


## Class [param class_id]'s own sheet, as the hero sheets are baked.
static func _own_sheet(class_id: StringName) -> String:
	return "%s/%s.png" % [CharacterSprite.HEROES_DIR, class_id]


## The pixels of [param texture], readable.
static func _readable_of(texture: Texture2D) -> Image:
	return HATS_233.call(&"_readable", texture)


## The opaque pixels of part [param part] of the sheet at [param path], as a mask.
static func _mask(path: String, part: StringName) -> PackedByteArray:
	var image: Image = _readable_of(PixelSheet.load_sheet(path).part(part))
	var mask: PackedByteArray = []
	for y: int in image.get_height():
		for x: int in image.get_width():
			mask.append(1 if image.get_pixel(x, y).a > 0.5 else 0)
	return mask


## The path of the sheet each of [param sprite]'s parts is drawn from (its rimmed or dyed copy
## is named for it), by part.
static func _drawn_from(sprite: CharacterSprite) -> Dictionary[StringName, String]:
	var found: Dictionary[StringName, String] = {}
	for part: Node in sprite.get_node("Mirror/Rig").get_children():
		var drawn: Sprite2D = part as Sprite2D
		if drawn == null or drawn.name == HeroHat.NODE_NAME:
			continue
		var atlas: AtlasTexture = drawn.texture as AtlasTexture
		found[StringName(drawn.name)] = atlas.atlas.resource_path if atlas != null else ""
	return found


## Asserts every part of [param sprite] is drawn from the sheet at [param path].
func _assert_drawn_from(sprite: CharacterSprite, path: String, what: String) -> void:
	var drawn: Dictionary[StringName, String] = _drawn_from(sprite)
	assert_eq(drawn.size(), 4, "%s: four parts" % what)
	for part: StringName in drawn:
		assert_eq(drawn[part], path, "%s: its %s" % [what, part])


## The colours of [param texture]'s lit pixels, as html.
static func _lit_of(texture: Texture2D) -> Dictionary:
	return HATS_233.call(&"_lit_in", texture)


## Asserts [param texture]'s lit pixels are [param tone]'s three, its colour among them.
func _assert_in_tone(texture: Texture2D, tone: DeepglowTone, what: String) -> void:
	var lit: Dictionary = _lit_of(texture)
	var allowed: Array[String] = [
		tone.colour.to_html(false), tone.hot.to_html(false), tone.dim.to_html(false)
	]
	assert_false(lit.is_empty(), "%s: lit" % what)
	for colour: String in lit:
		assert_true(colour in allowed, "%s: %s is one of the tone's three" % [what, colour])


## Class [param class_id]'s figure at rest drawn from the sheet at [param path] in the class's
## colours with its edge rim, as a portrait is cut from it.
static func _figure_of(class_id: StringName, path: String) -> Image:
	var sheet: PixelSheet = PixelSheet.load_sheet(path)
	var tone: DeepglowTone = HeroLooks.class_tone(class_id)
	var rimmed: Dictionary[StringName, Texture2D] = DeepglowRim.parts(
		sheet, tone.colour, Color.BLACK
	)
	var source: Image = _readable_of(
		(rimmed[StringName(sheet.part_names[0])] as AtlasTexture).atlas
	)
	var figure: Image = Image.create_empty(sheet.size.x, sheet.size.y, false, Image.FORMAT_RGBA8)
	for part: String in sheet.part_names:
		figure.blend_rect(source, Rect2i(sheet.part(StringName(part)).region), Vector2i.ZERO)
	return figure


# --- R1 ------------------------------------------------------------------------


func test_r1_a_skin_is_a_sheet_with_the_classs_rig() -> void:
	var every: Array[StringName] = _every_skin()
	for id: StringName in SKINS:
		assert_true(id in every, "%s: a skin" % id)
		if id in every:
			assert_eq(Content.cosmetic(id).hero_class, SKINS[id], "%s: names its class" % id)
	for id: StringName in every:
		var def: CosmeticDef = Content.cosmetic(id)
		var class_id: StringName = def.hero_class
		assert_true(class_id in Content.hero_class_ids(), "%s: names a class" % id)
		assert_eq(def.skin_sheet(), "%s/%s.png" % [CosmeticDef.SKINS_DIR, id], "%s: its sheet" % id)
		assert_true(ResourceLoader.exists(def.skin_sheet()), "%s: baked" % id)
		assert_eq(def.validate(), PackedStringArray(), "%s: sound" % id)
		var own: PixelSheet = PixelSheet.load_sheet(_own_sheet(class_id))
		var skin: PixelSheet = PixelSheet.load_sheet(def.skin_sheet())
		assert_eq(skin.size, own.size, "%s: the class's canvas" % id)
		assert_eq(skin.part_names, own.part_names, "%s: its parts in order" % id)
		assert_eq(skin.pivot, own.pivot, "%s: its pivot" % id)
		for part: String in own.part_names:
			var key := StringName(part)
			assert_eq(skin.part_pivot(key), own.part_pivot(key), "%s: %s's pivot" % [id, part])
			assert_eq(skin.eyes(key), own.eyes(key), "%s: %s's eyes" % [id, part])
		assert_eq(
			HeroHat.crown_of(def.skin_sheet()),
			HeroHat.crown_of(_own_sheet(class_id)),
			"%s: crown" % id
		)
	var missing := CosmeticDef.new()
	missing.id = &"no_such_skin"
	missing.display_name = "No Such Skin"
	missing.description = "A skin nobody drew."
	missing.kind = CosmeticDef.Kind.SKIN
	missing.hero_class = KNIGHT
	missing.price = SKIN_PRICE
	missing.order = 99
	var problems: PackedStringArray = missing.validate()
	assert_eq(problems.size(), 1, "one problem: %s" % [problems])
	assert_true(
		problems.size() == 1 and problems[0].contains("no skin sheet"), "its sheet is missing"
	)
	missing.hero_class = &""
	assert_true(
		"\n".join(missing.validate()).contains("a skin is one class's figure"), "and its class"
	)


# --- R2 ------------------------------------------------------------------------


func test_r2_two_skins() -> void:
	var skins: Array[StringName] = _every_skin()
	var last_ability_skin: int = 0
	for id: StringName in Content.cosmetic_ids():
		var def: CosmeticDef = Content.cosmetic(id)
		if def.kind == CosmeticDef.Kind.ABILITY_SKIN:
			last_ability_skin = maxi(last_ability_skin, def.order)
	assert_true(WARDEN in skins and STARGAZER in skins, "the Knight's and the Mage's skins")
	assert_lt(skins.find(WARDEN), skins.find(STARGAZER), "the Knight's first")
	for id: StringName in skins:
		var def: CosmeticDef = Content.cosmetic(id)
		assert_gt(def.order, last_ability_skin, "%s: after the ability skins" % id)
		assert_true(def.fits(def.hero_class), "%s: fits its class" % id)
		for class_id: StringName in Content.hero_class_ids():
			if class_id != def.hero_class:
				assert_false(def.fits(class_id), "%s: not the %s" % [id, class_id])
	for id: StringName in SKINS:
		var def: CosmeticDef = Content.cosmetic(id)
		assert_eq(def.price, SKIN_PRICE, "%s: its price" % id)
		var own: String = _own_sheet(SKINS[id])
		for part: StringName in REDRAWN:
			assert_ne(
				_mask(def.skin_sheet(), part), _mask(own, part), "%s: %s redrawn" % [id, part]
			)
		for part: StringName in KEPT:
			var kept: Image = _readable_of(PixelSheet.load_sheet(def.skin_sheet()).part(part))
			var drawn: Image = _readable_of(PixelSheet.load_sheet(own).part(part))
			assert_eq(kept.get_data(), drawn.get_data(), "%s: its %s kept" % [id, part])


# --- R3 ------------------------------------------------------------------------


func test_r3_worn_everywhere_the_hero_is() -> void:
	# The skin's reach is asked for below as not yet measured: the reaches are cleared
	# ([method after_each] gives them back).
	SpriteBounds._reaches.clear()
	SpriteBounds.drop_unfinished()
	var main: Main = _main()
	_frame(main)
	var knight: Hero = _hero(main, KNIGHT)
	var sprite: CharacterSprite = main.world.character(knight.id)
	var own: String = _own_sheet(KNIGHT)
	var skin: String = _skin_sheet(WARDEN)
	_assert_drawn_from(sprite, own, "at first")
	var bare_box: Rect2i = SpriteBounds.box_of(sprite)
	var nodes_before: Array[Node] = HATS_233.call(&"_nodes_under", sprite)
	var battle: Battle = _into_fight(main)
	assert_not_null(battle, "setup: a fight")
	var move: StringName = Content.ability(knight.def().abilities[0]).move
	sprite.play_move(move, 0.3, 0.0)
	assert_eq(sprite.moves.playing(), move, "setup: a move playing")

	# Put on mid-fight, mid-move: the same sprite and nodes, drawn from the skin's sheet.
	MainFixture.wear_colourway(main.simulation, KNIGHT, WARDEN)
	_frame(main)
	assert_same(main.world.character(knight.id), sprite, "the same sprite")
	assert_eq(sprite.look.skin, WARDEN, "the world's knight wears it")
	_assert_drawn_from(sprite, skin, "worn")
	var nodes_worn: Array[Node] = HATS_233.call(&"_nodes_under", sprite)
	assert_eq(nodes_worn, nodes_before, "no node made or freed")
	assert_eq(sprite.moves.playing(), move, "its move plays on")
	assert_true(main.world.cast.reach_due.has(skin), "its reach is to be measured ahead")
	var fresh: CharacterSprite = CharacterSprite.create(skin)
	assert_eq(SpriteBounds.box_of(sprite), SpriteBounds.box_of(fresh), "its body box the skin's")
	assert_ne(SpriteBounds.box_of(sprite), bare_box, "not the class's")
	assert_eq(SpriteBounds.reach_due(sprite), skin, "its reach is the skin's sheet's")
	var hulls: Dictionary = SheetHulls.of(PixelSheet.load_sheet(skin), skin)
	var worn_hull: PackedVector2Array = sprite.hulls._hull.get(&"weapon", PackedVector2Array())
	var skin_hull: PackedVector2Array = hulls[&"weapon"]
	assert_eq(worn_hull, skin_hull, "its weapon's hull the skin's")
	assert_eq(sprite.hulls._rest_low, fresh.hulls._rest_low, "its floor the skin's")
	assert_eq(sprite.hulls._slack, fresh.hulls._slack, "each part's slack the skin's")
	fresh.free()

	# A hat on the skin's crown, in a colourway's colours, through a swing and a fall.
	MainFixture.wear_colourway(main.simulation, KNIGHT, WIDE_BRIM)
	MainFixture.wear_colourway(main.simulation, KNIGHT, VERDIGRIS)
	_frame(main)
	assert_not_null(sprite.look.crowned.node, "a hat on the skin")
	assert_true(sprite.look.crowned.reach_key.begins_with(skin), "the hat's reach is the skin's")
	var verdigris: DeepglowTone = Deepglow.of_colourway(VERDIGRIS)
	var head: Sprite2D = sprite.get_node("Mirror/Rig/head") as Sprite2D
	_assert_in_tone(head.texture, verdigris, "the skin's head in Verdigris")
	_assert_in_tone(sprite.look.crowned.node.texture, verdigris, "its hat")
	_assert_drawn_from(sprite, skin, "in a colourway")
	sprite.set_process(false)
	sprite.play_attack(0.3, false)
	sprite.advance(0.25)
	var placed: Array = HATS_233.call(&"_crown_and_hat", sprite)
	assert_almost_eq(placed[1] as Vector2, placed[0] as Vector2, Vector2.ONE * 0.01, "swinging")
	sprite.advance(1.0)
	sprite.play_death()
	sprite.advance(CharacterSprite.DEATH_TIME / 2.0)
	placed = HATS_233.call(&"_crown_and_hat", sprite)
	assert_almost_eq(placed[1] as Vector2, placed[0] as Vector2, Vector2.ONE * 0.01, "falling")
	sprite.advance(CharacterSprite.DEATH_TIME)
	assert_true(sprite.is_dead(), "setup: fallen")
	_assert_drawn_from(sprite, skin, "fallen")
	sprite.revive()
	sprite.advance(0.0)
	_assert_drawn_from(sprite, skin, "risen")
	MainFixture.wear_colourway(main.simulation, KNIGHT, WIDE_BRIM, false)
	MainFixture.wear_colourway(main.simulation, KNIGHT, VERDIGRIS, false)
	_frame(main)

	# Fallen, it lies on its back, lifted by how far the skin's back reaches (FallenParty).
	var bare_back: int = -bare_box.position.x
	var skin_box: Rect2i = SpriteBounds.box_of(sprite)
	assert_ne(-skin_box.position.x, bare_back, "setup: the skin's back is not the class's")
	var fallen_party: FallenParty = main.world.fallen_party
	fallen_party._tilt[knight.id] = 1.0
	fallen_party._facing[knight.id] = 1
	var lying: Vector2 = fallen_party._lifted(knight.id, Vector2.ZERO)
	fallen_party._tilt.erase(knight.id)
	fallen_party._facing.erase(knight.id)
	assert_eq(lying.y, float(skin_box.position.x), "lying, lifted by the skin's back")

	# The portraits: cut by the same rule from the skin's sheet.
	var worn: StringName = HeroPortrait.worn_by(knight, main.world.looks)
	var picture: Texture2D = HeroPortrait.of(KNIGHT, worn)
	var bare: Texture2D = HeroPortrait.of(KNIGHT)
	assert_ne(worn, &"", "what the picture wears names the skin")
	assert_ne(_readable_of(picture).get_data(), _readable_of(bare).get_data(), "another picture")
	var at: Vector2i = DEEPGLOW_130.call(
		&"_cut_from", _figure_of(KNIGHT, skin), _readable_of(picture)
	)
	assert_ne(at, -Vector2i.ONE, "cut from the skin's figure")
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.HERO)
	shown.advance(0.0)
	main.hud.advance(STEP)
	var place: int = main.simulation.party.heroes.find(knight)
	var frame: HeroFrameView = main.hud.frames[place]
	assert_same(frame.icon.texture, picture, "the frame's picture wears it")
	assert_same(shown.portrait.texture, picture, "the window's")
	assert_same(main.hud.tally.portraits[place].texture, picture, "the tally's")
	var card: RosterCard = null
	for made: RosterCard in main.hud.shop.heroes.field_cards:
		card = made if made.hero_id == knight.id else card
	assert_not_null(card, "the Camp's card for the knight")
	if card != null:
		assert_same(card.picture.texture_normal, picture, "the Camp card's")

	# Taken off mid-fight: the class's own sheet again, nothing rebuilt.
	sprite.play_move(move, 0.3, 0.0)
	MainFixture.wear_colourway(main.simulation, KNIGHT, WARDEN, false)
	_frame(main)
	assert_eq(sprite.look.skin, &"", "taken off")
	_assert_drawn_from(sprite, own, "taken off")
	assert_eq(sprite.moves.playing(), move, "its move plays on")
	assert_eq(SpriteBounds.box_of(sprite), bare_box, "the class's box again")
	assert_eq(SpriteBounds.reach_due(sprite), "" if _reaches_known(own) else own, "its reach")
	shown.advance(0.0)
	main.hud.advance(STEP)
	assert_same(frame.icon.texture, bare, "the bare picture again")
	assert_same(shown.portrait.texture, bare, "in the window too")
	if card != null:
		assert_same(card.picture.texture_normal, bare, "and on the card")


func test_r3_put_on_in_a_guardian_fight_its_reach_is_measured_ahead() -> void:
	SpriteBounds._reaches.clear()
	SpriteBounds.drop_unfinished()
	var sim := Simulation.new(GUARDIAN_SEED)
	for hero: Hero in sim.party.heroes:
		hero.gain_xp(Hero.xp_for_level(GUARDIAN_LEVEL) - hero.xp)
		hero.health = hero.max_health()
	var lair: LabyrinthChamber = FlatRooms.way_on(sim.labyrinth.level(GUARDIAN_DEPTH))
	sim.set_auto_push(false)
	sim.expedition.depth = GUARDIAN_DEPTH
	sim.expedition.target_depth = GUARDIAN_DEPTH + 1
	sim.expedition.x = lair.rect.position.x - 1.0
	sim.expedition.facing = 1
	var main: Main = _main_of(sim)
	var frames: int = 0
	while frames < 60 * 120:
		_frame(main)
		frames += 1
		if GuardianSpacing.fighting_guardian(main.simulation) != null:
			if main.world.cast.reach_due.is_empty():
				break
	var guardian: Combatant = GuardianSpacing.fighting_guardian(main.simulation)
	assert_not_null(guardian, "setup: the guardian fights")
	if guardian == null:
		return
	guardian.max_health *= 100
	guardian.health = guardian.max_health
	var knight: Hero = _hero(main, KNIGHT)
	var sprite: CharacterSprite = main.world.character(knight.id)
	var own: float = SpriteBounds.reach(sprite)
	var skin: String = _skin_sheet(WARDEN)
	var measured: int = SpriteBounds.measured
	# Put on cold: the guardian's spacing asks every hero's reach in this very frame.
	MainFixture.wear_colourway(main.simulation, KNIGHT, WARDEN)
	_frame(main)
	assert_eq(sprite.look.skin, WARDEN, "setup: worn")
	assert_false(_reaches_known(skin), "setup: the skin's reach not yet measured")
	assert_eq(SpriteBounds.measured, measured, "nothing measured whole in the guardian's frame")
	# A dash at the guardian asks both reaches too.
	var dash: AbilityDef = Content.ability(knight.def().abilities[0])
	FightMoves._room(sprite, main.world.character(guardian.id), dash)
	assert_eq(SpriteBounds.measured, measured, "nor at a dash")
	assert_eq(SpriteBounds.reach(sprite), own, "the class's reach stands in meanwhile")
	frames = 0
	while main.world.cast.reach_due.has(skin) and frames < 400:
		_frame(main)
		frames += 1
	assert_true(_reaches_known(skin), "measured over the frames after")
	assert_eq(SpriteBounds.measured, measured + 1, "once")
	assert_eq(SpriteBounds.reach(sprite), SpriteBounds._reaches[skin], "then its own")


## True when the reach of the sheet at [param path] has been measured.
static func _reaches_known(path: String) -> bool:
	return SpriteBounds._reaches.has(path)


# --- R4 ------------------------------------------------------------------------


func test_r4_one_answer_for_which_sheet() -> void:
	var sim := Simulation.new(Main.SIMULATION_SEED)
	var looks := HeroLooks.new(sim.wardrobe)
	var heard: Array[StringName] = []
	looks.changed.connect(func(class_id: StringName) -> void: heard.append(class_id))
	assert_eq(looks.skin_of(KNIGHT), &"", "none worn")
	assert_eq(looks.sheet_of(KNIGHT), StringName(_own_sheet(KNIGHT)), "the class's own sheet")
	assert_eq(HeroLooks.sheet_for(MAGE, &""), StringName(_own_sheet(MAGE)), "the mage's own")
	assert_eq(HeroLooks.sheet_for(KNIGHT, WARDEN), StringName(_skin_sheet(WARDEN)), "a skin's")
	MainFixture.wear_colourway(sim, KNIGHT, WARDEN)
	sim.step()
	for event: SimEvent in sim.drain_events():
		looks.hear(event)
	assert_eq(heard, [KNIGHT] as Array[StringName], "told of the knight")
	assert_eq(looks.skin_of(KNIGHT), WARDEN, "the skin worn")
	assert_eq(looks.sheet_of(KNIGHT), StringName(_skin_sheet(WARDEN)), "its sheet now")
	assert_eq(looks.sheet_of(MAGE), StringName(_own_sheet(MAGE)), "the mage's as it was")
	assert_eq(HeroLooks.new(sim.wardrobe).skin_of(KNIGHT), WARDEN, "read from the wardrobe")
	# A game loaded in a skin makes its hero from the skin's sheet.
	var main: Main = _main_of(sim)
	_frame(main)
	var sprite: CharacterSprite = main.world.character(_hero(main, KNIGHT).id)
	assert_eq(sprite.look.skin, WARDEN, "worn from the first frame")
	_assert_drawn_from(sprite, _skin_sheet(WARDEN), "made in it")
	MainFixture.wear_colourway(sim, KNIGHT, WARDEN, false)
	sim.step()
	for event: SimEvent in sim.drain_events():
		looks.hear(event)
	assert_eq(looks.sheet_of(KNIGHT), StringName(_own_sheet(KNIGHT)), "taken off: its own")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_looks_page_lists_them() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = _hero(main, KNIGHT)
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.LOOKS)
	main.hud.advance(STEP)
	var page: HeroLooksPage = shown.looks_page
	assert_not_null(page, "a Looks page")
	if page == null or page.figure == null:
		fail_test("no page or figure")
		return
	var headings: Array[String] = []
	for heading: Label in page.headings:
		headings.append(heading.text)
	assert_eq(headings.slice(0, 2), ["Skins", "Colourways"] as Array[String], "Skins first")
	assert_eq(page.rows[0].id, WARDEN, "the knight's skin's row first")
	assert_null(page.row_of(STARGAZER), "not the mage's")
	var row: HeroLooksPage.Row = page.row_of(WARDEN)
	assert_gt(row.position.y, page.headings[0].position.y, "under its heading")
	assert_lt(row.position.y, page.headings[1].position.y, "over the colourways")
	assert_eq(row.name_label.text, "Warden", "its name")
	assert_eq(row.state.text, UiFormat.group_thousands(SKIN_PRICE), "its price")
	assert_not_null(row.skin_swatch, "a swatch: its head")
	if row.skin_swatch != null:
		var head: Rect2i = SpriteBounds.opaque(
			PixelSheet.load_sheet(_skin_sheet(WARDEN)).part(&"head")
		)
		assert_eq(Vector2i(row.skin_swatch.get_size()), head.size, "the head part's pixels, small")
		_assert_in_tone(row.skin_swatch, HeroLooks.class_tone(KNIGHT), "in the knight's colours")
	var colourway_row: HeroLooksPage.Row = page.row_of(VERDIGRIS)
	assert_eq(row.name_label.position.x, colourway_row.name_label.position.x, "names in line")
	# Tried on over what is worn.
	MainFixture.wear_colourway(main.simulation, KNIGHT, VERDIGRIS)
	MainFixture.wear_colourway(main.simulation, KNIGHT, WIDE_BRIM)
	_frame(main)
	main.hud.advance(STEP)
	if row.skin_swatch != null:
		_assert_in_tone(row.skin_swatch, Deepglow.of_colourway(VERDIGRIS), "the swatch dyed")
	var dyed_head: Texture2D = HeroLooksPage.skin_head(WARDEN, VERDIGRIS)
	assert_same(row.skin_swatch, dyed_head, "the swatch is the head in Verdigris")
	assert_true(
		HeroLooksPage._heads.has("%s %s" % [WARDEN, VERDIGRIS]), "kept by the colourway's name"
	)
	assert_ne(HeroLooksPage.skin_head(WARDEN, &""), dyed_head, "another for the class's own")
	page.try_on(WARDEN)
	assert_eq(page.figure.look.skin, WARDEN, "pointing tries it on the large figure")
	_assert_drawn_from(page.figure, _skin_sheet(WARDEN), "the figure")
	assert_eq(page.figure.look.colourway, VERDIGRIS, "with the colourway worn")
	assert_eq(page.figure.look.hat, WIDE_BRIM, "and the hat")
	assert_not_null(page.figure.look.crowned.node, "on its head")
	assert_eq(main.world.character(knight.id).look.skin, &"", "the world's knight as it was")
	page.try_on(&"")
	assert_eq(page.figure.look.skin, &"", "off again")
	_assert_drawn_from(page.figure, _own_sheet(KNIGHT), "the figure")
	# Bought and worn as 232 has it.
	main.simulation.party.gold = SKIN_PRICE
	page.press(WARDEN)
	page.press(WARDEN)
	_frame(main)
	main.hud.advance(STEP)
	assert_eq(main.simulation.wardrobe.worn(KNIGHT, CosmeticDef.Kind.SKIN), WARDEN, "worn")
	assert_eq(page.row_of(WARDEN).state.text, "Worn", "says so")
	assert_eq(page.figure.look.skin, WARDEN, "the figure wears it")
	assert_eq(main.world.character(knight.id).look.skin, WARDEN, "the world's knight too")


func test_r5_a_row_swollen_by_its_burst_stays_inside_the_list() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = _main(room)
		var knight: Hero = _hero(main, KNIGHT)
		MainFixture.wear_colourway(main.simulation, KNIGHT, VERDIGRIS)
		_frame(main)
		var shown: HeroWindow = _open(main, knight, HeroWindow.Page.LOOKS)
		main.hud.advance(STEP)
		await get_tree().process_frame
		var page: HeroLooksPage = shown.looks_page
		var row: HeroLooksPage.Row = page.row_of(VERDIGRIS)
		assert_eq(row.state.text, "Worn", "%s: setup: worn" % room)
		var bar: VScrollBar = page.list.get_v_scroll_bar()
		var clip: Rect2 = page.list.get_global_rect()
		var right: float = bar.get_global_rect().position.x if bar.visible else clip.end.x
		var box: Rect2 = row.get_global_rect()
		var middle: float = box.get_center().x
		var ink: Rect2 = _text_rect(row.state)
		# A buy's burst swells the row about its middle by its canvas transform (UiMoment).
		for swell: float in [1.0, UiMoment.POP]:
			var ink_end: float = middle + (ink.end.x - middle) * swell
			var row_start: float = middle + (box.position.x - middle) * swell
			assert_lte(ink_end, right, "%s at %s: the tag ends left of the bar" % [room, swell])
			assert_gte(
				row_start, clip.position.x, "%s at %s: its swatch in the list" % [room, swell]
			)
		main.free()


# --- R6 ------------------------------------------------------------------------


func test_r6_costs_nothing_still() -> void:
	SpriteBounds._reaches.clear()
	SpriteBounds.drop_unfinished()
	var main: Main = _main()
	_frame(main)
	for i: int in 400:
		_frame(main, 0)
		if main.world.cast.reach_due.is_empty():
			break
	assert_eq(main.world.cast.reach_due, [] as Array[String], "setup: every reach measured")
	var skin: String = _skin_sheet(WARDEN)
	var measured: int = SpriteBounds.measured
	MainFixture.wear_colourway(main.simulation, KNIGHT, WARDEN)
	MainFixture.wear_colourway(main.simulation, MAGE, STARGAZER)
	_frame(main)
	assert_true(main.world.cast.reach_due.has(skin), "the skin's reach is due")
	assert_false(SpriteBounds._reaches.has(skin), "not measured in the frame it was put on")
	var frames: int = 0
	while not main.world.cast.reach_due.is_empty() and frames < 400:
		_frame(main, 0)
		frames += 1
	assert_gt(frames, 1, "measured over the frames that follow")
	assert_eq(SpriteBounds.measured, measured + 2, "each skin's reach measured once")
	await get_tree().process_frame
	var set_before: int = HeroMaterial.parameters_set
	var made_before: int = SpriteLook.dyed_made + DeepglowRim.made + HeroLife.made
	var dressed_before: int = HeroHat.dressed
	var rims_before: int = SpriteLook.rims_drawn
	var writes_before: int = 0
	for hero: Hero in main.simulation.party.heroes:
		writes_before += main.world.character(hero.id).look.writes
	for i: int in 60:
		_frame(main, 0)
		await get_tree().process_frame
	assert_eq(HeroMaterial.parameters_set, set_before, "no shader parameter set on a still frame")
	assert_eq(SpriteLook.dyed_made + DeepglowRim.made + HeroLife.made, made_before, "no image")
	assert_eq(HeroHat.dressed, dressed_before, "no hat dressed")
	assert_eq(SpriteLook.rims_drawn, rims_before, "no part given its texture again")
	var writes: int = 0
	for hero: Hero in main.simulation.party.heroes:
		writes += main.world.character(hero.id).look.writes
	assert_eq(writes, writes_before, "no look handed to a shader")
	for class_id: StringName in [KNIGHT, MAGE]:
		var sprite: CharacterSprite = main.world.character(_hero(main, class_id).id)
		assert_ne(sprite.look.skin, &"", "%s wears its skin" % class_id)

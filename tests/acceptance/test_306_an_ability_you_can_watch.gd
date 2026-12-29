extends HeroWindowFixture
## Spec 306, an ability you can watch: the hero in the hero window's picture is a living figure,
## and pointing at one of the four abilities has it do that ability's move, again and again.

## The spec's own numbers: the wait before a move, the rest between two, the most a leaving takes.
const WAIT_SECONDS: float = 0.15
const REST_SECONDS: float = 0.6
const LEAVE_SECONDS: float = 0.2
## Where the picture's feet stood over the scene's foot, and the most UI pixels to a sheet pixel.
const GROUND: float = 13.0
const MOST_SCALE: float = 3.0

# --- Helpers -------------------------------------------------------------------


## [param hero]'s window of [param main] open on its Hero tab, laid out, the mouse on no ability.
func _on_hero(main: Main, hero: Hero) -> HeroWindow:
	var shown: HeroWindow = _open(main, hero, HeroWindow.Page.HERO)
	await _frames()
	mouse_move(Vector2(1, 1))
	main.hud.advance(STEP)
	return shown


func _living_figure(shown: HeroWindow) -> HeroFigure:
	return shown.hero_page.landscape.figure


## The real mouse over [param control], a control on [param main]'s UI layer.
func _rest_mouse_on(main: Main, control: Control) -> void:
	mouse_move(main.ui.ui_to_world(control.get_global_rect().get_center()))


## The windows moved on by [param seconds], a frame at a time.
func _windows_on(main: Main, seconds: float) -> void:
	for i: int in roundi(seconds / STEP):
		main.hud.advance(STEP)


## How far each part of [param sprite] stands from its place by its breath, in pixels of its sheet.
func _offsets(sprite: CharacterSprite) -> PackedVector2Array:
	var found: PackedVector2Array = []
	for part: Sprite2D in SpriteBounds.parts_of(rig_of(sprite)):
		found.append(part.offset)
	return found


## The frames [param main]'s windows take until [param sprite] plays [param move], -1 for never.
func _frames_until(main: Main, sprite: CharacterSprite, move: StringName) -> int:
	for i: int in 120:
		if sprite.moves.playing() == move:
			return i
		main.hud.advance(STEP)
	return -1


# --- R1 ------------------------------------------------------------------------


func test_r1_the_figure_moves() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		for party: Array[StringName] in class_parties():
			var main: Main = _party_of(party, room)
			_wear_one_of_each(main)
			for hero: Hero in main.simulation.party.heroes:
				var what: String = "%s, %s" % [room, hero.class_id]
				var shown: HeroWindow = await _on_hero(main, hero)
				_check_as_the_still_picture(main, shown, hero, what)
				_check_sways(main, shown, what)
				shown.close()
			main.free()


## Puts a hat and a colourway, if there is one for it, on the first hero's class, so one figure of
## the four is dressed.
func _wear_one_of_each(main: Main) -> void:
	var hero: Hero = main.simulation.party.heroes[0]
	var wardrobe: Wardrobe = main.simulation.wardrobe
	for kind: CosmeticDef.Kind in [CosmeticDef.Kind.HAT, CosmeticDef.Kind.COLOURWAY]:
		for id: StringName in Content.cosmetic_ids():
			if Content.cosmetic(id).kind == kind and wardrobe.fits(hero.class_id, id):
				wear_colourway(main.simulation, hero.class_id, id)
				break
	_frame(main, 2)
	assert_false(main.world.looks.hat_of(hero.class_id).is_empty(), "setup: a hat")
	var coloured: bool = not main.world.looks.colourway_of(hero.class_id).is_empty()
	assert_eq(coloured, ClassTable.dressed().has(hero.class_id), "setup: a colourway")


## The figure of [param shown] stands where the still picture did, as big and in the same clothes.
func _check_as_the_still_picture(main: Main, shown: HeroWindow, hero: Hero, what: String) -> void:
	var figure: HeroFigure = _living_figure(shown)
	var sprite: CharacterSprite = figure.sprite
	assert_not_null(sprite, "%s: a living figure" % what)
	if sprite == null:
		return
	var looks: HeroLooks = main.world.looks
	assert_eq(sprite.look.hero_class, hero.def().look(), "%s: its class" % what)
	assert_eq(sprite.look.colourway, looks.colourway_of(hero.class_id), "%s: colourway" % what)
	assert_eq(sprite.look.hat, looks.hat_of(hero.class_id), "%s: hat" % what)
	assert_eq(sprite.look.skin, looks.skin_of(hero.class_id), "%s: skin" % what)
	assert_eq(sprite.look.effect, looks.effect_of(hero.class_id), "%s: effect" % what)
	var still: Vector2 = (
		HeroPortrait.full_picture(hero.def().look(), HeroPortrait.worn_by(hero, looks)).get_size()
	)
	still -= _companion_adds(sprite)
	var scene: Control = shown.hero_page.landscape
	var fits: float = minf((scene.size.y - 12.0) / still.y, scene.size.x / still.x)
	# As big as the picture was, or smaller where a move needs the room, which
	# test_r1_no_move_leaves_the_picture holds to the largest that does. In the large room only a
	# hat can ask for it.
	var times: float = clampf(floorf(fits), 1.0, MOST_SCALE)
	if main.ui.room() == ROOM_LARGE and sprite.look.hat.is_empty():
		assert_eq(sprite.scale, Vector2(times, times), "%s: as big as the picture" % what)
	assert_between(sprite.scale.y, 1.0, times, "%s: never bigger" % what)
	var size: Vector2 = still * sprite.scale
	var at := Vector2(floorf((scene.size.x - size.x) / 2.0), scene.size.y - GROUND - size.y)
	assert_eq(figure.box(), Rect2(at, size), "%s: where the picture was" % what)
	# What is drawn at rest, not only what the figure says of itself.
	var drawn := Rect2(SpriteBounds.box_of(sprite))
	drawn = Rect2(sprite.scale * drawn.position + sprite.position, sprite.scale * drawn.size)
	drawn.position += figure.position
	assert_eq(drawn, Rect2(at, size), "%s: drawn there" % what)


## By how much what [param sprite]'s companion plays of its hero's sheet itself, a lamb, makes the
## still picture wider and taller: that has the whole sheet in it, and the figure is as big as the
## rest and stands where that would. Nothing for a companion that plays no part of the sheet.
func _companion_adds(sprite: CharacterSprite) -> Vector2:
	var sheet: PixelSheet = PixelSheet.load_sheet(sprite.look.sheet_path)
	var whole := Rect2i()
	var alone := Rect2i()
	for part_name: String in sheet.part_names:
		var part: Rect2i = SpriteBounds.opaque(sheet.part(StringName(part_name)))
		if not part.has_area():
			continue
		whole = whole.merge(part) if whole.has_area() else part
		if sprite.companion == null or not sprite.companion.plays(StringName(part_name)):
			alone = alone.merge(part) if alone.has_area() else part
	return Vector2(whole.size - alone.size)


## Left alone for a breath the figure of [param shown] moves, no part by more than a pixel of it.
func _check_sways(main: Main, shown: HeroWindow, what: String) -> void:
	var sprite: CharacterSprite = _living_figure(shown).sprite
	if sprite == null:
		return
	var first: PackedVector2Array = _offsets(sprite)
	var stood: Vector2 = sprite.position
	var differ: int = 0
	for i: int in 120:
		main.hud.advance(STEP)
		var now: PackedVector2Array = _offsets(sprite)
		differ += 1 if now != first else 0
		assert_eq(rig_of(sprite).transform, Transform2D.IDENTITY, "%s: its body stays put" % what)
		for part: int in now.size():
			assert_lte(now[part].distance_to(first[part]), 1.0, "%s: a pixel's sway" % what)
	assert_gt(differ, 0, "%s: it breathes" % what)
	assert_eq(sprite.position, stood, "%s: where it stood" % what)
	assert_eq(sprite.moves.names(), [] as Array[StringName], "%s: no move by itself" % what)


## Every class in the tallest hat, through each of its moves in each room, at four points of its
## breath: no part leaves the picture. A figure smaller than the picture was is no smaller than it
## must be: one scale up, a move would leave it.
func test_r1_no_move_leaves_the_picture() -> void:
	var hat: StringName = _tallest_hat()
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var played: Dictionary[StringName, bool] = {}
		for party: Array[StringName] in class_parties():
			var main: Main = _party_of(party, room)
			for hero: Hero in main.simulation.party.heroes:
				wear_colourway(main.simulation, hero.class_id, hat)
				_frame(main)
			for hero: Hero in main.simulation.party.heroes:
				var shown: HeroWindow = await _on_hero(main, hero)
				assert_eq(_living_figure(shown).sprite.look.hat, hat, "setup: in the tallest hat")
				_check_stays_inside(shown, "%s, %s" % [room, hero.class_id])
				for ability: StringName in hero.def().abilities:
					played[ability] = true
				shown.close()
			main.free()
		assert_eq(played.size(), Content.ability_ids().size(), "%s: every ability" % room)


## The hat that stands highest over the crown it is on.
func _tallest_hat() -> StringName:
	var tallest: StringName = &""
	var most: int = 0
	for id: StringName in HeroHat.ids():
		var sheet: PixelSheet = HeroHat.sheet_of(id)
		var opaque: Rect2i = SpriteBounds.opaque(sheet.part(StringName(sheet.part_names[0])))
		var rise: int = sheet.pivot.y - opaque.position.y
		if rise > most:
			most = rise
			tallest = id
	return tallest


func _check_stays_inside(shown: HeroWindow, what: String) -> void:
	var figure: HeroFigure = _living_figure(shown)
	var sprite: CharacterSprite = figure.sprite
	var parts: Array[Sprite2D] = SpriteBounds.parts_of(sprite)
	# From the feet, in pixels of the sheet.
	var reached := Rect2(SpriteBounds.box_of(sprite))
	for id: StringName in shown.hero_page.actions._ids:
		var alone := Rect2(SpriteBounds.box_of(sprite))
		for quarter: int in 4:
			figure.point(id)
			sprite._phase = quarter / 4.0
			var frames: int = 0
			while frames < 12 or sprite.moves.is_moving():
				figure.advance(STEP)
				frames += 1
				for part: Sprite2D in parts:
					alone = alone.merge(_on_sheet(sprite, part))
			figure.point(&"")
			for i: int in 15:
				figure.advance(STEP)
		var placed := Rect2(
			sprite.position + alone.position * sprite.scale, alone.size * sprite.scale
		)
		assert_true(
			Rect2(Vector2.ZERO, figure.size).encloses(placed),
			"%s, %s: %s inside %s" % [what, id, placed, figure.size]
		)
		reached = reached.merge(alone)
	var rest := Rect2(SpriteBounds.box_of(sprite))
	var scene: Vector2 = shown.hero_page.landscape.size
	var fits: float = minf((scene.y - 12.0) / rest.size.y, scene.x / rest.size.x)
	var today: float = clampf(floorf(fits), 1.0, MOST_SCALE)
	if sprite.scale.y < today:
		var over: float = -reached.position.y + rest.end.y
		var room: float = scene.y - GROUND - 1.0
		assert_gt(over * (sprite.scale.y + 1.0), room, "%s: as big as its moves let it" % what)


## The box of [param part]'s pixels as [param sprite] is posed, in its sheet's pixels: tight, from
## the corners of what is opaque.
func _on_sheet(sprite: CharacterSprite, part: Sprite2D) -> Rect2:
	var path: String = HeroLooks.sheet_for(sprite.look.hero_class, sprite.look.skin)
	var key: StringName = StringName(part.name)
	if part == sprite.look.crowned.node:
		path = Content.cosmetic(sprite.look.hat).sheet()
		key = StringName(PixelSheet.load_sheet(path).part_names[0])
	var hull: PackedVector2Array = SheetHulls.of(PixelSheet.load_sheet(path), path)[key]
	var from: Transform2D = sprite.get_global_transform().affine_inverse()
	var placed: Transform2D = (from * part.get_global_transform()).translated_local(part.offset)
	var corners: PackedVector2Array = placed * hull
	var box := Rect2(corners[0], Vector2.ZERO)
	for corner: Vector2 in corners:
		box = box.expand(corner)
	return box


# --- R2 ------------------------------------------------------------------------


func test_r2_pointing_at_an_ability_plays_it() -> void:
	for party: Array[StringName] in class_parties():
		var main: Main = _party_of(party, ROOM_LARGE)
		for hero: Hero in main.simulation.party.heroes:
			var shown: HeroWindow = await _on_hero(main, hero)
			if _living_figure(shown).sprite == null:
				fail_test("%s: no figure" % hero.class_id)
				continue
			for place: int in hero.def().abilities.size():
				_check_plays(main, shown, hero, place)
			_check_another_at_once(main, shown, hero)
			shown.close()
		main.free()


## Pointing at ability [param place] of [param hero] plays it after the wait, with its blow at its
## wind-up, again after the rest, and leaving in mid-move brings the figure to rest in time.
func _check_plays(main: Main, shown: HeroWindow, hero: Hero, place: int) -> void:
	var ability: AbilityDef = Content.ability(hero.def().abilities[place])
	var what: String = "%s" % ability.id
	var sprite: CharacterSprite = _living_figure(shown).sprite
	var button: UiButton = shown.hero_page.actions.buttons[place]
	assert_false(ability.move.is_empty(), "setup: %s has a move" % what)
	_rest_mouse_on(main, button)
	_windows_on(main, WAIT_SECONDS - 2.0 * STEP)
	assert_false(sprite.moves.is_moving(), "%s: nothing before the wait is over" % what)
	var late: int = _frames_until(main, sprite, ability.move)
	assert_between(late, 0, 3, "%s: its own move once it is" % what)
	var blows: int = sprite.moves.impacts
	var lead: float = GamePace.real(ability.windup)
	_windows_on(main, lead - 3.0 * STEP)
	assert_eq(sprite.moves.impacts, blows, "%s: still winding up" % what)
	_windows_on(main, 5.0 * STEP)
	assert_eq(sprite.moves.impacts, blows + 1, "%s: its blow at its wind-up's end" % what)
	assert_eq(sprite.moves.landed_move(), ability.move, "%s: the ability's blow" % what)
	var playing: int = 0
	while sprite.moves.is_moving() and playing < 120:
		main.hud.advance(STEP)
		playing += 1
	assert_lt(playing, 120, "%s: it ends" % what)
	var rested: int = _frames_until(main, sprite, ability.move)
	assert_almost_eq(rested * STEP, REST_SECONDS, 3.0 * STEP, "%s: again after the rest" % what)
	# Left half way through the wind-up, and in the next round just after the blow.
	for share: float in [0.5, 1.1]:
		_rest_mouse_on(main, button)
		assert_gte(_frames_until(main, sprite, ability.move), 0, "%s: playing" % what)
		_windows_on(main, lead * share)
		assert_true(sprite.moves.is_moving(), "%s: left in mid-move" % what)
		mouse_move(Vector2(1, 1))
		_windows_on(main, LEAVE_SECONDS)
		assert_false(sprite.moves.is_moving(), "%s: at rest soon after" % what)
		assert_true(sprite.moves.at_rest(), "%s: nothing of the move is left" % what)
		assert_eq(rig_of(sprite).transform, Transform2D.IDENTITY, "%s: standing" % what)
		_windows_on(main, 1.0)
		assert_false(sprite.moves.is_moving(), "%s: and it stays at rest" % what)


## From one ability in mid-move straight to another: the other's move starts at once.
func _check_another_at_once(main: Main, shown: HeroWindow, hero: Hero) -> void:
	var sprite: CharacterSprite = _living_figure(shown).sprite
	var buttons: Array[UiButton] = shown.hero_page.actions.buttons
	_rest_mouse_on(main, buttons[0])
	var first: AbilityDef = Content.ability(hero.def().abilities[0])
	assert_gte(_frames_until(main, sprite, first.move), 0, "setup: the first plays")
	_windows_on(main, 2.0 * STEP)
	for place: int in range(1, buttons.size()):
		var ability: AbilityDef = Content.ability(hero.def().abilities[place])
		_rest_mouse_on(main, buttons[place])
		main.hud.advance(STEP)
		assert_eq(sprite.moves.playing(), ability.move, "%s: at once" % ability.id)
		var blows: int = sprite.moves.impacts
		_windows_on(main, GamePace.real(ability.windup) + STEP)
		assert_eq(sprite.moves.impacts, blows + 1, "%s: from its start" % ability.id)
	mouse_move(Vector2(1, 1))
	_windows_on(main, LEAVE_SECONDS)
	assert_false(sprite.moves.is_moving(), "%s: at rest" % hero.class_id)


# --- R3 ------------------------------------------------------------------------


## The Talents tab shows no hero, so there is none to play a node's ability there.
func test_r3_on_the_talents_tab_too() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = _hero(main, &"knight")
	var shown: HeroWindow = await _on_hero(main, knight)
	var sprite: CharacterSprite = _living_figure(shown).sprite
	assert_not_null(sprite, "the Hero tab has a figure")
	if sprite == null:
		return
	shown = _open(main, knight, HeroWindow.Page.TALENTS)
	await _frames()
	var found: Array[Node] = [shown.abilities]
	while not found.is_empty():
		var node: Node = found.pop_back()
		assert_false(node is CharacterSprite or node is HeroFigure, "no figure on Talents")
		found.append_array(node.get_children())
	var posed: int = sprite.posed
	_rest_mouse_on(main, shown.abilities.heads()[1])
	_windows_on(main, 0.5)
	assert_false(sprite.moves.is_moving(), "a node pointed at plays nothing unseen")
	assert_eq(sprite.posed, posed, "nor does the hidden tab's figure move")


# --- R4 ------------------------------------------------------------------------


func test_r4_not_yet_learned_plays_the_same() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = _hero(main, &"knight")
	var shown: HeroWindow = await _on_hero(main, knight)
	var fourth: AbilityDef = Content.ability(knight.def().abilities[3])
	assert_eq(knight.level, 1, "setup: a new hero")
	assert_false(knight.talents().has(fourth.id), "setup: not learned")
	if _living_figure(shown).sprite == null:
		fail_test("no figure")
		return
	_check_plays(main, shown, knight, 3)
	var labels: Array[Label] = _shown_labels(shown.hero_page.actions.buttons[3])
	var said: Array[String] = []
	for label: Label in labels:
		said.append(label.text)
	assert_has(said, "Unlearned", "its row says so, as before")


# --- R5 ------------------------------------------------------------------------


func test_r5_it_costs_nothing_closed() -> void:
	var main: Main = _main(ROOM_LARGE)
	var heroes: Array[Hero] = main.simulation.party.heroes
	for hero: Hero in heroes:
		assert_null(
			_living_figure(_window(main, hero)).sprite, "none made for a window never opened"
		)
	for hero: Hero in heroes.slice(0, 3):
		main.hud.hero_windows.open(hero.id, HeroWindow.Page.HERO)
	main.hud.advance(STEP)
	var sprites: Array[CharacterSprite] = []
	for hero: Hero in heroes.slice(0, 3):
		sprites.append(_living_figure(_window(main, hero)).sprite)
	if sprites.has(null):
		fail_test("no figure in an open window")
		return
	assert_null(_living_figure(_window(main, heroes[3])).sprite, "three windows, three figures")
	await _frames()
	_check_a_pose_a_frame(main, sprites)
	_check_nothing_else_moves(main, _window(main, heroes[0]))
	# Closed in mid-move: it costs nothing, and opens again at rest.
	var first: HeroWindow = _window(main, heroes[0])
	main.hud.hero_windows.open(heroes[0].id)
	first.hero_page.actions.pointed.emit(heroes[0].def().abilities[0])
	_windows_on(main, 0.3)
	assert_true(sprites[0].moves.is_moving(), "setup: in mid-move")
	for hero: Hero in heroes.slice(0, 3):
		_window(main, hero).close()
	var posed: Array[int] = _posed(sprites)
	_windows_on(main, 0.5)
	for i: int in 3:
		await get_tree().process_frame
	assert_eq(_posed(sprites), posed, "a closed window advances no figure")
	main.hud.hero_windows.open(heroes[0].id)
	main.hud.advance(STEP)
	assert_false(sprites[0].moves.is_moving(), "opened again at rest")


## How many times each of [param sprites] has been posed.
func _posed(sprites: Array[CharacterSprite]) -> Array[int]:
	var counts: Array[int] = []
	for sprite: CharacterSprite in sprites:
		counts.append(sprite.posed)
	return counts


## Each of [param sprites] is posed once a frame of the windows, and by nothing else; in a second
## of its sway no object is made.
func _check_a_pose_a_frame(main: Main, sprites: Array[CharacterSprite]) -> void:
	_windows_on(main, 1.0)
	var before: Array[int] = _posed(sprites)
	var objects: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	for i: int in 60:
		main.hud.advance(STEP)
		assert_eq(Performance.get_monitor(Performance.OBJECT_COUNT), objects, "no object made")
	var after: Array[int] = _posed(sprites)
	for i: int in sprites.size():
		assert_eq(after[i] - before[i], 60, "one pose a frame")


## Every control of [param shown] but the figure stays where it is through a sway and a move.
func _check_nothing_else_moves(main: Main, shown: HeroWindow) -> void:
	var all: Array[Control] = []
	_controls(shown, all)
	var before: Array[Rect2] = []
	for control: Control in all:
		before.append(control.get_global_rect())
	shown.hero_page.actions.pointed.emit(shown.hero_page.actions._ids[1])
	_windows_on(main, 1.0)
	shown.hero_page.actions.pointed.emit(&"")
	for i: int in all.size():
		assert_eq(all[i].get_global_rect(), before[i], "%s stays put" % all[i].name)

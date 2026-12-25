class_name HeroLooksPage
extends Control
## A hero window's Looks page: the hero standing large in what it wears, and the cosmetics that
## fit it, to try on, buy, wear and take off.
##
## The left two fifths of the width hold the figure ([member figure]) standing in the same framed
## scene as on the Hero page ([member scene]), which runs from the page's top to just over the two
## lines of words at its foot: a [CharacterSprite] of the
## hero's sheet ([method HeroLooks.sheet_for], its skin's or its class's), made the first time the
## page shows, at [constant SCALE] UI pixels to a pixel of its sheet, facing right and breathing,
## with its ribbon, its idle extras and its moving material laid on its own pixels ([method
## HeroMaterial.scale_to]), in the colourway and the hat its class wears, and its skin. It is the
## page's: the world's cast never knows it. It is drawn in the window's own order, so a window in
## front covers it, and moves only while the page shows. Under the scene, while a row is pointed
## at, [code]Trying on: <name>[/code] in [code]soft[/code] and under it what a click on that row
## does ([member hint], [method HeroLooksWords.hint_of]); with no row pointed at, the hint alone
## says to point at one.
##
## A one-pixel [code]edge[/code] hairline parts it from the right side, where every cosmetic that
## fits the hero's class ([method Wardrobe.fits]) is a row, under a plain [code]soft[/code] heading
## for each kind that has any (in [constant SHOWN_KINDS] order), in [method Content.cosmetic_ids]
## order: a swatch (a skin's head part at its own size and a hat's sheet at [constant HAT_SCALE],
## each in the colours the hero wears, a colourway's three colours, an effect at work on those
## colours: [EffectSwatch]), its name in bold [code]bone[/code] and its state at the right
## ([HeroLooksWords]) with its marks ([HeroLooksMarks]: a price on a plate with the coin, gold
## when it can be paid; a tick before Worn), an [code]edge[/code] hairline between two rows, the
## worn row washed in the class's colour, the row [code]mid[/code] under the mouse. Pointing at a
## row tries it on the figure (a skin, a hat or an effect over the colourway worn, a colourway
## under them), and nothing else changes (an ability skin: the figure
## casts that ability once, and the ability's picture in the skin's colours stands beside the
## caption); a click wears what is owned, takes off what is worn, and arms a row the party can pay
## for: it reads [code]Buy for N?[/code] in gold for [constant ARM_SECONDS], and a second click then
## buys it and wears it. Anything else disarms it. A click on a row the party cannot pay for says
## what it lacks, for as long.
##
## The rows and their headings are a list ([member list]) that scrolls inside the page, by the
## wheel and a slim bar, when taller than the room its window gives it; the figure stays put.
##
## The page lays itself out only as it is made, and words its rows only when what they show
## changes ([member worded]); the window calls [method refresh] only while it shows. Until the step
## that applies a buy, its row keeps saying [code]Buy for N?[/code], so a quick third click
## neither arms it again nor asks twice.

## The figure's size, in UI pixels to a pixel of its sheet.
const SCALE: float = 3.0
## Seconds a row waits for the second click of a buy, or says what is missing.
const ARM_SECONDS: float = 3.0
## The share of the width left of the hairline.
const LEFT_SHARE: float = 0.4
## UI pixels between the hairline and the list, under a heading, and before a later heading.
const GAP: float = 12.0
const HEADING_GAP: float = 6.0
const GROUP_GAP: float = 12.0
## The least height of the scene, room for the figure at its size; the gap between the scene and
## the caption under it, and the room the caption and the hint under it take.
const SCENE_LEAST: float = 104.0
const CAPTION_GAP: float = 6.0
const WORDS_ROOM: float = CAPTION_GAP + 2.0 * UiText.LINE_HEIGHT
## The least height of the page: the scene and its words.
const LEAST: float = SCENE_LEAST + WORDS_ROOM
## UI pixels from the scene's foot up to where the figure's feet stand: its ground.
const GROUND: float = 12.0
## How strongly the class's colour washes the row worn.
const WORN_WASH: float = 0.1
## A row's height, its swatch's squares and the gap after the swatch.
const ROW_HEIGHT: float = 22.0
const SWATCH: float = 8.0
const SWATCH_GAP: float = 2.0
## A hat's swatch: UI pixels to a pixel of its sheet, centred where a colourway's three squares
## stand.
const HAT_SCALE: float = 2.0
const NAME_GAP: float = 8.0
## What [method refresh] sees of an owned row, beside 0 and 1 for whether the gold holds a price.
const OWNED_SEEN: int = 2
## The kinds that have rows, in the order the page lists them.
const SHOWN_KINDS: Array[CosmeticDef.Kind] = [
	CosmeticDef.Kind.SKIN,
	CosmeticDef.Kind.COLOURWAY,
	CosmeticDef.Kind.HAT,
	CosmeticDef.Kind.EFFECT,
	CosmeticDef.Kind.ABILITY_SKIN,
]
## The mouse buttons whose press is a click: the wheel's are not.
const CLICKS: Array[MouseButton] = [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]
## The room a scroll bar takes at the right of the list, when it scrolls.
const SCROLL_ROOM: float = 12.0
## UI pixels between a skin's ability picture and the caption beside it.
const ICON_GAP: float = 4.0

## Each ability skin's picture: its ability's, in the skin's colours, made once a skin.
static var _skin_pictures: Dictionary[StringName, Texture2D] = {}
## Each skin's head, by the skin and the colours it is in: made once each.
static var _heads: Dictionary[String, Texture2D] = {}


## One cosmetic's row: it draws its own swatch, the line under a worn state, its hairline and,
## under the mouse, its plate.
class Row:
	extends Control

	signal clicked(row: Row)

	## The cosmetic shown, its kind, its price, and the ability an ability skin dresses (&"" for
	## any other kind), kept as it is made so a frame asks no definition.
	var id: StringName
	var kind: CosmeticDef.Kind
	var price: int
	var ability: StringName
	var name_label: Label
	## Its state at the right: a price, Owned, Worn, Buy for N? or what is missing.
	var state: Label
	## How the row stands, and whether the party can pay its price: its marks follow them.
	var standing: HeroLooksWords.State = HeroLooksWords.State.PRICE
	var can_pay: bool = false
	## The name of the hero's class's colour: the worn row's wash and tick.
	var tint: StringName = UiColours.BONE
	## The swatch's colours, left to right.
	var swatch: Array[Color] = []
	## A hat's swatch: its picture in the colours the hero wears; null for any other kind.
	var hat_swatch: Texture2D
	## A skin's swatch: its head part's pixels in the colours the hero wears; null for any other
	## kind.
	var skin_swatch: Texture2D
	## An effect's swatch; null for any other kind.
	var effect_swatch: EffectSwatch
	## True while the mouse is on it.
	var under_mouse: bool = false
	## True for every row but the first of its group: a hairline above it.
	var parted: bool = false

	func _init(cosmetic: StringName, width: float) -> void:
		id = cosmetic
		name = "Row_%s" % cosmetic
		size = Vector2(width, ROW_HEIGHT)
		# The wheel's turns go on to the list, which scrolls.
		mouse_filter = Control.MOUSE_FILTER_PASS
		var def: CosmeticDef = Content.cosmetic(cosmetic)
		kind = def.kind
		price = def.price
		ability = def.ability if def.kind == CosmeticDef.Kind.ABILITY_SKIN else &""
		if def.kind == CosmeticDef.Kind.COLOURWAY or def.kind == CosmeticDef.Kind.ABILITY_SKIN:
			for suffix: String in ["", "_hot", "_dim"]:
				swatch.append(UiColours.colour(StringName(String(cosmetic) + suffix)))
		var text_y: float = floorf((ROW_HEIGHT - UiText.LINE_HEIGHT) / 2.0)
		var squares: int = swatch.size()
		if def.kind in [CosmeticDef.Kind.HAT, CosmeticDef.Kind.EFFECT, CosmeticDef.Kind.SKIN]:
			squares = 3
		if def.kind == CosmeticDef.Kind.EFFECT:
			effect_swatch = EffectSwatch.new(HeroEffects.of(cosmetic))
			effect_swatch.position = Vector2(0, floorf((ROW_HEIGHT - SWATCH) / 2.0))
			add_child(effect_swatch)
		var left: float = squares * (SWATCH + SWATCH_GAP) - SWATCH_GAP + NAME_GAP
		name_label = WindowText.label(
			"Name", HeroLooksWords.row_name(cosmetic), UiColours.BONE, true
		)
		name_label.position = Vector2(maxf(left, 0.0), text_y)
		add_child(name_label)
		state = WindowText.label("State", "", UiColours.SOFT)
		state.position = Vector2(width, text_y)
		add_child(state)
		mouse_entered.connect(_set_under_mouse.bind(true))
		mouse_exited.connect(_set_under_mouse.bind(false))

	## Shows [param words] in [param colour] at the row's right, marked as a row in
	## [param shown] stands, the party able to pay its price when [param payable].
	func say(words: String, colour: StringName, shown: HeroLooksWords.State, payable: bool) -> void:
		WindowText.set_text(state, words)
		WindowText.set_colour(state, colour)
		state.position.x = size.x - state.size.x - HeroLooksMarks.right_room()
		standing = shown
		can_pay = payable
		queue_redraw()

	func _set_under_mouse(on: bool) -> void:
		under_mouse = on
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button == null or not CLICKS.has(button.button_index):
			return
		accept_event()
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit(self)

	func _draw() -> void:
		if standing == HeroLooksWords.State.WORN:
			draw_rect(Rect2(Vector2.ZERO, size), UiColours.over(tint, WORN_WASH))
		if under_mouse:
			draw_rect(Rect2(Vector2.ZERO, size), UiColours.colour(UiColours.MID))
		if parted:
			draw_rect(Rect2(0, 0, size.x, 1), UiColours.colour(UiColours.EDGE))
		var top: float = floorf((size.y - SWATCH) / 2.0)
		for i: int in swatch.size():
			draw_rect(Rect2(i * (SWATCH + SWATCH_GAP), top, SWATCH, SWATCH), swatch[i])
		var picture: Texture2D = hat_swatch if hat_swatch != null else skin_swatch
		if picture != null:
			var drawn: Vector2 = picture.get_size() * (HAT_SCALE if hat_swatch != null else 1.0)
			var room: float = 3.0 * (SWATCH + SWATCH_GAP) - SWATCH_GAP
			var at := Vector2(floorf((room - drawn.x) / 2.0), floorf((size.y - drawn.y) / 2.0))
			draw_texture_rect(picture, Rect2(at, drawn), false)
		HeroLooksMarks.paint(self, state, standing, can_pay, tint)


## An effect's swatch: three squares, the colour, hot and dim the hero wears, painted once and
## played by the effect's shader ([method HeroEffects.for_picture]), so it moves only while it
## is drawn, with the page seen, and no script works on it a frame.
class EffectSwatch:
	extends Control

	## The effect shown, and the colours it is shown on (null before the page gives them).
	var kind: HeroEffects.Kind
	var tone: DeepglowTone
	## The squares' colours, left to right.
	var colours: Array[Color] = [Color.BLACK, Color.BLACK, Color.BLACK]

	func _init(effect: HeroEffects.Kind) -> void:
		name = "EffectSwatch"
		kind = effect
		material = HeroEffects.for_picture(effect)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(3.0 * (SWATCH + SWATCH_GAP) - SWATCH_GAP, SWATCH)

	## Paints the squares in [param worn]'s colours.
	func dye(worn: DeepglowTone) -> void:
		if worn == tone:
			return
		tone = worn
		colours = [worn.colour, worn.hot, worn.dim]
		queue_redraw()

	func _draw() -> void:
		for i: int in colours.size():
			draw_rect(Rect2(i * (SWATCH + SWATCH_GAP), 0, SWATCH, SWATCH), colours[i])


## The hero's figure, made the first time the page shows; null before.
var figure: CharacterSprite
## The rows, in the order shown, and the headings of the kinds that have any.
var rows: Array[Row] = []
var headings: Array[Label] = []
## The scene the figure stands in.
var scene: Control
## What is tried on, under the figure, and what a click on the row pointed at does under that.
var trying: Label
var hint: Label
## The ability tried on's picture, beside [member trying]; and what holds the rows and scrolls.
var trying_icon: TextureRect
var list: ScrollContainer
## What the page says, and its colours.
var words: HeroLooksWords
## What each hero wears, handed on by its window: the figure wears its class's colourway.
var looks: HeroLooks
## How many times the rows were worded, and [method refresh] called.
var worded: int = 0
var refreshed: int = 0

var _simulation: Simulation
var _hero_id: int
var _width: float
## The hairline between the figure and the list, in the page's pixels.
var _rule: Rect2 = Rect2()
## The kinds that have rows, but ability skins (each of those rows watches its own ability).
var _kinds: Array[CosmeticDef.Kind] = []
## The row pointed at, the row armed for a buy and the row saying what is missing (&"": none),
## and the seconds left of the last two.
var _pointed: StringName = &""
var _armed: StringName = &""
var _told: StringName = &""
var _waiting: float = 0.0
## The cosmetic this page asked to buy, and the tick it asked on (-1: none).
var _asked: StringName = &""
var _asked_tick: int = -1
var _shown: ShownValues = ShownValues.new()


## The Looks page of hero [param hero_id], [param width] UI pixels wide and [param room] tall (0:
## as tall as its list); [param tip] gives its rows their tooltips (may be null).
func _init(
	simulation: Simulation, hero_id: int, width: float, tip: UiTip, room: float = 0.0
) -> void:
	name = "LooksPage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_simulation = simulation
	_hero_id = hero_id
	_width = width
	words = HeroLooksWords.new(simulation, hero_id)
	set_process_input(false)
	_lay_out(tip, room)


## Brings the rows up to date with the wardrobe and the gold, and runs an armed row's wait on by
## [param delta] seconds. The window calls it on every advance while the page shows.
func refresh(delta: float) -> void:
	refreshed += 1
	if figure == null:
		_make_figure()
	if _waiting > 0.0:
		_waiting -= delta
		if _waiting <= 0.0:
			disarm()
	var hero: Hero = _hero()
	if hero == null:
		return
	var wardrobe: Wardrobe = _simulation.wardrobe
	var gold: int = _simulation.party.gold
	_shown.begin()
	_shown.see(_armed)
	_shown.see(_told)
	_shown.see(_buying())
	# What the figure wears follows the looks; what the rows say, the wardrobe.
	_shown.see(_worn_colourway(hero))
	_shown.see(_worn_skin(hero))
	_shown.see(_worn_hat(hero))
	_shown.see(_worn_effect(hero))
	for kind: CosmeticDef.Kind in _kinds:
		_shown.see(wardrobe.worn(hero.class_id, kind))
	# Only whether a row's words may have changed (owned, else whether the gold holds its price):
	# the words themselves ask the wardrobe.
	for row: Row in rows:
		if not row.ability.is_empty():
			_shown.see(wardrobe.worn_on(hero.class_id, row.ability) == row.id)
		_shown.see(OWNED_SEEN if wardrobe.owns(row.id) else int(gold >= row.price))
	if _shown.changed():
		_word()


## The row of cosmetic [param id], or null.
func row_of(id: StringName) -> Row:
	for row: Row in rows:
		if row.id == id:
			return row
	return null


## The cosmetic waiting for a second click to be bought, or &"".
func armed() -> StringName:
	return _armed


## Drops a buy waiting for its second click, and what a row says is missing.
func disarm() -> void:
	if _armed.is_empty() and _told.is_empty():
		return
	_armed = &""
	_told = &""
	_waiting = 0.0
	set_process_input(false)
	_word()


## Marks [param event], a cosmetic bought, on its row through [param moment] when this page asked
## for it (and the event may still animate); its sparks only where they rise inside the list and
## clear of its words.
func bought(event: SimEvent, moment: UiMoment) -> void:
	var ids: Array[StringName] = Content.cosmetic_ids()
	if event.target_id < 0 or event.target_id >= ids.size() or _asked_tick < 0:
		return
	var id: StringName = ids[event.target_id]
	if id != _asked or event.tick > _asked_tick + 1:
		return
	_asked = &""
	_asked_tick = -1
	var row: Row = row_of(id)
	if row != null and moment != null and row.is_visible_in_tree() and moment.may_start(event):
		refresh(0.0)  # the row worded as worn before it bursts
		moment.burst(row, event, false, false, list)


func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED:
		return
	var seen: bool = is_visible_in_tree()
	if figure != null:
		figure.process_mode = Node.PROCESS_MODE_INHERIT if seen else Node.PROCESS_MODE_DISABLED
	if not seen:
		disarm()
		try_on(&"")


## A click anywhere but on the row armed, or the row saying what is missing, drops it; a turn of
## the wheel does not.
func _input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed or not CLICKS.has(button.button_index):
		return
	var row: Row = row_of(_armed if not _armed.is_empty() else _told)
	if row == null:
		disarm()
		return
	var at: Vector2 = row.get_global_transform_with_canvas().affine_inverse() * button.position
	if not Rect2(Vector2.ZERO, row.size).has_point(at):
		disarm()


func _draw() -> void:
	draw_rect(_rule, UiColours.colour(UiColours.EDGE))


# --- Building --------------------------------------------------------------------


## Places the caption, the hairline and the list of headings and rows, the page [param room]
## tall (0: as tall as the list); [param tip] gives the rows theirs.
func _lay_out(tip: UiTip, room: float) -> void:
	var split: float = floorf(_width * LEFT_SHARE)
	var left: float = split + 1.0 + GAP
	var hero: Hero = _hero()
	scene = HeroPage.Landscape.new(ClassTint.of(hero) if hero != null else UiColours.BONE)
	scene.size = Vector2(split - GAP, SCENE_LEAST)
	add_child(scene)
	trying = WindowText.label("Trying", "", UiColours.SOFT)
	add_child(trying)
	hint = WindowText.label("Hint", "", UiColours.FAINT)
	add_child(hint)
	trying_icon = TextureRect.new()
	trying_icon.name = "TryingIcon"
	trying_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trying_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trying_icon.size = UiIcon.PICTURE_SIZE
	trying_icon.visible = false
	add_child(trying_icon)
	var groups: Array[Array] = []
	var listed: float = 0.0
	for kind: CosmeticDef.Kind in SHOWN_KINDS:
		var group: Array[StringName] = _fitting(hero, kind)
		if group.is_empty():
			continue
		listed += (GROUP_GAP if not groups.is_empty() else 0.0) + UiText.LINE_HEIGHT + HEADING_GAP
		listed += group.size() * ROW_HEIGHT
		groups.append([kind, group])
	var tall: float = maxf(room if room > 0.0 else listed, LEAST)
	# A cascade can shorten the list enough to need a bar without rebuilding the rows.
	var room_x: float = _width - left - SCROLL_ROOM
	# A buy's burst swells its row about its middle (UiMoment.POP): the rows leave that much room
	# before the scroll bar, and the list reaches that much left of them, so nothing of it is cut.
	var swelled: float = (UiMoment.POP - 1.0) / 2.0
	var row_width: float = floorf(room_x / (1.0 + swelled))
	var swell_room: float = ceilf(row_width * swelled)
	list = ScrollContainer.new()
	list.name = "List"
	list.position = Vector2(left - swell_room, 0)
	list.custom_minimum_size = Vector2(_width - left + swell_room, tall)
	list.size = list.custom_minimum_size
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(list)
	var listing := Control.new()
	listing.name = "Rows"
	listing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	listing.custom_minimum_size = Vector2(swell_room + row_width, listed)
	list.add_child(listing)
	var y: float = 0.0
	for each: Array in groups:
		var kind: CosmeticDef.Kind = each[0]
		var ids: Array = each[1]
		var group: Array[StringName] = []
		group.assign(ids)
		if not headings.is_empty():
			y += GROUP_GAP
		var heading: Label = WindowText.label(
			"Heading", HeroLooksWords.heading(kind), UiColours.SOFT
		)
		heading.position = Vector2(swell_room, y)
		if kind != CosmeticDef.Kind.ABILITY_SKIN:
			_kinds.append(kind)
		listing.add_child(heading)
		headings.append(heading)
		y += UiText.LINE_HEIGHT + HEADING_GAP
		for i: int in group.size():
			var row := Row.new(group[i], row_width)
			row.tint = ClassTint.of(hero)
			row.position = Vector2(swell_room, y)
			row.parted = i > 0
			row.clicked.connect(_on_clicked)
			row.mouse_entered.connect(try_on.bind(row.id))
			row.mouse_exited.connect(_on_left.bind(row.id))
			listing.add_child(row)
			rows.append(row)
			if tip != null:
				tip.attach(row, words.tip_of.bind(row.id))
			y += ROW_HEIGHT
	list.get_v_scroll_bar().value_changed.connect(_on_scrolled)
	_on_scrolled(0.0)
	_rule = Rect2(split, 0, 1, tall)
	size = Vector2(_width, tall)
	_fit_scene()
	_word()


## Keep the figure still when the window shortens. Only the list should take the wheel.
func fit_height(room: float) -> void:
	var tall: float = maxf(room, LEAST)
	if size.y == tall:
		return
	size.y = tall
	_rule.size.y = tall
	list.custom_minimum_size.y = tall
	list.size.y = tall
	_on_scrolled(list.scroll_vertical)
	_fit_scene()
	queue_redraw()


## Runs the scene from the page's top to over its words, the figure on its ground and the
## caption and hint under it.
func _fit_scene() -> void:
	scene.size.y = size.y - WORDS_ROOM
	trying.position.y = scene.size.y + CAPTION_GAP
	if figure != null:
		figure.position = _feet()
	_show_tried()


## Where the figure's feet stand: on the scene's ground, in its middle.
func _feet() -> Vector2:
	return Vector2(floorf(scene.size.x / 2.0), scene.size.y - GROUND)


## Shows only the rows that stand in the list's view at [param top], so a row scrolled away
## answers no pointing (its tooltip's) outside it.
func _on_scrolled(top: float) -> void:
	var view := Rect2(0, top, list.size.x, list.size.y)
	for row: Row in rows:
		row.visible = view.intersects(Rect2(row.position, row.size))


## Every cosmetic of [param kind] that fits [param hero]'s class, in content order.
func _fitting(hero: Hero, kind: CosmeticDef.Kind) -> Array[StringName]:
	var found: Array[StringName] = []
	if hero == null:
		return found
	for id: StringName in Content.cosmetic_ids():
		if Content.cosmetic(id).kind == kind and _simulation.wardrobe.fits(hero.class_id, id):
			found.append(id)
	return found


## Makes the hero's figure, standing in the middle of the left side, as the page first shows.
func _make_figure() -> void:
	var hero: Hero = _hero()
	if hero == null:
		return
	figure = CharacterSprite.create(HeroLooks.sheet_for(hero.class_id, _shown_skin(hero)))
	if figure == null:
		return
	figure.name = String(hero.def().look()).to_pascal_case()
	figure.scale = Vector2(SCALE, SCALE)
	figure.position = _feet()
	figure.set_facing(1)
	# The world draws a Deepglow figure above its darkness; in a window it keeps the window's
	# order, its ribbon first so it trails behind.
	figure.z_index = 0
	figure.z_as_relative = true
	for child: Node in figure.get_children():
		if child is HeroCloth:
			(child as HeroCloth).z_index = 0
			(child as HeroCloth).z_as_relative = true
			figure.move_child(child, 0)
		elif child is HeroSparks:
			var spark_look: ShaderMaterial = (child as HeroSparks).material as ShaderMaterial
			spark_look.set_shader_parameter(HeroMaterial.PIXEL, SCALE)
	HeroMaterial.scale_to(figure, SCALE)
	figure.look.skin = _shown_skin(hero)
	figure.look.colourway = _shown_colourway(hero)
	figure.look.hat = _shown_hat(hero)
	figure.look.beat = HeroEffects.beat_of(_simulation.party.heroes.find(hero))
	figure.look.effect = _shown_effect(hero)
	add_child(figure)
	figure.process_mode = (
		Node.PROCESS_MODE_INHERIT if is_visible_in_tree() else Node.PROCESS_MODE_DISABLED
	)
	figure.play_idle()


# --- Showing ---------------------------------------------------------------------


## Words every row and the caption, and dresses the figure.
func _word() -> void:
	worded += 1
	var armed_id: StringName = _armed if not _armed.is_empty() else _buying()
	for row: Row in rows:
		var state: HeroLooksWords.State = words.state_of(row.id, armed_id, _told)
		row.say(
			words.words_of(row.id, state),
			words.colour_of(row.id, state),
			state,
			_simulation.wardrobe.can_buy(row.id)
		)
	_dress_swatches()
	_show_tried()


## Shows what is tried on: the figure dressed in it and its name under the figure (an ability
## skin's picture beside it) with what a click does, or what the class wears and the hint to point.
func _show_tried() -> void:
	WindowText.set_text(trying, HeroLooksWords.trying_on(_pointed))
	var armed_id: StringName = _armed if not _armed.is_empty() else _buying()
	WindowText.set_text(hint, words.hint_of(_pointed, armed_id))
	WindowText.set_colour(hint, words.hint_colour(_pointed, armed_id))
	var below: float = float(UiText.LINE_HEIGHT) if not trying.text.is_empty() else 0.0
	hint.position = Vector2(
		floorf((scene.size.x - WindowText.ink(hint)) / 2.0), trying.position.y + below
	)
	var picture: Texture2D = null
	if not _pointed.is_empty() and Content.cosmetic(_pointed).kind == CosmeticDef.Kind.ABILITY_SKIN:
		picture = skin_picture(_pointed)
	var beside: float = trying_icon.size.x + ICON_GAP if picture != null else 0.0
	var start: float = floorf((scene.size.x - beside - WindowText.ink(trying)) / 2.0)
	trying.position.x = start + beside
	if picture != trying_icon.texture:
		trying_icon.texture = picture
	trying_icon.visible = picture != null
	var high: float = floorf((UiText.LINE_HEIGHT - trying_icon.size.y) / 2.0)
	trying_icon.position = Vector2(start, trying.position.y + high)
	var hero: Hero = _hero()
	if figure != null and hero != null:
		figure.look.skin = _shown_skin(hero)
		figure.look.colourway = _shown_colourway(hero)
		figure.look.hat = _shown_hat(hero)
		figure.look.effect = _shown_effect(hero)


## Gives each hat's and skin's row its swatch in the colours the hero wears, made once a hat or
## skin and colours (a hero with no sheet to wear one has none), and each effect's its colours.
func _dress_swatches() -> void:
	var hero: Hero = _hero()
	if hero == null or not ResourceLoader.exists(HeroLooks.sheet_for(hero.class_id, &"")):
		return
	var worn: StringName = _worn_colourway(hero)
	var tone: DeepglowTone = (
		HeroLooks.own_tone(hero.class_id)
		if worn.is_empty()
		else HeroLooks.tone_for(hero.class_id, worn)
	)
	for row: Row in rows:
		if row.effect_swatch != null:
			row.effect_swatch.dye(tone)
		if row.kind == CosmeticDef.Kind.SKIN:
			var head: Texture2D = skin_head(row.id, worn)
			if head != row.skin_swatch:
				row.skin_swatch = head
				row.queue_redraw()
		if row.kind != CosmeticDef.Kind.HAT:
			continue
		var picture: Texture2D = HeroHat.picture(row.id, tone, tone.colour, Color.BLACK)
		if picture != row.hat_swatch:
			row.hat_swatch = picture
			row.queue_redraw()


## The skin the figure wears: the one pointed at, else the class's.
func _shown_skin(hero: Hero) -> StringName:
	if not _pointed.is_empty() and Content.cosmetic(_pointed).kind == CosmeticDef.Kind.SKIN:
		return _pointed
	return _worn_skin(hero)


## The skin [param hero]'s class wears.
func _worn_skin(hero: Hero) -> StringName:
	if looks != null:
		return looks.skin_of(hero.class_id)
	return _simulation.wardrobe.worn(hero.class_id, CosmeticDef.Kind.SKIN)


## The colourway the figure wears: the one pointed at, else the class's.
func _shown_colourway(hero: Hero) -> StringName:
	if not _pointed.is_empty() and Content.cosmetic(_pointed).kind == CosmeticDef.Kind.COLOURWAY:
		return _pointed
	return _worn_colourway(hero)


## The hat the figure wears: the one pointed at, else the class's.
func _shown_hat(hero: Hero) -> StringName:
	if not _pointed.is_empty() and Content.cosmetic(_pointed).kind == CosmeticDef.Kind.HAT:
		return _pointed
	return _worn_hat(hero)


## The effect the figure wears: the one pointed at, else the class's.
func _shown_effect(hero: Hero) -> StringName:
	if not _pointed.is_empty() and Content.cosmetic(_pointed).kind == CosmeticDef.Kind.EFFECT:
		return _pointed
	return _worn_effect(hero)


## The effect [param hero]'s class wears.
func _worn_effect(hero: Hero) -> StringName:
	if looks != null:
		return looks.effect_of(hero.class_id)
	return _simulation.wardrobe.worn(hero.class_id, CosmeticDef.Kind.EFFECT)


## The hat [param hero]'s class wears.
func _worn_hat(hero: Hero) -> StringName:
	if looks != null:
		return looks.hat_of(hero.class_id)
	return _simulation.wardrobe.worn(hero.class_id, CosmeticDef.Kind.HAT)


## The colourway [param hero]'s class wears.
func _worn_colourway(hero: Hero) -> StringName:
	if looks != null:
		return looks.colourway_of(hero.class_id)
	return _simulation.wardrobe.worn(hero.class_id, CosmeticDef.Kind.COLOURWAY)


## Shows cosmetic [param id] on the figure, as pointing at its row does (&"": what is worn); an
## ability skin has the figure cast its ability once, as a fight has it ([method HeroFigure.play]).
func try_on(id: StringName) -> void:
	if id == _pointed:
		return
	_pointed = id
	_show_tried()
	var def: CosmeticDef = Content.cosmetic(id) if not id.is_empty() else null
	if figure != null and def != null and def.kind == CosmeticDef.Kind.ABILITY_SKIN:
		var ability: AbilityDef = Content.ability(def.ability)
		if ability != null and not ability.move.is_empty():
			HeroFigure.play(figure, ability, 0.0)  # on the spot: the scene cuts nothing off


## The picture of ability skin [param id]'s ability in the skin's colours for its class's, made
## the first time it is asked for and kept; null when its ability has none.
static func skin_picture(id: StringName) -> Texture2D:
	if _skin_pictures.has(id):
		return _skin_pictures[id]
	var def: CosmeticDef = Content.cosmetic(id)
	var picture: AtlasTexture = UiIcon.picture(def.ability) as AtlasTexture
	var sheet: Image = SpriteBounds.image_of(picture.atlas) if picture != null else null
	if sheet == null:
		return null
	var image: Image = sheet.get_region(Rect2i(picture.region))
	image.convert(Image.FORMAT_RGBA8)
	var own: DeepglowTone = HeroLooks.class_tone(def.hero_class)
	var skin: DeepglowTone = Deepglow.of_colourway(id)
	var olds: Array[Color] = [own.colour, own.hot, own.dim]
	var news: Array[Color] = [skin.colour, skin.hot, skin.dim]
	for y: int in image.get_height():
		for x: int in image.get_width():
			var colour: Color = image.get_pixel(x, y)
			for i: int in olds.size():
				if colour.to_rgba32() >> 8 == olds[i].to_rgba32() >> 8:
					image.set_pixel(x, y, Color(news[i], colour.a))
	var made: Texture2D = ImageTexture.create_from_image(image)
	_skin_pictures[id] = made
	return made


## Skin [param id]'s head part, cut to its pixels, in colourway [param colourway] (&"" for its
## class's own colours) with its edge rim; made the first time it is asked for in that colourway
## and kept by its name. Null when the skin has no sheet.
static func skin_head(id: StringName, colourway: StringName) -> Texture2D:
	var key: String = "%s %s" % [id, colourway]
	if _heads.has(key):
		return _heads[key]
	var def: CosmeticDef = Content.cosmetic(id)
	var path: StringName = HeroLooks.sheet_for(def.hero_class, id)
	if HeroLooks.skin_drawn_by(path) != id:
		return null
	var sheet: PixelSheet = PixelSheet.load_sheet(path)
	var own: DeepglowTone = HeroLooks.own_tone(def.hero_class)
	var tone: DeepglowTone = own if colourway.is_empty() else Deepglow.of_colourway(colourway)
	var dyed: PixelSheet = sheet if colourway.is_empty() else SpriteLook.dyed(sheet, own, tone)
	var parts: Dictionary[StringName, Texture2D] = DeepglowRim.parts(dyed, tone.colour, Color.BLACK)
	var rimmed: AtlasTexture = parts[HeroHat.HEAD] as AtlasTexture
	var opaque: Rect2i = SpriteBounds.opaque(sheet.part(HeroHat.HEAD))
	var head := AtlasTexture.new()
	head.atlas = rimmed.atlas
	head.region = Rect2(rimmed.region.position + Vector2(opaque.position), Vector2(opaque.size))
	_heads[key] = head
	return head


func _on_left(id: StringName) -> void:
	if id == _pointed:
		try_on(&"")


func _on_clicked(row: Row) -> void:
	press(row.id)


## Does what a click on cosmetic [param id]'s row does: wears it, takes it off, arms it, buys it
## or says what is missing.
func press(id: StringName) -> void:
	var hero: Hero = _hero()
	if hero == null or row_of(id) == null:
		return
	if id == _buying():
		return
	var wardrobe: Wardrobe = _simulation.wardrobe
	if wardrobe.owns(id):
		disarm()
		if words.is_worn(id):
			wardrobe.take_off(hero.class_id, id)
		else:
			wardrobe.wear(hero.class_id, id)
		return
	if not wardrobe.can_buy(id):
		_hold(&"", id)
		return
	if _armed == id:
		wardrobe.buy(id)
		wardrobe.wear(hero.class_id, id)
		_asked = id
		_asked_tick = _simulation.tick
		disarm()
		return
	_hold(id, &"")


## Arms [param armed] or has [param told] say what is missing, for [constant ARM_SECONDS].
func _hold(armed_id: StringName, told: StringName) -> void:
	_armed = armed_id
	_told = told
	_waiting = ARM_SECONDS
	set_process_input(true)
	_word()


## The cosmetic this page asked to buy while the step that applies it has not yet come, or &"".
func _buying() -> StringName:
	if _asked_tick < 0 or _simulation.tick > _asked_tick:
		return &""
	return _asked


func _hero() -> Hero:
	return _simulation.party.hero(_hero_id)

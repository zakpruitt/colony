class_name RosterCard
extends Panel
## One card on the Camp window's Heroes tab, in its role's row ([RosterRow]): the hero going down, a
## hero at camp, or a class found and waiting to be recruited. The name and the sky behind the
## portrait take the class colour. It is [constant TALL] UI pixels tall whatever it says, its parts
## placed by hand: the portrait in its box (a click on a hero's opens its window), the name in bold
## beside it, a line under the name ([code]Level 12[/code] in [code]soft[/code]), and at the right
## end what can be pressed. The card of the hero going down has nothing to press; it glows
## stronger than the rest and has a line of its colour down its left edge.
##
## A card beside the one going down is small ([member small]) where it is less than
## [constant WHOLE_WIDE] across: its portrait is drawn at its own size and its line runs under it
## from the card's edge, so the longest trip keeps to one line in a full row too.
##
## A hero at camp ([method for_hero]) wears its frame's gold tag right of its name
## ([member points_tag]) while it has points to spend. Its [member swap_button] shows only while it
## can go down; once it is asked down the line says so in [code]bone[/code] ([constant ASKED]), and
## there is nothing to press until it goes. Its [member trip_button] says [constant GATHER] while
## the hero has no trip, dull while it cannot be sent ([constant CANCEL] on a card that is
## [member lit]: the trip panel is open for it); while it is out, [constant CALL_HOME], the line
## telling the trip; and once it is back [constant COLLECT], offering, the line saying what it
## brought in the class's colour.
##
## A waiting class's card ([method for_recruit]) says the level it joins at, its artifact's picture
## after the words, and has its price at the right end, a [PriceButton] that recruits it: the gold
## and, under it, the resource, what is short of either shown as the Camp's other prices show it. It
## offers while the party can pay.

## The line of a hero asked down, until it goes.
const ASKED: String = "Goes down after the next fight"
const SWAP: String = "Swap"
## The trip button's words: no trip, the panel open for the hero, out, back.
const GATHER: String = "Gather"
const CANCEL: String = "Cancel"
const CALL_HOME: String = "Call home"
const COLLECT: String = "Collect"
## UI pixels above and below the words of a card's button, and its height.
const SWAP_PAD_Y: int = 2
const BUTTON_TALL: int = UiText.LINE_HEIGHT + 2 * SWAP_PAD_Y
## UI pixels from the card's top to its upper button, and from its lower one to the card's bottom.
const BUTTON_TOP: int = 3
## UI pixels: a card's height, the space inside its edge, the gap between its portrait and its
## words, and the tops of its two lines.
const TALL: float = 42.0
const PAD: int = 4
const GAP: int = 6
const NAME_TOP: float = 13.0
const LINE_TOP: float = 26.0
## UI pixels from a hero's name to its tag, and from a waiting class's line to its artifact.
const TAG_GAP: int = 6
const ARTIFACT_GAP: int = 4
## The portrait's box, and the portrait in its middle (its 16x16 art doubled).
const BOX: Vector2 = Vector2(46, 36)
const PICTURE: Vector2 = Vector2(32, 32)
## The space inside a small card's edge, its box and its portrait.
const SMALL_PAD: int = 3
const SMALL_BOX: Vector2 = Vector2(24, 24)
const SMALL_PICTURE: Vector2 = Vector2(16, 16)
## The least width of a card that is not small: its portrait and, beside it, the longest line of a
## hero back.
const WHOLE_WIDE: float = 270.0
## The width of a waiting class's price on a small card; on any other, a shelf's price's.
const SMALL_PRICE: int = 88
## Heights along the near ridge, in UI pixels.
const HILLS: Array[int] = [7, 9, 6, 4, 6, 3, 5, 8, 7, 6, 10, 8]
const HILL_WIDE: int = 4
## The bands of the sky, in UI pixels tall.
const SKY_BAND: int = 6
## How much of its colour a card glows with at its left edge: the one going down or a lit one, and
## any other.
const GLOW: float = 0.16
const GLOW_BESIDE: float = 0.08
## The line down the left edge of the card of the one going down, and the line along the bottom of
## a lit card, in UI pixels across.
const DOWN_BAND: float = 2.0
const LIT_BAND: float = 2.0
## The picture an artifact with none of its own shows (its part in the pictures' sheets).
const SHARED_ARTIFACT: StringName = &"artifact"

## The hero shown, or -1 on a waiting class's card.
var hero_id: int = -1
## The class shown: the hero's, or the one waiting.
var class_id: StringName = &""
## True on the card of a hero at camp, which has the tag, the trip and the buttons.
var benched: bool = false
var small: bool = false
## The portrait's box, and the portrait in it; a click on a hero's opens its window.
var picture_box: Control
var picture: TextureButton
## The name in bold: the hero's class, or the waiting class's name.
var title_label: Label
## A hero's: its level, or [constant ASKED].
var level_label: Label
## How many points a hero at camp has to spend; hidden at none. Its maker runs its pulse on.
var points_tag: UiBadge
var swap_button: UiButton
## The trip button, the words of the trip in the level's place, and the button's tip.
var trip_button: UiButton
var trip_label: Label
var trip_tip: String = ""
## A waiting class's: the level it joins at, its artifact's picture, and its price, the button that
## recruits it.
var arrival_label: Label
var artifact: TextureRect
var recruit_button: PriceButton
## What the last draw put along the bottom of a lit card, and its colour: no area while unlit.
## Tests read them.
var band_drawn: Rect2 = Rect2()
var band_colour: Color
## What each hero wears, handed on by its maker before the card enters the tree: a hero's picture
## is drawn in its colourway, and again as that changes. Null: the class's own colours, as a
## recruit's card always is.
var looks: HeroLooks
## How far along its hero's trip is, in the pixels of the bar along the card's bottom; below 0
## while the hero is not out.
var progress: float = CampProgress.NONE
## True while the trip panel is open for the hero: drawn with a line along its bottom.
var lit: bool = false:
	set(value):
		if lit != value:
			lit = value
			queue_redraw()

## The hero shown, whose class's looks its picture wears; null on a waiting class's card.
var _hero: Hero
## The name of the class's colour.
var _tint: StringName = UiColours.BONE
## Where the line under the name starts.
var _line_left: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var plate: StyleBoxFlat = UiTheme.box(UiColours.FILL, UiColours.EDGE)
	plate.set_border_width_all(0)
	add_theme_stylebox_override(&"panel", plate)


## A card for [param hero], at camp when [param at_camp], [param wide] UI pixels across.
static func for_hero(hero: Hero, at_camp: bool, wide: float) -> RosterCard:
	var made := RosterCard.new()
	made.name = "Hero%d" % hero.id
	made.hero_id = hero.id
	made.benched = at_camp
	made._hero = hero
	made._start(hero.def(), wide, at_camp and wide < WHOLE_WIDE)
	made.level_label = made._line("Level", "Level %d" % hero.level)
	if not at_camp:
		return made
	# On the label, so it goes with the name; a pixel taller than a line, clear of the one under it.
	made.points_tag = UiBadge.new()
	made.points_tag.position.y = -1.0
	made.title_label.add_child(made.points_tag)
	made.trip_label = made._line("TripLine", "")
	made.trip_label.visible = false
	made.trip_button = made._button("Trip", GATHER)
	made.swap_button = made._button("Swap", SWAP)
	made.swap_button.position.y = TALL - BUTTON_TOP - BUTTON_TALL
	return made


## A card for [param waiting], a class whose artifact was found, [param wide] UI pixels across.
static func for_recruit(waiting: StringName, wide: float) -> RosterCard:
	var def: HeroClassDef = Content.hero_class(waiting)
	var made := RosterCard.new()
	made.name = "Recruit_%s" % waiting
	made._start(def, wide, wide < WHOLE_WIDE)
	made.arrival_label = made._line("Arrival", "")
	made.artifact = TextureRect.new()
	made.artifact.name = "Artifact"
	made.artifact.texture = artifact_of(def)
	made.artifact.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_child(made.artifact)
	var button := PriceButton.new()
	button.name = "Recruit"
	# The price is drawn in the plain weight, so it is measured in it.
	button.add_theme_font_override(&"font", UiText.font())
	button.text = UiFormat.group_thousands(def.recruit_gold)
	var tall: float = PriceButton.TALL[1 if _asks_resource(def) else 0]
	button.size = Vector2(SMALL_PRICE if made.small else ShopRow.BUTTON_WIDE, tall)
	button.position.x = wide - made._edge() - button.size.x
	button.position.y = floorf((TALL - tall) / 2.0)
	made.recruit_button = button
	made.add_child(button)
	return made


static func _asks_resource(def: HeroClassDef) -> bool:
	return def.recruit_resource != &"" and def.recruit_resource_count > 0


## The width every button of a hero's card takes, whatever it says: its longest words'.
static func button_wide() -> float:
	var widest: int = 0
	for words: String in [GATHER, CANCEL, CALL_HOME, COLLECT, SWAP]:
		widest = maxi(widest, UiText.width(words, true))
	return widest + 2 * (UiTheme.BUTTON_PAD_X + 1)


## What [param def]'s request still lacks ([param lacking], from [method Roster.lacks]: gold, then
## its resource), in words ([code]Needs 120 more gold and 15 more Glowcaps[/code]); "" for nothing.
static func short_text(def: HeroClassDef, lacking: Vector2i) -> String:
	var parts: PackedStringArray = []
	if lacking.x > 0:
		parts.append("%s more gold" % UiFormat.group_thousands(lacking.x))
	if lacking.y > 0:
		var missing: String = UiFormat.group_thousands(lacking.y)
		var noun: String = ResourceIcon.named(def.recruit_resource, lacking.y, true)
		parts.append("%s more %s" % [missing, noun])
	return "" if parts.is_empty() else "Needs " + " and ".join(parts)


## The picture of [param def]'s artifact: its own, or the one every class without one shares.
static func artifact_of(def: HeroClassDef) -> Texture2D:
	var own: StringName = def.artifact_picture
	return UiIcon.picture(own if own != &"" and UiIcon.has_picture(own) else SHARED_ARTIFACT)


## The portrait of a hero of [param def]: the class it looks like.
static func portrait(def: HeroClassDef) -> Texture2D:
	return HeroPortrait.of(def.look())


## [param hero]'s tooltip: its level and, only while it has some, its unspent points, each kind
## named ([code]Level 80. 3 talent points and 21 paragon points unspent.[/code]).
static func tip_text(hero: Hero) -> String:
	var told: String = "Level %d." % hero.level
	var kinds: PackedStringArray = []
	if hero.talent_points() > 0:
		kinds.append(_points_text(hero.talent_points(), "talent"))
	if hero.paragon.points() > 0:
		kinds.append(_points_text(hero.paragon.points(), "paragon"))
	return told if kinds.is_empty() else "%s %s unspent." % [told, " and ".join(kinds)]


static func _points_text(count: int, kind: String) -> String:
	return "%d %s point%s" % [count, kind, "" if count == 1 else "s"]


## Words a hero's card for [param hero]. At camp, [param asked] says it waits to go down and
## [param can_swap] that it could be asked to.
func show_hero(hero: Hero, can_swap: bool = false, asked: bool = false) -> void:
	WindowText.set_text(title_label, HeroAbilitiesTab.title(hero))
	WindowText.set_text(level_label, ASKED if asked else "Level %d" % hero.level)
	WindowText.set_colour(level_label, UiColours.BONE if asked else UiColours.SOFT)
	if not benched:
		return
	points_tag.count = HeroWindow.unspent(hero)
	points_tag.visible = points_tag.count > 0
	points_tag.position.x = UiText.width(title_label.text, true) + TAG_GAP
	swap_button.visible = can_swap
	trip_button.visible = not asked


## Words the card of a hero at camp for its trip: none, out or back. [param shown] is the trip's
## words in the level's place ("" for none), [param tip] the trip button's tooltip, and with
## [param dull] pressing the button does nothing.
func show_trip(state: Gathering.State, shown: String, tip: String, dull: bool = false) -> void:
	trip_tip = tip
	WindowText.set_text(trip_label, shown)
	var back: bool = state == Gathering.State.BACK
	WindowText.set_colour(trip_label, _tint if back else UiColours.SOFT)
	trip_label.visible = state != Gathering.State.NONE
	level_label.visible = state == Gathering.State.NONE
	var words: String = CANCEL if lit else GATHER
	if state != Gathering.State.NONE:
		words = COLLECT if back else CALL_HOME
	if trip_button.text != words:
		trip_button.text = words
	trip_button.offers = back
	trip_button.disabled = dull


## Shows [param share] of the hero's trip as a bar along the card's bottom, in the class's colour;
## none for [constant CampProgress.NONE]. Drawn again only when it moves by a pixel.
func show_progress(share: float) -> void:
	var wide: float = size.x - _line_left - _edge()
	var shown: float = CampProgress.in_pixels(share, wide) if share >= 0.0 else CampProgress.NONE
	if progress != shown:
		progress = shown
		queue_redraw()


## Shows a waiting class's price from what it still lacks ([param lacking], from
## [method Roster.lacks]: gold, then its resource) and whether [param can_pay] it. [param level] is
## the level the hero would join at.
func show_recruit(lacking: Vector2i, can_pay: bool, level: int) -> void:
	WindowText.set_text(arrival_label, "Joins at level %d" % level)
	artifact.position.x = _line_left + arrival_label.size.x + ARTIFACT_GAP
	artifact.position.y = TALL - artifact.texture.get_height()
	var def: HeroClassDef = Content.hero_class(class_id)
	var parts: Array[PricePart] = []
	if _asks_resource(def):
		var asked: int = def.recruit_resource_count
		var held: int = asked - lacking.y
		var state: PricePart.State = PricePart.state_of(held, asked)
		parts.append(PricePart.new(def.recruit_resource, state, held, asked))
	recruit_button.show_parts(parts)
	recruit_button.disabled = not can_pay
	recruit_button.offers = can_pay
	show_gold(lacking)


## Shows the gold short of a waiting class's price ([param lacking], as [method show_recruit]):
## in the amount itself and, where nothing else is short, as the bar of what is held. Draws only on
## a change, so it can follow the purse every frame.
func show_gold(lacking: Vector2i) -> void:
	var price: int = Content.hero_class(class_id).recruit_gold
	var filled: int = -1
	if lacking.x > 0 and lacking.y <= 0:
		filled = PriceButton.saved_pixels(price - lacking.x, price, recruit_button.size.x)
	recruit_button.show_saved(filled)
	recruit_button.show_gold_lacking(lacking.x > 0)


func _draw() -> void:
	band_drawn = Rect2()
	var down: bool = hero_id >= 0 and not benched
	var glow: Color = UiColours.over(_tint, GLOW if lit or down else GLOW_BESIDE)
	for i: int in 10:
		var w: float = floorf(size.x / 10)
		var ink: Color = glow.lerp(UiColours.colour(UiColours.FILL), i / 9.0)
		draw_rect(Rect2(i * w, 0, w, size.y), ink)
	if down:
		draw_rect(Rect2(0, 0, DOWN_BAND, size.y), UiColours.colour(_tint))
	if progress >= 0.0:
		var tall: float = UiBar.THIN_HEIGHT
		var along := Rect2(_line_left, size.y - tall, size.x - _line_left - _edge(), tall)
		var ink: Color = UiColours.colour(_tint)
		UiBar.draw_bar(self, along, progress, ink, ink, ink)
	if not lit:
		return
	band_colour = UiColours.colour(UiColours.BONE)
	band_drawn = Rect2(1.0, size.y - 1.0 - LIT_BAND, size.x - 2.0, LIT_BAND)
	draw_rect(band_drawn, band_colour)


## Sizes the card, [param wide] across, and gives it what every card has: the portrait of
## [param def] in its box and the name.
func _start(def: HeroClassDef, wide: float, is_small: bool) -> void:
	class_id = def.id
	small = is_small
	size = Vector2(wide, TALL)
	_tint = ClassTint.of_look(def.look())
	picture_box = Control.new()
	picture_box.name = "PictureBox"
	picture_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture_box.size = SMALL_BOX if small else BOX
	picture_box.position.x = _edge()
	picture_box.position.y = 1.0 if small else floorf((TALL - BOX.y) / 2.0)
	picture_box.draw.connect(_draw_box)
	add_child(picture_box)
	picture = TextureButton.new()
	picture.name = "Picture"
	picture.texture_normal = portrait(def)
	picture.ignore_texture_size = true
	picture.stretch_mode = TextureButton.STRETCH_SCALE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.size = SMALL_PICTURE if small else PICTURE
	picture.position = ((picture_box.size - picture.size) / 2.0).floor()
	if hero_id >= 0:
		picture.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		picture.mouse_entered.connect(_pose.bind(-2))
		picture.mouse_exited.connect(_pose.bind(0))
		picture.button_down.connect(_pose.bind(1))
		picture.button_up.connect(_pose.bind(0))
	else:
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.focus_mode = Control.FOCUS_NONE
	picture_box.add_child(picture)
	var beside: float = picture_box.position.x + picture_box.size.x + GAP
	_line_left = _edge() if small else beside
	title_label = WindowText.label("Title", def.display_name, _tint, true)
	title_label.position = Vector2(beside, NAME_TOP)
	add_child(title_label)


func _edge() -> float:
	return SMALL_PAD if small else PAD


## A line under the name, called [param line_name], saying [param text] in [code]soft[/code].
func _line(line_name: String, text: String) -> Label:
	var made: Label = WindowText.label(line_name, text, UiColours.SOFT)
	made.position = Vector2(_line_left, LINE_TOP)
	add_child(made)
	return made


## A button at the top of the card's right end, reading [param words].
func _button(button_name: String, words: String) -> UiButton:
	var made: UiButton = WindowText.button(button_name, words)
	ButtonRoom.tighten(made, SWAP_PAD_Y)
	made.position = Vector2(size.x - _edge() - button_wide(), BUTTON_TOP)
	# A button takes its size as it readies, in the layer's font: its room is given after that.
	made.ready.connect(func() -> void: made.size = Vector2(button_wide(), BUTTON_TALL))
	add_child(made)
	return made


func _pose(offset: int) -> void:
	picture.position.y = floorf((picture_box.size.y - picture.size.y) / 2) + offset


func _enter_tree() -> void:
	if hero_id < 0 or looks == null:
		return
	if not looks.changed.is_connected(_on_looks_changed):
		looks.changed.connect(_on_looks_changed)
		_on_looks_changed(class_id)


func _exit_tree() -> void:
	if looks != null and looks.changed.is_connected(_on_looks_changed):
		looks.changed.disconnect(_on_looks_changed)


## Draws the picture again in what the hero's class [param changed] wears now.
func _on_looks_changed(changed: StringName) -> void:
	if changed == class_id:
		var worn: StringName = HeroPortrait.worn_by(_hero, looks)
		picture.texture_normal = HeroPortrait.of(Content.hero_class(class_id).look(), worn)
		picture.material = HeroPortrait.look_of(_hero, looks)


## The portrait's box: a night sky lit from below in the class's colour, with three stars, a ridge
## and the ground under the hero.
func _draw_box() -> void:
	var box: Vector2 = picture_box.size
	var sky: Color = UiColours.over(_tint, 0.29, UiColours.MID)
	var night: Color = UiColours.colour(UiColours.FILL)
	var bands: int = int(box.y) / SKY_BAND
	for band: int in bands:
		var ink: Color = night.lerp(sky, float(band) / (bands - 1))
		picture_box.draw_rect(Rect2(0, band * SKY_BAND, box.x, SKY_BAND), ink)
	for i: int in ceili(box.x / HILL_WIDE):
		var width: float = minf(HILL_WIDE, box.x - i * HILL_WIDE)
		picture_box.draw_rect(Rect2(i * HILL_WIDE, box.y - HILLS[i], width, HILLS[i]), night)
	for at: Vector2 in [Vector2(6, 12), Vector2(36, 6), Vector2(40, 18)]:
		if at.x < box.x:
			picture_box.draw_rect(Rect2(at, Vector2(2, 2)), sky)
	var stands: float = picture.position.x + 3.0
	picture_box.draw_rect(
		Rect2(stands, box.y - 2.0, box.x - 2.0 * stands, 1), UiColours.colour(_tint)
	)

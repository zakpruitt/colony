class_name RosterCard
extends PanelContainer
## One card on the Camp window's Heroes tab ([RosterTab]): a hero of the colony, or a class
## waiting at camp to be recruited. The name and the sky behind the portrait take the class colour.
##
## A hero's card ([method for_hero]) shows its portrait in a [constant BOX]-pixel box (a click on
## it opens the hero's window), its name in bold in its class's colour, under it
## [code]Level N[/code] in [code]soft[/code] with a swap button at the card's right, as wide
## whatever it says ([method show_swap]); the group's heading says where the hero is now. While a
## swap of it waits, [code]At the next Camp[/code] takes the level's place and the button goes:
## there is nothing more to do until then. It is lit (a 2-pixel [code]bone[/code] line along its
## bottom) while it is the choice a swap starts from.
##
## A benched hero's card has a trip button left of the swap ([method show_trip]): [code]Send[/code]
## while the hero has no trip; while it is out the trip's words take the level's place in
## [code]soft[/code] and the one button is [code]Call home[/code]; once it is back the words say
## what it brought in the class's colour and the one button is [code]Collect[/code], offering.
##
## A waiting class's card ([method for_recruit]) is a row across the tab: the portrait, the name
## in its class's colour, its trade (its microskills) in [code]soft[/code] and the level it joins
## at; under them its price ([code]Costs 800 gold and 30 old bones[/code]) with the resource's
## icon, each part followed by a tick in [code]soft[/code] while the party holds it, or by what
## it holds of it in [code]faint[/code] ([code](have 12)[/code]) while it does not: the reason a
## [code]Recruit[/code] button is off is on the card. The button, at the right, offers while the
## party can pay.

## A left click on the card itself, not on its picture or a button.
signal pressed

## The card's words once a swap of its hero is asked for.
const WAITING_WORDS: String = "At the next Camp"
## The swap button's words: at rest on a card going down and on one at camp, on the card a swap
## starts from, and on the cards it can be made with.
const SWAP_OUT: String = "Swap out"
const SWAP_IN: String = "Swap in"
const CANCEL: String = "Cancel"
const CHOOSE: String = "Choose"
## The trip button's words: no trip, out, back.
const SEND: String = "Send"
const CALL_HOME: String = "Call home"
const COLLECT: String = "Collect"
## Where a trip's words too long for one line break.
const TRIP_BREAK: String = ", "
## UI pixels above and below the swap button's words.
const SWAP_PAD_Y: int = 2
## UI pixels: the space inside the card's edge, and the gaps between its portrait and its words
## and between the parts of a line.
const PAD: int = 4
const GAP: int = 6
const LINE_GAP: int = 4
## The portrait's box, and the portrait in its middle (its 16x16 art doubled).
const BOX: Vector2 = Vector2(46, 36)
const PICTURE: Vector2 = Vector2(32, 32)
## Heights along the near ridge, in UI pixels.
const HILLS: Array[int] = [7, 9, 6, 4, 6, 3, 5, 8, 7, 6, 10, 8]
## The line along the bottom of a lit card, in UI pixels tall.
const LIT_BAND: float = 2.0
## The picture an artifact with none of its own shows (its part in the pictures' sheets).
const SHARED_ARTIFACT: StringName = &"artifact"

## The hero shown, or -1 on a waiting class's card.
var hero_id: int = -1
## The class shown: the hero's, or the one waiting.
var class_id: StringName = &""
## True on a benched hero's card.
var benched: bool = false
## The portrait's box, and the portrait in it; a click on a hero's opens its window.
var picture_box: Control
var picture: TextureButton
## The name in bold: the hero's class, or the waiting class's name.
var title_label: Label
## A hero's: its level, the mark that takes its place while a swap waits ([constant WAITING_WORDS]
## or ""), and the swap button.
var level_label: Label
var mark_label: Label
var swap_button: UiButton
## Why the swap button is off; "" while it is on.
var swap_tip: String = ""
## A benched hero's: the trip button ([constant SEND], [constant CALL_HOME] or [constant COLLECT];
## hidden on a card going down), the words of its trip in the level's place, and the button's tip.
var trip_button: UiButton
var trip_label: Label
var trip_tip: String = ""
## A waiting class's: its trade, the level it joins at, its price in two parts ([code]Costs 800
## gold[/code] and [code]and 30 old bones[/code], the second empty when it asks no resource) and
## the resource's icon after it, each part's tick and what the party holds of it, and the button.
var trade_label: Label
var arrival_label: Label
var request_label: Label
var request_more: Label
var request_icon: TextureRect
var gold_check: CheckMark
var gold_held: Label
var more_check: CheckMark
var more_held: Label
var recruit_button: UiButton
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
## True while the card is the choice a swap starts from: drawn with a line along its bottom.
var lit: bool = false:
	set(value):
		if lit != value:
			lit = value
			queue_redraw()

## The hero shown, whose class's looks its picture wears; null on a waiting class's card.
var _hero: Hero
## The name of the class's colour: the name's, and part of the portrait box's border.
var _tint: StringName = UiColours.BONE
## True while a swap of the hero waits: nothing to press until then.
var _waiting: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var plate: StyleBoxFlat = UiTheme.box(UiColours.FILL, UiColours.EDGE, PAD, PAD)
	plate.set_border_width_all(0)
	plate.set_content_margin_all(0)
	plate.content_margin_left = PAD
	plate.content_margin_right = PAD
	add_theme_stylebox_override(&"panel", plate)


## A card for [param hero], at camp when [param at_camp], [param width] UI pixels wide.
static func for_hero(hero: Hero, at_camp: bool, width: float) -> RosterCard:
	var made := RosterCard.new()
	made.name = "Hero%d" % hero.id
	made.hero_id = hero.id
	made.class_id = hero.class_id
	made._hero = hero
	made.benched = at_camp
	made._tint = ClassTint.of(hero)
	made.custom_minimum_size.x = width
	var whole: HBoxContainer = made._start(hero.def())
	var words: VBoxContainer = made._words(whole)
	made.title_label = _line(words, "Title", HeroAbilitiesTab.title(hero), made._tint, true)
	# The button shares the level's line, so the name has the card's whole width.
	var second: HBoxContainer = _row(words, LINE_GAP)
	made.level_label = _line(second, "Level", "Level %d" % hero.level, UiColours.SOFT)
	made.level_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.mark_label = _line(second, "Mark", "", UiColours.SOFT)
	made.mark_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.mark_label.visible = false
	made.trip_label = _line(second, "Trip", "", UiColours.SOFT)
	made.trip_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.trip_label.visible = false
	var between := Control.new()
	between.mouse_filter = Control.MOUSE_FILTER_IGNORE
	between.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	second.add_child(between)
	made.trip_button = WindowText.button("Trip", SEND)
	var trip: UiButton = made.trip_button
	trip.ready.connect(func() -> void: trip.custom_minimum_size.x = trip_wide())
	ButtonRoom.tighten(trip, SWAP_PAD_Y)
	trip.size_flags_vertical = Control.SIZE_SHRINK_END
	trip.visible = at_camp
	second.add_child(trip)
	made.swap_button = WindowText.button("Swap", SWAP_IN if at_camp else SWAP_OUT)
	# A button sizes itself to its words as it readies: the room is given after that.
	var button: UiButton = made.swap_button
	button.ready.connect(func() -> void: button.custom_minimum_size.x = swap_wide())
	# Low enough to share the level's line without making the card taller than its portrait.
	ButtonRoom.tighten(button, SWAP_PAD_Y)
	made.swap_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	second.add_child(made.swap_button)
	return made


## A card for [param waiting], a class whose artifact was found, [param width] UI pixels wide.
static func for_recruit(waiting: StringName, width: float) -> RosterCard:
	var def: HeroClassDef = Content.hero_class(waiting)
	var made := RosterCard.new()
	made.name = "Recruit_%s" % waiting
	made.class_id = waiting
	made._tint = ClassTint.of_look(def.look())
	made.custom_minimum_size.x = width
	var whole: HBoxContainer = made._start(def)
	var words: VBoxContainer = made._words(whole)
	var head: HBoxContainer = _row(words, LINE_GAP)
	made.title_label = _line(head, "Title", def.display_name, made._tint, true)
	made.trade_label = _line(head, "Trade", trade_text(def), UiColours.SOFT)
	made.trade_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.arrival_label = _line(head, "Arrival", "", UiColours.SOFT)
	var artifact := TextureRect.new()
	artifact.texture = artifact_of(def)
	artifact.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(artifact)
	var asks: HBoxContainer = _row(words, LINE_GAP)
	made.request_label = _line(asks, "Request", gold_request(def), UiColours.BONE)
	made.gold_check = CheckMark.new()
	asks.add_child(made.gold_check)
	made.gold_held = _line(asks, "GoldHeld", "", UiColours.FAINT)
	made.request_more = _line(asks, "RequestMore", resource_request(def), UiColours.BONE)
	made.request_more.visible = not made.request_more.text.is_empty()
	made.request_icon = ResourceIcon.rect(def.recruit_resource)
	made.request_icon.name = "RequestIcon"
	made.request_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.request_icon.visible = made.request_more.visible
	asks.add_child(made.request_icon)
	made.more_check = CheckMark.new()
	asks.add_child(made.more_check)
	made.more_held = _line(asks, "MoreHeld", "", UiColours.FAINT)
	made.recruit_button = WindowText.button("Recruit", "Recruit")
	ButtonRoom.tighten(made.recruit_button, SWAP_PAD_Y)
	made.recruit_button.size_flags_vertical = Control.SIZE_SHRINK_END
	var right := MarginContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_theme_constant_override(&"margin_bottom", PAD)
	whole.add_child(right)
	right.add_child(made.recruit_button)
	return made


## [param def]'s trade: its natural microskill's name, [code]Lockpicker[/code].
static func trade_text(def: HeroClassDef) -> String:
	var names: PackedStringArray = []
	for id: StringName in def.microskills:
		var skill: MicroskillDef = Content.microskill(id)
		if skill != null:
			names.append(skill.display_name)
	return ", ".join(names)


## The gold of [param def]'s price: [code]Costs 300 gold[/code].
static func gold_request(def: HeroClassDef) -> String:
	return "Costs %s gold" % UiFormat.group_thousands(def.recruit_gold)


## The rest of [param def]'s price: [code]and 40 glowcaps[/code]; "" when it asks no resource.
static func resource_request(def: HeroClassDef) -> String:
	if def.recruit_resource == &"" or def.recruit_resource_count <= 0:
		return ""
	var count: String = UiFormat.group_thousands(def.recruit_resource_count)
	var noun: String = ResourceIcon.named(def.recruit_resource, def.recruit_resource_count)
	return "and %s %s" % [count, noun]


## How much of a part of a price the party holds while it is short of it: [code](have 12)[/code].
static func held_text(held: int) -> String:
	return "(have %s)" % UiFormat.group_thousands(held)


## The width every swap button takes, whatever it says: its longest words'.
static func swap_wide() -> float:
	var widest: int = 0
	for words: String in [SWAP_OUT, SWAP_IN, CANCEL, CHOOSE]:
		widest = maxi(widest, UiText.width(words, true))
	return widest + 2 * (UiTheme.BUTTON_PAD_X + 1)


## The width every trip button takes, whatever it says: its longest words'.
static func trip_wide() -> float:
	var widest: int = 0
	for words: String in [SEND, CANCEL, CALL_HOME, COLLECT]:
		widest = maxi(widest, UiText.width(words, true))
	return widest + 2 * (UiTheme.BUTTON_PAD_X + 1)


## [param def]'s price in words: [code]Costs 300 gold and 40 glowcaps[/code], or
## [code]Costs 300 gold[/code] when it asks no resource.
static func request_text(def: HeroClassDef) -> String:
	var more: String = resource_request(def)
	return gold_request(def) if more.is_empty() else "%s %s" % [gold_request(def), more]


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


## [param hero]'s tooltip: its level and its unspent talent points.
static func tip_text(hero: Hero) -> String:
	var points: int = hero.talent_points()
	return "Level %d. %d talent point%s unspent." % [hero.level, points, "" if points == 1 else "s"]


## Words a hero's card for [param hero]: its name and level, and [param waiting] (a swap of it
## asked for) as the mark in their place.
func show_hero(hero: Hero, waiting: bool) -> void:
	WindowText.set_text(title_label, HeroAbilitiesTab.title(hero))
	WindowText.set_text(level_label, "Level %d" % hero.level)
	WindowText.set_text(mark_label, WAITING_WORDS if waiting else "")
	_waiting = waiting
	level_label.visible = not waiting
	mark_label.visible = waiting
	swap_button.visible = not waiting
	if trip_button != null:
		trip_button.visible = benched and not waiting


## Words the card and its buttons for the hero's trip: none, out or back. [param shown] is the
## trip's words in the level's place ("" for none), [param tip] the trip button's tooltip. Call
## after [method show_hero].
func show_trip(state: Gathering.State, shown: String, tip: String) -> void:
	trip_tip = tip
	var none: bool = state == Gathering.State.NONE
	if not none:
		WindowText.set_text(trip_label, _fitted(shown))
		WindowText.set_colour(trip_label, UiColours.SOFT if state == Gathering.State.OUT else _tint)
	trip_label.visible = not none
	level_label.visible = none and not _waiting
	swap_button.visible = none and not _waiting
	trip_button.visible = benched and not _waiting
	var words: String = SEND
	if state == Gathering.State.OUT:
		words = CALL_HOME
	elif state == Gathering.State.BACK:
		words = COLLECT
	if trip_button.text != words:
		trip_button.text = words
	trip_button.offers = state == Gathering.State.BACK
	trip_button.disabled = false


## Shows [param share] of the hero's trip as a bar along the card's bottom, in the class's colour;
## none for [constant CampProgress.NONE]. Drawn again only when it moves by a pixel.
func show_progress(share: float) -> void:
	var wide: float = size.x - BOX.x - GAP - 2 * PAD
	var shown: float = CampProgress.in_pixels(share, wide) if share >= 0.0 else CampProgress.NONE
	if progress != shown:
		progress = shown
		queue_redraw()


## [param shown] on one line if it fits beside the trip button, else broken after its
## comma onto two.
func _fitted(shown: String) -> String:
	var room: float = custom_minimum_size.x - 2 * PAD - BOX.x - GAP - 2 * LINE_GAP - trip_wide()
	if UiText.width(shown) <= room or not shown.contains(TRIP_BREAK):
		return shown
	return shown.replace(TRIP_BREAK, TRIP_BREAK.rstrip(" ") + "\n")


## Words the swap button: [param words], off while there is a reason, [param why_off], which its
## tip gives. The card a swap starts from is lit itself ([member lit]); its button only says
## [constant CANCEL].
func show_swap(words: String, why_off: String = "") -> void:
	if swap_button.text != words:
		swap_button.text = words
	swap_tip = why_off
	swap_button.disabled = not why_off.is_empty()


## Words a waiting class's card from what its price still lacks ([param lacking], from
## [method Roster.lacks]: gold, then its resource): each part held is [code]bone[/code] with a
## tick, each part short [code]soft[/code] with what the party holds of it; and whether
## [param can_pay] it. [param level] is the level the hero would join at.
func show_recruit(lacking: Vector2i, can_pay: bool, level: int = 0) -> void:
	if level > 0:
		WindowText.set_text(arrival_label, "Joins at level %d" % level)
	var def: HeroClassDef = Content.hero_class(class_id)
	_show_part(request_label, gold_check, gold_held, lacking.x, def.recruit_gold)
	if request_more.visible:
		_show_part(request_more, more_check, more_held, lacking.y, def.recruit_resource_count)
	else:
		more_check.visible = false
		more_held.visible = false
	recruit_button.disabled = not can_pay
	recruit_button.offers = can_pay


## Shows one part of the price, [param words], as held ([param short] 0: [code]bone[/code] and
## [param check]) or short ([code]soft[/code] and [param held] saying how much of
## [param costs] the party holds).
static func _show_part(words: Label, check: CheckMark, held: Label, short: int, costs: int) -> void:
	WindowText.set_colour(words, UiColours.SOFT if short > 0 else UiColours.BONE)
	check.visible = short <= 0
	held.visible = short > 0
	if short > 0:
		WindowText.set_text(held, held_text(maxi(costs - short, 0)))


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
		return
	accept_event()
	pressed.emit()


func _draw() -> void:
	band_drawn = Rect2()
	var glow: Color = UiColours.over(_tint, 0.16 if lit else 0.08)
	for i: int in 10:
		var w: float = floorf(size.x / 10)
		var ink: Color = glow.lerp(UiColours.colour(UiColours.FILL), i / 9.0)
		draw_rect(Rect2(i * w, 0, w, size.y), ink)
	if progress >= 0.0:
		var left: float = PAD + BOX.x + GAP
		var tall: float = UiBar.THIN_HEIGHT
		var along := Rect2(left, size.y - tall, size.x - left - PAD, tall)
		var ink: Color = UiColours.colour(_tint)
		UiBar.draw_bar(self, along, progress, ink, ink, ink)
	if not lit:
		return
	band_colour = UiColours.colour(UiColours.BONE)
	band_drawn = Rect2(1.0, size.y - 1.0 - LIT_BAND, size.x - 2.0, LIT_BAND)
	draw_rect(band_drawn, band_colour)


## Makes the card's row and its portrait of [param def] in its box; returns the row.
func _start(def: HeroClassDef) -> HBoxContainer:
	var whole: HBoxContainer = _row(self, GAP)
	picture_box = Control.new()
	picture_box.name = "PictureBox"
	picture_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture_box.custom_minimum_size = BOX
	picture_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture_box.draw.connect(_draw_box)
	whole.add_child(picture_box)
	picture = TextureButton.new()
	picture.name = "Picture"
	picture.texture_normal = portrait(def)
	picture.ignore_texture_size = true
	picture.stretch_mode = TextureButton.STRETCH_SCALE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.position = ((BOX - PICTURE) / 2.0).floor()
	picture.size = PICTURE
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
	return whole


func _pose(offset: int) -> void:
	picture.position.y = floorf((BOX.y - PICTURE.y) / 2) + offset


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


## The column the card's words go in, taking the room its row leaves.
func _words(whole: HBoxContainer) -> VBoxContainer:
	var words := VBoxContainer.new()
	words.name = "Words"
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override(&"separation", 2)
	# Keep the button clear of the progress bar even on a trip that wraps.
	if hero_id >= 0:
		var inset := MarginContainer.new()
		inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inset.add_theme_constant_override(&"margin_bottom", PAD)
		whole.add_child(inset)
		inset.add_child(words)
		words.size_flags_vertical = Control.SIZE_SHRINK_END
	else:
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		whole.add_child(words)
	return words


## The portrait's box: [code]mid[/code], its border the class's colour at
## [constant BOX_EDGE_SHARE] over [code]edge[/code].
func _draw_box() -> void:
	var sky: Color = UiColours.over(_tint, 0.29, UiColours.MID)
	var night: Color = UiColours.colour(UiColours.FILL)
	for band: int in 6:
		picture_box.draw_rect(Rect2(0, band * 6, BOX.x, 6), night.lerp(sky, band / 5.0))
	for i: int in HILLS.size():
		var width: int = 2 if i == HILLS.size() - 1 else 4
		picture_box.draw_rect(Rect2(i * 4, BOX.y - HILLS[i], width, HILLS[i]), night)
	for at: Vector2 in [Vector2(6, 12), Vector2(36, 6), Vector2(40, 18)]:
		picture_box.draw_rect(Rect2(at, Vector2(2, 2)), sky)
	picture_box.draw_rect(Rect2(10, 34, 26, 1), UiColours.colour(_tint))


static func _row(parent: Control, separation: int) -> HBoxContainer:
	var made := HBoxContainer.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_constant_override(&"separation", separation)
	parent.add_child(made)
	return made


static func _line(
	parent: Control, line_name: String, text: String, colour: StringName, bold: bool = false
) -> Label:
	var made: Label = UiText.label(text, colour, bold)
	made.name = line_name
	made.add_theme_constant_override(&"line_spacing", 0)
	parent.add_child(made)
	return made

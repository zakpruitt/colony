class_name BoardNote
extends Control
## One place of the notice board on the Camp's Requests tab ([BoardTab]): a note pinned on a
## [code]mid[/code] plate with an [code]edge[/code] border and a pin at its top's middle.
##
## A posted request leads with what it asks in the area's light ([member asks]), followed by
## its line ([member words], [code]soft[/code]), a [UiBar] and its count
## ([code]37 / 120[/code]), what it pays, drawn as a price is ([member pays], then the coin and the
## gold, the material's picture and its count), and beside it one [member button]. Not done, the
## button is [code]Skip[/code]: a first click arms it ([code]Sure?[/code]) for
## [constant ARM_SECONDS], and only an armed click asks. Done, the plate is edged in
## [code]gold[/code], the pin is gold, the bar full and gold, and the button is
## [code]Hand in[/code], in gold. An empty place shows the bare pin and when a new request comes,
## in real time ([constant WAIT_LINE]).
##
## It words only when [BoardTab] tells it what to show; [method advance] runs only the arm's
## lapse and the gain rising from it ([method start_rise]).

## The button was pressed: armed or not, [method is_armed] says which it was before.
signal clicked

## UI pixels inside the plate's edge, and from its top to the words under the pin.
const PAD: float = RosterCard.PAD
const TOP: float = 10.0
## UI pixels between the note's lines.
const GAP: int = RosterCard.GAP
## UI pixels between the parts of what it pays: its word, the gold and the material.
const PAY_GAP: int = 6
## The pin: its size in UI pixels.
const PIN: Vector2 = Vector2(4, 4)
## Seconds an armed [code]Skip[/code] waits for its second click.
const ARM_SECONDS: float = 3.0
## Seconds a gain rises from the note, and how far, in UI pixels.
const RISE_SECONDS: float = 0.9
const RISE: float = 14.0
## The words of the button, and of an empty place.
const SKIP: String = "Skip"
const SURE: String = "Sure?"
const HAND_IN: String = "Hand in"
const WAIT_LINE: String = "A new request in %s"
## A name, not words a player reads: the help's check of window names reads every plain string.
const ICONS: StringName = &"res://assets/sprites/props/camp_board.png"

static var _icons: Dictionary[StringName, Texture2D] = {}
static var _coin: AtlasTexture

## Who asks and why, or where the party is; what it asks, in the area's light; the bar and its
## count.
var words: Label
var asks: Label
var bar: UiBar
var count_label: Label
## What it pays: the word, the coin and the gold, the material's picture and its count.
var pays: Label
var pay_coin: TextureRect
var pay_gold: Label
var pay_icon: TextureRect
var pay_count: Label
var button: UiButton
## An empty place's line, and the gain rising from a hand-in.
var wait_label: Label
var rise_label: Label
## The place of the board this note shows.
var place: int = 0
## True while the request shown is done, and while the place is empty.
var done: bool = false
var empty: bool = true
## True while who asks and why is left out, for want of room.
var brief: bool = false:
	set(value):
		if brief != value:
			brief = value
			words.visible = not (brief or empty)
## The colour the plate's edge was last drawn in.
var edge_drawn: Color = Color.TRANSPARENT

var _check: CheckMark
var _body: VBoxContainer
var _wide: float = 0.0
## Seconds an armed button has left; less than 0 while it is not armed.
var _armed: float = -1.0
## Seconds a gain has risen; less than 0 while none does.
var _rising: float = -1.0


func _init() -> void:
	name = "BoardNote"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Call once: the note of [param at], [param width] UI pixels wide.
func setup(at: int, width: float) -> void:
	place = at
	name = "Note%d" % at
	_wide = width - 2 * PAD
	_body = VBoxContainer.new()
	_body.name = "Body"
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_constant_override(&"separation", GAP)
	_body.position = Vector2(PAD, TOP)
	add_child(_body)
	words = WindowText.label("Words", "", UiColours.SOFT)
	asks = WindowText.label("Asks", "", UiColours.BONE, true)
	_body.add_child(asks)
	_body.add_child(words)
	var progress := HBoxContainer.new()
	progress.name = "Progress"
	progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress.add_theme_constant_override(&"separation", 6)
	# What a taller neighbour leaves over goes above the bar, so the bars and the pay of a row of
	# notes stand level.
	progress.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	_body.add_child(progress)
	bar = UiBar.new()
	bar.track = UiColours.FILL
	bar.thin = true
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress.add_child(bar)
	count_label = WindowText.label("Count", "", UiColours.BONE)
	progress.add_child(count_label)
	_check = CheckMark.new()
	progress.add_child(_check)
	var paying := HBoxContainer.new()
	paying.name = "Paying"
	paying.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paying.add_theme_constant_override(&"separation", PAY_GAP)
	_body.add_child(paying)
	pays = WindowText.label("Pays", RequestWords.PAYS, UiColours.BONE)
	pays.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	paying.add_child(pays)
	pay_gold = _add_pay_part(paying, "Gold")
	pay_coin = pay_gold.get_parent().get_child(0) as TextureRect
	_picture(pay_coin, _coin_cut(), 1.0)
	pay_count = _add_pay_part(paying, "Material")
	pay_icon = pay_count.get_parent().get_child(0) as TextureRect
	button = UiButton.new(SKIP)
	button.name = "Button"
	ButtonRoom.tighten(button, RosterCard.SWAP_PAD_Y)
	button.pressed.connect(clicked.emit)
	button.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	button.size_flags_vertical = Control.SIZE_SHRINK_END
	paying.add_child(button)
	wait_label = WindowText.label("Wait", "", UiColours.FAINT)
	_body.add_child(wait_label)
	rise_label = WindowText.label("Rise", "", UiColours.GOLD, true)
	rise_label.visible = false
	add_child(rise_label)
	_body.custom_minimum_size.x = _wide
	_body.minimum_size_changed.connect(_fit)
	resized.connect(_fit)
	_fit()


## Shows [param request], posted in [param area], [param progress] along, [param is_done] or not,
## paying [param gold] now, the party standing in [param here]: in another area, that is said in
## place of who asks and why. Left out, nothing is said of the party.
func show_request(
	request: RequestDef,
	area: StringName,
	progress: int,
	is_done: bool,
	gold: int,
	here: StringName = &""
) -> void:
	var was_empty: bool = empty
	empty = false
	if done != is_done or was_empty:
		done = is_done
		disarm()
		queue_redraw()
	_set_shown(true)
	_check.visible = is_done
	_wrap(words, RequestWords.line(request, area, here), _wide)
	_wrap(asks, RequestWords.asks(request, area), _wide)
	WindowText.set_colour(asks, StringName("%s_light" % area))
	var shown: int = mini(progress, request.count)
	bar.fraction = float(shown) / float(maxi(request.count, 1))
	bar.fill = UiColours.GOLD if is_done else StringName("%s_light" % area)
	WindowText.set_text(count_label, "%d / %d" % [shown, request.count])
	WindowText.set_text(pay_gold, UiFormat.group_thousands(gold))
	_picture(pay_icon, material_icon(request.material), WorkshopRows.ICON_SCALE)
	WindowText.set_text(pay_count, UiFormat.group_thousands(request.material_count))
	(pay_count.get_parent() as Control).visible = request.material != &""
	if is_done:
		button.text = HAND_IN
		button.offers = true
	elif _armed < 0.0:
		button.text = SKIP
		button.offers = false


## Shows an empty place whose next request comes in [param seconds] of real time.
func show_empty(seconds: float) -> void:
	if not empty or done:
		empty = true
		done = false
		disarm()
		queue_redraw()
	_set_shown(false)
	WindowText.set_text(wait_label, WAIT_LINE % UiFormat.duration(seconds, true))


## True while the [code]Skip[/code] button is armed.
func is_armed() -> bool:
	return _armed >= 0.0


## Arms the [code]Skip[/code] button for [constant ARM_SECONDS].
func arm() -> void:
	_armed = ARM_SECONDS
	button.text = SURE
	button.offers = true


## Takes the arm off: the button reads Skip again.
func disarm() -> void:
	if _armed < 0.0:
		return
	_armed = -1.0
	if not done:
		button.text = SKIP
		button.offers = false


## Floats [param gold] up from the note, in gold.
func start_rise(gold: int) -> void:
	WindowText.set_text(rise_label, "+%s" % UiFormat.group_thousands(gold))
	rise_label.visible = true
	_rising = 0.0
	_place_rise()


## True while a gain rises from the note.
func is_rising() -> bool:
	return _rising >= 0.0


## Runs the arm's lapse and a rising gain on by [param delta] seconds.
func advance(delta: float) -> void:
	if _armed >= 0.0:
		_armed -= delta
		if _armed < 0.0:
			_armed = 0.0
			disarm()
	if _rising >= 0.0:
		_rising += delta
		if _rising >= RISE_SECONDS:
			_rising = -1.0
			rise_label.visible = false
		else:
			_place_rise()


## Ends what runs at once: an arm and a rise.
func stop() -> void:
	disarm()
	_rising = -1.0
	rise_label.visible = false


## The icon of material [param material_id] on the board's sheet, cut to its ink; null for none.
static func material_icon(material_id: StringName) -> Texture2D:
	if material_id == &"":
		return null
	if _icons.has(material_id):
		return _icons[material_id]
	var sheet: PixelSheet = PixelSheet.load_sheet(String(ICONS))
	var made: Texture2D = null
	if sheet != null and sheet.has_part(material_id):
		var part: Texture2D = sheet.part(material_id)
		var cut := AtlasTexture.new()
		cut.atlas = part
		cut.region = Rect2(part.get_image().get_used_rect())
		made = cut
	_icons[material_id] = made
	return made


## The HUD's coin cut to its drawn pixels, so it stands as near its number as a material's does.
static func _coin_cut() -> AtlasTexture:
	if _coin == null:
		_coin = AtlasTexture.new()
		_coin.atlas = HeroLooksMarks.coin_picture()
		_coin.region = Rect2(HeroLooksMarks.COIN_INSET, HeroLooksMarks.COIN_SIZE)
	return _coin


## Adds to [param row] a part of what it pays, a picture and its number, and returns the number;
## the picture stands before it in the same box.
static func _add_pay_part(row: HBoxContainer, part_name: String) -> Label:
	var part := HBoxContainer.new()
	part.name = part_name
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	part.add_theme_constant_override(&"separation", PricePart.ICON_GAP)
	row.add_child(part)
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	part.add_child(picture)
	var number: Label = WindowText.label("Number", "", UiColours.BONE)
	number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	part.add_child(number)
	return number


## Shows [param texture] on [param rect], [param times] its own size.
static func _picture(rect: TextureRect, texture: Texture2D, times: float) -> void:
	rect.texture = texture
	rect.custom_minimum_size = Vector2.ZERO if texture == null else texture.get_size() * times


func _set_shown(posted: bool) -> void:
	words.visible = posted and not brief
	for part: Control in [asks, bar.get_parent() as Control, pays.get_parent() as Control]:
		if part.visible != posted:
			part.visible = posted
	if wait_label.visible == posted:
		wait_label.visible = not posted


## Shows [param text] on [param label], wrapped to [param wide] UI pixels.
func _wrap(label: Label, text: String, wide: float) -> void:
	WindowText.set_text(label, "\n".join(PackedStringArray(WindowText.wrap(text, wide))))


func _fit() -> void:
	var least := Vector2(_wide + 2 * PAD, TOP + _body.get_combined_minimum_size().y + PAD)
	if custom_minimum_size != least:
		custom_minimum_size = least
	_body.size = Vector2(_wide, maxf(least.y, size.y) - TOP - PAD)


func _place_rise() -> void:
	var share: float = maxf(_rising, 0.0) / RISE_SECONDS
	var at: Vector2 = (pays.get_parent() as Control).position + _body.position
	rise_label.position = Vector2(floorf((size.x - rise_label.size.x) / 2.0), at.y - RISE * share)


func _draw() -> void:
	var plate := Rect2(Vector2.ZERO, size)
	var border: Color = UiColours.colour(UiColours.GOLD if done else UiColours.EDGE)
	edge_drawn = border
	draw_rect(plate, UiColours.colour(UiColours.MID))
	for edge: Rect2 in [
		Rect2(0.0, 0.0, size.x, 1.0),
		Rect2(0.0, size.y - 1.0, size.x, 1.0),
		Rect2(0.0, 0.0, 1.0, size.y),
		Rect2(size.x - 1.0, 0.0, 1.0, size.y),
	]:
		draw_rect(edge, border)
	var pin := Rect2(Vector2(floorf((size.x - PIN.x) / 2.0), 3.0), PIN)
	draw_rect(pin, UiColours.colour(UiColours.GOLD if done else UiColours.SOFT))

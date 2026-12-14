class_name Purse
extends FramePiece
## The purse at the top right, on the sharp layer: one row of the gold with its coin, then each
## resource the party holds with its icon and count, in [method Content.resource_ids] order; one
## it has none of is not shown. Counts are in the font's equal-width digits, shortened from
## 10,000 ([method UiFormat.short_count]). The gold is bold gold; a resource's count is plain
## bone, its icon carrying the colour, and faint while it still shows none.
##
## The gold count is the HUD's ([method Hud.shown_gold]), which counts each coin in as it lands. The
## resource counts tick up the same way: a drop's icons ([ResourceEffects]) count in at once as
## they arrive, or move a roll under way with them ([method Roll.add]). A count still behind
## [constant CATCH_UP_SECONDS] after the last arrival, or above the party's (an upgrade paid for),
## rolls to it over [constant ROLL_SECONDS] ([Roll]). It moves only in [method advance], so a test
## can step it, and is laid out again only when an entry comes or goes, a count's text changes
## width or its room changes.

## Seconds after the last icon before a count that is still behind catches up.
const CATCH_UP_SECONDS: float = 3.0
## Seconds a count takes to roll to a new value.
const ROLL_SECONDS: float = 0.4
## The plate's height: the icons with 4 UI pixels above and below.
const HEIGHT: float = 24.0
## UI pixels inside the panel's edge, between an icon and its count, and between entries: the
## widest gap, and the narrowest it closes to when the purse is short of room.
const PAD: float = 6.0
const ICON_GAP: float = 3.0
const ENTRY_GAP: float = 8.0
const LEAST_GAP: float = 4.0
## The icons' size on the sharp layer: their pixel art drawn at a whole multiple.
const ICON: Vector2 = Vector2(16, 16)
## The icons' top, and the counts' top, at rest.
const ICON_Y: float = 4.0
const COUNT_Y: float = ICON_Y + 1.0
## The purse's own tooltip, under its title.
const GOLD_TIP: String = "Gold from fights, to spend in the Camp."

var coin_icon: TextureRect
var gold_label: Label
## Each resource's icon and count, by id, whether shown or not.
var icons: Dictionary[StringName, TextureRect] = {}
var labels: Dictionary[StringName, Label] = {}
## How many times the purse has been laid out (for tests).
var layouts: int = 0

var _simulation: Simulation
var _effects: ResourceEffects
var _rolls: Dictionary[StringName, Roll] = {}
var _since_icon: float = 0.0
var _lift: float = 0.0
var _gold_colour: StringName = &""
## How wide the gold's words ink, measured as they change.
var _gold_ink: float = 0.0
## The count each resource's label was worded for, and how wide its words ink (-1 while hidden).
var _worded: Dictionary[StringName, int] = {}
var _inks: Dictionary[StringName, float] = {}
## The widest the purse may be, in UI pixels ([method fit_within]).
var _room: float = INF
## What the purse was last laid out from: [method show_gold] lays it out again only on a change.
var _laid: ShownValues = ShownValues.new()


func _init(coin: Texture2D = null) -> void:
	name = "Purse"
	theme_type_variation = UiTheme.FRAME
	mouse_filter = Control.MOUSE_FILTER_STOP  # a click here goes no further (to the world)
	size = Vector2(PAD * 2.0, HEIGHT)
	coin_icon = _icon_rect("Coin", coin)
	add_child(coin_icon)
	gold_label = UiText.label("0", UiColours.GOLD, true)
	gold_label.name = "Gold"
	_gold_ink = FrameInk.of(gold_label.text, true)
	add_child(gold_label)
	for id: StringName in Content.resource_ids():
		var icon: TextureRect = _icon_rect("Icon_%s" % id, ResourceIcon.texture(id))
		add_child(icon)
		icons[id] = icon
		var label: Label = UiText.label("", UiColours.BONE)
		label.name = "Count_%s" % id
		add_child(label)
		labels[id] = label
		_rolls[id] = Roll.new()
		_worded[id] = -1
		_inks[id] = -1.0


## Call once, before the first advance. [param effects] may be null (no icons fly then).
func setup(simulation: Simulation, effects: ResourceEffects) -> void:
	_simulation = simulation
	_effects = effects
	for id: StringName in Content.resource_ids():
		_rolls[id].set_at(simulation.party.resource(id))
	if effects != null and not effects.resource_collected.is_connected(_on_collected):
		effects.resource_collected.connect(_on_collected)
	advance(0.0)


## Brings the resource counts up to date: one above the party's rolls down to it at once, one
## behind rolls up once no icon has come for [constant CATCH_UP_SECONDS]. Called every frame by
## the HUD; tests call it.
func advance(delta: float) -> void:
	if _simulation == null:
		return
	var behind: bool = false
	for id: StringName in Content.resource_ids():
		var roll: Roll = _rolls[id]
		roll.advance(delta)
		var held: int = _simulation.party.resource(id)
		if roll.goal() > held:
			roll.roll_to(held)
		elif roll.goal() < held:
			behind = true
	if not behind:
		_since_icon = 0.0
		return
	_since_icon += delta
	if _since_icon < CATCH_UP_SECONDS:
		return
	_since_icon = 0.0
	for id: StringName in Content.resource_ids():
		_rolls[id].roll_to(maxi(_rolls[id].goal(), _simulation.party.resource(id)))


## Every resource count shows the party's at once (after a stall).
func catch_up() -> void:
	if _simulation == null:
		return
	for id: StringName in Content.resource_ids():
		_rolls[id].set_at(_simulation.party.resource(id))
	_since_icon = 0.0


## The count of resource [param id] on show.
func shown(id: StringName) -> int:
	return _rolls[id].shown if _rolls.has(id) else 0


## The resources shown, in order: those the party holds.
func shown_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in Content.resource_ids():
		if icons[id].visible:
			ids.append(id)
	return ids


## Resource [param id]'s tooltip: [code]Clay: 3. Clay comes from the Claypits.[/code]
func tip_text(id: StringName) -> String:
	var held: int = _simulation.party.resource(id) if _simulation != null else 0
	return (
		"%s: %s. %s"
		% [
			ResourceIcon.title(id),
			UiFormat.group_thousands(held),
			ResourceIcon.where_from(_simulation, id)
		]
	)


## Each resource's icon and count say how many and where it comes from; the rest of the purse is
## the gold's.
func add_tips(tips: UiTip) -> void:
	for id: StringName in Content.resource_ids():
		tips.attach(icons[id], tip_text.bind(id))
		tips.attach(labels[id], tip_text.bind(id))
	tips.attach(self, GOLD_TIP, "Gold")


## Shows the gold as [param text] in [param colour], lifted [param lift] UI pixels (its bump),
## and returns the purse's width. Lays it out again only when something it is laid out from
## changed; the lift moves the gold alone.
func show_gold(text: String, colour: StringName, lift: float) -> float:
	if gold_label.text != text:
		gold_label.text = text
		_gold_ink = FrameInk.of(text, true)
	if colour != _gold_colour:
		_gold_colour = colour
		WindowText.set_colour(gold_label, colour)
	_word_counts()
	_lay_out_on_change()
	if lift != _lift:
		_lift = lift
		coin_icon.position.y = ICON_Y - lift
		gold_label.position.y = COUNT_Y - lift
	return size.x


## The purse may be at most [param room] UI pixels wide: the gaps between its entries close from
## [constant ENTRY_GAP] to no less than [constant LEAST_GAP] to fit. Lays it out again at once
## on a change.
func fit_within(room: float) -> void:
	if room == _room:
		return
	_room = room
	if _simulation != null:
		_lay_out_on_change()


## Lays the purse out again when the gold's width, the room or a count's width changed since
## it was last laid out here.
func _lay_out_on_change() -> void:
	_laid.begin()
	_laid.see(_gold_ink)
	_laid.see(_room)
	for id: StringName in Content.resource_ids():
		_laid.see(_inks[id])
	if _laid.changed():
		lay_out()


## Lays the purse out on one row from left to right, [constant HEIGHT] tall, and returns its
## width: the gold and each resource held, as far apart as its room allows.
func lay_out() -> float:
	layouts += 1
	var inks: float = ICON.x + ICON_GAP + _gold_ink
	var entries: int = 1
	for id: StringName in Content.resource_ids():
		var held: bool = _inks[id] >= 0.0
		icons[id].visible = held
		labels[id].visible = held
		if held:
			inks += ICON.x + ICON_GAP + _inks[id]
			entries += 1
	var gap: float = ENTRY_GAP
	if entries > 1:
		var spare: float = floorf((_room - PAD * 2.0 - inks) / (entries - 1))
		gap = clampf(spare, LEAST_GAP, ENTRY_GAP)
	coin_icon.position = Vector2(PAD, ICON_Y - _lift)
	gold_label.position = Vector2(PAD + ICON.x + ICON_GAP, COUNT_Y - _lift)
	gold_label.reset_size()
	var x: float = gold_label.position.x + _gold_ink
	for id: StringName in Content.resource_ids():
		if _inks[id] < 0.0:
			continue
		x += gap
		icons[id].position = Vector2(x, ICON_Y)
		labels[id].position = Vector2(x + ICON.x + ICON_GAP, COUNT_Y)
		labels[id].reset_size()
		x = labels[id].position.x + _inks[id]
	size = Vector2(ceilf(x + PAD), HEIGHT)
	return size.x


## Words each resource's count again where the number on show changed, and notes how wide it
## inks; a resource the party has none of and shows none of is hidden (-1).
func _word_counts() -> void:
	if _simulation == null:
		return
	for id: StringName in Content.resource_ids():
		var count: int = shown(id)
		var held: bool = _simulation.party.resource(id) > 0 or count > 0
		if not held:
			_inks[id] = -1.0
			continue
		var label: Label = labels[id]
		if count != _worded[id] or _inks[id] < 0.0:
			_worded[id] = count
			label.text = UiFormat.short_count(count)
			_inks[id] = FrameInk.of(label.text)
			WindowText.set_colour(label, UiColours.FAINT if count <= 0 else UiColours.BONE)


## The middle of resource [param id]'s icon, in this purse's canvas: where its drops fly to.
func target(id: StringName) -> Vector2:
	return icons[id].get_global_rect().get_center()


func _on_collected(index: int, amount: int) -> void:
	var ids: Array[StringName] = Content.resource_ids()
	if index < 0 or index >= ids.size() or _simulation == null:
		return
	var id: StringName = ids[index]
	_rolls[id].add(maxi(amount, 0), _simulation.party.resource(id))
	_since_icon = 0.0


static func _icon_rect(icon_name: String, texture: Texture2D) -> TextureRect:
	var made := TextureRect.new()
	made.name = icon_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_SCALE
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	made.texture = texture
	made.size = ICON
	return made


## A count that runs to a new value over [constant ROLL_SECONDS], easing out, in whole numbers.
## [member shown] is the number on show.
class Roll:
	extends RefCounted

	var shown: int = 0
	var _from: int = 0
	var _to: int = 0
	var _left: float = 0.0

	## Shows [param value] at once, ending any roll.
	func set_at(value: int) -> void:
		shown = value
		_from = value
		_to = value
		_left = 0.0

	## Rolls from the number on show to [param value]; nothing when already going there.
	func roll_to(value: int) -> void:
		if value == _to:
			return
		_from = shown
		_to = value
		_left = ROLL_SECONDS

	## Adds [param amount] that has just landed, the count at most [param most]: at once when
	## still, and to where a roll starts, stands and ends while rolling, which goes on. A roll
	## down (gold spent) stands above [param most] until it ends, so only its end is held to it
	## and nothing jumps down.
	func add(amount: int, most: int) -> void:
		if _left <= 0.0:
			set_at(mini(shown + amount, most))
			return
		_from = mini(_from + amount, maxi(most, _from))
		shown = mini(shown + amount, maxi(most, shown))
		_to = mini(_to + amount, most)

	## Where the count is going: the number on show once it has stopped.
	func goal() -> int:
		return _to

	## Moves the roll on by [param delta] seconds.
	func advance(delta: float) -> void:
		if _left <= 0.0:
			return
		_left = maxf(_left - delta, 0.0)
		var done: float = 1.0 - _left / ROLL_SECONDS
		shown = _from + roundi((_to - _from) * (1.0 - (1.0 - done) * (1.0 - done)))

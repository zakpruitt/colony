class_name ShopRow
extends Control
## One upgrade's row in the Camp window, [constant HEIGHT] UI pixels tall and [constant WIDTH]
## wide, with no box round it (the window puts an [code]edge[/code] hairline between rows). At
## its left the upgrade's picture in a [constant BOX]-pixel box ([code]mid[/code] in an
## [code]edge[/code] border). Beside it the text column: the number key in a key cap (its letter
## [code]soft[/code] while the key would buy a rank, [code]faint[/code] while it would not), the
## name in bold [code]bone[/code] and [code]rank / most[/code] at the column's right in
## [code]soft[/code], the one place the rank is written; under them the ranks as a segmented bar
## ([ShopPips]); under that what the upgrade gives now in plain [code]bone[/code],
## [code]>[/code] in [code]faint[/code] and what the next rank gives, [code]gold[/code] when it
## can be bought now ([code]Damage and healing +15%  >  +20%[/code]).
## At the right a buy button ([PriceButton]) [constant BUTTON_WIDE] wide with the price, the gold
## and under it each resource that will be paid, a swap's in place of what is short, or, while the
## party cannot pay them, each that is asked and what is held of one that is short; it offers
## while the party can pay and is off (dashed, [code]faint[/code]) while it cannot. The second
## line says what the rank gives whatever the party holds. At the top rank the
## button gives way to a tick and [code]Mastered[/code] and the row turns [code]soft[/code], with no
## rank written; the next time its tab is shown ([method stand_short]) the
## row is short ([constant SHORT_HEIGHT]): its picture small, its name, what it gives, a tick and
## [code]Mastered[/code] on one line, with no key or pips: a finished row reads quieter than one to
## buy, and leaves its room to those.
## A row of the Buildings tab, whose ranks cost some of every resource, has a wider button
## ([constant EACH_BUTTON_WIDE]).
## While its guardian stands it is dim ([constant CLOSED_ALPHA]), shows no price and says
## when it opens in the second line's place ([code]Opens when the Slime King falls[/code]). An
## upgrade of the bench or of the time away gives its second line in the colony's own numbers
## ([code]4 benched: resources +32%  >  +40%[/code]).
##
## [method refresh] reads everything from the simulation every frame the Camp is open, and words
## the row only when what it shows has changed; it draws itself again only when its rank, the
## mouse over it or a roll changes what it shows. Gold arriving fills
## the button's bar and changes its look, never the row's own drawing. A purchase heard fresh
## glints the pips ([method start_flash]); the player's own also rolls the rank in [code]rank /
## most[/code] to its new value ([method start_step]). No other row moves. Under the mouse the
## whole row is [code]mid[/code], with no border, so the row a number key buys answers the mouse
## too; it rests the moment the mouse leaves. Pointing at the row shows a card tooltip ([method
## card]).

## The row's size and its parts' places, in UI pixels: the picture's box, the gap either side of
## the text column, the buy button's width, the tops of the two lines and of the pips.
const WIDTH: int = 390
const HEIGHT: int = 48
const BOX: int = 38
const GAP: int = 6
const SCROLL_INSET: int = 8
const BUTTON_WIDE: int = 106
const EACH_BUTTON_WIDE: int = 147
## How strongly a row waiting for its guardian is drawn.
const CLOSED_ALPHA: float = 0.5
const FIRST_LINE: int = 6
const PIPS_TOP: int = 22
const SECOND_LINE: int = 30
## Seconds the rank on the box takes to roll to its new value after a purchase, and how far a
## number rolls, in UI pixels.
const STEP_SECONDS: float = 0.3
const ROLL: float = 6.0
## UI pixels from the box's top and left to the picture's.
const PICTURE_INSET: int = 3
## The key cap before the name: the room either side of its letter, how far it stands above the
## line (its letter sits on the name's baseline) and the gap after it.
const CAP_ROOM: int = 3
const CAP_RAISE: int = 2
const CAP_GAP: int = 5
const PRICE_HEIGHT: int = 28
## A mastered row's height, under half of [constant HEIGHT] so that two of them and the hairline
## between stand in the room of one, and where what it gives starts: clear of the longest name.
const SHORT_HEIGHT: int = 23
const SHORT_GIVES: int = 140
## The words at the right of a mastered row.
const MASTERED: String = "Mastered"

## The upgrade this row shows.
var id: StringName
## Where the picture's box stands; what a purchase's burst is drawn over.
var icon: Control
## The upgrade's picture, drawn in the box.
var picture: Texture2D
## The number key, in its cap.
var key_label: Label
var name_label: Label
## The ranks as a line under the name, and the rank in words at the column's right: "3 / 20"
## (hidden once mastered).
var pips: ShopPips
var rank_label: Label
## What the upgrade raises ("Damage and healing"), what it gives now ("+15%"), the arrow and what
## the next rank gives ("+20%").
var gives_label: Label
var now_label: Label
var arrow_label: Label
var next_label: Label
## When a row waiting for its guardian opens, in the second line's place: "Opens when the Slime
## King falls".
var opens_label: Label
## Buys the next rank, and shows its price.
var buy_button: PriceButton
## [constant MASTERED], at the right of the row at the top rank, after its tick: where the button
## stood, or on a short row's line.
var mastered_label: Label
var mastered_check: CheckMark
## What the last draw painted (the box's border, its inside), each one's colour, and how many
## times the row has been drawn; the numbers a roll last wrote in [member rank_label]'s place,
## from and to ("" at rest). Tests read them.
var drawn_rects: Array[Rect2] = []
var drawn_colours: PackedColorArray = []
var draws: int = 0
var rolled: PackedStringArray = []

var _affordable: bool = false
## True while the row stands short.
var _short: bool = false
## The number key's cap, and the containers of the name's line and of what the row gives.
var _cap: Control
var _head: HBoxContainer
var _numbers: HBoxContainer
## The buy button's width: [constant BUTTON_WIDE], or [constant EACH_BUTTON_WIDE] for an upgrade
## priced in every resource.
var _button_wide: int = BUTTON_WIDE
var _rank: int = 0
var _under_mouse: bool = false
## The rank the box rolls from, and the seconds of the roll left.
var _step_from: int = 0
var _step: float = 0.0
## What the row, and its price's parts, were last worded from.
var _shown: ShownValues = ShownValues.new()
var _priced: ShownValues = ShownValues.new()
## What the next rank takes while a swap pays for what is short ([method Upgrades.payment]), empty
## while none does, and what it was last worked out from.
var _swap_paid: Dictionary[StringName, int] = {}
var _swapped: ShownValues = ShownValues.new()
## True while the mouse lifts the buy button.
var _raised: bool = false


## A row for upgrade [param upgrade_id], the [param index]th in the shop (0-based).
func _init(upgrade_id: StringName, index: int) -> void:
	id = upgrade_id
	name = "Row%d" % (index + 1)
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_entered.connect(show_under_mouse.bind(true))
	mouse_exited.connect(show_under_mouse.bind(false))
	var def: UpgradeDef = Content.upgrade(upgrade_id)
	if def.every_resource:
		_button_wide = EACH_BUTTON_WIDE
	var width: int = WIDTH - (SCROLL_INSET if def.every_resource else 0)
	custom_minimum_size = Vector2(width, HEIGHT)
	picture = UiIcon.picture(upgrade_id)
	icon = Control.new()
	icon.name = "Icon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = box_rect().position
	icon.size = box_rect().size
	icon.draw.connect(_draw_icon)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(icon)
	var column: Rect2 = text_column(_button_wide)
	_cap = _key_cap(str(index + 1), Vector2(column.position.x, FIRST_LINE - CAP_RAISE))
	add_child(_cap)
	_head = _row_at("Head", FIRST_LINE, 4)
	var keyed: float = _cap.size.x + CAP_GAP
	_head.position.x += keyed
	_head.size.x -= keyed
	name_label = _line(_head, "Name", def.display_name, UiColours.BONE, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rank_label = _line(_head, "Rank", "", UiColours.SOFT)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rank_label.draw.connect(_draw_roll)
	pips = ShopPips.new()
	pips.position = Vector2(column.position.x, PIPS_TOP)
	pips.size = Vector2(column.size.x, ShopPips.HEIGHT)
	pips.show_ranks(0, def.max_rank)
	add_child(pips)
	_numbers = _row_at("Numbers", SECOND_LINE, 4)
	gives_label = _line(_numbers, "Gives", def.gives, UiColours.BONE)
	now_label = _line(_numbers, "Now", "", UiColours.BONE)
	arrow_label = _line(_numbers, "Arrow", ">", UiColours.FAINT)
	next_label = _line(_numbers, "Next", "", UiColours.SOFT)
	opens_label = UiText.label(opens_when(def.opened_by), UiColours.SOFT)
	opens_label.name = "Opens"
	opens_label.position = Vector2(column.position.x, SECOND_LINE)
	opens_label.size = Vector2(column.size.x, UiText.LINE_HEIGHT)
	opens_label.visible = false
	add_child(opens_label)
	buy_button = PriceButton.new()
	buy_button.name = "Buy"
	# The price is drawn in the plain weight, so it is measured in it.
	buy_button.add_theme_font_override(&"font", UiText.font())
	buy_button.custom_minimum_size = Vector2(_button_wide, PRICE_HEIGHT)
	buy_button.position = Vector2(width - _button_wide, floorf((HEIGHT - PRICE_HEIGHT) / 2.0))
	buy_button.size = buy_button.custom_minimum_size
	add_child(buy_button)
	buy_button.mouse_entered.connect(_lift.bind(true))
	buy_button.mouse_exited.connect(_lift.bind(false))
	buy_button.visibility_changed.connect(_lift.bind(false))
	mastered_label = UiText.label(MASTERED, UiColours.SOFT)
	mastered_label.name = "Mastered"
	mastered_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mastered_label.position = Vector2(width - _button_wide, _middle_line(HEIGHT))
	mastered_label.size = Vector2(_button_wide, UiText.LINE_HEIGHT)
	mastered_label.visible = false
	add_child(mastered_label)
	mastered_check = CheckMark.new()
	mastered_label.add_child(mastered_check)
	mastered_check.position = Vector2(
		_button_wide - WindowText.ink(mastered_label) - CheckMark.SIZE.x - 5,
		floorf((UiText.LINE_HEIGHT - CheckMark.SIZE.y) / 2.0)
	)


## The picture's box, in the row's pixels: at its left, in the middle of its height.
static func box_rect() -> Rect2:
	return Rect2(0, floorf((HEIGHT - BOX) / 2.0), BOX, BOX)


## The text column, in the row's pixels: between the picture's box and a buy button
## [param button_wide] wide, as tall as the row.
static func text_column(button_wide: int = BUTTON_WIDE) -> Rect2:
	var left: float = BOX + GAP
	var width: int = WIDTH - (SCROLL_INSET if button_wide == EACH_BUTTON_WIDE else 0)
	return Rect2(left, 0, width - button_wide - GAP - left, HEIGHT)


## What one rank of [param def] gives, as a sentence: "Each rank gives +5% damage and healing."
static func sentence(def: UpgradeDef) -> String:
	return "Each rank gives %s." % def.description


## What [param rank] ranks of [param def] give, in whole percent: "+15%"; for an upgrade of the
## swap, its rate: "3 for 1"; of the time away, its hours: "+6 h".
static func percent(def: UpgradeDef, rank: int) -> String:
	if def.stat == UpgradeDef.Stat.SWAP:
		return "%d for 1" % Upgrades.rate_with(rank * def.per_rank)
	if def.stat == UpgradeDef.Stat.AWAY:
		return "+%d h" % roundi(rank * def.per_rank)
	return "+%d%%" % roundi(rank * def.per_rank * 100.0)


## What [param def] raises, as its row names it with [param benched] heroes on the bench: "4
## benched: resources" ("Nobody benched" with none); [member UpgradeDef.gives] for an upgrade of
## neither the bench nor the time away.
static func _raised_by(def: UpgradeDef, benched: int) -> String:
	match def.stat:
		UpgradeDef.Stat.BENCH_XP:
			return "Benched heroes' XP"
		UpgradeDef.Stat.FORAGE:
			return "%d benched: resources" % benched if benched > 0 else "Nobody benched"
		UpgradeDef.Stat.AWAY:
			return "Away time kept"
	return def.gives


## What [param def] gives with [param more] ranks beyond those held, in the colony's own numbers:
## the bench's share of the XP ("27%"), what [param benched] heroes add to resources ("+32%"), the
## hours of time away kept ("14 h"); [method percent] for any other.
static func _value(def: UpgradeDef, upgrades: Upgrades, benched: int, more: int) -> String:
	var added: float = more * def.per_rank
	match def.stat:
		UpgradeDef.Stat.BENCH_XP:
			return "%d%%" % roundi((upgrades.bench_share() + added) * 100.0)
		UpgradeDef.Stat.FORAGE:
			return "+%d%%" % roundi((upgrades.forage_bonus(benched) + added * benched) * 100.0)
		UpgradeDef.Stat.AWAY:
			return "%d h" % roundi(upgrades.away_hours() + added)
	return percent(def, upgrades.rank(def.id) + more)


## The banner's headline for rank [param rank] of [param def]: "Sharp Blades, rank 5", or "Sharp
## Blades mastered" at the top rank.
static func milestone_headline(def: UpgradeDef, rank: int) -> String:
	if rank >= def.max_rank:
		return "%s mastered" % def.display_name
	return "%s, rank %d" % [def.display_name, rank]


## The banner's line under it: what all [param rank] ranks give, "+25% damage and healing".
static func milestone_line(def: UpgradeDef, rank: int) -> String:
	return "%s %s" % [percent(def, rank), UiFormat.lower_first(def.gives)]


## True when rank [param rank] of [param def] is a milestone: every fifth rank, and the top one.
static func is_milestone(def: UpgradeDef, rank: int) -> bool:
	return rank > 0 and (rank % 5 == 0 or rank >= def.max_rank)


## The words of a row waiting for area [param area]'s guardian: "Opens when the Slime King
## falls".
static func opens_when(area: StringName) -> String:
	var area_def: AreaDef = Content.area(area)
	var guardian: MonsterDef = Content.monster(area_def.guardian) if area_def != null else null
	var named: String = guardian.display_name if guardian != null else "guardian"
	return "Opens when the %s falls" % named


## Shows the row as under the mouse ([param on]) or at rest; drawn again only on a change.
func show_under_mouse(on: bool) -> void:
	if _under_mouse == on:
		return
	_under_mouse = on
	queue_redraw()


## True while the row shows as under the mouse.
func is_under_mouse() -> bool:
	return _under_mouse


## Brings the row up to date with [param upgrades] and what [param party] holds, and runs its
## glint and its rolling rank on by [param delta] seconds ([method run_on]).
func refresh(upgrades: Upgrades, party: Party, delta: float) -> void:
	run_on(delta)
	_affordable = upgrades.can_pay(id, party)
	var covered: bool = upgrades.has_resource_for(id, party)
	if _changed(upgrades, party):
		_show(upgrades, party)
	_work_out_swap(upgrades, party, covered)
	if _parts_changed(upgrades, party):
		_show_parts(upgrades, party)
	_show_gold(upgrades.cost(id), party.gold, covered)


## True when anything the row shows beside its price differs from when it was last asked.
func _changed(upgrades: Upgrades, party: Party) -> bool:
	var open: bool = upgrades.is_open(id)
	var foraging: bool = open and Content.upgrade(id).stat == UpgradeDef.Stat.FORAGE
	_shown.begin()
	_shown.see(open)
	_shown.see(upgrades.rank(id))
	_shown.see(_affordable)
	# Foragers' line counts the benched heroes.
	_shown.see(party.bench.size() if foraging else 0)
	return _shown.changed()


## Keeps [member _swap_paid] true. The payment is a dictionary made anew each time it is asked for,
## so it is asked for only when the purse, the price or the swap's rate has moved.
func _work_out_swap(upgrades: Upgrades, party: Party, covered: bool) -> void:
	var def: UpgradeDef = Content.upgrade(id)
	var needed: int = upgrades.resource_cost(id)
	var swaps: bool = false
	if covered:
		for resource: StringName in Content.resource_ids():
			if PricePart.asks(def, resource) and party.resource(resource) < needed:
				swaps = true
				break
	_swapped.begin()
	_swapped.see(swaps)
	if swaps:
		_swapped.see(needed)
		_swapped.see(upgrades.swap_rate())
		for resource: StringName in Content.resource_ids():
			_swapped.see(party.resource(resource))
	if not _swapped.changed():
		return
	_swap_paid.clear()
	if swaps:
		_swap_paid = upgrades.payment(id, party)


## True when the price's parts would read otherwise than when it was last asked: each amount, and
## what is held only where it is lacking, as its part tells them. A closed row shows no price.
func _parts_changed(upgrades: Upgrades, party: Party) -> bool:
	var def: UpgradeDef = Content.upgrade(id)
	var needed: int = upgrades.resource_cost(id) if upgrades.is_open(id) else 0
	var swaps: bool = not _swap_paid.is_empty()
	_priced.begin()
	for resource: StringName in Content.resource_ids():
		var held: int = party.resource(resource)
		var amount: int = needed if PricePart.asks(def, resource) else 0
		if swaps:
			amount = _swap_paid.get(resource, 0)
		var short: bool = not swaps and held < amount
		_priced.see(PricePart.rounded(amount, true))
		_priced.see(PricePart.rounded(held, false) if short else -1)
	return _priced.changed()


func _show(upgrades: Upgrades, party: Party) -> void:
	var def: UpgradeDef = Content.upgrade(id)
	var maxed: bool = upgrades.cost(id) < 0
	var open: bool = upgrades.is_open(id)
	_rank = upgrades.rank(id)
	pips.show_ranks(_rank, def.max_rank)
	WindowText.set_text(rank_label, "%d / %d" % [_rank, def.max_rank])
	rank_label.visible = not maxed
	_show_numbers(def, upgrades, party.bench.size())
	_numbers.visible = open
	opens_label.visible = not open
	modulate.a = 1.0 if open else CLOSED_ALPHA
	mastered_label.visible = maxed
	# Done reads quieter than to buy; the key cap is lit only while its key would buy.
	for said: Label in [name_label, gives_label, now_label]:
		WindowText.set_colour(said, UiColours.SOFT if maxed else UiColours.BONE)
	WindowText.set_colour(key_label, UiColours.SOFT if _affordable else UiColours.FAINT)
	buy_button.disabled = not _affordable
	buy_button.offers = _affordable
	buy_button.visible = open and not maxed
	var gold: String = UiFormat.group_thousands(upgrades.cost(id))
	if buy_button.text != gold:
		buy_button.text = gold
	_stand_button()


## True while the row stands short.
func is_short() -> bool:
	return _short


## The top of a line of words in the middle of a row [param tall] high.
static func _middle_line(tall: int) -> float:
	return floorf((tall - UiText.LINE_HEIGHT) / 2.0)


## Lays the row out short, or with [param short] false whole; true if it was not so already.
func stand_short(short: bool) -> bool:
	if short == _short:
		return false
	_short = short
	var line: float = _middle_line(SHORT_HEIGHT)
	mastered_label.position.y = line if short else _middle_line(HEIGHT)
	_cap.visible = not short
	pips.visible = not short
	custom_minimum_size.y = SHORT_HEIGHT if short else HEIGHT
	size.y = custom_minimum_size.y
	var column: Rect2 = text_column(_button_wide)
	var keyed: float = 0.0 if short else _cap.size.x + CAP_GAP
	_head.position = Vector2(column.position.x + keyed, line if short else float(FIRST_LINE))
	_head.size.x = SHORT_GIVES - GAP - _head.position.x if short else column.size.x - keyed
	_numbers.position = (
		Vector2(SHORT_GIVES, line) if short else Vector2(column.position.x, SECOND_LINE)
	)
	var box: Rect2 = box_rect()
	if short:
		var small := Vector2(UiIcon.PICTURE_SIZE)
		box = Rect2(((Vector2(BOX, SHORT_HEIGHT) - small) / 2.0).floor(), small)
	icon.position = box.position
	icon.size = box.size
	queue_redraw()
	return true


func _show_parts(upgrades: Upgrades, party: Party) -> void:
	if _swap_paid.is_empty():
		var def: UpgradeDef = Content.upgrade(id)
		buy_button.show_parts(PricePart.of_price(def, upgrades.resource_cost(id), party))
	else:
		buy_button.show_parts(PricePart.of_payment(_swap_paid))
	_stand_button()


## Shows gold short of [param price] in the amount itself and, where gold alone is short, as the
## bar of what is held too.
func _show_gold(price: int, held: int, covered: bool) -> void:
	var short: bool = price > held
	var bar: bool = short and covered
	buy_button.show_saved(PriceButton.saved_pixels(held, price, _button_wide) if bar else -1)
	buy_button.show_gold_lacking(short)


## Runs the row's glint and its rolling rank on by [param delta] seconds, without wording
## anything: all a closed shop does.
func run_on(delta: float) -> void:
	pips.advance(delta)
	if _step > 0.0:
		_step = maxf(_step - delta, 0.0)
		_roll_on()


## Glints the pips: rank [param rank] (1-based) was just bought.
func start_flash(rank: int) -> void:
	pips.flash_pip(rank - 1)


## Rolls the rank on the box from [param from_rank] to the rank held, over
## [constant STEP_SECONDS]. While it already rolls, it keeps rolling from the earlier rank (two
## ranks bought in one frame roll from two below).
func start_step(from_rank: int) -> void:
	_step_from = mini(_step_from, from_rank) if _step > 0.0 else from_rank
	_step = STEP_SECONDS
	_roll_on()


## Stops the glint and the roll at once (the world caught up).
func stop() -> void:
	pips.stop_flash()
	if _step > 0.0:
		_step = 0.0
		_roll_on()


## Draws the row and its rank again for the roll's next frame: while it rolls, the rank's own
## words give way to the rolling numbers ([method _draw_roll]).
func _roll_on() -> void:
	rank_label.visible_characters = 0 if _step > 0.0 else -1
	rank_label.queue_redraw()
	queue_redraw()


## True while the rank rolls to its new value.
func stepping() -> bool:
	return _step > 0.0


## Seconds of the row's glint left; 0 when still.
func flash() -> float:
	return pips.flash_left()


## True when the party can pay for the next rank: its gold and its resource.
func affordable() -> bool:
	return _affordable


## The rank the box shows now: the rank held, or, while it rolls, a value between the rank it
## rolls from and that one.
func rank_shown() -> float:
	if _step <= 0.0 or _step_from >= _rank:
		return float(_rank)
	return lerpf(float(_step_from), float(_rank), 1.0 - _step / STEP_SECONDS)


## The card's tooltip: its picture, its name, the kind and rank, the next rank's
## prices and where the resource comes from ([method tip_text]), and what one rank gives.
func card(simulation: Simulation) -> UiTip.Card:
	var def: UpgradeDef = Content.upgrade(id)
	var made := UiTip.Card.new()
	made.picture_id = id
	made.title = def.display_name
	var kind: String = "Building" if def.shelf == UpgradeDef.Shelf.COLONY else "Upgrade"
	made.kind = "%s, rank %d of %d" % [kind, simulation.upgrades.rank(id), def.max_rank]
	made.body = tip_text(simulation)
	made.stand = sentence(def)
	made.stand_colour = UiColours.BONE
	return made


## The next rank's prices, where its resource comes from and, if that area is closed, how it is
## opened, then what the party is short of or a swap would trade ([PriceWords]). [code]Rank 4: 91
## gold and 4 clay. Clay comes from the Claypits: beat the Slime King in Mossy Hollow to open it.
## Needs 2 more clay.[/code]
func tip_text(simulation: Simulation) -> String:
	var def: UpgradeDef = Content.upgrade(id)
	var upgrades: Upgrades = simulation.upgrades
	if upgrades.cost(id) < 0:
		return "%s is at its top rank." % def.display_name
	var told: String = _price_text(def, upgrades)
	if not upgrades.is_open(id):
		return "%s %s." % [told, opens_when(def.opened_by)]
	if not def.every_resource:
		told += " " + ResourceIcon.where_from(simulation, def.resource)
	return ("%s %s" % [told, PriceWords.told(id, upgrades, simulation.party)]).strip_edges()


## [code]Rank 4: 91 gold and 4 clay.[/code]
func _price_text(def: UpgradeDef, upgrades: Upgrades) -> String:
	var needed: int = upgrades.resource_cost(id)
	var rank: int = upgrades.rank(id) + 1
	var told: String = "Rank %d: %s gold" % [rank, UiFormat.group_thousands(upgrades.cost(id))]
	if def.every_resource:
		return "%s and %s of each resource." % [told, UiFormat.group_thousands(needed)]
	if needed > 0:
		var named: String = ResourceIcon.named(def.resource, needed)
		return "%s and %s %s." % [told, UiFormat.group_thousands(needed), named]
	var from: int = def.resource_from_rank + 1
	return "%s. From rank %d it costs %s too." % [told, from, ResourceIcon.plural(def.resource)]


## Shows what the upgrade gives now and, below the top rank, what the next rank gives: gold while
## it can be bought now. With nobody of [param benched] to gather, Foragers' row has no numbers: a
## rank gives nothing until someone is benched.
func _show_numbers(def: UpgradeDef, upgrades: Upgrades, benched: int) -> void:
	WindowText.set_text(gives_label, _raised_by(def, benched))
	var counts: bool = def.stat != UpgradeDef.Stat.FORAGE or benched > 0
	var rises: bool = counts and upgrades.rank(def.id) < def.max_rank
	now_label.visible = counts
	arrow_label.visible = rises
	next_label.visible = rises
	if counts:
		WindowText.set_text(now_label, _value(def, upgrades, benched, 0))
	if not rises:
		return
	WindowText.set_text(next_label, _value(def, upgrades, benched, 1))
	WindowText.set_colour(next_label, UiColours.GOLD if _affordable else UiColours.SOFT)


func _lift(raised: bool) -> void:
	_raised = raised
	_stand_button()


## Stands the buy button in the middle of the row's height, a pixel higher while the mouse lifts it.
func _stand_button() -> void:
	var lift: int = 1 if _raised and not buy_button.disabled else 0
	buy_button.position.y = floorf((HEIGHT - buy_button.size.y) / 2.0) - lift


func _draw_icon() -> void:
	var at := Vector2.ZERO if _short else Vector2(PICTURE_INSET, PICTURE_INSET)
	if _under_mouse:
		at.y -= 1
	icon.draw_texture_rect(picture, Rect2(at, UiIcon.PICTURE_SIZE * (1 if _short else 2)), false)


func _draw() -> void:
	draws += 1
	drawn_rects.clear()
	drawn_colours.clear()
	if _under_mouse:
		_paint(Rect2(Vector2.ZERO, size), UiColours.colour(UiColours.MID))
	icon.queue_redraw()
	if _short:
		return
	var box: Rect2 = box_rect()
	_paint(box, UiColours.colour(UiColours.EDGE))
	_paint(box.grow(-1.0), UiColours.colour(UiColours.MID))
	var corner: Color = UiColours.colour(UiColours.MID if _under_mouse else UiColours.FILL)
	for j: int in 4:
		var cut: int = 4 - j
		for y: float in [box.position.y + j, box.end.y - 1 - j]:
			draw_rect(Rect2(0, y, cut, 1), corner)
			draw_rect(Rect2(BOX - cut, y, cut, 1), corner)
			draw_rect(Rect2(cut, y, 1, 1), UiColours.colour(UiColours.EDGE))
			draw_rect(Rect2(BOX - cut - 1, y, 1, 1), UiColours.colour(UiColours.EDGE))


## While the rank rolls: the number it rolls from rising out of [member rank_label]'s place and
## fading, the new one rising into it, and [code]/ most[/code] still after them, all where the
## label's own words stand at rest.
func _draw_roll() -> void:
	rolled = []
	if _step <= 0.0:
		return
	var shown: float = rank_shown()
	var low: int = floori(shown)
	var share: float = shown - low
	var most: String = " / %d" % Content.upgrade(id).max_rank
	var whole: String = "%d%s" % [_rank, most]
	var left: float = rank_label.size.x - UiText.width(whole)
	var ends: float = left + UiText.width(str(_rank))
	var ink: Color = UiColours.colour(UiColours.SOFT)
	var font: FontFile = UiText.font()
	for part: Array in [[low, -share * ROLL, 1.0 - share], [low + 1, (1.0 - share) * ROLL, share]]:
		var number: String = str(part[0])
		var at := Vector2(ends - UiText.width(number), UiText.ASCENT + (part[1] as float))
		var faded := Color(ink, part[2] as float)
		rank_label.draw_string(font, at, number, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, faded)
		rolled.append(number)
	var after := Vector2(ends, UiText.ASCENT)
	rank_label.draw_string(font, after, most, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, ink)


## The key cap before the name, its top left at [param at]: a box painted as every key cap on
## the UI layer is ([method UiButton.paint_cap]), with [member key_label] showing [param key] on
## it. Returns the cap.
func _key_cap(key: String, at: Vector2) -> Control:
	var cap := Control.new()
	cap.name = "KeyCap"
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.position = at
	cap.size = Vector2(UiText.width(key) - UiText.SPACING + 2 * CAP_ROOM, UiText.LINE_HEIGHT + 2)
	cap.draw.connect(_paint_cap.bind(cap))
	key_label = WindowText.label("Key", key, UiColours.FAINT)
	key_label.position = Vector2(CAP_ROOM, CAP_RAISE)
	cap.add_child(key_label)
	return cap


func _paint_cap(cap: Control) -> void:
	var edge: Color = UiColours.colour(UiColours.EDGE)
	var colours: PackedColorArray = [edge, UiColours.colour(UiColours.FILL), edge]
	UiButton.paint_cap(cap, Rect2(Vector2.ZERO, cap.size), 0, "", colours)


func _paint(rect: Rect2, colour: Color) -> void:
	draw_rect(rect, colour)
	drawn_rects.append(rect)
	drawn_colours.append(colour)


## A row of labels across the text column at [param top], its children [param separation] apart.
func _row_at(row_name: String, top: int, separation: int) -> HBoxContainer:
	var column: Rect2 = text_column(_button_wide)
	var made := HBoxContainer.new()
	made.name = row_name
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_constant_override(&"separation", separation)
	made.position = Vector2(column.position.x, top)
	made.size = Vector2(column.size.x, UiText.LINE_HEIGHT)
	add_child(made)
	return made


func _line(
	column: Control, label_name: String, text: String, colour: StringName, bold: bool = false
) -> Label:
	var made: Label = UiText.label(text, colour, bold)
	made.name = label_name
	column.add_child(made)
	return made

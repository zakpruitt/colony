class_name ShopRow
extends Control
## One upgrade's row in the Camp window, [constant HEIGHT] UI pixels tall and [constant WIDTH]
## wide, with no box round it (the window puts an [code]edge[/code] hairline between rows). At
## its left the upgrade's picture in a [constant BOX]-pixel box ([code]mid[/code] in an
## [code]edge[/code] border), the rank a small [code]soft[/code] number at the box's lower right.
## Beside it the text column: the number key ([code]faint[/code]), the name in bold
## [code]bone[/code] and [code]rank / most[/code] at the column's right in [code]soft[/code];
## under them the ranks as a segmented bar ([ShopPips]); under that what the upgrade gives now in
## plain [code]bone[/code], [code]>[/code] in [code]faint[/code] and what the next rank gives,
## [code]gold[/code] when it can be bought now ([code]Damage and healing +15%  >  +20%[/code]).
## At the right a buy button [constant BUTTON_WIDE] wide with the price, which offers while the
## party can pay and is off (dashed, [code]faint[/code]) while it cannot; then the second line
## says what is missing instead, in [code]soft[/code] ([code]Needs 12 more clay, from The
## Claypits[/code]). At the top rank the button gives way to [code]Mastered[/code] in
## [code]soft[/code].
## A row of the Colony's shelf, whose ranks cost some of every resource, has a wider button
## ([constant EACH_BUTTON_WIDE]) whose price reads [code]4,000 gold + 2 of each[/code]. While its
## guardian stands it is dim ([constant CLOSED_ALPHA]), shows no price and says when it opens in
## the second line's place ([code]Opens when the Slime King falls[/code]). An upgrade of the bench
## or of the time away says what it does now in the colony's own numbers in place of the second
## line's numbers ([method colony_line]): [code]4 benched heroes: +32% resources[/code].
##
## [method refresh] reads everything from the simulation every frame the Camp is open, and words
## the row only when what it shows has changed; it draws itself again only when its rank, the
## mouse over it or a roll changes what its box shows. Gold arriving rewords a Needs line and
## changes a button's look, never the row's own drawing. A purchase heard fresh glints the pips
## ([method start_flash]); the player's own also rolls the rank on the box to its new value
## ([method start_step]). No other row moves.
## Under the mouse the whole row is [code]mid[/code], with no border, so the row a number key
## buys answers the mouse too; it rests the moment the mouse leaves. Pointing at the row shows a
## card tooltip ([method card]).

## The row's size and its parts' places, in UI pixels: the picture's box, the gap either side of
## the text column, the buy button's width, the tops of the two lines and of the pips.
const WIDTH: int = 390
const HEIGHT: int = 48
const BOX: int = 38
const GAP: int = 6
const SCROLL_INSET: int = 8
const BUTTON_WIDE: int = 96
const EACH_BUTTON_WIDE: int = 136
## How strongly a row waiting for its guardian is drawn.
const CLOSED_ALPHA: float = 0.5
const FIRST_LINE: int = 6
const PIPS_TOP: int = 22
const SECOND_LINE: int = 30
## Seconds the rank on the box takes to roll to its new value after a purchase, and how far a
## number rolls, in UI pixels.
const STEP_SECONDS: float = 0.3
const ROLL: float = 6.0
## UI pixels from the box's right and bottom edges to the rank's ink, and from its top and left
## to the picture's, so the rank covers as little of the picture as it can.
const RANK_INSET: int = 2
const PICTURE_INSET: int = 3
const PRICE_HEIGHT: int = 28
## The words in the button's place at the top rank, and where a Needs line names the place its
## resource comes from (dropped first when the line will not fit), and what ends a cut line.
const MASTERED: String = "Mastered"
## A count of resources in words, by the count: "two resources".
const COUNTED: Array[String] = ["no", "one", "two", "three", "four", "five", "six"]
const PLACE_PART: String = ", from "
const CUT: String = "..."

## The width of each rank's number as written on a box, kept: a roll writes two a frame.
static var _rank_wide: Dictionary[int, float] = {}
## The last words measured to fit, and the room they fit: [method fit_needs] does not measure
## them again.
static var _fitted: String = ""
static var _fitted_room: float = 0.0

## The upgrade this row shows.
var id: StringName
## Where the picture's box stands; what a purchase's burst is drawn over.
var icon: Control
## The upgrade's picture, drawn in the box.
var picture: Texture2D
var key_label: Label
var name_label: Label
## The ranks as a line under the name, and the rank in words at the column's right: "3 / 20".
var pips: ShopPips
var rank_label: Label
## What the upgrade raises ("Damage and healing"), what it gives now ("+15%"), the arrow and what
## the next rank gives ("+20%").
var gives_label: Label
var now_label: Label
var arrow_label: Label
var next_label: Label
## What is missing while the party cannot pay, in the second line's place: "Needs 12 more clay,
## from The Claypits"; what a swap pays while one covers the resource: "Short 7 old bones: pays 28
## embers"; "" else.
var needs_label: Label
## Buys the next rank: its text is the price, its icon the resource's from the rank that costs it.
var buy_button: UiButton
## [constant MASTERED], in the button's place at the top rank.
var mastered_label: Label
## What the last draw painted (the box's border, its inside), each one's colour, the rank it
## wrote on the box, in what colour and where its baseline began; and how many times the row has
## been drawn. Tests read them.
var drawn_rects: Array[Rect2] = []
var drawn_colours: PackedColorArray = []
var rank_drawn: String = ""
var rank_colour: Color
var rank_at: Vector2
var draws: int = 0

var _affordable: bool = false
## The buy button's width: [constant BUTTON_WIDE], or [constant EACH_BUTTON_WIDE] for an upgrade
## priced in every resource.
var _button_wide: int = BUTTON_WIDE
var _rank: int = 0
var _under_mouse: bool = false
## The rank the box rolls from, and the seconds of the roll left.
var _step_from: int = 0
var _step: float = 0.0
## What the row was last worded from.
var _shown: ShownValues = ShownValues.new()
## The gold and resource price the buy button's words were made for; (-1, -1) before any.
var _priced: Vector2i = Vector2i(-1, -1)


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
	var head: HBoxContainer = _row_at("Head", FIRST_LINE, 4)
	key_label = _line(head, "Key", str(index + 1), UiColours.FAINT)
	name_label = _line(head, "Name", def.display_name, UiColours.BONE, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rank_label = _line(head, "Rank", "", UiColours.SOFT)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pips = ShopPips.new()
	pips.position = Vector2(column.position.x, PIPS_TOP)
	pips.size = Vector2(column.size.x, ShopPips.HEIGHT)
	pips.show_ranks(0, def.max_rank)
	add_child(pips)
	var numbers: HBoxContainer = _row_at("Numbers", SECOND_LINE, 4)
	gives_label = _line(numbers, "Gives", def.gives, UiColours.BONE)
	now_label = _line(numbers, "Now", "", UiColours.BONE)
	arrow_label = _line(numbers, "Arrow", ">", UiColours.FAINT)
	next_label = _line(numbers, "Next", "", UiColours.SOFT)
	needs_label = UiText.label("", UiColours.SOFT)
	needs_label.name = "Needs"
	needs_label.position = Vector2(column.position.x, SECOND_LINE)
	needs_label.size = Vector2(column.size.x, UiText.LINE_HEIGHT)
	needs_label.visible = false
	add_child(needs_label)
	buy_button = UiButton.new("")
	buy_button.name = "Buy"
	buy_button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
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
	mastered_label.position = Vector2(
		width - _button_wide, floorf((HEIGHT - UiText.LINE_HEIGHT) / 2.0)
	)
	mastered_label.size = Vector2(_button_wide, UiText.LINE_HEIGHT)
	mastered_label.visible = false
	add_child(mastered_label)
	mastered_label.draw.connect(_check_mark)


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
## swap, its rate: "3 for 1"; of the time away, its hours: "+6 hours".
static func percent(def: UpgradeDef, rank: int) -> String:
	if def.stat == UpgradeDef.Stat.SWAP:
		return "%d for 1" % Upgrades.rate_with(rank * def.per_rank)
	if def.stat == UpgradeDef.Stat.AWAY:
		return "+%d hours" % roundi(rank * def.per_rank)
	return "+%d%%" % roundi(rank * def.per_rank * 100.0)


## What an upgrade of the bench or of the time away does now, in the colony's own numbers from
## [param upgrades] and [param party]'s bench: "Benched heroes earn 30% of XP", "4 benched heroes:
## +32% resources" ("Nobody benched" with none), "Away time kept: 14 hours"; "" for any other.
static func colony_line(def: UpgradeDef, upgrades: Upgrades, party: Party) -> String:
	match def.stat:
		UpgradeDef.Stat.BENCH_XP:
			return "Benched heroes earn %d%% of XP" % roundi(upgrades.bench_share() * 100.0)
		UpgradeDef.Stat.FORAGE:
			var benched: int = party.bench.size()
			if benched == 0:
				return "Nobody benched"
			var who: String = "1 benched hero" if benched == 1 else "%d benched heroes" % benched
			return "%s: +%d%% resources" % [who, roundi(upgrades.forage_bonus(benched) * 100.0)]
		UpgradeDef.Stat.AWAY:
			return "Away time kept: %d hours" % roundi(upgrades.away_hours())
	return ""


## The banner's headline for rank [param rank] of [param def]: "Sharp Blades, rank 5", or "Sharp
## Blades mastered" at the top rank.
static func milestone_headline(def: UpgradeDef, rank: int) -> String:
	if rank >= def.max_rank:
		return "%s mastered" % def.display_name
	return "%s, rank %d" % [def.display_name, rank]


## The banner's line under it: what all [param rank] ranks give, "+25% damage and healing".
static func milestone_line(def: UpgradeDef, rank: int) -> String:
	return "%s %s" % [percent(def, rank), def.gives.to_lower()]


## True when rank [param rank] of [param def] is a milestone: every fifth rank, and the top one.
static func is_milestone(def: UpgradeDef, rank: int) -> bool:
	return rank > 0 and (rank % 5 == 0 or rank >= def.max_rank)


## A price as the buy button shows it, as plainly as its room allows: "91 gold", or "91 gold +
## 4" when it costs the resource too (its icon follows); "2,591 + 113" when "gold" would not
## fit, and "34.9k + 1.5k" when the whole numbers would not.
static func price_text(gold: int, resource: int) -> String:
	var whole: String = UiFormat.group_thousands(gold)
	if resource <= 0:
		return "%s gold" % whole
	var room: float = BUTTON_WIDE - 2 * (UiTheme.BUTTON_PAD_X + 1) - ResourceIcon.SIZE.x - 4
	var more: String = UiFormat.group_thousands(resource)
	for made: String in ["%s gold + %s" % [whole, more], "%s + %s" % [whole, more]]:
		if UiText.width(made) - UiText.SPACING <= room:
			return made
	return "%s + %s" % [_thousands(gold), _thousands(resource)]


## The price of a rank costing [param gold] gold and [param each] of every resource, as its
## button shows it, as plainly as its room allows: "4,000 gold + 2 of each", "60,000 + 20 of
## each", "5.3M + 213 of each", "999M + 99.9k of each".
static func price_of_each_text(gold: int, each: int) -> String:
	var whole: String = UiFormat.group_thousands(gold)
	var room: float = EACH_BUTTON_WIDE - 2 * (UiTheme.BUTTON_PAD_X + 1)
	var more: String = UiFormat.group_thousands(each)
	var short_gold: String = _thousands(gold)
	for made: String in [
		"%s gold + %s of each" % [whole, more],
		"%s + %s of each" % [whole, more],
		"%s + %s of each" % [short_gold, more],
	]:
		if UiText.width(made) - UiText.SPACING <= room:
			return made
	return "%s + %s of each" % [short_gold, _thousands(each)]


## The words of a row waiting for area [param area]'s guardian: "Opens when the Slime King
## falls".
static func opens_when(area: StringName) -> String:
	var area_def: AreaDef = Content.area(area)
	var guardian: MonsterDef = Content.monster(area_def.guardian) if area_def != null else null
	var named: String = guardian.display_name if guardian != null else "guardian"
	return "Opens when the %s falls" % named


## What a party short of [param gold] gold is missing for a rank costing [param each] of every
## resource (0 when a swap covers them), in words that fit the row: the one resource it is short
## of ("Needs 2 more clay"), or how many are short and of how much at most ("Needs 40 more of
## three resources", or "Needs up to 40 of three resources" when they differ), else the gold;
## "" when it is short of nothing. A count too long for the row is shortened, rounded up
## ("Needs up to 12.4k of two resources"). The card names each whole ([method each_short]).
static func needs_of_each(party: Party, gold: int, each: int) -> String:
	var whole: String = _needs_of_each(party, gold, each, false)
	if _fits(whole, text_column(EACH_BUTTON_WIDE).size.x):
		return whole
	return _needs_of_each(party, gold, each, true)


static func _needs_of_each(party: Party, gold: int, each: int, shortened: bool) -> String:
	var most: int = 0
	var least: int = each
	var count: int = 0
	var named: StringName = &""
	for held_id: StringName in Content.resource_ids():
		var short: int = each - party.resource(held_id)
		if short > 0:
			count += 1
			most = maxi(most, short)
			least = mini(least, short)
			named = held_id
	if count == 1:
		var noun: String = ResourceIcon.named(named, most)
		return "Needs %s more %s" % [_missing(most, shortened), noun]
	if count > 1:
		var many: String = "%d resources" % count if shortened else _counted(count, "resources")
		var words: String = "Needs %s more of %s" if least == most else "Needs up to %s of %s"
		return words % [_missing(most, shortened), many]
	if gold > 0:
		return "Needs %s more gold" % _missing(gold, shortened)
	return ""


## True when [param text] fits [param room] UI pixels; the words that fit are kept for
## [method fit_needs].
static func _fits(text: String, room: float) -> bool:
	if UiText.width(text) > room:
		return false
	_fitted = text
	_fitted_room = room
	return true


## [param count] of something missing, whole, or with [param shortened] from 1,000 in thousands
## or millions, rounded up: bringing what it says is always enough.
static func _missing(count: int, shortened: bool) -> String:
	return UiFormat.short_count(count, true, 1000) if shortened else UiFormat.group_thousands(count)


## Each resource [param party] is short of for a rank costing [param each] of every resource,
## named: "2 more clay and 1 more old bone"; "" for none.
static func each_short(party: Party, each: int) -> String:
	var parts: PackedStringArray = []
	for held_id: StringName in Content.resource_ids():
		var short: int = each - party.resource(held_id)
		if short > 0:
			parts.append(
				"%s more %s" % [UiFormat.group_thousands(short), ResourceIcon.named(held_id, short)]
			)
	return _listed(parts)


## What a rank costing [param each] of every resource takes beyond that from the resources
## [param party] has to spare, for those it is short of, from [param paid]
## ([method Upgrades.payment]), in words that fit the row: "Short 2 clay: pays 5 embers",
## "Short of two: others pay 8" (the card names each, [method each_paid]). Counts too long for the
## row are shortened, what is short rounded up: "Short 12.4k embers: pays 37.0k clay"; still too
## long, it leaves out who pays: "Short 12.4k old bones: pays 37.0k".
static func swap_of_each(party: Party, each: int, paid: Dictionary[StringName, int]) -> String:
	var room: float = text_column(EACH_BUTTON_WIDE).size.x
	var said: String = ""
	for shortened: int in 3:
		said = _swap_of_each(party, each, paid, shortened)
		if _fits(said, room):
			break
	return said


## The words of [method swap_of_each]: with [param shortening] 0 whole, 1 its counts shortened, 2
## shortened and the payer left unnamed.
static func _swap_of_each(
	party: Party, each: int, paid: Dictionary[StringName, int], shortening: int
) -> String:
	var shortened: bool = shortening > 0
	var shorts: int = 0
	var short_named: String = ""
	var pays: int = 0
	var over_all: int = 0
	var pays_named: String = ""
	for held_id: StringName in Content.resource_ids():
		var short: int = each - party.resource(held_id)
		if short > 0:
			shorts += 1
			short_named = "%s %s" % [_missing(short, shortened), ResourceIcon.named(held_id, short)]
		var over: int = paid.get(held_id, 0) - each
		if over > 0:
			pays += 1
			over_all += over
			pays_named = _paying(over, shortened)
			if shortening < 2:
				pays_named += " " + ResourceIcon.named(held_id, over)
	var short_of: String = short_named if shorts == 1 else "of %s" % _counted(shorts, "")
	var paying: String = "pays %s" % pays_named
	if pays != 1:
		var phrase: String = "pays %s" if shortening == 2 else "others pay %s"
		paying = phrase % _paying(over_all, shortened)
	return "Short %s: %s" % [short_of.strip_edges(), paying]


## [param count] a swap pays, whole, or with [param shortened] from 1,000 in thousands or
## millions.
static func _paying(count: int, shortened: bool) -> String:
	return _thousands(count) if shortened else UiFormat.group_thousands(count)


## What each resource [param paid] ([method Upgrades.payment]) gives beyond [param each] for
## those short: "5 embers and 3 old bones"; "" for none.
static func each_paid(each: int, paid: Dictionary[StringName, int]) -> String:
	var parts: PackedStringArray = []
	for held_id: StringName in Content.resource_ids():
		var over: int = paid.get(held_id, 0) - each
		if over > 0:
			parts.append(
				"%s %s" % [UiFormat.group_thousands(over), ResourceIcon.named(held_id, over)]
			)
	return _listed(parts)


## [param count] in words before [param things]: "three resources".
static func _counted(count: int, things: String) -> String:
	var word: String = COUNTED[count] if count < COUNTED.size() else str(count)
	return ("%s %s" % [word, things]).strip_edges()


## [param parts] as a list in words: "a", "a and b", "a, b and c".
static func _listed(parts: PackedStringArray) -> String:
	if parts.size() <= 1:
		return "".join(parts)
	return "%s and %s" % [", ".join(parts.slice(0, parts.size() - 1)), parts[parts.size() - 1]]


## [param value] with its thousands shortened to three figures, rounded down: "950", "1.5k",
## "34.9k".
static func _thousands(value: int) -> String:
	return UiFormat.short_count(value, false, 1000)


## What a party short of [param gold] gold and [param resource] of [param def]'s resource is
## missing, in words: the resource and the place it comes from while it is short of it ("Needs
## 12 more clay, from The Claypits"), else the gold ("Needs 40 more gold"); "" when it is short of
## nothing.
static func needs_for(def: UpgradeDef, gold: int, resource: int) -> String:
	if resource > 0:
		var noun: String = ResourceIcon.named(def.resource, resource)
		var where: String = PlaceText.area_name(Content.area_of_resource(def.resource))
		return "Needs %s more %s, from %s" % [UiFormat.group_thousands(resource), noun, where]
	if gold > 0:
		return "Needs %s more gold" % UiFormat.group_thousands(gold)
	return ""


## What a rank of [param def] short [param short] of its resource takes in its place, in words,
## from [param paid] ([method Upgrades.payment]): "Short 7 old bones: pays 28 embers", "Short 7
## old bones: pays 20 embers and 8 clay".
static func swap_for(def: UpgradeDef, short: int, paid: Dictionary[StringName, int]) -> String:
	var parts: PackedStringArray = []
	for taken: StringName in paid:
		if taken != def.resource:
			var count: String = UiFormat.group_thousands(paid[taken])
			parts.append("%s %s" % [count, ResourceIcon.named(taken, paid[taken])])
	var pays: String = parts[parts.size() - 1] if not parts.is_empty() else ""
	if parts.size() > 1:
		pays = "%s and %s" % [", ".join(parts.slice(0, parts.size() - 1)), pays]
	var named: String = ResourceIcon.named(def.resource, short)
	return "Short %s %s: pays %s" % [UiFormat.group_thousands(short), named, pays]


## [param text] cut to fit [param room] UI pixels: whole if it fits, else without the place its
## resource comes from, else cut short with [constant CUT].
static func fit_needs(text: String, room: float) -> String:
	if (text == _fitted and room == _fitted_room) or _fits(text, room):
		return text
	var place: int = text.find(PLACE_PART)
	var kept: String = text.left(place) if place >= 0 else text
	if UiText.width(kept) <= room:
		return kept
	while not kept.is_empty() and UiText.width(kept.strip_edges() + CUT) > room:
		kept = kept.left(-1)
	return kept.strip_edges() + CUT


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
	var def: UpgradeDef = Content.upgrade(id)
	var rank: int = upgrades.rank(id)
	var price: int = upgrades.cost(id)
	var needed: int = upgrades.resource_cost(id)
	var maxed: bool = price < 0
	var open: bool = upgrades.is_open(id)
	_affordable = upgrades.can_pay(id, party)
	var short_gold: int = 0 if maxed or not open else maxi(price - party.gold, 0)
	var short_resource: int = 0 if maxed or not open else _short_of(def, needed, party)
	_shown.begin()
	_shown.see(open)
	_shown.see(rank)
	_shown.see(price)
	_shown.see(needed)
	_shown.see(_affordable)
	# The gold it is short of is seen only while the line says it, so gold arriving words
	# nothing on a row that waits for its resource; a closed row sees neither.
	_shown.see(short_gold if _says_gold(def, short_resource, upgrades, party) else 0)
	_shown.see(short_resource)
	# Foragers' line counts the benched heroes.
	_shown.see(party.bench.size() if def.stat == UpgradeDef.Stat.FORAGE else 0)
	# A swap's words are made from every resource held, so each is seen while one pays, and so
	# are a Needs line's that names each resource short.
	var swapping: bool = _affordable and short_resource > 0
	var reads_each: bool = swapping or (def.every_resource and short_resource > 0)
	for other: StringName in Content.resource_ids():
		_shown.see(party.resource(other) if reads_each else 0)
	if not _shown.changed():
		return
	if _rank != rank:
		_rank = rank
		queue_redraw()
	pips.show_ranks(rank, def.max_rank)
	WindowText.set_text(rank_label, "%d / %d" % [rank, def.max_rank])
	_show_numbers(def, rank, upgrades, party)
	modulate.a = 1.0 if open else CLOSED_ALPHA
	buy_button.visible = open and not maxed
	mastered_label.visible = maxed
	if open and not maxed and _priced != Vector2i(price, needed):
		_priced = Vector2i(price, needed)
		var text: String = (
			price_of_each_text(price, needed) if def.every_resource else price_text(price, needed)
		)
		if buy_button.text != text:
			buy_button.text = text
		var shows_icon: bool = needed > 0 and not def.every_resource
		buy_button.icon = ResourceIcon.texture(def.resource) if shows_icon else null
	buy_button.disabled = maxed or not _affordable
	buy_button.offers = _affordable and not maxed
	var needs: String = fit_needs(
		_said(def, open, short_gold, short_resource, upgrades, party),
		text_column(_button_wide).size.x
	)
	if needs_label.text != needs:
		needs_label.text = needs
	needs_label.visible = not needs.is_empty()
	(now_label.get_parent() as Control).visible = needs.is_empty()


## True when the Needs line says the gold a rank of [param def] is short of: nothing else is
## short, or, for one priced in every resource, a swap covers what is.
func _says_gold(def: UpgradeDef, short_resource: int, upgrades: Upgrades, party: Party) -> bool:
	if short_resource == 0:
		return true
	return def.every_resource and upgrades.has_resource_for(id, party)


## What a rank of [param def] is short of, of its resource or, for one priced in every resource,
## of all of them together.
static func _short_of(def: UpgradeDef, needed: int, party: Party) -> int:
	if not def.every_resource:
		return maxi(needed - party.resource(def.resource), 0)
	var short: int = 0
	for other: StringName in Content.resource_ids():
		short += maxi(needed - party.resource(other), 0)
	return short


## The second line's words in the Needs place: when the row opens, what a swap pays, or what is
## missing; "" for none.
func _said(
	def: UpgradeDef,
	open: bool,
	short_gold: int,
	short_resource: int,
	upgrades: Upgrades,
	party: Party
) -> String:
	if not open:
		return opens_when(def.opened_by)
	var needed: int = upgrades.resource_cost(id)
	if _affordable and short_resource > 0:
		var paid: Dictionary[StringName, int] = upgrades.payment(id, party)
		if def.every_resource:
			return swap_of_each(party, needed, paid)
		return swap_for(def, short_resource, paid)
	if def.every_resource:
		# Resources a swap would cover are not missing: then only the gold is.
		var covered: bool = upgrades.has_resource_for(id, party)
		return needs_of_each(party, short_gold, 0 if covered else needed)
	return needs_for(def, short_gold, short_resource)


## Runs the row's glint and its rolling rank on by [param delta] seconds, without wording
## anything: all a closed shop does.
func run_on(delta: float) -> void:
	pips.advance(delta)
	if _step > 0.0:
		_step = maxf(_step - delta, 0.0)
		queue_redraw()


## Glints the pips: rank [param rank] (1-based) was just bought.
func start_flash(rank: int) -> void:
	pips.flash_pip(rank - 1)


## Rolls the rank on the box from [param from_rank] to the rank held, over
## [constant STEP_SECONDS]. While it already rolls, it keeps rolling from the earlier rank (two
## ranks bought in one frame roll from two below).
func start_step(from_rank: int) -> void:
	_step_from = mini(_step_from, from_rank) if _step > 0.0 else from_rank
	_step = STEP_SECONDS
	queue_redraw()


## Stops the glint and the roll at once (the world caught up).
func stop() -> void:
	pips.stop_flash()
	if _step > 0.0:
		_step = 0.0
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
	var shelf: String = "Colony" if def.shelf == UpgradeDef.Shelf.COLONY else "Camp"
	made.kind = ("%s upgrade, rank %d of %d" % [shelf, simulation.upgrades.rank(id), def.max_rank])
	made.body = tip_text(simulation)
	made.stand = sentence(def)
	made.stand_colour = UiColours.BONE
	return made


## The next rank's prices, then where its resource comes from and, if that area is closed, how
## it is opened. [code]Rank 4: 91 gold and 4 clay. Clay comes from the Claypits:
## beat the Slime King in Mossy Hollow to open it.[/code] A rank costing every resource names each
## resource the party is short of.
func tip_text(simulation: Simulation) -> String:
	var def: UpgradeDef = Content.upgrade(id)
	var rank: int = simulation.upgrades.rank(id)
	var price: int = simulation.upgrades.cost(id)
	if price < 0:
		return "%s is at its top rank." % def.display_name
	var needed: int = simulation.upgrades.resource_cost(id)
	if def.every_resource:
		var each: String = (
			"Rank %d: %s gold and %s of each resource."
			% [rank + 1, UiFormat.group_thousands(price), UiFormat.group_thousands(needed)]
		)
		if not simulation.upgrades.is_open(id):
			return "%s %s." % [each, opens_when(def.opened_by)]
		return each + _each_short_tip(simulation, needed)
	var where: String = ResourceIcon.where_from(simulation, def.resource)
	if needed <= 0:
		var from: int = def.resource_from_rank + 1
		return (
			"Rank %d: %s gold. From rank %d it costs %s too. %s"
			% [
				rank + 1,
				UiFormat.group_thousands(price),
				from,
				ResourceIcon.plural(def.resource),
				where
			]
		)
	return (
		"Rank %d: %s gold and %s %s. %s"
		% [
			rank + 1,
			UiFormat.group_thousands(price),
			UiFormat.group_thousands(needed),
			ResourceIcon.named(def.resource, needed),
			where
		]
	)


## For a rank costing [param needed] of every resource, each resource the party is short of, as
## the card says it: " Needs 2 more clay and 1 more old bone.", or with what a swap pays for them
## " Short 2 clay: a swap pays 6 embers."; "" when it is short of none.
func _each_short_tip(simulation: Simulation, needed: int) -> String:
	var party: Party = simulation.party
	var short: String = each_short(party, needed)
	if short.is_empty():
		return ""
	if not simulation.upgrades.can_pay(id, party):
		return " Needs %s." % short
	var paid: String = each_paid(needed, simulation.upgrades.payment(id, party))
	return " Short %s: a swap pays %s." % [short.replace(" more", ""), paid]


## Shows what the upgrade gives now and, below the top rank, what the next rank gives: gold while
## it can be bought now. An upgrade of the bench or the time away says its [method colony_line]
## alone.
func _show_numbers(def: UpgradeDef, rank: int, upgrades: Upgrades, party: Party) -> void:
	var said: String = colony_line(def, upgrades, party)
	now_label.visible = said.is_empty()
	if not said.is_empty():
		WindowText.set_text(gives_label, said)
		arrow_label.visible = false
		next_label.visible = false
		return
	WindowText.set_text(now_label, percent(def, rank))
	var top: bool = rank >= def.max_rank
	arrow_label.visible = not top
	next_label.visible = not top
	if top:
		return
	WindowText.set_text(next_label, percent(def, rank + 1))
	WindowText.set_colour(next_label, UiColours.GOLD if _affordable else UiColours.SOFT)


func _lift(raised: bool) -> void:
	var lift: int = 1 if raised and not buy_button.disabled else 0
	buy_button.position.y = floorf((HEIGHT - PRICE_HEIGHT) / 2.0) - lift


func _check_mark() -> void:
	var x: float = mastered_label.size.x - WindowText.ink(mastered_label) - 16
	var ink: Color = UiColours.colour(UiColours.SOFT)
	for j: int in 4:
		mastered_label.draw_rect(Rect2(x + j, 5 + j, 2, 2), ink)
	for j: int in 7:
		mastered_label.draw_rect(Rect2(x + 3 + j, 8 - j, 2, 2), ink)


func _draw_icon() -> void:
	var at := Vector2(PICTURE_INSET, PICTURE_INSET)
	if _under_mouse:
		at.y -= 1
	icon.draw_texture_rect(picture, Rect2(at, UiIcon.PICTURE_SIZE * 2), false)
	icon.draw_set_transform(-box_rect().position)
	_draw_rank()


func _draw() -> void:
	draws += 1
	drawn_rects.clear()
	drawn_colours.clear()
	if _under_mouse:
		_paint(Rect2(Vector2.ZERO, size), UiColours.colour(UiColours.MID))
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
	icon.queue_redraw()


func _draw_rank() -> void:
	var box: Rect2 = box_rect()
	rank_colour = UiColours.colour(UiColours.SOFT)
	var shown: float = rank_shown()
	var low: int = floori(shown)
	var share: float = shown - low
	rank_drawn = str(roundi(shown))
	rank_at = _rank_place(low, 0.0)
	var badge: float = rank_at.x - 2
	icon.draw_rect(Rect2(badge, box.end.y - 14, BOX - badge, 14), UiColours.colour(UiColours.FILL))
	if share <= 0.0:
		_rank_text(low, 0.0, 1.0)
		return
	_rank_text(low, -share * ROLL, 1.0 - share)
	_rank_text(low + 1, (1.0 - share) * ROLL, share)


## Where rank [param rank]'s number starts on the box at its rest, raised by [param lift] pixels
## (a roll moves it): its baseline [constant RANK_INSET] above the box's bottom, its ink as far
## from its right. Each number's width is measured once and kept.
func _rank_place(rank: int, lift: float) -> Vector2:
	var box: Rect2 = box_rect()
	if not _rank_wide.has(rank):
		_rank_wide[rank] = UiText.width(str(rank)) - UiText.SPACING
	var x: float = box.end.x - RANK_INSET - _rank_wide[rank]
	return Vector2(x, box.end.y - RANK_INSET - UiText.DESCENT + 1.0 + lift)


## Writes rank [param rank] on the box, moved down [param drop] pixels, at [param alpha], on a
## one-pixel [code]fill[/code] shadow so it reads over the picture.
func _rank_text(rank: int, drop: float, alpha: float) -> void:
	var text: String = str(rank)
	var at: Vector2 = _rank_place(rank, drop)
	var font: FontFile = UiText.font()
	var shadow: Color = UiColours.colour(UiColours.FILL)
	shadow.a = alpha
	var colour: Color = rank_colour
	colour.a = alpha
	icon.draw_string(
		font, at + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, shadow
	)
	icon.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiText.SIZE, colour)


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

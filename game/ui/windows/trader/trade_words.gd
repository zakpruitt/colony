class_name TradeWords
extends RefCounted
## How the screen tells the trader's trades ([TradeDef]): a thing's name after a count, what is
## held of it, its icon, how long he stays, and the lines the journal and the away report write
## of him.

const CAME: String = "A trader has come to the Camp."
const LEFT: String = "The trader has taken to the road again."
const IS_HERE: String = "The trader is at the Camp."


## [param count] of [param thing]: [code]800 embers[/code], [code]1 tonic[/code],
## [code]1,240 gold[/code].
static func amount(thing: StringName, count: int) -> String:
	return "%s %s" % [UiFormat.group_thousands(count), named(thing, count)]


## [method amount] with the count short, as the purse writes one: [code]3,637M gold[/code]; rounded
## up with [param up], else down.
static func amount_short(thing: StringName, count: int, up: bool) -> String:
	return "%s %s" % [UiFormat.short_count(count, up), named(thing, count)]


## [param thing]'s name in a sentence after a count of [param count].
static func named(thing: StringName, count: int) -> String:
	if thing == TradeDef.GOLD:
		return "gold"
	if Content.resource_def(thing) != null:
		return ResourceIcon.named(thing, count)
	var made: MaterialDef = Content.material(thing)
	if made == null:
		return String(thing)
	return made.display_name.to_lower() if count == 1 else made.plural


## What the colony holds, [param has], of the [param asked] an offer wants: [code]29 / 90[/code];
## [code]You have 29[/code] once it is [param taken].
static func held(has: int, asked: int, taken: bool) -> String:
	if taken:
		return "You have %s" % UiFormat.group_thousands(has)
	return "%s / %s" % [UiFormat.group_thousands(has), UiFormat.group_thousands(asked)]


## [method held] of an offer not taken with both counts short: what is held rounded down, and what
## is asked rounded up while it is not all held, so one a little short never reads as enough, nor
## enough as short.
static func held_short(has: int, asked: int) -> String:
	return "%s / %s" % [UiFormat.short_count(has), UiFormat.short_count(asked, has < asked)]


## The colour of a bar of [param thing]: the light of the area it is found in, as a request's bar
## has its area's; [code]bone[/code] for gold and a material.
static func light_of(thing: StringName) -> StringName:
	for area: StringName in Content.area_ids():
		if Content.area(area).resource == thing:
			return StringName("%s_light" % area)
	return UiColours.BONE


static func icon(thing: StringName) -> Texture2D:
	if thing == TradeDef.GOLD:
		return HeroLooksMarks.coin_picture()
	if Content.resource_def(thing) != null:
		return ResourceIcon.texture(thing)
	return BoardNote.material_icon(thing)


## How long he stays, or is gone: [code]Leaves in 2 h 10 min[/code], [code]Back in 40 min[/code].
static func time_line(trader: Trader) -> String:
	var left: String = UiFormat.duration(GamePace.real_of_ticks(trader.ticks_left()), true)
	return ("Leaves in %s" if trader.is_here() else "Back in %s") % left


## The share of his stay left, or of his way back made, from 0 to 1.
static func time_share(trader: Trader) -> float:
	var minutes: int = Trader.STAY_MINUTES if trader.is_here() else Trader.AWAY_MINUTES
	var left: float = float(trader.ticks_left()) / (minutes * 60 * Simulation.TICKS_PER_SECOND)
	return clampf(left if trader.is_here() else 1.0 - left, 0.0, 1.0)


## The journal's line for [param event], one of the trader's three; "" for a trade it does not
## know. A price in gold moves as the party holds deeper stages, so a trade for gold names none.
static func line(event: SimEvent) -> String:
	match event.kind:
		SimEvent.Kind.TRADER_CAME:
			return CAME
		SimEvent.Kind.TRADER_LEFT:
			return LEFT
	var def: TradeDef = of_event(event)
	if def == null:
		return ""
	var paid: String = "gold" if def.wants == TradeDef.GOLD else amount(def.wants, def.wants_count)
	return "Traded %s for %s." % [paid, amount(def.gives, event.amount)]


## The trade a [constant SimEvent.Kind.TRADE_DONE] names; null for none.
static func of_event(event: SimEvent) -> TradeDef:
	var ids: Array[StringName] = Content.trade_ids()
	if event.target_id < 0 or event.target_id >= ids.size():
		return null
	return Content.trade(ids[event.target_id])

class_name DraughtWords
extends RefCounted
## How the screen tells a draught ([DraughtDef]): its picture and the place plate's mark, its
## colour, what it gives and the lines the journal, the ticker and the away report write of it,
## and whether one waits to be poured. One place, so the panel, the plate, the journal and the
## report say it alike.

## The sheet of draught pictures, one 16x16 part a draught named for its id, and the sheet of the
## place plate's small mark.
const PICTURES_PATH: String = "res://assets/sprites/ui/pictures_draughts.png"
const MARK_PATH: String = "res://assets/sprites/ui/draught_mark.png"
## The mark's part.
const MARK: StringName = &"draught"
## Each draught's colour, from the UI's list: its picture's light, its mark and its motes.
const COLOURS: Dictionary[StringName, StringName] = {
	&"keen_draught": &"ember",
	&"stout_draught": &"claypits_light",
	&"lucky_draught": &"gold",
	&"wise_draught": &"mage",
}
## What a draught raises, by its stat, as the start of a line.
const STATS: Dictionary[UpgradeDef.Stat, String] = {
	UpgradeDef.Stat.DAMAGE: "Damage and healing",
	UpgradeDef.Stat.HEALTH: "Maximum health",
	UpgradeDef.Stat.GOLD: "Gold",
	UpgradeDef.Stat.XP: "Experience",
}
## The away report's line, in gold, while none runs and the store pays for one.
const CAN_POUR: String = "A draught can be poured."

static var _pictures: PixelSheet
static var _mark: Texture2D


## Draught [param id]'s picture, 16x16; null for none.
static func picture(id: StringName) -> Texture2D:
	if _pictures == null:
		_pictures = PixelSheet.load_sheet(PICTURES_PATH)
	if _pictures == null or not _pictures.has_part(id):
		return null
	return _pictures.part(id)


## The place plate's small mark, 8x8 in white: shown in a draught's colour, it is that colour.
static func mark() -> Texture2D:
	if _mark == null:
		var sheet: PixelSheet = PixelSheet.load_sheet(MARK_PATH)
		if sheet != null and sheet.has_part(MARK):
			_mark = sheet.part(MARK)
	return _mark


## The name of draught [param id]'s colour; bone for one with none.
static func colour_of(id: StringName) -> StringName:
	return COLOURS.get(id, UiColours.BONE)


## What [param def] gives: [code]Damage and healing +10%[/code].
static func gives(def: DraughtDef) -> String:
	return "%s +%d%%" % [STATS.get(def.stat, "?"), roundi(def.amount * 100.0)]


## What [param def] gives and for how long: [code]Damage and healing +10% for 2 hours[/code].
static func gives_for(def: DraughtDef) -> String:
	return "%s for %s" % [gives(def), span(def)]


## How long [param def] runs, in real time: [code]2 hours[/code], [code]1 hour[/code],
## [code]45 minutes[/code], [code]2 h 40 min[/code].
static func span(def: DraughtDef) -> String:
	var minutes: int = roundi(GamePace.real_of_ticks(def.ticks()) / 60.0)
	if minutes < 60:
		return "1 minute" if minutes == 1 else "%d minutes" % minutes
	if minutes % 60 != 0:
		return "%d h %d min" % [minutes / 60, minutes % 60]
	return "1 hour" if minutes == 60 else "%d hours" % (minutes / 60)


## The whole real minutes [param ticks] ticks come to, a part of one counted whole: what is left
## of a draught never reads 0 while it runs.
static func minutes_left(ticks: int) -> int:
	return ceili(GamePace.real_of_ticks(ticks) / 60.0)


## [param ticks] ticks left as hours and minutes: [code]1:12[/code], under a minute
## [code]0:01[/code].
static func left(ticks: int) -> String:
	var minutes: int = minutes_left(ticks)
	return "%d:%02d" % [minutes / 60, minutes % 60]


## A price of [param def]'s: [code]6 tonics[/code].
static func price(def: DraughtDef) -> String:
	return amount_of(def.material, def.price)


## [param count] of material [param material]: [code]1 tonic[/code], [code]18 tonics[/code].
static func amount_of(material: StringName, count: int) -> String:
	var made: MaterialDef = Content.material(material)
	if made == null:
		return str(count)
	var word: String = made.display_name.to_lower() if count == 1 else made.plural
	return "%s %s" % [UiFormat.group_thousands(count), word]


## What a pour is short of, [param short] of material [param material]: [code]Needs 4 more
## tonics[/code], [code]Needs 1 more tonic[/code].
static func needs(material: StringName, short: int) -> String:
	var made: MaterialDef = Content.material(material)
	var word: String = String(material)
	if made != null:
		word = made.display_name.to_lower() if short == 1 else made.plural
	return "Needs %s more %s" % [UiFormat.group_thousands(short), word]


## The journal's line for [param def] poured: [code]A keen draught is poured: damage and healing
## +10% for 2 hours.[/code]
static func poured_line(def: DraughtDef) -> String:
	return (
		"A %s is poured: %s." % [def.display_name.to_lower(), UiFormat.lower_first(gives_for(def))]
	)


## The journal's line for [param def] run out: [code]The keen draught has run out.[/code]
static func spent_line(def: DraughtDef) -> String:
	return "The %s has run out." % def.display_name.to_lower()


## The away report's line for [param def] run out: [code]The keen draught ran out.[/code]
static func ran_out_line(def: DraughtDef) -> String:
	return "The %s ran out." % def.display_name.to_lower()


## The draught [param event] (a [constant SimEvent.Kind.DRAUGHT_POURED] or
## [constant SimEvent.Kind.DRAUGHT_SPENT]) is of; null for none.
static func of_event(event: SimEvent) -> DraughtDef:
	var ids: Array[StringName] = Content.draught_ids()
	if event.source_id < 0 or event.source_id >= ids.size():
		return null
	return Content.draught(ids[event.source_id])


## True once a workshop whose output a draught is priced in is built: the Works tab offers the
## draughts from then.
static func offered(works: Works) -> bool:
	for id: StringName in Content.workshop_ids():
		if works.level(id) <= 0:
			continue
		var output: StringName = Content.workshop(id).output
		for draught: StringName in Content.draught_ids():
			if Content.draught(draught).material == output:
				return true
	return false


## True while a draught waits to be poured: offered, none running, and the store pays for the
## cheapest.
static func waits(simulation: Simulation) -> bool:
	if simulation.draughts.running() != &"" or not offered(simulation.works):
		return false
	var cheapest: DraughtDef = null
	for id: StringName in Content.draught_ids():
		var def: DraughtDef = Content.draught(id)
		if cheapest == null or def.price < cheapest.price:
			cheapest = def
	return cheapest != null and simulation.draughts.can_pour(cheapest.id)

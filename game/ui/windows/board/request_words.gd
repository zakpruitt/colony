class_name RequestWords
extends RefCounted
## The one place a request of the notice board ([Requests], [RequestDef]) is worded: on its note
## ([BoardNote]), on the board in the camp ([CampBoard]) and in the journal.

## A request taken down: what its button's tip says.
const TAKE_DOWN_TIP: String = "Nothing is paid. The place stays empty for %s."


## What [param request] asks in [param area], in plain words from its kind: [code]Kill 120 in
## Mossy Hollow[/code], [code]Beat the guardian of the Claypits[/code]. Without an area, the
## words stop before it.
static func asks(request: RequestDef, area: StringName) -> String:
	var count: int = request.count
	var said: String = ""
	match request.kind:
		RequestDef.Kind.KILLS:
			said = "Kill %s" % UiFormat.group_thousands(count)
		RequestDef.Kind.CHAMPIONS:
			said = "Slay a champion" if count == 1 else "Slay %d champions" % count
		RequestDef.Kind.CACHES:
			said = "Open a cache" if count == 1 else "Open %d caches" % count
		RequestDef.Kind.QUESTS:
			said = "Finish a quest" if count == 1 else "Finish %d quests" % count
		RequestDef.Kind.GUARDIAN:
			if area == &"":
				return "Beat a guardian"
			return "Beat the guardian of %s" % ResourceIcon.in_sentence(area)
	if area == &"":
		return said
	return "%s in %s" % [said, ResourceIcon.in_sentence(area)]


## What [param request] pays when [param gold] is its gold now: [code]Pays 1,240 gold and 3
## tonics[/code], or [code]Pays 1,240 gold[/code] for one with no material.
static func pays(request: RequestDef, gold: int) -> String:
	var said: String = "Pays %s gold" % UiFormat.group_thousands(gold)
	if request.material == &"":
		return said
	return "%s and %s" % [said, material_part(request)]


## [param request]'s material and its count, in a sentence: [code]3 tonics[/code]; "" for none.
static func material_part(request: RequestDef) -> String:
	var def: MaterialDef = Content.material(request.material)
	if def == null:
		return ""
	var count: int = request.material_count
	var word: String = def.display_name.to_lower() if count == 1 else def.plural
	return "%d %s" % [count, word]


## [param request]'s line, who asks and why, with [param area] named in it.
static func line(request: RequestDef, area: StringName) -> String:
	return request.line.replace("{area}", ResourceIcon.in_sentence(area))


## The journal's line for [param request] done in [param area]:
## [code]The board: Kill 120 in Mossy Hollow is done[/code].
static func done_line(request: RequestDef, area: StringName) -> String:
	return "The board: %s is done" % asks(request, area)


## The journal's line for [param request] handed in for [param gold]:
## [code]Handed in: +1,240 gold, +3 tonics[/code].
static func paid_line(request: RequestDef, gold: int) -> String:
	var said: String = "Handed in: +%s gold" % UiFormat.group_thousands(gold)
	var material: String = material_part(request)
	return said if material.is_empty() else "%s, +%s" % [said, material]


## The tip of a request's [code]Take down[/code] button, with the wait it leaves in real hours.
static func take_down_tip() -> String:
	var ticks: int = Requests.DISMISSED_MINUTES * 60 * Simulation.TICKS_PER_SECOND
	var hours: int = roundi(GamePace.real_of_ticks(ticks) / 3600.0)
	return TAKE_DOWN_TIP % ("an hour" if hours == 1 else "%d hours" % hours)


## The request of [param index] in [method Content.request_ids], as an event names it; null for
## none.
static func of_index(index: int) -> RequestDef:
	var ids: Array[StringName] = Content.request_ids()
	return Content.request(ids[index]) if index >= 0 and index < ids.size() else null

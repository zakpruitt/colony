class_name CharmWords
extends RefCounted
## What the screen says of a charm: what it does at a rank with its numbers read from its data
## ([method does_text]), its tooltip on the Hero page, and the words round a find, the banner's,
## the journal's and the away report's. A find is one of three ([enum Find]); a listener tells
## which from the finds it has heard ([CharmWords.Heard]).

## What a find did: the charm's first, a new rank, or one more toward the next.
enum Find { FIRST, RANK, AGAIN }

## A charm's tooltip at its highest rank, in place of the next rank and the finds to go.
const HIGHEST: String = "At its highest rank"


## The finds of each charm as a listener has heard them: what it was when the listener began,
## and one more for each [constant SimEvent.Kind.CHARM_FOUND] since, so a find is told apart
## from the events alone, stale ones too.
class Heard:
	extends RefCounted

	var _finds: Dictionary[StringName, int] = {}

	func _init(charms: Charms) -> void:
		for id: StringName in Content.charm_ids():
			var count: int = charms.finds(id) if charms != null else 0
			if count > 0:
				_finds[id] = count

	## Counts the find [param event] tells of: which of [enum Find] it was. A find of no charm
	## is an [constant Find.AGAIN] that counts nothing.
	func hear(event: SimEvent) -> Find:
		var id: StringName = CharmWords.charm_of(event)
		if id == &"":
			return Find.AGAIN
		var count: int = _finds.get(id, 0) + 1
		_finds[id] = count
		if count == 1:
			return Find.FIRST
		var rank: int = CharmDef.rank_at(count)
		return Find.RANK if CharmDef.finds_for(rank) == count else Find.AGAIN

	## How many times charm [param id] has been found, as heard.
	func finds(id: StringName) -> int:
		var count: int = _finds.get(id, 0)
		return count


## The charm a [constant SimEvent.Kind.CHARM_FOUND] or [constant SimEvent.Kind.CHARM_WORN] tells
## of, or &"".
static func charm_of(event: SimEvent) -> StringName:
	var ids: Array[StringName] = Content.charm_ids()
	return ids[event.target_id] if event.target_id >= 0 and event.target_id < ids.size() else &""


## What charm [param def] does at [param rank], as a sentence a player would say, its numbers
## read from its data: [code]When struck, 15% chance to slow the striker by 40% for 3 s[/code],
## [code]Every 5th strike hits 50% harder[/code].
static func does_text(def: CharmDef, rank: int) -> String:
	var ability: AbilityDef = def.ability_at(rank)
	if ability == null or ability.effects.is_empty():
		return def.description
	var does: String = _does(ability, ability.effects[0])
	var line: String = ""
	if ability.chance < 1.0:
		line = "%s, %s chance to %s" % [_when(ability), _percent(ability.chance), does]
	else:
		var verb: int = does.find(" ")
		line = "%s %ss%s" % [_each(ability), does.left(verb), does.substr(verb)]
	return "Once a fight, %s" % UiFormat.lower_first(line) if ability.once_per_fight else line


## The banner's line under a first find: [code]It dropped from a Ghoul. Wear it on the Hero
## page.[/code]
static func banner_line(def: CharmDef) -> String:
	return "It dropped from %s. Wear it on the Hero page." % PetsTab.dropper(def.monster)


## A new rank's headline: [code]Ghoul Tooth, rank 2[/code].
static func rank_text(def: CharmDef, rank: int) -> String:
	return "%s, rank %d" % [def.display_name, rank]


## The journal's line for a find, by what it was ([enum Find]) and the finds heard so far:
## [code]A Ghoul dropped a Ghoul Tooth![/code], [code]An Ogre dropped an Ogre Knuckle![/code],
## [code]Ghoul Tooth reached rank 2[/code] or [code]Another Ghoul Tooth: 1 more to rank 2[/code].
static func journal_line(def: CharmDef, find: Find, finds: int) -> String:
	match find:
		Find.FIRST:
			var who: String = _capital(PetsTab.dropper(def.monster))
			return "%s dropped %s!" % [who, UiFormat.with_article(def.display_name)]
		Find.RANK:
			return reached_text(def, CharmDef.rank_at(finds))
	return "Another %s: %s" % [def.display_name, to_go(finds)]


## [code]Ghoul Tooth reached rank 3[/code].
static func reached_text(def: CharmDef, rank: int) -> String:
	return "%s reached rank %d" % [def.display_name, rank]


## The away report's line for a charm first found while away, at [param rank] by the end:
## [code]Found Ghoul Tooth, dropped by a Ghoul[/code], then [code], now rank 2[/code] past 1.
static func away_found(def: CharmDef, rank: int) -> String:
	var line: String = "Found %s, dropped by %s" % [def.display_name, PetsTab.dropper(def.monster)]
	return line + (", now rank %d" % rank if rank > 1 else "")


## The finds still needed for the next rank, after [param finds]: [code]2 more to rank 3[/code];
## "" at the highest.
static func to_go(finds: int) -> String:
	var rank: int = CharmDef.rank_at(finds)
	if rank >= CharmDef.HIGHEST_RANK:
		return ""
	return "%d more to rank %d" % [CharmDef.finds_for(rank + 1) - finds, rank + 1]


## A charm's tooltip: found, its name and rank, what it does now and at the next rank, the finds
## still needed and who wears it; not found, the area to look in and, once [param travel] has
## opened it, the monster and its odds ([code]Wraith: 1 in 500[/code]).
static func tip(charms: Charms, id: StringName, travel: AreaTravel) -> String:
	var def: CharmDef = Content.charm(id)
	var finds: int = charms.finds(id)
	if finds <= 0:
		var area: StringName = area_of(id)
		var hint: String = "Something drops it in %s." % ResourceIcon.in_sentence(area)
		if travel == null or not travel.is_open(area):
			return hint
		var odds: String = UiFormat.group_thousands(def.one_in)
		return "%s\n%s: 1 in %s" % [hint, Content.monster(def.monster).display_name, odds]
	var rank: int = CharmDef.rank_at(finds)
	var lines := PackedStringArray([rank_text(def, rank), does_text(def, rank)])
	if rank < CharmDef.HIGHEST_RANK:
		lines.append("At rank %d: %s" % [rank + 1, does_text(def, rank + 1)])
		lines.append(to_go(finds))
	else:
		lines.append(HIGHEST)
	var wearer: StringName = charms.wearer(id)
	var who: String = "nobody"
	if wearer != &"":
		who = "the %s" % Content.hero_class(wearer).display_name
	lines.append("Worn by %s" % who)
	return "\n".join(lines)


## The area whose monsters drop charm [param id], or &"".
static func area_of(id: StringName) -> StringName:
	var def: CharmDef = Content.charm(id)
	if def == null:
		return &""
	for area: StringName in Content.area_ids():
		if Content.area(area).monsters.has(def.monster):
			return area
	return &""


## When [param ability] may fire, before its chance: [code]When struck[/code],
## [code]On a hit[/code].
static func _when(ability: AbilityDef) -> String:
	match ability.trigger:
		AbilityDef.Trigger.FIGHT_STARTS:
			return "As a fight starts"
		AbilityDef.Trigger.LANDS_HIT:
			return "On a hit"
		AbilityDef.Trigger.LANDS_CRIT:
			return "On a crit"
		AbilityDef.Trigger.KILLS:
			return "On a kill"
		AbilityDef.Trigger.IS_HIT:
			return "When struck"
		AbilityDef.Trigger.FALLS_BELOW:
			return "Below %s health" % _percent(ability.trigger_share)
		AbilityDef.Trigger.ALLY_DIES:
			return "When an ally falls"
		AbilityDef.Trigger.EVERY_NTH_STRIKE:
			return "On every %s strike" % _nth(ability.trigger_every)
	return "Now and then"


## What sets [param ability] off every time, as the subject of its sentence: [code]Each
## kill[/code], [code]Every 5th strike[/code].
static func _each(ability: AbilityDef) -> String:
	match ability.trigger:
		AbilityDef.Trigger.FIGHT_STARTS:
			return "Starting a fight"
		AbilityDef.Trigger.LANDS_HIT:
			return "Each hit"
		AbilityDef.Trigger.LANDS_CRIT:
			return "Each crit"
		AbilityDef.Trigger.KILLS:
			return "Each kill"
		AbilityDef.Trigger.IS_HIT:
			return "Each strike taken"
		AbilityDef.Trigger.FALLS_BELOW:
			return "Falling below %s health" % _percent(ability.trigger_share)
		AbilityDef.Trigger.ALLY_DIES:
			return "An ally falling"
		AbilityDef.Trigger.EVERY_NTH_STRIKE:
			return "Every %s strike" % _nth(ability.trigger_every)
	return "It"


## What [param effect] of [param ability] does, from its verb, with its numbers: [code]slow the
## striker by 40% for 3 s[/code]. The verb comes first, so [method does_text] can say it
## either way.
static func _does(ability: AbilityDef, effect: AbilityEffect) -> String:
	var whom: String = _whom(ability, effect)
	match effect.does:
		AbilityEffect.Does.DAMAGE:
			if effect.on_strike:
				return "hit %s harder" % _percent(effect.multiplier - 1.0)
			if effect.lands == AbilityEffect.Lands.AROUND_TARGET:
				return (
					"deal %s of the wearer's damage to all within %s tiles of the target"
					% [_percent(effect.multiplier), _number(effect.radius)]
				)
			return "deal %s of the wearer's damage to %s" % [_percent(effect.multiplier), whom]
		AbilityEffect.Does.HEAL:
			return "heal %s for %s of its health" % [whom, _percent(effect.multiplier)]
		AbilityEffect.Does.STATUS:
			return "%s for %s" % [_status(whom, effect), _seconds(effect.seconds)]
	return "help %s" % whom


## Who [param effect] lands on, in a sentence.
static func _whom(ability: AbilityDef, effect: AbilityEffect) -> String:
	match effect.lands:
		AbilityEffect.Lands.SELF:
			return "the wearer"
		AbilityEffect.Lands.TARGET:
			match ability.trigger:
				AbilityDef.Trigger.IS_HIT:
					return "the striker"
				AbilityDef.Trigger.FIGHT_STARTS, AbilityDef.Trigger.FALLS_BELOW:
					return "the wearer"
			return "the target"
	return "the foes about"


## The status [param effect] leaves on [param whom], from its verb, with its strength.
static func _status(whom: String, effect: AbilityEffect) -> String:
	match effect.status:
		AbilityEffect.Status.SLOWED:
			return "slow %s by %s" % [whom, _percent(effect.amount - 1.0)]
		AbilityEffect.Status.HASTED:
			return "haste %s by %s" % [whom, _percent(1.0 - effect.amount)]
		AbilityEffect.Status.WEAKENED:
			return "weaken %s by %s" % [whom, _percent(1.0 - effect.amount)]
		AbilityEffect.Status.MARKED:
			return "mark %s to take %s more" % [whom, _percent(effect.amount - 1.0)]
		AbilityEffect.Status.NIMBLE:
			return "let %s dodge %s of strikes" % [whom, _percent(effect.amount)]
		AbilityEffect.Status.SHIELDED:
			return "shield %s for %s of its health," % [whom, _percent(effect.amount)]
		AbilityEffect.Status.BURNING:
			return (
				"burn %s for %s of the wearer's damage a second," % [whom, _percent(effect.amount)]
			)
	var key: String = AbilityEffect.Status.keys()[effect.status]
	return "make %s %s" % [whom, key.to_lower()]


## [param share] as a percentage, a tenth kept where there is one: [code]15%[/code],
## [code]2.5%[/code].
static func _percent(share: float) -> String:
	return "%s%%" % _number(share * 100.0)


## [param value] with at most one place after the point, none when it is whole.
static func _number(value: float) -> String:
	var tenths: float = snappedf(value, 0.1)
	if is_equal_approx(tenths, roundf(tenths)):
		return "%d" % roundi(tenths)
	return "%.1f" % tenths


## [param seconds] as a short time: [code]3 s[/code], [code]2.5 s[/code].
static func _seconds(seconds: float) -> String:
	return "%s s" % _number(seconds)


## [param n] as an ordinal: [code]5th[/code], [code]2nd[/code].
static func _nth(n: int) -> String:
	var ending: String = "th"
	if n % 100 < 11 or n % 100 > 13:
		match n % 10:
			1:
				ending = "st"
			2:
				ending = "nd"
			3:
				ending = "rd"
	return "%d%s" % [n, ending]


## [param text] with its first letter a capital.
static func _capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)

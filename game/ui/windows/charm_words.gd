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


## What charm [param def] does at [param rank], in one line, its numbers read from its data:
## [code]Struck, 15%: the striker is slowed 40% for 3 s[/code].
static func does_text(def: CharmDef, rank: int) -> String:
	var ability: AbilityDef = def.ability_at(rank)
	if ability == null or ability.effects.is_empty():
		return def.description
	return "%s: %s" % [_when(ability), _does(ability, ability.effects[0])]


## The banner's line under a first find: [code]It dropped from a Ghoul. Wear it on the Hero
## page.[/code]
static func banner_line(def: CharmDef) -> String:
	return "It dropped from %s. Wear it on the Hero page." % PetsTab.dropper(def.monster)


## A new rank's headline: [code]Ghoul Tooth, rank 2[/code].
static func rank_text(def: CharmDef, rank: int) -> String:
	return "%s, rank %d" % [def.display_name, rank]


## The journal's line for a find, by what it was ([enum Find]) and the finds heard so far:
## [code]A Ghoul dropped a Ghoul Tooth![/code], [code]Ghoul Tooth reached rank 2[/code] or
## [code]Another Ghoul Tooth: 1 more to rank 2[/code].
static func journal_line(def: CharmDef, find: Find, finds: int) -> String:
	match find:
		Find.FIRST:
			return "%s dropped a %s!" % [_capital(PetsTab.dropper(def.monster)), def.display_name]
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


## When [param ability] fires: [code]Struck, 15%[/code], [code]Every 6th strike[/code].
static func _when(ability: AbilityDef) -> String:
	var when: String = "When it fires"
	match ability.trigger:
		AbilityDef.Trigger.FIGHT_STARTS:
			when = "As a fight starts"
		AbilityDef.Trigger.LANDS_HIT:
			when = "A hit"
		AbilityDef.Trigger.LANDS_CRIT:
			when = "A crit"
		AbilityDef.Trigger.KILLS:
			when = "A kill"
		AbilityDef.Trigger.IS_HIT:
			when = "Struck"
		AbilityDef.Trigger.FALLS_BELOW:
			when = "Below %s health" % _percent(ability.trigger_share)
		AbilityDef.Trigger.ALLY_DIES:
			when = "An ally falls"
		AbilityDef.Trigger.EVERY_NTH_STRIKE:
			when = "Every %s strike" % _nth(ability.trigger_every)
	if ability.chance < 1.0:
		when += ", %s" % _percent(ability.chance)
	if ability.once_per_fight:
		when += ", once a fight"
	return when


## What [param effect] of [param ability] does, with its numbers.
static func _does(ability: AbilityDef, effect: AbilityEffect) -> String:
	var whom: String = _whom(ability, effect)
	match effect.does:
		AbilityEffect.Does.DAMAGE:
			if effect.on_strike:
				return "it lands %s harder" % _percent(effect.multiplier - 1.0)
			if effect.lands == AbilityEffect.Lands.AROUND_TARGET:
				return (
					"%s damage around the one struck, %s tiles"
					% [_percent(effect.multiplier), _number(effect.radius)]
				)
			return "%s damage to %s" % [_percent(effect.multiplier), whom]
		AbilityEffect.Does.HEAL:
			return "%s heals %s of its health" % [whom, _percent(effect.multiplier)]
		AbilityEffect.Does.STATUS:
			return "%s for %s" % [_status(whom, effect), _seconds(effect.seconds)]
	return "%s is helped" % whom


## Who [param effect] lands on, in a sentence.
static func _whom(ability: AbilityDef, effect: AbilityEffect) -> String:
	match effect.lands:
		AbilityEffect.Lands.SELF:
			return "the wearer"
		AbilityEffect.Lands.TARGET:
			match ability.trigger:
				AbilityDef.Trigger.IS_HIT:
					return "the striker"
				AbilityDef.Trigger.KILLS:
					return "the one killed"
				AbilityDef.Trigger.FIGHT_STARTS, AbilityDef.Trigger.FALLS_BELOW:
					return "the wearer"
			return "the one struck"
	return "the foes about"


## [param whom] under the status [param effect] leaves, with its strength.
static func _status(whom: String, effect: AbilityEffect) -> String:
	match effect.status:
		AbilityEffect.Status.SLOWED:
			return "%s is slowed %s" % [whom, _percent(effect.amount - 1.0)]
		AbilityEffect.Status.HASTED:
			return "%s is hastened %s" % [whom, _percent(1.0 - effect.amount)]
		AbilityEffect.Status.WEAKENED:
			return "%s is weakened %s" % [whom, _percent(1.0 - effect.amount)]
		AbilityEffect.Status.MARKED:
			return "%s takes %s more" % [whom, _percent(effect.amount - 1.0)]
		AbilityEffect.Status.NIMBLE:
			return "%s dodges %s of strikes" % [whom, _percent(effect.amount)]
		AbilityEffect.Status.SHIELDED:
			return "%s is shielded for %s of its health" % [whom, _percent(effect.amount)]
		AbilityEffect.Status.BURNING:
			return "%s burns, %s damage a second," % [whom, _percent(effect.amount)]
	var key: String = AbilityEffect.Status.keys()[effect.status]
	return "%s is %s" % [whom, key.to_lower()]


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

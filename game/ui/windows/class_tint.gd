class_name ClassTint
extends RefCounted
## The colour a hero's things take in a window (docs/style-bible.md, "The UI in Deepglow"): its
## class's, by its name in [UiColours], so a label, a bar and a border all ask the one list. A
## class is known by the class it is drawn as ([method HeroClassDef.look]); one with no figure
## has no colour of its own and is [code]bone[/code], its dim [code]soft[/code].

## Each look asked for and the name of its colour: a window asks for every label it colours.
static var _found: Dictionary[StringName, StringName] = {}
## Each hero class's name as the screen shows it, and the name of its colour.
static var _named: Dictionary[String, StringName] = {}


## The name of [param hero]'s colour.
static func of(hero: Hero) -> StringName:
	return of_look(hero.def().look()) if hero != null else UiColours.BONE


## The name of the colour of the class with id [param class_id].
static func of_class(class_id: StringName) -> StringName:
	var def: HeroClassDef = Content.hero_class(class_id)
	return of_look(def.look()) if def != null else UiColours.BONE


## The name of the colour of a hero drawn as [param look].
static func of_look(look: StringName) -> StringName:
	if not _found.has(look):
		var drawn: bool = ResourceLoader.exists("%s/%s.png" % [CharacterSprite.HEROES_DIR, look])
		_found[look] = look if drawn else UiColours.BONE
	return _found[look]


## The first hero class [param text] names as a whole word: where it starts, the name and
## the name of its colour; empty when it names none. A line of the journal or of a report
## shows that word in the class's colour.
static func named_in(text: String) -> Array:
	if _named.is_empty():
		for id: StringName in Content.hero_class_ids():
			var def: HeroClassDef = Content.hero_class(id)
			_named[def.display_name] = of_look(def.look())
	var first: int = -1
	var found: String = ""
	for named: String in _named:
		var at: int = text.find(named)
		if at < 0 or (first >= 0 and at >= first):
			continue
		var before: String = text.substr(at - 1, 1) if at > 0 else " "
		var after: String = text.substr(at + named.length(), 1)
		if _is_letter(before) or _is_letter(after):
			continue
		first = at
		found = named
	return [] if found.is_empty() else [first, found, _named[found]]


static func _is_letter(character: String) -> bool:
	return not character.is_empty() and character.to_lower() != character.to_upper()


## The name of the dim of the colour called [param tint]: a class's own dim, or
## [code]soft[/code] for one with none.
static func dim(tint: StringName) -> StringName:
	return UiColours.SOFT if tint == UiColours.BONE else StringName("%s_dim" % tint)

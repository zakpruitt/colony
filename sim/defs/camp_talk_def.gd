class_name CampTalkDef
extends ContentDef
## One line a hero at the camp's fire may say ([CampTalk]), and the answer another hero gives it,
## if any. One .tres file a line under res://data/camp_talk. Only the Camp's view reads it: no
## rule of the simulation does, and no hash or save holds it.

## What must be true for the line to fit, besides its class.
enum When { ANY, GUARDIAN, WIPED, RESTING, DEEPEST, SOMEONE_OUT, WORKING, PET_AT_CAMP }

## The most characters a line, or its reply, may have.
const MOST_CHARACTERS: int = 60

@export var id: StringName
## What the hero says.
@export var words: String
## The class whose heroes say it, or &"" for any.
@export var class_id: StringName = &""
@export var when: When = When.ANY
## What another hero at the fire answers with, or "" for no answer.
@export var reply: String = ""


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## True when a hero of class [param hero_class] may say it.
func fits_class(hero_class: StringName) -> bool:
	return class_id == &"" or class_id == hero_class


## One line per problem; empty when the line is usable.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if String(id).is_empty():
		problems.append("id is empty")
	if words.strip_edges().is_empty():
		problems.append("words are empty")
	elif words.length() > MOST_CHARACTERS:
		problems.append("words: %d characters, more than %d" % [words.length(), MOST_CHARACTERS])
	if reply.length() > MOST_CHARACTERS:
		problems.append("reply: %d characters, more than %d" % [reply.length(), MOST_CHARACTERS])
	if class_id != &"" and Content.hero_class(class_id) == null:
		problems.append("class_id: unknown class '%s'" % class_id)
	return problems

class_name Recorded
extends RefCounted
## What tests took from the game and no one chose: what a game came to, how a figure is posed,
## where a piece stands. A test holds one through [method ColonyTest.assert_as_recorded]; those of
## a script are in the file of its name under [constant FOLDER], as text, an entry a line.
##
## [code]python tools/dev.py record[/code] takes them again, for a change that is meant to move
## them: it runs these scripts with [constant WRITING] set and says which moved.

const FOLDER: String = "res://tests/recorded/"
const WRITING: String = "COLONY_RECORD"
## A text of more letters than this is held as its length and digest. As the record is taken the
## text itself goes into a file under [constant TEXTS], which git ignores: taken before a change
## and after it, the two say what moved.
const LONGEST: int = 1000
const TEXTS: String = "res://.shots/recorded/"


## True while the tests write down what they find rather than hold it to what is on record.
static func is_writing() -> bool:
	return OS.has_environment(WRITING)


## Everything on record for the test script at [param script], by name.
static func of(script: String) -> Dictionary[String, String]:
	var held: Dictionary[String, String] = {}
	if FileAccess.file_exists(_file_of(script)):
		var read: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_file_of(script)))
		held.assign(read)
	return held


## Puts [param text] on record for the test script at [param script], as [param what].
static func keep(script: String, what: String, text: String) -> void:
	var held: Dictionary[String, String] = of(script)
	held[what] = as_held(text)
	_write(_file_of(script), JSON.stringify(held, " ", false) + "\n")
	if held[what] != text:
		var folder: String = TEXTS + script.get_file().get_basename()
		_write("%s/%s.txt" % [folder, what.validate_filename()], text)


## [param value] to [param places] decimals, as text for the record. [code]%.2f[/code] will not
## do: it rounds a number exactly half way ([code]0.125[/code]) up on Windows and to the even digit
## on Linux, so that what is taken on one would not hold on the other.
static func decimal(value: float, places: int) -> String:
	var ones: float = 10 ** places
	return "%.*f" % [places, roundf(value * ones) / ones]


## [param text] as a record holds it.
static func as_held(text: String) -> String:
	if text.length() <= LONGEST:
		return text
	return "%d letters, %s" % [text.length(), text.md5_text()]


static func _file_of(script: String) -> String:
	return FOLDER + script.get_file().get_basename() + ".json"


static func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

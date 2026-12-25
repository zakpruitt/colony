class_name SaveStore
extends RefCounted
## Keeps the save file: writes a dictionary as JSON without ever leaving half a
## file, keeps the previous save as one backup, and reads back whichever of the
## two is whole. What goes in the dictionary is the simulation's business
## ([method Simulation.to_save]); this class only knows files.

## Where the game's save lives unless a store is told otherwise.
const DEFAULT_PATH: String = "user://colony.save"
## Appended to the save's path for the file written before it is renamed into place.
const TEMP_SUFFIX: String = ".tmp"
## Appended to the save's path for the previous save.
const BACKUP_SUFFIX: String = ".bak"
## Appended to the save's path for a damaged file or one the game refused, which nothing writes
## over; the next ones are numbered from 2 ([code].refused.2[/code]).
const REFUSED_SUFFIX: String = ".refused"

var _path: String
## True while the file at the save's path is a bad one that could not be set aside.
var _bad_in_place: bool = false


## A store for the save at [param path]; its backup and temporary file sit beside it.
func _init(path: String = DEFAULT_PATH) -> void:
	_path = path


## Writes [param data] as JSON: [method write_text].
func write(data: Dictionary) -> bool:
	return write_text(JSON.stringify(data))


## Writes [param text], a save as JSON, to a temporary file and, once all of it is there, keeps any
## existing save as the backup and renames the temporary file into place. Returns true on success;
## a file cut short is deleted, and the save and its backup stay.
func write_text(text: String) -> bool:
	var temp_path: String = _path + TEMP_SUFFIX
	DirAccess.make_dir_recursive_absolute(_path.get_base_dir())
	if _put(temp_path, text) != text.to_utf8_buffer().size():
		if FileAccess.file_exists(temp_path):
			DirAccess.remove_absolute(temp_path)
		return false
	if _bad_in_place:
		_bad_in_place = _rename(_path, _free_refused_path()) != OK
	# A bad file still there is written over: as the backup it would take a good one's place.
	if FileAccess.file_exists(_path) and not _bad_in_place:
		if FileAccess.file_exists(backup_path()):
			DirAccess.remove_absolute(backup_path())
		if _rename(_path, backup_path()) != OK:
			DirAccess.remove_absolute(temp_path)
			return false
	if _rename(temp_path, _path) != OK:
		return false
	_bad_in_place = false
	return true


## The first of the save and its backup that is whole and that [param accepts] (data -> bool)
## takes; an empty dictionary for neither. A file it refuses, or a damaged one (not JSON, not a
## dictionary), is set aside, renamed with [constant REFUSED_SUFFIX]; a save that cannot be is
## tried again at the next write, and never becomes the backup. One that cannot be opened stays
## where it is.
func read_accepted(accepts: Callable) -> Dictionary:
	for path: String in [_path, backup_path()]:
		if not FileAccess.file_exists(path):
			continue
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		if file == null:
			continue
		var data: Variant = _dictionary_in(file.get_as_text())
		file.close()  # an open file cannot be renamed
		if data is Dictionary and accepts.call(data):
			return data
		if _rename(path, _free_refused_path()) != OK and path == _path:
			_bad_in_place = true
	return {}


## Where the previous save is kept.
func backup_path() -> String:
	return _path + BACKUP_SUFFIX


## Writes [param text] to a new file at [param path]. Returns how many bytes the file then holds, or
## -1 when it could not be written.
func _put(path: String, text: String) -> int:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return -1
	var stored: bool = file.store_string(text)
	file.flush()
	# Asked of the open file: opening a new one again has Windows' virus scanner read it first.
	var length: int = file.get_length()
	file.close()
	return length if stored else -1


func _rename(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(from, to)


## Where the next refused file goes: a name no file has.
func _free_refused_path() -> String:
	var path: String = _path + REFUSED_SUFFIX
	var number: int = 2
	while FileAccess.file_exists(path):
		path = "%s%s.%d" % [_path, REFUSED_SUFFIX, number]
		number += 1
	return path


## The dictionary [param text] holds as JSON, or null. Raises no engine error.
func _dictionary_in(text: String) -> Variant:
	var json := JSON.new()
	if json.parse(text) != OK or not (json.data is Dictionary):
		return null
	return json.data

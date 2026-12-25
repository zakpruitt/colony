class_name SettingsFile
extends RefCounted
## The one reader and writer of the small JSON files the player's choices are kept in. The settings
## file has more than one owner ([SoundSettings], [UiWindows]), each with keys of its own: an owner
## changes its key through [method keep], which leaves every other as it is in the file. A file is
## written beside the real one and renamed over it, so a write cut short leaves the real one whole.

## Appended to the path for the file written before it is renamed into place.
const TEMP_SUFFIX: String = ".tmp"


## The dictionary in the file at [param path], or an empty one. When there is no file, the one left
## beside it is read: a write cut short just before the rename is done can leave only that. Raises
## no engine error.
static func read(path: String) -> Dictionary:
	var from: String = path if FileAccess.file_exists(path) else path + TEMP_SUFFIX
	if not FileAccess.file_exists(from):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(from)) != OK or not (json.data is Dictionary):
		return {}
	return json.data


## Puts [param value] under [param key] in the file at [param path], keeping all else in it.
## Returns true if it was written.
static func keep(path: String, key: String, value: Variant) -> bool:
	var data: Dictionary = read(path)
	data[key] = value
	return write(path, data)


## Makes [param data] the whole of the file at [param path]. Returns true if it was written; if
## not, the file before it stands.
static func write(path: String, data: Dictionary) -> bool:
	var temp_path: String = path + TEMP_SUFFIX
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return false
	var stored: bool = file.store_string(JSON.stringify(data))
	file.close()
	if stored and DirAccess.rename_absolute(temp_path, path) == OK:
		return true
	if FileAccess.file_exists(path):  # without it, the one beside it is all there is
		DirAccess.remove_absolute(temp_path)
	return false

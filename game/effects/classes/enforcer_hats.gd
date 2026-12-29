class_name EnforcerHats
extends RefCounted
## The hats that rain after three goals: what each of the heroes has on its head, in its class's own
## colours, small and twice as big, upright and turned by quarters. Static functions only.

## By class, in the letters of [constant EnforcerStamp.INKS]: the order the crowd throws them in.
const PICTURES: Dictionary[StringName, Array] = {
	&"mage": [".....O..", "...##m..", "..###...", "..oooo..", ".######.", "oooooooo"],
	&"clockmaker": [".#####.", ".#####.", ".#####.", ".ooooo.", "#######"],
	&"charmer": ["..###..", ".#####.", "oo###oo", "#######", "oo###oo"],
	&"cleric": ["..o..", ".#o#.", "#ooo#", "##o##", "#ooo#"],
	&"druid": ["o.....o", "oo...oo", ".oo.oo.", "..###.."],
	&"bard": ["oo.....", ".oo##..", "..####.", ".#####.", "ooooooo"],
	&"shellback": ["..ooo..", ".o###o.", "o#oo#o.", "o#o##oo", "ooooooo"],
	&"knight": ["...ooo.", ".o####.", ".######", ".##oooo", ".######"],
	&"lamplighter": ["..###..", ".#####.", ".ooooo.", "#######"],
	&"rogue": ["o....o", "oo##oo", "######", "#oooo#"],
	&"shepherd": ["..####..", ".######.", ".oooooo.", "########"],
	&"reaper": ["..####.", ".######", ".##oo##", ".##..##", "###..##"],
	&"enforcer": ["..####..", ".#o#o##.", ".#######", ".ooooooo", ".##....."],
}

## Those that are seen on a black head: what one of the party is thrown.
const BRIGHT: Array[StringName] = [&"mage", &"shellback", &"bard", &"rogue", &"druid", &"knight"]

## The classes in the order of [constant PICTURES], and the four quarters of each one's hat, small
## and big.
static var _crowd: Array[StringName] = []
static var _small: Dictionary[StringName, Array] = {}
static var _big: Dictionary[StringName, Array] = {}


## Makes all of them, once: call it before [method EnforcerStamp.dress] makes the sheet they are on.
static func make(dark: Color) -> void:
	if not _small.is_empty():
		return
	for id: StringName in PICTURES:
		_crowd.append(id)
		var inks: PackedColorArray = EnforcerStamp.inks_of(HeroLooks.own_tone(id), dark)
		var rows := PackedStringArray(PICTURES[id])
		_small[id] = EnforcerStamp.quarters(rows, inks)
		_big[id] = EnforcerStamp.quarters(_twice(rows), inks)


## The hat of class [param id], [param big] or not, [param turns] quarters round. A class that has
## none here wears the first of them.
static func hat(id: StringName, big: bool, turns: int = 0) -> EnforcerStamp:
	var all: Dictionary[StringName, Array] = _big if big else _small
	var four: Array = all[id if all.has(id) else _crowd[0]]
	return four[posmod(turns, 4)]


## The class whose hat is the [param index]th that the crowd throws.
static func of_crowd(index: int) -> StringName:
	return _crowd[posmod(index, _crowd.size())]


## The class whose hat a hero of class [param id] is thrown, the [param index]th to be: a bright
## one, and not its own.
static func for_one_of(id: StringName, index: int) -> StringName:
	var found: StringName = BRIGHT[posmod(index, BRIGHT.size())]
	return found if found != id else BRIGHT[posmod(index + 1, BRIGHT.size())]


## [param rows] twice as big, a slope made of two steps for each of one: a pixel's corner takes the
## ink of the two it lies between where those are the same.
static func _twice(rows: PackedStringArray) -> PackedStringArray:
	var bigger := PackedStringArray()
	for y: int in rows.size():
		var upper: String = ""
		var lower: String = ""
		for x: int in rows[y].length():
			var own: String = rows[y][x]
			var above: String = rows[y - 1][x] if y > 0 else "."
			var below: String = rows[y + 1][x] if y < rows.size() - 1 else "."
			var before: String = rows[y][x - 1] if x > 0 else "."
			var after: String = rows[y][x + 1] if x < rows[y].length() - 1 else "."
			var slopes: bool = above != below and before != after
			upper += above if slopes and above == before else own
			upper += above if slopes and above == after else own
			lower += below if slopes and below == before else own
			lower += below if slopes and below == after else own
		bigger.append(upper)
		bigger.append(lower)
	return bigger

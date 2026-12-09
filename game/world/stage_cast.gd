class_name StageCast
extends RefCounted
## The sprites of the monsters waiting on the stage ahead, made one each sync before the world
## shows that stage, and those of the stage it left, freed a few each sync after: neither is
## a frame's work at the change of stage.
##
## A sprite made ahead is in no tree, so it is not drawn, posed or moved until the [World] takes
## it ([method take]) for the monster it was made for. The cast is of one stage of one labyrinth
## in one area: asked to prepare any other, it frees what it made.

## Sprites freed in one sync.
const FREE_STEPS: int = 2
## How long before the party leaves for a stage, in seconds of game time, that stage is begun:
## the frames it takes to make (its picture about 40, its decoration about 60, the dark's places
## about 10; the sprites are made beside them) at four times speed, and half as much again.
const AHEAD_SECONDS: float = 12.0

## How many sprites were made ahead and taken, for tests.
static var taken: int = 0

var _stage: int = 0
var _maze: Labyrinth
var _area: StringName = &""
## The monsters of the stage ahead still without a sprite, and the sprites made, by monster id,
## with the kind of monster each is of.
var _due: Array[Combatant] = []
var _made: Dictionary[int, CharacterSprite] = {}
var _made_of: Dictionary[int, StringName] = {}
## Sprites of a stage the world has left, out of the tree and not yet freed.
var _leaving: Array[CharacterSprite] = []


## The stage to make ready now for [param run], whose stage [param making] is being made (0:
## none): the one it is likeliest to stand on next, once it is near enough to leaving for it; a
## stage begun stays wanted while the party still means to go there. Its own depth, or 0, for
## none: a stage begun long before would be made for a party that then falls, is sent elsewhere
## or is held.
static func stage_to_make(run: Expedition, making: int) -> int:
	var next: int = ClimbProgress.stage_ahead(run)
	if next == making or ClimbProgress.seconds_to_leave(run) <= AHEAD_SECONDS:
		return next
	return 0


## Does one sync's share: frees some sprites that have left, or else lists the monsters waiting
## on [param stage] (the stage ahead, or 0 for none) or makes one's sprite, which it returns
## (null when it made none).
func prepare(simulation: Simulation, stage: int, area: StringName) -> CharacterSprite:
	var listed: bool = false
	if stage != _stage or simulation.labyrinth != _maze or area != _area:
		_forget()
		_stage = stage
		_maze = simulation.labyrinth
		_area = area
		if stage > 0:
			_list(simulation.expedition)
			listed = true
	if not _leaving.is_empty():
		for i: int in mini(FREE_STEPS, _leaving.size()):
			var left: CharacterSprite = _leaving.pop_back()
			left.free()
	elif not listed and not _due.is_empty():
		var monster: Combatant = _due.pop_back()
		var sprite: CharacterSprite = CharacterSprite.for_monster_ahead(monster.def_id)
		if sprite != null:
			_made[monster.id] = sprite
			_made_of[monster.id] = monster.def_id
		return sprite
	return null


## The sprite made ahead for [param monster], now the caller's, or null if none was.
func take(monster: Combatant) -> CharacterSprite:
	var sprite: CharacterSprite = _made.get(monster.id, null)
	if sprite == null:
		return null
	_made.erase(monster.id)
	if _made_of[monster.id] != monster.def_id:
		sprite.free()  # the id was handed to another kind of monster
		return null
	taken += 1
	CharacterSprite.count_in(sprite)
	return sprite


## Takes [param sprite], out of the tree and no longer anyone's, to free in a later sync.
func leave(sprite: CharacterSprite) -> void:
	_leaving.append(sprite)


## Frees everything kept: the sprites made ahead and those that have left.
func clear() -> void:
	_forget()
	for sprite: CharacterSprite in _leaving:
		sprite.free()
	_leaving.clear()


func _forget() -> void:
	for id: int in _made:
		_made[id].free()
	_made.clear()
	_made_of.clear()
	_due.clear()
	_stage = 0


## Lists the monsters waiting on the stage, last first, so they are made in the order the world
## adds them.
func _list(run: Expedition) -> void:
	var level: LabyrinthLevel = _maze.level(_stage)
	for chamber: int in level.chambers.size():
		if run.chambers.is_populated(_stage, chamber):
			_due.append_array(run.chambers.monsters_in(_stage, chamber))
	_due.reverse()

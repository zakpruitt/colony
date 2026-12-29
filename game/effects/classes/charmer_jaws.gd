class_name CharmerJaws
extends RefCounted
## The jaws of the Charmer's snake as they close over whoever it bites, for every look in which it
## does: open they come from above and below, and shut they are seen for a moment. Or its two fangs,
## as long as its victim is high, which come down from above ([member long]).

## The upper one: `m` its gums and `w` its teeth. The lower one is the same upside down.
const JAW: Array[String] = ["..mmmmmmm..", ".mm.....mm.", ".ww.w.w.ww.", "..w.....w.."]
## The long fangs, `s` their shaded side and `#` a black edge, by which they are seen over the white
## of a hit.
const LONG: Array[String] = [
	"..mmmmmmmmm..",
	".mmm#####mmm.",
	"#www#...#wws#",
	"#wws#...#wws#",
	"#wws#...#wws#",
	".#ww#...#ws#.",
	".#ws#...#ws#.",
	".#ws#...#ws#.",
	".#ws#...#ws#.",
	"..#w#...#w#..",
	"..#w#...#w#..",
	"..#w#...#w#..",
	"...#.....#...",
]
## How far each is from the middle, wide open, and the long ones; the seconds they close in, and are
## seen shut for, the long ones once the white of the hit is gone; from which share of that on half
## of their pixels are gone; and how far under the middle the points of the long ones go.
const GAPE: float = 8.0
const LONG_GAPE: float = 14.0
const SNAPS: float = 0.1
const SHUT: float = 0.16
const LONG_SHUT: float = 0.28
const THINS: float = 0.6
const SINKS: float = 3.0

## Whether it has its long fangs out.
var long: bool = false
## Whether they are going.
var _thin: bool = false

## The look that holds this, weakly, so neither keeps the other alive.
var _held_by: WeakRef
var _colours: Dictionary[String, Color] = {}


func _init(look: CharmerLook) -> void:
	_held_by = weakref(look)


## Has them painted in [param worn]'s colours, their black [param dark].
func dress(worn: DeepglowTone, dark: Color) -> void:
	_colours = {"m": worn.colour, "w": Color.WHITE, "s": worn.hot, "#": dark}


## Draws them over one that is bitten at [param at], [param open] of the way open, from 0 to 1, and
## nothing of them lower than row [param floor_at].
func draw(at: Vector2, open: float, floor_at: float = INF) -> void:
	var ink: CharmerInk = _look().ink
	var middle: Vector2 = at.round()
	ink.clear()
	if long:
		_lay(ink, LONG, middle + Vector2(0.0, SINKS - LONG.size() + 1.0 - LONG_GAPE * open), 1.0)
	else:
		var off: float = roundf(GAPE * open)
		var under: float = minf(middle.y + JAW.size() - 1.0 + off, floor_at)
		_lay(ink, JAW, middle - Vector2(0.0, JAW.size() + off), 1.0)
		_lay(ink, JAW, Vector2(middle.x, under), -1.0)
	ink.draw_on(_look().drawer)


## Draws them closing over everyone that [param bite] of fighter [param user]'s, used on fighter
## [param target], is about to reach in [param left] seconds.
func draw_closing(bite: AbilityEffect, user: int, target: int, left: float) -> void:
	if left >= SNAPS:
		return
	var look: CharmerLook = _look()
	for enemy: Combatant in look.enemies():
		if look.would_reach(bite, user, target, enemy.id):
			var open: float = clampf(left / SNAPS, 0.0, 1.0)
			draw(look.seen_middle(enemy.id), open, look.foot_row(enemy.id))


## Draws them shut over each of [param those], [param since] seconds after they were bitten.
func draw_shut(those: CharmerLook.Reached, since: float) -> void:
	var lasts: float = LONG_SHUT if long else SHUT
	if since >= lasts:
		return
	_thin = since > THINS * lasts
	for i: int in those.ids.size():
		draw(_look().struck_at(those, i), 0.0)
	_thin = false


## Lays [param rows], the middle of the first at [param at] and the others under it, or over it for
## a [param down] of -1.
func _lay(ink: CharmerInk, rows: Array[String], at: Vector2, down: float) -> void:
	at = at.round()
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if row[x] != "." and not (_thin and (x + y) % 2 == 0):
				ink.put(at + Vector2(x - row.length() / 2, y * down), _colours[row[x]])


func _look() -> CharmerLook:
	return _held_by.get_ref() as CharmerLook

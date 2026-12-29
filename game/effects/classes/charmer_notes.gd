class_name CharmerNotes
extends RefCounted
## The notes of the Charmer's flute, a letter a pixel: `o` in the note's own colour, `h` its bright
## end. Each is at the pixel in the middle of its lowest row.

const PLAIN: Array[String] = [".hh", ".o.", ".o.", "oo."]
## One that is off key: its stem is bent.
const BENT: Array[String] = ["..hh", "..o.", ".oo.", ".o..", "ooo."]
## A long, low one: its head is empty.
const LONG: Array[String] = ["...h", "...o", "...o", ".ooo", "o..o", ".oo."]


## Lays [param rows] in [param ink] at [param at], in [param colour] with its end [param bright].
static func lay(
	ink: CharmerInk, rows: Array[String], at: Vector2, colour: Color, bright: Color
) -> void:
	at = at.round()
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if row[x] != ".":
				var spot := Vector2(x - row.length() / 2, y - rows.size() + 1)
				ink.put(at + spot, bright if row[x] == "h" else colour)

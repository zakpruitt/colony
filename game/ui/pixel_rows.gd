class_name PixelRows
extends RefCounted
## Small pictures of one colour written in a script as rows of text, [code]#[/code] for a pixel
## drawn (a tick, a skull, a shield): what a panel paints for itself that has no sheet. Static
## functions only; a picture two panels show is kept here.

const SHIELD: Array[String] = [
	"....#....",
	"..#####..",
	"#########",
	"#...#...#",
	"#...#...#",
	".#..#..#.",
	"..#.#.#..",
	"...###...",
	"....#...."
]


## Draws [param rows] on [param canvas] in [param colour], their top left at [param at] and each
## [code]#[/code] [param dot] pixels wide and tall.
static func draw(
	canvas: CanvasItem, rows: Array[String], at: Vector2, colour: Color, dot: float = 1.0
) -> void:
	for y: int in rows.size():
		var row: String = rows[y]
		var x: int = row.find("#")
		while x >= 0:
			var run: int = 1
			while x + run < row.length() and row[x + run] == "#":
				run += 1
			canvas.draw_rect(Rect2(at + Vector2(x, y) * dot, Vector2(run, 1) * dot), colour)
			x = row.find("#", x + run)


## As [method draw], over a shadow of them in the plate's fill [param down] pixels lower.
static func draw_raised(
	canvas: CanvasItem,
	rows: Array[String],
	at: Vector2,
	colour: Color,
	dot: float = 1.0,
	down: float = 1.0
) -> void:
	draw(canvas, rows, at + Vector2(0.0, down), UiColours.colour(UiColours.FILL), dot)
	draw(canvas, rows, at, colour, dot)


## The room [param rows] take with a pixel to each.
static func room(rows: Array[String]) -> Vector2:
	return Vector2(rows[0].length(), rows.size())

class_name CampRankPlate
extends Control
## The Camp's rank ([CampRank]) at the scene's top left: its name, what it gives every hero and
## a bar to the next, which glints as something new counts while it shows. Its own dark plate keeps
## the stars and the Beacon behind it out of its words.

## As wide as the longest name and what it gives ask, no wider: in the least scene the head of a
## hero by the left tent comes up beside it.
const WIDE: float = 132.0
const TALL: float = 24.0
const BAR_TALL: int = 3
const PAD: float = 6.0
## Seconds between two looks at what stands in the camp.
const LOOK_EVERY: float = 0.25
## What the rank gives; nothing is said at the first, which gives none.
const GIVES: String = "+%d%% XP"
## What the next rank still asks: how many more, its name, what it gives, and everything
## [method CampRank.points] counts: most ranks bought move nothing.
const NEXT: String = (
	"%d more for %s (%d%%): an upgrade's or building's first, middle and last rank,"
	+ " a workshop's level or new look, a great work's stage, a hero recruited, a pet found"
	+ " and a guardian beaten each count."
)

var title: Label
var gives_label: Label
var bar: UiBar
## The rank shown, from 0; -1 before the first look.
var rank: int = -1

var _simulation: Simulation
var _whole: int = 0
var _has: int = -1
var _since: float = 0.0


func _init() -> void:
	name = "RankPlate"
	mouse_filter = Control.MOUSE_FILTER_PASS
	size = Vector2(WIDE, TALL)
	title = WindowText.label("Rank", "", UiColours.BONE, true)
	title.position = Vector2(PAD, CampTile.WORDS_TOP)
	add_child(title)
	gives_label = WindowText.label("Gives", "", UiColours.SOFT)
	add_child(gives_label)
	bar = UiBar.new(UiColours.GOLD, &"", BAR_TALL)
	bar.position = Vector2(PAD, CampTile.BAR_TOP)
	bar.size = Vector2(WIDE - 2.0 * PAD, BAR_TALL)
	add_child(bar)


func setup(simulation: Simulation) -> void:
	_simulation = simulation
	_whole = CampRank.most()


func add_tips(tips: UiTip) -> void:
	tips.attach(self, _tip_line, "The Camp's rank")


## Shows the rank as the simulation has it now.
func refresh() -> void:
	var has: int = CampRank.points(_simulation)
	if has == _has:
		return
	var grew: bool = _has >= 0 and has > _has
	_has = has
	rank = CampRank.rank_of(has, _whole)
	WindowText.set_text(title, CampRank.NAMES[rank])
	WindowText.set_text(gives_label, GIVES % _per_cent(rank) if rank > 0 else "")
	gives_label.position = Vector2(WIDE - PAD - WindowText.ink(gives_label), CampTile.WORDS_TOP)
	bar.fraction = CampRank.share(has, _whole)
	if grew:
		bar.glint()


## Looks again every [constant LOOK_EVERY] seconds. The scene calls it only while the Camp is open.
func advance(delta: float) -> void:
	_since += delta
	if _since >= LOOK_EVERY:
		_since = 0.0
		refresh()


## The Camp opens: what was built while it was closed shows at once, with no glint.
func opened() -> void:
	_has = -1
	refresh()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiColours.colour(UiColours.EDGE))
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), UiColours.colour(UiColours.FILL))


func _tip_line() -> String:
	var said: String = "Rank %d of %d." % [rank + 1, CampRank.NAMES.size()]
	if rank > 0:
		said += " Every hero earns %d%% more XP." % _per_cent(rank)
	if rank >= CampRank.NAMES.size() - 1:
		return said
	var short: int = CampRank.needs(rank + 1, _whole) - _has
	return "%s %s" % [said, NEXT % [short, CampRank.NAMES[rank + 1], _per_cent(rank + 1)]]


static func _per_cent(of_rank: int) -> int:
	return roundi(CampRank.xp_bonus(of_rank) * 100.0)

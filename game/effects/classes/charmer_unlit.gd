class_name CharmerUnlit
extends DrawerCanvas
## The canvas of what the Charmer's looks show that gives no light ([method CharmerLook.unlit]):
## its snake grown big. In a glow of its own, so much of its colour would turn the black between its
## bands grey and brown. It lies right under what its parent draws, over the figures or behind them.
## In the picture of what glows ([WorldGlow]) a stand-in lies there, black all over, which keeps
## back the light of whatever the snake hides.
##
## It is drawn anew only when something comes to it or goes, or a snake has been laid anew.

var _drawer: CharmerDrawer
## Whether it is the one behind the figures.
var _behind: bool = false
var _stand_in := Node2D.new()
## How often a snake had been laid when this last drew, and how many acts had something on it.
var _drawn_as: Vector2i = Vector2i.ZERO


## Call once, as [param by] is set up: it lies under [param parent]'s own drawing from then on,
## [param behind] the figures or over them.
func lie_under(by: CharmerDrawer, parent: DrawerCanvas, behind: bool) -> void:
	_drawer = by
	_behind = behind
	_world = by.world()
	name = "Unlit"
	show_behind_parent = true
	_stand_in.name = "Dark"
	_stand_in.show_behind_parent = true
	_stand_in.visibility_layer = WorldGlow.LAYER
	_stand_in.draw.connect(_draw_stand_in)
	parent.add_child(self)
	parent.add_child(_stand_in)


## The drawer has drawn: so does this, if what it shows is not what it showed.
func follow() -> void:
	var shows := Vector2i(_drawer.times_laid(), 0)
	for act: ClassDrawer.Act in _drawer._acts:
		shows.y += 1 if _ink_of(act) != null else 0
	if shows != _drawn_as or _drawer.recording:
		_drawn_as = shows
		queue_redraw()
		_stand_in.queue_redraw()


func _draw() -> void:
	recording = _drawer.recording
	recorded.clear()
	for act: ClassDrawer.Act in _drawer._acts:
		var ink: CharmerInk = _ink_of(act)
		if ink != null:
			ink.draw_on(self)
	_drawer.note_under(recorded)


func _draw_stand_in() -> void:
	for act: ClassDrawer.Act in _drawer._acts:
		var ink: CharmerInk = _ink_of(act)
		if ink != null:
			ink.draw_in(_stand_in, Color.BLACK)


func _ink_of(act: ClassDrawer.Act) -> CharmerInk:
	var look: CharmerLook = act.shown_by as CharmerLook
	return look.unlit(act, _behind) if look != null else null

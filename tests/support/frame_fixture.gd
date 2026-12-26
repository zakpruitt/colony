class_name FrameFixture
extends MainFixture
## A test of the frame of the screen (the place panel, the purse, the boss bar, the heroes'
## frames): the main scene with the effects of combat moved on with the HUD, a guardian's fight in
## it, what a piece paints, and what is drawn over what.

const STRONG_LEVEL: int = 30
const ROOMS: Array[Vector2i] = [Vector2i(960, 540), Vector2i(1280, 720)]
## Window sizes giving each pairing of world and UI scale: 1 and 1, 3 and 2, 4 and 2.
const WINDOWS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const WIKI: String = "res://docs/wiki/index.html"


## The effects of combat move on with the HUD.
func _init() -> void:
	_frame_parts = [&"effects", &"hud"]


# --- Helpers -------------------------------------------------------------------


## A guardian fight under way in [param main], strong enough heroes to last.
func _guardian_fight(main: Main) -> bool:
	before_guardian(main.simulation, Expedition.GUARDIAN_EVERY)
	raise_party(main.simulation, STRONG_LEVEL)
	return _until(main, func() -> bool: return main.hud.boss_bar.is_showing())


## A main scene in a guardian's fight, the bar come to rest: [null] when the fight never began.
func _in_fight(room: Vector2i = ROOM_SMALL) -> Main:
	var main: Main = _main(room)
	if not _guardian_fight(main):
		return null
	main.hud.boss_bar.catch_up()
	main.hud.advance(STEP)
	return main


## What [param piece] paints when it is next drawn, each stroke as [rect, colour]: what else
## waited to be drawn is drawn first, unrecorded.
func _strokes_of(piece: CanvasItem) -> Array[Array]:
	await _frames()
	UiBar.painted.clear()
	UiBar.painted_colours.clear()
	UiBar.recording = true
	piece.queue_redraw()
	await _frames()
	UiBar.recording = false
	var strokes: Array[Array] = []
	for i: int in UiBar.painted.size():
		strokes.append([UiBar.painted[i], UiBar.painted_colours[i]])
	UiBar.painted.clear()
	UiBar.painted_colours.clear()
	return strokes


## The strokes of [param strokes] in [param colour].
func _in_colour(strokes: Array[Array], colour: Color) -> Array[Array]:
	var found: Array[Array] = []
	for stroke: Array in strokes:
		var painted: Color = stroke[1]
		if painted == colour:
			found.append(stroke)
	return found


## The pieces of the frame, by name.
func _pieces(main: Main) -> Dictionary[String, Control]:
	var hud: Hud = main.hud
	var pieces: Dictionary[String, Control] = {
		"place panel": hud.place_panel,
		"purse": hud.purse,
	}
	if hud.boss_bar.visible:
		pieces["boss bar"] = hud.boss_bar
	for frame: HeroFrameView in hud.frames:
		pieces[String(frame.name)] = frame
	return pieces


## Where [param node], a node of the world's viewport, is on the UI layer, in UI pixels.
func _on_ui(main: Main, node: CanvasItem) -> Vector2:
	return main.ui.world_to_ui(node.get_global_transform_with_canvas().origin)


## Where [param node], a thing flying to the frame, is going, on the UI layer in UI pixels:
## [param target] is its own goal, in the world pixels its place is in. It is put exactly there
## the frame it arrives, and is gone with it.
func _goal_on_ui(main: Main, node: Node2D, target: Callable) -> Vector2:
	var goal: Vector2 = target.call()
	var parent: CanvasItem = node.get_parent() as CanvasItem
	return main.ui.world_to_ui(parent.get_global_transform_with_canvas() * goal)


## The names of what on [param layer] draws over [param item]: anything later in the draw order
## (the tree's, or a higher z) whose rectangle meets [param item]'s.
func _drawn_over(layer: CanvasLayer, item: Control) -> Array[String]:
	var order: Array[CanvasItem] = []
	_in_draw_order(layer, order)
	var box: Rect2 = item.get_global_rect()
	var over: Array[String] = []
	var after: bool = false
	for other: CanvasItem in order:
		if other == item:
			after = true
			continue
		if item.is_ancestor_of(other) or other.is_ancestor_of(item):
			continue
		if not other.is_visible_in_tree():
			continue
		var later: bool = _z_of(other) > _z_of(item) or (after and _z_of(other) == _z_of(item))
		var control: Control = other as Control
		var rect: Rect2 = control.get_global_rect() if control != null else box
		if later and rect.intersects(box) and rect.has_area():
			over.append(String(other.get_path()))
	return over


func _in_draw_order(node: Node, order: Array[CanvasItem]) -> void:
	for child: Node in node.get_children():
		if child is CanvasItem:
			order.append(child as CanvasItem)
		_in_draw_order(child, order)


func _z_of(item: CanvasItem) -> int:
	var z: int = 0
	var at: Node = item
	while at is CanvasItem:
		var canvas_item: CanvasItem = at as CanvasItem
		z += canvas_item.z_index
		if not canvas_item.z_as_relative:
			break
		at = at.get_parent()
	return z


## The emitted events go to the world's listeners stamped with the current tick, so they are recent.
func _emit(main: Main, kind: SimEvent.Kind, source: int, target: int, amount: int) -> void:
	main.world.sim_event.emit(SimEvent.new(kind, main.simulation.tick, source, target, amount))


## The rectangle [param label]'s text inks, in UI pixels.
func _ink(label: Label) -> Rect2:
	var bold: bool = label.get_theme_font(&"font") == UiText.font(true)
	var scale: float = float(label.get_theme_font_size(&"font_size")) / float(UiText.SIZE)
	var width: float = (UiText.width(label.text, bold) - UiText.SPACING) * scale
	var at: Vector2 = label.get_global_rect().position
	return Rect2(at, Vector2(width, UiText.LINE_HEIGHT * scale))


## Rests the real mouse on [param control] (on the UI layer) until its tip shows, and returns the
## tip's sentences ("" if none came).
func _rest_on(main: Main, control: Control) -> String:
	var tip: UiTip = main.hud.frame_tip
	mouse_move(Vector2(-50, -50))
	main.hud.advance(UiTip.WARM_SECONDS + STEP)  # cold again: the tip before is no longer warm
	mouse_move(main.ui.ui_to_world(control.get_global_rect().get_center()))
	main.hud.advance(UiTip.DELAY / 2.0)
	assert_eq(tip.shown_text(), "", "%s: nothing before its rest" % control.name)
	main.hud.advance(0.25)
	return tip.shown_text()


## A control over the whole world that records every press reaching it, in world pixels.
func _probe(main: Main, heard: Array[Vector2]) -> Control:
	var probe := Control.new()
	probe.size = HudFrame.SCREEN
	probe.mouse_filter = Control.MOUSE_FILTER_STOP
	probe.gui_input.connect(
		func(event: InputEvent) -> void:
			var button_press: InputEventMouseButton = event as InputEventMouseButton
			if button_press != null and button_press.pressed:
				heard.append(button_press.position)
	)
	main.hud.add_child(probe)
	return probe


## The main scene in [param room] with the frame at its fullest: 9.9M gold and 99.9k of every
## resource, counted up in the purse, and a guardian's fight.
func _fullest(room: Vector2i) -> Main:
	var main: Main = _main(room)
	main.simulation.party.gold = 9_900_000
	main.hud.advance(STEP)
	main.effects.coin_collected.emit(9_900_000)
	for id: StringName in Content.resource_ids():
		main.simulation.party.set_resource(id, 99_900)
	main.hud.purse.catch_up()
	assert_true(_guardian_fight(main), "%s: a guardian fight" % room)
	main.hud.advance(STEP)
	return main


## The main scene shown again after half a minute of a level 6 party's fights and pushing on that no
## frame showed: the frame catches up on all of it at once.
func _caught_up() -> Main:
	var main: Main = _main()
	raise_party(main.simulation, 6)
	main.simulation.set_auto_push(true)
	assert_not_null(_into_fight(main), "a fight")
	for i: int in 300:
		main.simulation.step()
	main.world.sync(STEP)
	main.effects.advance(STEP)
	main.hud.advance(STEP)
	return main

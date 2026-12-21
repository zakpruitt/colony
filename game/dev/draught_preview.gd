extends Node
## A development scene: the game with the apothecary built and the draughts on show. Every
## [constant PHASE] seconds it moves on to the next of four looks, so a shot each phase shows
## each: the Camp's Works tab on the Draughts panel with none poured; the keen draught running
## and the stout draught's button asking; the store short of every price; and the Camp shut, the
## wise draught in its last minutes on the place plate and its motes at the party's feet.
##
## Run it with [code]godot --path . res://game/dev/draught_preview.tscn[/code], or shoot it with
## [code]python tools/dev.py shot --scene=res://game/dev/draught_preview.tscn --seconds=2
## --count=4[/code] (add [code]--ui-room=960x540[/code] for the small room).

## Seconds each look stays.
const PHASE: float = 2.0
const APOTHECARY: StringName = &"apothecary"
const TONIC: StringName = &"tonic"
## A batch's ticks left: longer than the preview runs.
const BREWING_TICKS: int = 1_000_000
## Tonics in store: enough for each draught, then short of every one.
const PLENTY: int = 15
const SHORT: int = 2
## Real seconds left of the draught running in the second and the last looks.
const KEEN_LEFT: float = 72.0 * 60.0
const WISE_LEFT: float = 9.0 * 60.0
const NO_SAVE_PATH: StringName = &"user://draught_preview_no_save_%d.json"

var main: Main
var _time: float = 0.0
var _look: int = -1


func _ready() -> void:
	main = (load("res://game/main.tscn") as PackedScene).instantiate() as Main
	main.name = "Main"
	# A store on a file that does not exist makes Main start a new game rather than load the
	# player's; it is dropped before Main could ever write.
	main.save_store = SaveStore.new(String(NO_SAVE_PATH) % OS.get_process_id())
	add_child(main)
	main.save_store = null
	var sim: Simulation = main.simulation
	sim.expedition.travel.open[&"old_crypt"] = true
	sim.works.restore_workshop(APOTHECARY, 1, 1, BREWING_TICKS, 0)


func _process(delta: float) -> void:
	_time += delta
	var look: int = mini(int(_time / PHASE), 3)
	if look == _look:
		return
	_look = look
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	sim.works.restore_material(TONIC, SHORT if look == 2 else PLENTY)
	if look == 0:
		sim.draughts.restore(&"", 0)
	elif look == 1:
		sim.draughts.restore(&"keen_draught", GamePace.ticks_in(KEEN_LEFT))
	elif look == 3:
		sim.draughts.restore(&"wise_draught", GamePace.ticks_in(WISE_LEFT))
	if look == 3:
		main.ui.windows.close_window(ShopWindow.ID)
		return
	if look == 0:
		main.ui.windows.open_window(ShopWindow.ID)
		shop.show_work(DraughtsPanel.ID)
	shop.advance(0.0)
	if look == 1:
		shop.works.draughts_panel().pour_buttons[1].pressed.emit()

class_name CampRoundButton
extends Control
## The button that makes the camp's round ([CampRound]), at the right end of the Camp's row of tabs
## whichever tab shows. It shows only while there is something to collect or someone to send. Its
## room is this holder's, always laid out, so the row stays put as it comes and goes, and it keeps
## its size, which a button would take from its words as it enters the tree.

## UI pixels across: room for either of its words.
const WIDE: float = 92.0
const TIPS: Dictionary[String, String] = {
	CampRound.COLLECT: "Collects every hero back from a trip and hands in every request done.",
	CampRound.AGAIN: "Sends each hero at Camp back on the trip it last came home from.",
}

var button := UiButton.new(CampRound.COLLECT)
var trips: CampRound

var _simulation: Simulation


func _init() -> void:
	name = "Round"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDE, UiTheme.BUTTON_HEIGHT)
	button.name = "RoundButton"
	button.visible = false
	add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func setup(simulation: Simulation) -> void:
	_simulation = simulation
	trips = CampRound.new(simulation)
	button.pressed.connect(trips.go)


func add_tips(tips: UiTip) -> void:
	tips.attach(button, func() -> String: return TIPS[button.text])


## Brings the button up to date with the simulation. Called every frame the Camp is open.
func refresh() -> void:
	var waiting: bool = trips.waiting() > 0
	var words: String = trips.words()
	if button.text != words:
		button.text = words
	button.offers = waiting
	var does: bool = waiting or words == CampRound.AGAIN
	if button.visible != does:
		button.visible = does

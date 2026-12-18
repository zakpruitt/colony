class_name WitchDoctorDrawer
extends ClassDrawer
## The looks of the Witch Doctor's abilities: smoke and props, spirits, a doll and pins, a coil of
## smoke and a great skull. Each ability's look is a [WitchDoctorLook] of its own
## ([WitchDoctorHexSwarm], [WitchDoctorPinprick], [WitchDoctorSoulSiphon], [WitchDoctorBigJuju]),
## which this hands the ability's events and acts to; here is what the four share: where a
## fighter's head and middle are, where the Witch Doctor's staff is and the drawer's randomness.
## Each look turns its stamps into runs as it is made, with the drawer.
##
## A later landing is drawn only if it reached someone: its [LandingBook] keeps the landings
## heard in a sync, whom each reached (and where each stood, so a look can draw over one the
## landing killed), and hands each on as the sync settles ([method advance]) or the fight ends
## ([method fight_over]), whichever is first. A fight's end ends what waits on it, but what is
## under way plays out (a wave, a halo, a curse ring, motes).

## Where the head of the Witch Doctor's skull staff is from its feet, toward its facing and up.
const STAFF: Vector2 = Vector2(7, -27)

## How many later landings that reached someone have been handed to the looks.
var _handed: int = 0


func _init() -> void:
	_book_asks_middles = true
	add_look(WitchDoctorHexSwarm.ID, WitchDoctorHexSwarm.new(self))
	add_look(WitchDoctorPinprick.ID, WitchDoctorPinprick.new(self))
	add_look(WitchDoctorSoulSiphon.ID, WitchDoctorSoulSiphon.new(self))
	add_look(WitchDoctorBigJuju.ID, WitchDoctorBigJuju.new(self))


func _draw_act(act: Act) -> void:
	super(act)
	WitchDoctorLook.Pulse.show(self, act)


func class_id() -> StringName:
	return &"witch_doctor"


# --- For the looks ------------------------------------------------------------


## How many later landings that reached someone have been drawn since the drawer was made.
func landings_drawn() -> int:
	return _handed


## Where the skull at the head of the staff of a Witch Doctor standing at [param feet], facing
## [param facing], is.
static func staff_head(feet: Vector2, facing: float) -> Vector2:
	return feet + Vector2(STAFF.x * facing, STAFF.y)


# --- Inside -------------------------------------------------------------------

# --- Inside -------------------------------------------------------------------


## Counts the landing handed to its look.
func _hand_on(landing: SimEvent, effect: AbilityEffect) -> void:
	super(landing, effect)
	_handed += 1

class_name MageDrawer
extends ClassDrawer
## The looks of the Mage's abilities: starlight, thin lines, four-pointed stars and rings. Each
## ability's look is a [MageLook] of its own ([MageLance], [MageComet], [MageDarts], [MageRift]),
## which this hands the ability's events and acts to; here is what the four share: where the orb
## at the staff's tip is, and its stars and flashes.
##
## A later landing is drawn only if it reached someone: its [LandingBook] keeps the landings
## heard in a sync, whom each reached and the Mage's own shots due, and hands each on as the sync
## settles ([method advance]) or the fight ends ([method fight_over]), whichever is first. A
## fight's end ends what waits on it, but what is under way plays out (a beam, a comet in the
## air, a dart in the air, a cross).

## Where the orb at the staff's tip is, from the feet, toward the Mage's facing.
const ORB: Vector2 = Vector2(5, -29)


func _init() -> void:
	add_look(MageLance.ID, MageLance.new(self))
	add_look(MageComet.ID, MageComet.new(self))
	add_look(MageDarts.ID, MageDarts.new(self))
	add_look(MageRift.ID, MageRift.new(self))


func class_id() -> StringName:
	return &"mage"


# --- For the looks ------------------------------------------------------------


## The orb at the staff's tip of a Mage standing at [param feet], facing [param facing].
static func orb(feet: Vector2, facing: float) -> Vector2:
	return feet + Vector2(ORB.x * facing, ORB.y)


## A small star at [param at]: a white middle and arms of [param arm] pixels in [param colour]
## (0 for the middle alone).
func star(at: Vector2, arm: int, colour: Color) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	if arm > 0:
		px_rect(Rect2i(x - arm, y, arm * 2 + 1, 1), colour)
		px_rect(Rect2i(x, y - arm, 1, arm * 2 + 1), colour)
	_put(x, y, Color.WHITE)


## A four-pointed flash at [param at]: white arms [param long] pixels out level and upright (the
## lower one stopping above the floor), arms of [param colour] [param short] out on the slants,
## [param thick] rows wide (1 or 3).
func flash(at: Vector2, long: float, short: float, colour: Color, thick: int = 1) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	var arm: int = roundi(long)
	if arm <= 0:
		return
	var low: int = mini(y + arm, roundi(_floor()) - 1)
	var half: int = 1 if thick >= 3 else 0
	px_rect(Rect2i(x - arm, y - half, arm * 2 + 1, half * 2 + 1), Color.WHITE)
	px_rect(Rect2i(x - half, y - arm, half * 2 + 1, maxi(low - (y - arm) + 1, 1)), Color.WHITE)
	var slant: int = roundi(short)
	for i: int in range(1, slant + 1):
		_put(x - i, y - i, colour)
		_put(x + i, y - i, colour)
		if y + i < low:
			_put(x - i, y + i, colour)
			_put(x + i, y + i, colour)

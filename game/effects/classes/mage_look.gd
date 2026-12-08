class_name MageLook
extends AbilityLook
## The look of one of the Mage's abilities: what [MageDrawer] hands the ability's events and acts
## to. It begins a few acts a use through [member drawer], works out once as each begins
## whatever of its shape does not change (kept with [method MageDrawer.keep]), and draws them
## with the drawer's runs.

## Ticks a look waiting on a landing is kept past the tick that landing is due on, so its last
## landing (heard after its tick ran) is drawn before the look ends.
const PAST_LAST: int = 3
## Seconds a four-pointed flash's arms take to shrink away.
const FLASH_LIFE: float = 0.35

var drawer: MageDrawer


func _init(by: MageDrawer) -> void:
	drawer = by


## The colours of the class.
func tone() -> DeepglowTone:
	return drawer.tone()


## A four-pointed flash [param since] seconds old at [param at], its arms [param long] pixels at
## first, shrinking over [constant FLASH_LIFE].
func flash_at(at: Vector2, since: float, long: float) -> void:
	if since < 0.0 or since >= FLASH_LIFE:
		return
	var share: float = since / FLASH_LIFE
	var arm: float = 1.0 + (long - 1.0) * (1.0 - share)
	drawer.flash(at, arm, arm * 0.45, tone().colour, 3 if share < 0.35 else 1)

class_name HeroFrameShown
extends RefCounted
## What a [HeroFrameView] shows now: its bars as eased, whether its hero is low, hit, down or
## levelling, and the colours its draw paints in. The view owns what eases, flashes and pulses
## and moves it on in [method HeroFrameView.refresh]; this reads it there, keeps no copy of it
## and builds no node.

var _view: HeroFrameView


## What [param view] shows.
func _init(view: HeroFrameView) -> void:
	_view = view


## The part of the icon sheet shown: the hero's class, or [code]skull[/code] while dead.
func icon_part() -> StringName:
	return _view._icon_part


## The health bar's fraction as drawn this frame.
func shown_health() -> float:
	return _view._health.value


## True while a living hero's health is at or under [constant HeroFrameView.LOW_AT]: the bar
## and the level blink.
func is_low() -> bool:
	return not _view._dead and _view._health.value <= HeroFrameView.LOW_AT


## The health bar's colour now: the class's at any health, dimmed in the dim half of a low
## hero's blink; [code]soft[/code] while the party recovers, [code]faint[/code] for a hero down.
func health_color() -> Color:
	if _view.recovering:
		return UiColours.colour(UiColours.SOFT)
	if _view._dead:
		return UiColours.colour(UiColours.FAINT)
	if is_low():
		return FramePiece.blinking(_view._tint, UiColours.MID)
	return UiColours.colour(_view._tint)


## The XP bar's fraction as drawn this frame.
func shown_xp() -> float:
	return _view._xp.value


## Seconds of hit flash left; 0 when not flashing.
func flash() -> float:
	return _view._flash


## True while the hero is dead.
func is_dimmed() -> bool:
	return _view._dead


## Seconds of level pulse left; 0 when not pulsing.
func level_pulse() -> float:
	return _view._pulse


## The colour of the frame's border now: white in a hit's flash, grey for a hero down, the
## class's while the hero's window is open, else a panel's.
func edge_colour() -> Color:
	if _view._flash > 0.0:
		return UiColours.colour(UiColours.WHITE)
	if _view._dead:
		return UiColours.colour(UiColours.FAINT)
	if _view.marked:
		return UiColours.colour(_view._tint)
	return UiColours.colour(UiColours.EDGE)


## The frame's fill: a panel's, whatever happens to the hero.
func fill_colour() -> Color:
	return UiColours.colour(UiColours.FILL)


## The fill of the portrait's box now (a hit flashes it white), or with [param border] its
## border: the class's colour over a panel's border, plain for a hero down.
func box_colour(border: bool = false) -> Color:
	if border:
		if _view._dead:
			return UiColours.colour(UiColours.EDGE)
		return UiColours.over(_view._tint, HeroFrameView.BOX_EDGE_SHARE, UiColours.EDGE)
	if _view._flash > 0.0:
		return UiColours.over(UiColours.WHITE, HeroFrameView.FLASH_SHARE, UiColours.MID)
	return UiColours.colour(UiColours.MID)

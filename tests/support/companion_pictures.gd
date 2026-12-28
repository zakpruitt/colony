class_name CompanionPictures
extends RefCounted
## What a hero's companion ([HeroCompanion]) shows and would draw now, class by class, for a test to
## hold: headless Godot draws no pixels.

## By class, what its companion lays its pixels in: a [PixelInk] or a [PixelTube] each, or a list.
const INKS: Dictionary[StringName, Array] = {
	&"shellback": [&"stalks", &"slime"],
	&"charmer": [&"neck", &"face", &"tail"],
	&"enforcer": [&"ice"],
	&"clockmaker": [&"hand"],
	&"lamplighter": [&"flame"],
}


## What of [param sprite]'s companion goes out as its hero falls, by its name: true for each that is
## there now. Empty for a class whose companion stays, or that has none.
static func goes_out(sprite: CharacterSprite) -> Dictionary[String, bool]:
	var there: Dictionary[String, bool] = {}
	match sprite.look.hero_class:
		&"shellback":
			var snail: ShellbackCompanion = sprite.companion as ShellbackCompanion
			var out: float = maxf(snail.eye_out(0), snail.eye_out(1))
			there["an eye"] = out > ShellbackCompanion.EYE_FROM
			there["slime"] = not snail.slime.pixels().is_empty()
		&"reaper":
			var mist: ReaperCompanion = sprite.companion as ReaperCompanion
			there["mist"] = mist.thick > 0.0
			there["its bank"] = mist.is_visible_in_tree()
		&"enforcer":
			var rink: EnforcerCompanion = sprite.companion as EnforcerCompanion
			there["ice"] = not rink.ice.pixels().is_empty()
			there["the puck"] = rink._puck_canvas.is_visible_in_tree()
		&"lamplighter":
			var lamp: LamplighterCompanion = sprite.companion as LamplighterCompanion
			var heart := Vector2i(LamplighterCompanion.HEART[0])
			there["the moths"] = lamp._air.is_visible_in_tree()
			there["light on the floor"] = lamp.light != null
			there["the flame"] = lamp.flame.colour_at(heart) != lamp.tone.dim
		&"shepherd":
			var lamb: ShepherdCompanion = sprite.companion as ShepherdCompanion
			there["a lamb on its legs"] = lamb.stance != ShepherdCompanion.Stance.LYING
	return there


## All that [param sprite]'s companion would draw now: each pixel with its colour, or how the lamb
## stands. Empty for a class with none.
static func drawn_by(sprite: CharacterSprite) -> PackedStringArray:
	var said: PackedStringArray = []
	var lamb: ShepherdCompanion = sprite.companion as ShepherdCompanion
	if lamb != null:
		said.append("stance %d, %d up" % [lamb.stance, lamb.lift])
	for named: StringName in INKS.get(sprite.look.hero_class, []):
		var held: Variant = sprite.companion.get(named)
		var inks: Array = held if held is Array else [held]
		for ink: RefCounted in inks:
			var pixels: PackedVector2Array = ink.call(&"pixels")
			for pixel: Vector2 in pixels:
				said.append("%s: %s %s" % [named, pixel, ink.call(&"colour_at", Vector2i(pixel))])
	return said


## What is in one of [param now] and [param before] and not in the other.
static func apart(now: PackedStringArray, before: PackedStringArray) -> String:
	var said: PackedStringArray = []
	for pixel: String in now:
		if not before.has(pixel):
			said.append("now " + pixel)
	for pixel: String in before:
		if not now.has(pixel):
			said.append("no more " + pixel)
	return ", ".join(said)

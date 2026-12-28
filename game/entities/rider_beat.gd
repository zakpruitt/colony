class_name RiderBeat
extends RefCounted
## When what hangs on a hero moves on: its ribbon ([HeroCloth]), its idle extras ([HeroSparks]) and
## its companion ([HeroCompanion]). It moves in every frame its hero has moved in, turned or leant,
## and every [constant EVERY] while the hero only breathes: all of it is whole pixels that change a
## few times a second, so no eye misses the frames between, and it costs a hero standing in a fight
## half as much.

## Seconds from one move to the next: every other frame at 60 a second.
const EVERY: float = 0.03
## The classes whose ribbon and extras keep it: with a companion or a long ribbon they have more
## hanging on them than the others, whose ribbon and extras move every frame.
const CLASSES: Array[StringName] = [
	&"shellback",
	&"charmer",
	&"reaper",
	&"enforcer",
	&"lamplighter",
	&"clockmaker",
	&"druid",
	&"shepherd"
]
## What [method due] answers in a frame in which nothing moves.
const WAIT: float = -1.0

## Seconds since it last moved, and where its hero stood, faced and leant then.
var _waited: float = 0.0
var _stood: Transform2D = Transform2D(0.0, Vector2.INF)
var _faced: Transform2D
var _leant: Transform2D


## The beat of class [param class_id]'s ribbon and extras; null for one whose move every frame.
static func of(class_id: StringName) -> RiderBeat:
	return RiderBeat.new() if CLASSES.has(class_id) else null


## The seconds to move on by after a frame of [param delta], for what hangs on [param hero], whose
## figure is mirrored by [param mirror] and posed by [param rig]; [constant WAIT] for a frame it
## lets pass.
func due(hero: Node2D, mirror: Node2D, rig: Node2D, delta: float) -> float:
	_waited += delta
	var placed: Transform2D = hero.transform
	var faces: Transform2D = mirror.transform
	var leans: Transform2D = rig.transform
	if _waited < EVERY and placed == _stood and leans == _leant and faces == _faced:
		return WAIT
	_stood = placed
	_faced = faces
	_leant = leans
	var seconds: float = _waited
	_waited = 0.0
	return seconds

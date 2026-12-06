class_name DrawerMath
extends RefCounted
## The curves the class drawers' looks share: how a share of a move eases, and how an act that
## waited on the fight plays out once the fight is over. Static functions only.


## Lets [param act] play out to its age [param done] rather than wait on the fight; with nothing
## left to play, it ends with the fight.
static func play_out(act: ClassDrawer.Act, done: float) -> void:
	if act.age < done:
		act.end_tick = -1
		act.life = done
	else:
		act.end_tick = 0


## Eases [param share] (0 to 1) out: quick at first, slowing to a stop at 1.
static func ease_out(share: float) -> float:
	var left: float = 1.0 - clampf(share, 0.0, 1.0)
	return 1.0 - left * left

class_name StrikeFrame
extends RefCounted
## How a hero's strike stood in one frame of it, for a test to look back on
## ([method StrikeFixture._frames_of_a_strike]).

var stage: HeroStrike.Stage = HeroStrike.Stage.REST
## The share of its wind-up, of its way out or of its way back that was behind it.
var share: float = 0.0
## Where what it throws was; its hero's feet; the feet and the middle of the one it strikes; and the
## pixel of its hero's figure that the test follows.
var at: Vector2 = Vector2.ZERO
var from: Vector2 = Vector2.ZERO
var foot: Vector2 = Vector2.ZERO
var mark: Vector2 = Vector2.ZERO
var grip: Vector2 = Vector2.ZERO
## The pose the figure held, whether it was drawn, and how far from its place.
var pose: StringName = &""
var seen: bool = true
var aside: Vector2 = Vector2.ZERO
## Whether its companion was taken, and how many sparks flew.
var taken: bool = false
var sparks: int = 0


func _init(strike: HeroStrike, sprite: CharacterSprite, aside_by: Vector2, grips: Vector2) -> void:
	stage = strike.stage
	match stage:
		HeroStrike.Stage.WINDING:
			share = strike.gone_by(strike.began, strike.leaves)
		HeroStrike.Stage.OUT:
			share = strike.gone_by(strike.leaves, strike.lands)
		HeroStrike.Stage.BACK:
			share = strike.gone_by(strike.lands, strike.home)
	at = strike.at
	from = strike.from
	foot = strike.foot
	mark = strike.mark
	grip = grips
	pose = sprite.look.pose
	seen = (sprite.get_node("Mirror") as Node2D).visible
	aside = aside_by
	taken = sprite.companion != null and sprite.companion.taken
	sparks = strike.sparks()


## How far what it throws was from its hero's feet, the way it strikes.
func ahead() -> float:
	return (at.x - from.x) * signf(foot.x - from.x)

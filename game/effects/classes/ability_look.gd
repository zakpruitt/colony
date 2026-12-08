class_name AbilityLook
extends RefCounted
## The look of one ability: what its class's drawer hands the ability's events and acts to.
##
## A class's looks extend this, most through a base of the class's own (a [MageLook]) that holds
## the typed drawer and what that class's looks share. A look overrides the hooks it draws
## something for; the rest do nothing. It begins acts through its drawer
## ([method ClassDrawer.begin]), works out once as each begins whatever of its shape does not
## change (kept with [method ClassDrawer.keep]), and draws them from their age.


## The ability's wind-up begins ([param ability] as its user holds it).
func started(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## The ability is used ([param ability] as its user holds it).
func used(_event: SimEvent, _ability: AbilityDef) -> void:
	pass


## One of its later effects has landed and reached someone. [param augment] is the id of the
## augment that adds [param effect], or the ability's own id. Whom it reached is asked of the
## drawer while this runs ([method ClassDrawer.reached_count], [method ClassDrawer.reached],
## [method ClassDrawer.reached_at]).
func landed(_event: SimEvent, _effect: AbilityEffect, _augment: StringName) -> void:
	pass


## A blow or heal ([param event], a HIT or HEALED) was credited to the ability.
func struck(_event: SimEvent) -> void:
	pass


## A status of the ability's ([param event], a STATUS_BEGAN from its user) began, outside a later
## landing.
func status(_event: SimEvent) -> void:
	pass


## A later effect of the ability was laid ([param event], an EFFECT_LAID from its user, its
## [code]x[/code] where it will land).
func laid(_event: SimEvent) -> void:
	pass


## A status of the ability's ended ([param event], a STATUS_ENDED).
func status_ended(_event: SimEvent) -> void:
	pass


## [param act] has aged by [param delta] game seconds: the sparks it sheds.
func tick(_act: ClassDrawer.Act, _delta: float) -> void:
	pass


## The fight is over. An act that waits on it is let end with it (its end tick set to 0 or
## above); one under way is let play out (its end tick -1, its life to when it is done).
func ending(_act: ClassDrawer.Act) -> void:
	pass


## Draws [param act] as it is at its age.
func draw(_act: ClassDrawer.Act) -> void:
	pass

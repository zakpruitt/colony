class_name EnforcerLook
extends AbilityLook
## The look of one of the Enforcer's abilities: what [EnforcerDrawer] hands the ability's events and
## acts to.

var drawer: EnforcerDrawer


func _init(by: EnforcerDrawer) -> void:
	drawer = by


func used(event: SimEvent, ability: AbilityDef) -> void:
	drawer.begin(&"use", event, ability.effects[-1].delay + 0.3)


func landed(event: SimEvent, _effect: AbilityEffect, _augment: StringName) -> void:
	drawer.begin(&"blow", event, 0.3)


func draw(act: ClassDrawer.Act) -> void:
	drawer.px(act.from + Vector2(0.0, -20.0), tone().colour)

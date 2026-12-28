class_name AugmentDef
extends Resource
## One node of an ability's tree: something more the ability does once a hero takes it. A
## sub-resource of its [AbilityDef], so one ability and its tree are one .tres file. It changes
## its ability in the four ways below, one or several of them (see [method AbilityDef.augmented]).

@export var id: StringName
@export var display_name: String
@export var description: String  # one line
## Another augment of the same ability that must be taken first, or &"" for none.
@export var needs: StringName
## Effects applied after the ability's own, in the order the augments stand in the ability.
@export var adds: Array[AbilityEffect] = []
## Tiles added to the radius of every effect of the ability whose radius is above 0.
@export var widens: float = 0.0
## How much more the ability's own DAMAGE, HEAL and REPEAT effects do, as a share: 0.5 is half as
## much again. What an augment adds is left as it is.
@export var strengthens: float = 0.0
## The last of the ability's own DAMAGE effects to land is critical. What an augment adds is left as
## it is.
@export var crits: bool = false

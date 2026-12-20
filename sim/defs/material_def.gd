class_name MaterialDef
extends ContentDef
## A material: what a workshop ([WorkshopDef]) makes from resources. Not a resource: no area
## gives it and no upgrade's price names it; the colony's store of it is [method Works.material].
## One .tres file per material under res://data/materials.

@export var id: StringName
@export var display_name: String  # one of it, capitalised: "Firebrick"
@export var plural: String  # more than one, in a sentence: "firebrick"


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## One line per problem; empty when the material is usable.
func validate() -> PackedStringArray:
	return DefChecks.naming_problems(id, display_name, plural, "plural")

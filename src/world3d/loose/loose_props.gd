class_name LooseProps
extends Node3D
## Les objets libres d'une zone, posés au chargement : ils tombent et roulent
## avec le moteur physique.


static func create(defs: Array[LooseDef]) -> LooseProps:
	var group: LooseProps = LooseProps.new()
	group.name = "Loose"
	for def: LooseDef in defs:
		if def.prop != null:
			group.add_child(LooseProp.create(def), true)
	return group


func items() -> Array[LooseProp]:
	var result: Array[LooseProp] = []
	for child: Node in get_children():
		if child is LooseProp:
			result.append(child as LooseProp)
	return result

extends UltimateSkill
class_name Rally

# all the allies teleport to the one that is ahead

func _on_cast() -> void:
	var place := owner.parent.get_front_fighter().position_x
	for ally in owner.parent.fighters:
		if ally.position_x != place:
			ally.move_to(place)

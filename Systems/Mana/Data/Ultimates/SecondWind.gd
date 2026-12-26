extends UltimateSkill
class_name SecondWind

# recover all stamina and teleport forward to the closest enemy

func _on_cast() -> void:
	owner.gain_stamina(Defines.MAX_STAMINA)
	var front := owner.get_enemy_team().get_front_fighter()
	var destination := front.position_x - Defines.CLASH_ENGAGE_RANGE * owner.direction
	if (destination - owner.position_x) * owner.direction > 0.0:
		owner.move_to(destination)

extends UltimateSkill
class_name SecondWind

# recover all stamina and teleport forward to the closest enemy

func _on_cast() -> void:
	owner.gain_stamina(Defines.MAX_STAMINA)
	owner.advance_to(owner.get_enemy_team().get_front_fighter().position_x)

extends UltimateSkill
class_name Miasma

# poison every enemy, so they don't recover stamina

func _on_cast() -> void:
	for enemy in owner.get_enemy_team().fighters:
		enemy.apply_buff(Defines.BUFF.Poison, Defines.BUFF_TRIGGER, owner)

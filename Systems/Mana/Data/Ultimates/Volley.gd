extends UltimateSkill
class_name Volley

# every fighter in the team attacks the closest enemy

func _on_cast() -> void:
	for ally in owner.parent.fighters:
		owner.battle.attack_handler.cast(ally, element, power, Defines.TARGETING_TYPE.Choose,
			owner.get_enemy_team().get_front_fighter())

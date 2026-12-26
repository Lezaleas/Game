extends UltimateSkill
class_name Nova

# deal damage to every enemy

func _on_cast() -> void:
	owner.battle.attack_handler.cast(owner, element, power, Defines.TARGETING_TYPE.Enemies)

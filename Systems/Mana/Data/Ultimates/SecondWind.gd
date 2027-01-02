extends UltimateSkill
class_name SecondWind

# recover all stamina and teleport forward to the closest enemy. Then, for a while, clashes don't cost it stamina

func _on_cast() -> void:
	owner.gain_stamina(Defines.MAX_STAMINA)
	owner.advance_to(owner.get_enemy_team().get_front_fighter().position_x)

func SelfClashLink(command: CmdClashLink) -> CmdClashLink:
	if is_active():
		owner.gain_stamina(Defines.STAMINA_LOSS_VICTORY)
		entry("doesn't lose stamina for winning")
	return command

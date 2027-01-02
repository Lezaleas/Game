extends UltimateSkill
class_name BaselineUltimate

## What every ultimate should be worth: an attack to every enemy, Defines.ULTIMATE_BASELINE times as strong as a
## normal one. In a battle where everyone has it, half of the damage comes from the ultimates. It's not in the game.
## BalanceRun gives it to some fighters to compare the other ultimates with it, and with one that does nothing

static func create(title: String, strength: float) -> BaselineUltimate:
	var ultimate := BaselineUltimate.new()
	ultimate.skill_name = title
	ultimate.power = strength
	return ultimate

func _on_cast() -> void:
	if power > 0.0:
		owner.battle.attack_handler.cast(owner, element, power, Defines.TARGETING_TYPE.Enemies)

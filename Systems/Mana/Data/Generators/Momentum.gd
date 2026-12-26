extends GeneratorSkill
class_name Momentum

# gain mana by walking. The longer the distance, the more mana

func SelfWalk(command: CmdWalk) -> CmdWalk:
	generate(power * absf(command.distance))
	return command

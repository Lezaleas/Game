extends GeneratorSkill
class_name Scapegoat

# gain mana when damaged, multiplied by how many times in a row it was this fighter of the team

var streak: int = 0

func ReceiveDmg(command: CmdReceiveDmg) -> CmdReceiveDmg:
	if command.damage <= 0.0:
		return command
	if command.fighter == owner:
		streak += 1
		generate(power * streak)
	elif owner.are_allied(command.fighter):
		streak = 0
	return command

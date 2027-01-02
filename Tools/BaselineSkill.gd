extends Skill
class_name BaselineSkill

## What every skill should be worth: the attacks of its fighter push Defines.SKILL_BASELINE more. It's not in the
## game. BalanceRun gives it to some fighters to compare the other skills with it, and with one that does nothing

const BASELINE = "(baseline)" # the names of both, and also of the ultimates
const NOTHING = "(nothing)"

static func create(title: String, strength: float) -> BaselineSkill:
	var skill := BaselineSkill.new()
	skill.skill_name = title
	skill.power = strength
	return skill

func SelfAttack(command: CmdAttack) -> CmdAttack:
	command.damage *= 1.0 + power
	return command

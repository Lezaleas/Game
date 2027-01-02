extends Skill
class_name ShadowCast

# cast an attack every x seconds

@export var cooldown: float = 5.0 # seconds

var turns: int = 0 # since the last one

func TurnStart(command: CmdTurnStart) -> CmdTurnStart:
	turns += 1
	if turns >= Defines.seconds_to_turns(cooldown):
		turns = 0
		owner.battle.attack_handler.cast(owner, element, power, Defines.TARGETING_TYPE.Leader)
		entry("casts an attack")
	return command

extends Skill
class_name Jump

# every x seconds, jump as far as I walk in a time. Power is that time

@export var cooldown: float = 5.0 # seconds

var turns: int = 0 # since the last one

func TurnStart(command: CmdTurnStart) -> CmdTurnStart:
	turns += 1
	if turns >= Defines.seconds_to_turns(cooldown):
		turns = 0
		var speed = owner.attributes[Defines.ATTRIBUTE.Agi].current * Defines.MOVE_SPEED / Defines.TURN_DURATION
		owner.advance_to(owner.position_x + speed * power * owner.direction)
		entry("jumps forward")
	return command

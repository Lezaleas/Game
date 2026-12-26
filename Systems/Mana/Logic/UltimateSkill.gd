extends Skill
class_name UltimateSkill

## Base class for the skills cast at full mana. Subclasses override _on_cast() for instant
## effects, and listen to battle events checking is_active() for effects that last

## the attribute this ultimate scales with. ManaPairing uses it to avoid clean pairs
@export var stat: Defines.PERKATT
## seconds until the next fighter becomes active
@export var cast_time: float = 0.0
## seconds the effect lasts, for ultimates that aren't instant
@export var duration: float = 0.0

var turns_left: int = 0

func cast() -> void:
	turns_left = Defines.seconds_to_turns(duration)
	owner.battle.log_entry("%s casts %s" % [owner, skill_name])
	_on_cast()

func _on_cast() -> void:
	pass

func TurnStart(command: CmdTurnStart) -> CmdTurnStart:
	if is_active():
		turns_left -= 1
		if not is_active():
			owner.battle.events.add(BattleEvent.Type.ULTIMATE_ENDED, owner)
	return command

func is_active() -> bool:
	return turns_left > 0

## true if the effect is running and the fighter is in the caster's team
func is_helping(fighter: FighterState) -> bool:
	return is_active() and fighter.parent == owner.parent

## how strong the effect is, from the caster's attribute
func strength() -> float:
	return power * owner.attributes[stat].current

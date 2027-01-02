extends Resource
class_name BattleState

## Root of the state of a battle. Creates everything under it

enum BattleType { HUNT, ARENA, BOSS, RITUAL, EXPEDITION }

## the battle this state belongs to
var battle: Battle:
	get: return _battle.get_ref()
var _battle: WeakRef

var teams: Array[TeamState]
var fighters: Array[FighterState] # of both teams
var attributes: Array[AttributeState] # of all the fighters
var changed_attributes: Array[AttributeState] # the ones that have to be updated in the next turn
var skills: SkillsState
var turn: int = 0
var finished: = false
var won: = false

func _init(_owner: Battle) -> void:
	_battle = weakref(_owner)
	skills = SkillsState.new(_owner.events)
	for _a in range(Defines.NUMBER_OF_TEAMS):
		var team: TeamState = _new_state_unit(TeamState, self, teams)
		for _b in range(Defines.TEAM_SIZE):
			var fighter: FighterState = _new_state_unit(FighterState, team, fighters)
			team.fighters.append(fighter)
			for _c in range(Defines.ATTRIBUTE.size()):
				fighter.attributes.append(_new_state_unit(AttributeState, fighter, attributes))

func _new_state_unit(type: GDScript, parent: Resource, directory_list: Array) -> Resource:
	var state_unit = type.new()
	state_unit.id = len(directory_list)
	state_unit.parent = parent
	directory_list.append(state_unit)
	if state_unit.has_method("setup"):
		state_unit.setup()
	return state_unit

## the parts of the state point at each other, which would keep them in memory forever. The battle calls
## this when it ends
func clear() -> void:
	for fighter in fighters:
		fighter.parent = null
		fighter.attributes.clear()
		fighter.buffs = null
		fighter.mana = null
	for team in teams:
		team.parent = null
		team.relay = null
		team.fighters.clear()

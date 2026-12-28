extends CmdEvent
class_name CmdClashLink

var links: Array[FighterState]
var loser: FighterState
var winner: FighterState
var loser_stamina: int # what it fought with
var damage_mult
var links_skill: int = BattleEvent.NONE # the last skill that changed who attacks
var _links_before: Array[FighterState]

func _init(_winner:FighterState, _links:Array[FighterState], _loser:FighterState, _damage_mult:float) -> void:
	type = Defines.CMD_EVENT_TYPE.ClashLink
	fighter_trigger = _winner
	links = _links
	loser = _loser
	loser_stamina = loser.stamina
	winner = _winner
	damage_mult = _damage_mult
	_links_before = links.duplicate()

func get_numbers() -> Array[float]:
	return [damage_mult]

func add_changes(skill: int, before: Array[float]) -> void:
	super(skill, before)
	if links != _links_before:
		links_skill = skill
		_links_before = links.duplicate()

extends Resource
class_name SkillsState

## what the skills do in each event, in order. The keys come from Defines.CMD_EVENT_TYPE
var listeners: Dictionary[String, Array] = {}
var list: Array[Skill] = [] # all of them. The id of a skill is its place here

## a function of a skill that is called when something happens
class Listener:
	var skill: Skill
	var method: String
	var only_own: bool # its name starts with "Self": only for the events that its owner triggers

	func _init(_skill: Skill, _method: String, _only_own: bool) -> void:
		skill = _skill
		method = _method
		only_own = _only_own

func _init():
	# Ensure every category from Defines has an empty array
	for category in Defines.CMD_EVENT_TYPE:
		listeners[category] = []

## adds a skill to the registry and returns it
func add_skill(fighter:FighterState, skill:Skill, skip_sort:bool=false) -> Skill:
	skill = skill.duplicate(true)
	skill.owner = fighter
	skill.id = list.size()
	list.append(skill)

	for key in Defines.CMD_EVENT_TYPE:
		for method: String in [key, "Self" + key]:
			if skill.has_method(method):
				listeners[key].append(Listener.new(skill, method, method != key))
				if not skip_sort:
					listeners[key].sort_custom(_sort_by_priority)
	return skill

## with the same order, the ones that are only for their owner go last
func _sort_by_priority(a: Listener, b: Listener) -> bool:
	if a.skill.order != b.skill.order:
		return a.skill.order < b.skill.order
	if a.only_own != b.only_own:
		return b.only_own
	return a.skill.id < b.skill.id # ties go in the order they were added, or the same battle could go differently

## receives an event and resolves any skills subscribed to it, then returns the event. What the skills
## do is written in the log as theirs, and what they change of the event is noted in it
func resolve(command: CmdEvent, events: BattleLog) -> CmdEvent:
	var acting := events.skill
	# get the class name of the command, and translate it to the method we want to call
	var key: String =  str(command.get_script().get_global_name())
	key = key.substr(3, key.length() - 3)
	
	for listener: Listener in listeners[key]:
		if not listener.only_own or command.fighter_trigger == listener.skill.owner:
			command = _call(listener.skill, listener.method, command, events)
	events.skill = acting
	return command

func _call(skill: Skill, method: String, command: CmdEvent, events: BattleLog) -> CmdEvent:
	events.skill = skill.id
	if not events.recording:
		return skill.call(method, command)
	var before := command.get_numbers()
	command = skill.call(method, command)
	command.add_changes(skill.id, before)
	return command

func _to_string() -> String:
	return ("Skills: " + str(list))

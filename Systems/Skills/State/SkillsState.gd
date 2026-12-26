extends Resource
class_name SkillsState

## Dictionary of active skills by category, keys come from Defines.CMD_EVENT_TYPE
var skills_by_category: Dictionary[String, Array] = {}
var self_skills_by_category: Dictionary[String, Array] = {}
var list: Array[Skill] = [] # all of them. The id of a skill is its place here

func _init():
	# Ensure every category from Defines has an empty array
	for category in Defines.CMD_EVENT_TYPE:
		skills_by_category[category] = []
		self_skills_by_category[category] = []

## adds a skill to the registry and returns it
func add_skill(fighter:FighterState, skill:Skill, skip_sort:bool=false) -> Skill:
	skill = skill.duplicate(true)
	skill.owner = fighter
	skill.id = list.size()
	list.append(skill)

	for key in Defines.CMD_EVENT_TYPE:
		if skill.has_method(key):
			skills_by_category[key].append(skill)
			if not skip_sort:
				skills_by_category[key].sort_custom(_sort_by_priority)
		if skill.has_method("Self" + key):
			self_skills_by_category[key].append(skill)
			if not skip_sort:
				self_skills_by_category[key].sort_custom(_sort_by_priority)
	return skill

func _sort_by_priority(a: Skill, b: Skill) -> bool:
	if a.order != b.order:
		return a.order < b.order
	return a.id < b.id # ties go in the order they were added, or the same battle could go differently

## receives an event and resolves any skills subscribed to it, then returns the event. What the skills
## do is written in the log as theirs, and what they change of the event is noted in it
func resolve(command: CmdEvent, events: BattleLog) -> CmdEvent:
	var acting := events.skill
	# get the class name of the command, and translate it to the method we want to call
	var key: String =  str(command.get_script().get_global_name())
	key = key.substr(3, key.length() - 3)
	
	# get the list of skills subscribed to the key
	var relevant_skills:Array = skills_by_category[key]
	var relevant_self_skills:Array = self_skills_by_category[key]
	
	for skill in relevant_skills:
		command = _call(skill, key, command, events)
	for skill in relevant_self_skills:
		if command.fighter_trigger == skill.owner:
			command = _call(skill, "Self" + key, command, events)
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
	return ("Skills: " + str(skills_by_category))

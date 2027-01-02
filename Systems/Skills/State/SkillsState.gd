extends Resource
class_name SkillsState

## All the skills of a battle, and who listens to each event. See Skill for how a skill listens

const SELF = "Self" # the functions that start with this are only for the events that the owner triggers
const NOBODY = Defines.NUMBER_OF_TEAMS * Defines.TEAM_SIZE # the place of the events that no fighter triggers, after all the fighters
const ANYBODY = -1

var list: Array[Skill] = [] # all of them. The id of a skill is its place here
var events: BattleLog

# the functions that listen to each type of event
var _listeners: Array[Array] = []
# the ones to call when a fighter triggers it, in order: first by type, and then by the id of the fighter. Made when
# they are needed, because knowing it beforehand is a lot faster than looking for them in each event
var _functions: Array[Array] = []
# the names of the functions of each script that listen to something, by type. They don't change, so they are looked for
# only once
static var _names: Dictionary[Script, Dictionary] = {}
static var _names_lock := Mutex.new() # many battles are fought at the same time

## a function of a skill that is called when something happens
class Listener:
	var skill: Skill
	var function: Callable
	var fighter: int # only when this one triggers it, or ANYBODY

	func _init(_skill: Skill, method: String) -> void:
		skill = _skill
		function = Callable(skill, method)
		fighter = skill.owner.id if method.begins_with(SELF) else ANYBODY

func _init(_events: BattleLog) -> void:
	events = _events
	for type in Defines.CMD_EVENT_TYPE:
		_listeners.append([])

## adds a skill to the registry and returns it
func add_skill(fighter: FighterState, skill: Skill) -> Skill:
	skill = skill.duplicate(true)
	skill.owner = fighter
	skill.id = list.size()
	list.append(skill)
	_functions.clear()

	var names := _get_names(skill)
	for type in names:
		for method: String in names[type]:
			_listeners[type].append(Listener.new(skill, method))
	return skill

## true if an event that the fighter triggers would reach any skill. If not, there's no need to make it. Making an
## event is slow, and there are thousands in each battle
func is_heard(type: Defines.CMD_EVENT_TYPE, fighter: FighterState = null) -> bool:
	if _functions.is_empty():
		_prepare_functions()
	return not _functions[type][fighter.id if fighter else NOBODY].is_empty()

## receives an event and resolves any skills subscribed to it, then returns the event
func resolve(command: CmdEvent) -> CmdEvent:
	if _functions.is_empty():
		_prepare_functions()
	var fighter := command.fighter_trigger
	var functions: Array = _functions[command.type][fighter.id if fighter else NOBODY]
	if events.recording:
		return _resolve_and_log(command, functions)
	for function: Callable in functions:
		command = function.call(command)
	return command

## what the skills do is written in the log as theirs, and what they change of the event is noted in it
func _resolve_and_log(command: CmdEvent, functions: Array) -> CmdEvent:
	var acting := events.skill
	for function: Callable in functions:
		var skill: Skill = function.get_object()
		events.skill = skill.id
		var before := command.get_numbers()
		command = function.call(command)
		command.add_changes(skill.id, before)
	events.skill = acting
	return command

func _prepare_functions() -> void:
	for listeners in _listeners:
		listeners.sort_custom(_sort_by_priority)
		var by_fighter := []
		for id in NOBODY + 1:
			var functions := []
			for listener: Listener in listeners:
				if listener.fighter == ANYBODY or listener.fighter == id:
					functions.append(listener.function)
			by_fighter.append(functions)
		_functions.append(by_fighter)

## with the same order, the ones that are only for their owner go last
func _sort_by_priority(a: Listener, b: Listener) -> bool:
	if a.skill.order != b.skill.order:
		return a.skill.order < b.skill.order
	if (a.fighter == ANYBODY) != (b.fighter == ANYBODY):
		return a.fighter == ANYBODY
	return a.skill.id < b.skill.id # ties go in the order they were added, or the same battle could go differently

func _get_names(skill: Skill) -> Dictionary:
	var script: Script = skill.get_script()
	_names_lock.lock()
	if not _names.has(script):
		var names := {}
		for type: String in Defines.CMD_EVENT_TYPE:
			for method: String in [type, SELF + type]:
				if skill.has_method(method):
					names.get_or_add(Defines.CMD_EVENT_TYPE[type], []).append(method)
		_names[script] = names
	var found := _names[script]
	_names_lock.unlock()
	return found

func _to_string() -> String:
	return ("Skills: " + str(list))

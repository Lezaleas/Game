extends RefCounted
class_name Battle

## A battle, with everything it needs: its state, its rules, its random numbers and its events.
## Battles share nothing, so many can be fought at the same time, and none of them needs a scene.
##
## BattleSimulator fights it to the end at once. The screen shows it afterwards, by reading its events
## (see BattleInstance). The parts of a battle only keep a weak reference to it, so it ends when nobody
## uses it anymore: keep it in a variable to read its result

var setup: BattleSetup
var state: BattleState
var events := BattleLog.new() # what happens in it
var rng := RandomNumberGenerator.new()

var simulator: BattleSimulator
var fighter_handler: FighterLogic
var clash_handler: ClashHandler
var attack_handler: AttackHandler
var mana_handler: ManaHandler
var overtake_handler: OvertakeHandler
var win_handler: WinHandler

## the same setup always gives the same battle. Without recording the log stays empty, which is faster for the
## battles where only the result matters
func _init(_setup: BattleSetup, recording := true) -> void:
	setup = _setup
	events.recording = recording
	rng.seed = setup.rng_seed
	state = BattleState.new(self)
	simulator = BattleSimulator.new(self)
	fighter_handler = FighterLogic.new(self)
	clash_handler = ClashHandler.new(self)
	attack_handler = AttackHandler.new(self)
	mana_handler = ManaHandler.new(self)
	overtake_handler = OvertakeHandler.new(self)
	win_handler = WinHandler.new(self)
	assert(setup.fighters.size() == state.fighters.size(), "A battle needs two full teams")

	for x in range(state.fighters.size()):
		state.fighters[x].load_setup(setup.fighters[x])
	for fighter in state.fighters:
		for skill in fighter.skills:
			state.skills.add_skill(fighter, skill)
	mana_handler.prepare()
	overtake_handler.prepare()
	for attribute in state.attributes:
		attribute.update()
	if recording:
		events.start = BattleMoment.from_state(state)

## passes an event through the skills that listen to it
func resolve(command: CmdEvent) -> CmdEvent:
	return state.skills.resolve(command)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and state:
		state.clear()

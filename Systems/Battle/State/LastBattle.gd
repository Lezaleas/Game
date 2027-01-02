extends Resource
class_name LastBattle

## The last battle that the player watched, to see its numbers later. It's saved with the run. Only the setup is
## saved, because fighting it again takes no time and gives the same battle

@export var setup: BattleSetup
@export var won: bool
@export var turns: int
var _report: BattleReport

static func from_battle(battle: Battle) -> LastBattle:
	var last_battle := LastBattle.new()
	last_battle.setup = battle.setup
	last_battle.won = battle.state.won
	last_battle.turns = battle.state.turn
	last_battle._report = BattleReport.new(battle)
	return last_battle

## its numbers, and what decided it. After loading the run, it fights it again to know them. Returns null if it doesn't
## end like it did, because the game has changed since then
func get_report() -> BattleReport:
	if not _report:
		var battle := Battle.new(setup)
		battle.simulator.simulate(Defines.BATTLE_SAFETY_LIMIT)
		if battle.state.won == won and battle.state.turn == turns:
			_report = BattleReport.new(battle)
	return _report

## call it when nobody will see this battle again, because its report can still be working in the background
func forget() -> void:
	if _report:
		_report.rematch.stop()

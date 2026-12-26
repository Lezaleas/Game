extends Resource
class_name LastBattle

## The last battle that the player watched, to see its numbers later. It's saved with the run. It only has
## the setup, because fighting it again takes no time and gives the same battle

@export var setup: BattleSetup
@export var won: bool
@export var turns: int

static func from_battle(battle: Battle) -> LastBattle:
	var last_battle := LastBattle.new()
	last_battle.setup = battle.setup
	last_battle.won = battle.state.won
	last_battle.turns = battle.state.turn
	return last_battle

## fights it again. Returns null if it doesn't end like it did, because the game has changed since then
func fight() -> Battle:
	var battle := Battle.new(setup)
	battle.simulator.simulate(Defines.BATTLE_SAFETY_LIMIT)
	return battle if battle.state.won == won and battle.state.turn == turns else null

extends RefCounted
class_name Battle

## A battle, with everything it needs: its state, its rules, its random numbers and its events.
## Battles share nothing, so many can be fought at the same time, and none of them needs a scene.
##
## BattleSimulator fights a battle to the end without showing it. BattleInstance shows one on screen.
## Its parts only keep a weak reference to the battle, so it ends when nobody uses it anymore: keep it
## in a variable to read its result

## emitted on each attack, with its caster, targets, element and tags
signal cast(data: Dictionary)
## emitted on each clash, with the blue and red fighters and their strengths
signal clash_started(data: Dictionary)
signal ultimate_cast(caster: FighterState)
signal ended(winner_team: int)

var level: LevelData
var state: BattleState
var rng := RandomNumberGenerator.new()

var simulator := BattleSimulator.new(self)
var fighter_handler := FighterLogic.new(self)
var clash_handler := ClashHandler.new(self)
var attack_handler := AttackHandler.new(self)
var mana_handler := ManaHandler.new(self)
var win_handler := WinHandler.new(self)

## writes what happens to the log. It's slow, so only the battle on screen does it
var logging := false
## the screen sets this to wait after each clash. Without it the battle doesn't stop
var wait_for_clash: Callable

## the player's team can be any team, and it fights with the one in the level if there is one. In the
## same run, the same teams and seed always give the same battle
func _init(_level: LevelData, player_team: Array[HeroState], rng_seed: int = randi()) -> void:
	level = _level
	rng.seed = rng_seed
	state = BattleState.new(self)

	var heroes := level.player_team if level.player_team else player_team
	for x in range(heroes.size()):
		Utils.HeroToFighter(heroes[x], state.teams[0].fighters[x], heroes)
	var enemies := [level.enemy0, level.enemy1, level.enemy2, level.enemy3]
	for x in range(enemies.size()):
		Utils.EnemyToFighter(enemies[x], state.teams[1].fighters[x])

	for fighter in state.fighters:
		for skill in fighter.skills:
			state.skills.add_skill(fighter, skill)
	mana_handler.setup()

## passes an event through the skills that listen to it
func resolve(command: CmdEvent) -> CmdEvent:
	return state.skills.resolve(command)

func log_entry(text: String, category: int = 0) -> void:
	if logging:
		Log.entry(text, category)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and state:
		state.clear()

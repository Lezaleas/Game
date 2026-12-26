extends Node

@onready var view = %View as BattleView
@onready var simulator = %Simulator as BattleSimulator
@onready var turn_timer = %TurnTimer as TurnTimer
@onready var input = %InputHandler as InputHandler

func _ready():
	EventBus.subscribe_many(["battle_started"], [view, turn_timer, simulator])
	EventBus.subscribe_many(["1_released", "2_released", "3_released", "4_released"], [self])

	Situation.new_state()
	Situation.attack_handler = %AttackHandler
	Situation.mana_handler = %ManaHandler
	Situation.battle.battle_type = Situation.level_data.battle_type
	turn_timer.set_game_speed(Defines.Visuals.BATTLE_SPEED)
	
	if not Situation.level_data.player_team:
		Situation.level_data.player_team = RunManager.heroes
	
	# Load informaiton from the run heroes and apply them to the in combat fighters
	for x in range(Situation.player_team_data.size()):
		Utils.HeroToFighter(Situation.level_data.player_team[x], Situation.fighters[x])
	var level: = Situation.level_data
	var enemies: = [level.enemy0, level.enemy1, level.enemy2, level.enemy3]
	for x in range(enemies.size()):
		Utils.EnemyToFighter(enemies[x], Situation.teams[1].fighters[x])

	# Load skills from intermission data
	for fighter in Situation.fighters:
		if fighter.skills:
			for skill in fighter.skills:
				Situation.skills.add_skill(fighter, skill)
				
	Situation.mana_handler.setup()

	Log.entry("BattleInstance Ready. Initial logic state created.")
	EventBus.emit("battle_started")

func on_1_released(): turn_timer.set_game_speed(Defines.Visuals.BATTLE_SPEED_KEYS[0])
func on_2_released(): turn_timer.set_game_speed(Defines.Visuals.BATTLE_SPEED_KEYS[1])
func on_3_released(): turn_timer.set_game_speed(Defines.Visuals.BATTLE_SPEED_KEYS[2])
func on_4_released(): turn_timer.set_game_speed(Defines.Visuals.BATTLE_SPEED_KEYS[3])

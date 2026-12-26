extends Node
class_name BattleInstance

## Shows a battle on screen, sets its pace, and brings its result to the run. Use open() to go to one

var battle: Battle
var level: LevelData

@onready var view = %View as BattleView
@onready var turn_timer = %TurnTimer as TurnTimer
@onready var input = %InputHandler as InputHandler

## changes the scene to a battle between the player's team and a level
static func open(_level: LevelData, player_team := RunManager.heroes) -> void:
	var instance: BattleInstance = load(Defines.BATTLE_SCENE).instantiate()
	instance.level = _level
	instance.battle = Battle.new(BattleSetup.from_level(_level, player_team, RunManager.run_seed))
	RunManager.get_tree().change_scene_to_node(instance)

func _ready():
	EventBus.subscribe_many(["1_released", "2_released", "3_released", "4_released", "q_pressed"], [self])

	battle.logging = true
	battle.wait_for_clash = _wait_for_clash
	battle.ended.connect(_on_battle_ended)
	view.capture_requested.connect(_on_capture_requested)
	turn_timer.turn_started.connect(battle.simulator.process_turn)
	turn_timer.set_game_speed(Defines.Visuals.BATTLE_SPEED)

	battle.log_entry("BattleInstance Ready. Initial logic state created.")
	view.start_battle(battle, turn_timer)
	turn_timer.start_battle()

func on_1_released(): turn_timer.set_game_speed(Defines.Visuals.BATTLE_SPEED_KEYS[0])
func on_2_released(): turn_timer.set_game_speed(Defines.Visuals.BATTLE_SPEED_KEYS[1])
func on_3_released(): turn_timer.set_game_speed(Defines.Visuals.BATTLE_SPEED_KEYS[2])
func on_4_released(): turn_timer.set_game_speed(Defines.Visuals.BATTLE_SPEED_KEYS[3])

## debug key that wins the battle
func on_q_pressed():
	for fighter in battle.state.teams[0].fighters:
		fighter.position_x = Defines.DEBUG_WIN_POSITION

## stops the turns while a clash is shown
func _wait_for_clash() -> void:
	turn_timer.pause_timer(true)
	await get_tree().create_timer(Defines.Visuals.CLASH_DURATION / turn_timer.anim_speed).timeout
	turn_timer.pause_timer(false)

func _on_battle_ended(winner_team: int) -> void:
	turn_timer.stop()
	# when the player wins, the battle stays on screen until a creature is captured
	if winner_team == 1:
		_leave()

func _on_capture_requested(fighter_id: int) -> void:
	RunManager.critters.append(Critter.from_enemy(battle.setup.fighters[fighter_id].enemy))
	level.cleared = true
	for reward in level.rewards:
		if reward:
			reward.apply_reward()
	_leave()

func _leave() -> void:
	get_tree().change_scene_to_file(Defines.RUN_SCENE)

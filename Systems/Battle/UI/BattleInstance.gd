extends Node
class_name BattleInstance

## Shows one battle on screen and gives its result to the run. The battle itself is a Battle object: it's
## fought first, all at once, and then the screen plays its log

var battle: Battle
var level: LevelData

@onready var view = %View as BattleView
@onready var player = %Player as BattlePlayer

## fights a level on screen
static func open(_level: LevelData, player_team := RunManager.heroes) -> void:
	var instance: BattleInstance = load(Defines.BATTLE_SCENE).instantiate()
	instance.level = _level
	instance.battle = Battle.new(BattleSetup.from_level(_level, player_team, RunManager.run_seed))
	RunManager.get_tree().change_scene_to_node(instance)

func _ready() -> void:
	EventBus.subscribe_many(["1_released", "2_released", "3_released", "4_released", "q_pressed"], [self])
	battle.simulator.simulate(Defines.BATTLE_SAFETY_LIMIT)
	if battle.state.turn >= Defines.seconds_to_turns(Defines.BATTLE_SAFETY_LIMIT):
		push_error("This battle never ends")
	if OS.is_debug_build():
		BattleText.new(battle).save(Defines.BATTLE_TEXT_FILE)

	var timeline := BattleAnimator.animate(battle)
	view.capture_requested.connect(_on_capture_requested)
	view.start(battle.setup, timeline)
	player.finished.connect(_on_finished)
	player.start(timeline)

func on_1_released() -> void: _use_speed_key(0)
func on_2_released() -> void: _use_speed_key(1)
func on_3_released() -> void: _use_speed_key(2)
func on_4_released() -> void: _use_speed_key(3)

func _use_speed_key(key: int) -> void:
	var speed: float = Defines.Visuals.BATTLE_SPEED_KEYS[key]
	if speed == 0.0:
		player.play_turn()
	else:
		player.play(speed)

## debug key that wins the battle
func on_q_pressed() -> void:
	view.always_capture = true
	player.pause()
	player.go_to(player.timeline.duration)

func _on_finished() -> void:
	# when the player wins, the battle stays on screen until a creature is captured
	if not battle.state.won and not view.always_capture:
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

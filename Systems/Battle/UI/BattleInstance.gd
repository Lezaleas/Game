extends Node
class_name BattleInstance

## Shows one battle on screen and gives its result to the run. The battle itself is a Battle object: it's
## fought first, all at once, and then the screen plays its log

var battle: Battle
var last_battle: LastBattle # what the run keeps of this battle
var level: LevelData
var is_replay := false # it's only to look at a battle that is over, so it changes nothing in the run

@onready var view: BattleView = %View
@onready var player: BattlePlayer = %Player

## fights a level on screen
static func open(_level: LevelData, player_team := RunManager.heroes) -> void:
	var instance := create(BattleSetup.from_level(_level, player_team, RunManager.run_seed))
	instance.level = _level
	RunManager.get_tree().change_scene_to_node(instance)

## plays the last battle on screen again
static func watch(_last_battle: LastBattle) -> void:
	var instance := create(_last_battle.setup)
	instance.last_battle = _last_battle
	instance.is_replay = true
	RunManager.get_tree().change_scene_to_node(instance)

static func create(setup: BattleSetup) -> BattleInstance:
	var instance: BattleInstance = load(Defines.BATTLE_SCENE).instantiate()
	instance.battle = Battle.new(setup)
	return instance

func _ready() -> void:
	EventBus.subscribe_many(["1_released", "2_released", "3_released", "4_released", "q_pressed",
		"play_pause_pressed", "step_back_pressed", "step_forward_pressed", "numbers_pressed"], [self])
	if RunManager.last_battle and RunManager.last_battle != last_battle:
		RunManager.last_battle.forget() # this one is going to take its place, and both at the same time would be slower
	battle.simulator.simulate(Defines.BATTLE_SAFETY_LIMIT)
	if battle.state.turn >= Defines.seconds_to_turns(Defines.BATTLE_SAFETY_LIMIT):
		push_error("This battle never ends")
	if OS.is_debug_build():
		BattleText.new(battle).save(Defines.BATTLE_TEXT_FILE)

	if not last_battle:
		last_battle = LastBattle.from_battle(battle)
	var timeline := BattleAnimator.animate(battle)
	view.is_replay = is_replay
	view.capture_requested.connect(_on_capture_requested)
	view.leave_requested.connect(_on_leave_requested)
	player.start(timeline, last_battle.get_report())
	last_battle.get_report().rematch.start() # while the player watches it, so the summary already knows most of it

func _exit_tree() -> void:
	if RunManager.last_battle != last_battle:
		last_battle.forget()

func on_1_released() -> void: _use_speed_key(0)
func on_2_released() -> void: _use_speed_key(1)
func on_3_released() -> void: _use_speed_key(2)
func on_4_released() -> void: _use_speed_key(3)

func on_play_pause_pressed() -> void: player.toggle()
func on_step_back_pressed() -> void: player.step_back()
func on_step_forward_pressed() -> void: player.play_turn()
func on_numbers_pressed() -> void: view.get_node("%Panels").toggle_numbers()

func _use_speed_key(key: int) -> void:
	var speed: float = Defines.Visuals.BATTLE_SPEED_KEYS[key]
	if speed == 0.0:
		player.play_turn()
	else:
		player.play(speed)

## debug key that wins the battle
func on_q_pressed() -> void:
	if is_replay: return
	view.always_capture = true
	player.pause()
	player.go_to(player.timeline.duration)

func _on_capture_requested(fighter_id: int) -> void:
	RunManager.win_level(level, battle.setup.fighters[fighter_id].enemy)
	_leave()

func _on_leave_requested() -> void:
	if not is_replay:
		RunManager.lose_level(level)
	_leave()

func _leave() -> void:
	var run: Node = load(Defines.RUN_SCENE).instantiate()
	if is_replay: # goes back to where the player was
		run.ready.connect(func(): run.get_node("%RunVisuals").last_battle_screen.toggle())
	else:
		RunManager.last_battle = last_battle
	get_tree().change_scene_to_node(run)

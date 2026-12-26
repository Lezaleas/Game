extends Node
class_name BattleInstance

## Fights a battle, shows it on screen, and brings its result to the run. Use open() to go to one.
##
## The battle is over before anything is shown, so nothing on screen can change how it goes. The screen
## only reads its log, one turn at a time

var battle: Battle
var level: LevelData
var _next_event: int = 0
var _showing := false # a turn that isn't over

@onready var view = %View as BattleView
@onready var turn_timer = %TurnTimer as TurnTimer
@onready var input = %InputHandler as InputHandler
@onready var player = %Player as BattlePlayer

## changes the scene to a battle between the player's team and a level
static func open(_level: LevelData, player_team := RunManager.heroes) -> void:
	var instance: BattleInstance = load(Defines.BATTLE_SCENE).instantiate()
	instance.level = _level
	instance.battle = Battle.new(BattleSetup.from_level(_level, player_team, RunManager.run_seed))
	RunManager.get_tree().change_scene_to_node(instance)

func _ready():
	EventBus.subscribe_many(["1_released", "2_released", "3_released", "4_released", "q_pressed"], [self])

	battle.simulator.simulate(Defines.BATTLE_SAFETY_LIMIT)
	if battle.state.turn >= Defines.seconds_to_turns(Defines.BATTLE_SAFETY_LIMIT):
		push_error("This battle never ends")
	if OS.is_debug_build():
		BattleText.new(battle).save(Defines.BATTLE_TEXT_FILE)
	view.battle_ended.connect(_on_battle_ended)
	view.capture_requested.connect(_on_capture_requested)
	if Defines.Visuals.PLAY_TIMELINE:
		var timeline := BattleAnimator.animate(battle)
		view.start(battle, timeline)
		player.finished.connect(func(): view.battle_ended.emit(0 if battle.state.won else 1))
		player.start(timeline)
		return
	turn_timer.turn_started.connect(_show_turn)
	turn_timer.set_game_speed(Defines.Visuals.BATTLE_SPEED)

	view.start_battle(battle, turn_timer)
	turn_timer.start_battle()

func on_1_released(): _set_speed(Defines.Visuals.BATTLE_SPEED_KEYS[0])
func on_2_released(): _set_speed(Defines.Visuals.BATTLE_SPEED_KEYS[1])
func on_3_released(): _set_speed(Defines.Visuals.BATTLE_SPEED_KEYS[2])
func on_4_released(): _set_speed(Defines.Visuals.BATTLE_SPEED_KEYS[3])

func _set_speed(speed: float) -> void:
	if not Defines.Visuals.PLAY_TIMELINE:
		turn_timer.set_game_speed(speed)
	elif speed == 0.0:
		player.play_turn()
	else:
		player.play(speed)

## debug key that wins the battle
func on_q_pressed():
	_next_event = battle.events.events.size()
	player.pause()
	view.battle_ended.emit(0)

## shows the next turn, stopping after each clash until it's over
func _show_turn() -> void:
	if _showing: return
	_showing = true
	var events := battle.events.events
	var turn: int = view.moment.turn + 1
	var clashing := false
	while _next_event < events.size() and events[_next_event].turn == turn:
		var event := events[_next_event]
		if clashing and event.cause == BattleEvent.NONE: # what a clash causes comes right after it
			await _wait_for_clash()
			clashing = false
			continue
		if event.type == BattleEvent.Type.CLASH_STARTED:
			clashing = true
		_next_event += 1
		view.show_event(event)
	if clashing:
		await _wait_for_clash()
	_showing = false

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

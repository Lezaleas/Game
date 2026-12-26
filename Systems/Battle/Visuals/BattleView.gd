extends Node2D
class_name BattleView

## emitted when the player picks the creature to capture after winning
signal capture_requested(fighter_id: int)
signal battle_ended(winner_team: int)

var battle: Battle
var moment: BattleMoment # what is on screen now. The battle itself is already over
var fighter_views: Array[FighterView] = []

@onready var field: BattleField = %Field
var turn_timer: TurnTimer

@onready var debug = %DebugOverlay
@onready var clashvisuals: Node = %ClashVisuals

var clash_visuals_list: Array = []
var next_clash_index: int = 0

func _ready() -> void:
	set_process(false)
	for child in clashvisuals.get_children():
		child.view = self
		clash_visuals_list.append(child)

func _on_clash_started(event: BattleEvent) -> void:
	var clash_visual = clash_visuals_list[next_clash_index]
	clash_visual.start_clash(event)
	next_clash_index = (next_clash_index + 1) % clash_visuals_list.size()

## prepares the screen for a battle that BattlePlayer is going to show
func start(_battle: Battle, timeline: BattleTimeline) -> void:
	battle = _battle
	moment = battle.events.start
	field.start(timeline, battle.setup)
	for node in _get_refreshed():
		node.refresh_battle_started(self)
	set_process(true)

func show_time(player: BattlePlayer) -> void:
	moment = player.moment
	field.show_time(player.time, player.speed)

func start_battle(_battle: Battle, _turn_timer: TurnTimer) -> void:
	battle = _battle
	turn_timer = _turn_timer
	moment = battle.events.start.copy()
	%AttackVisuals.view = self
	%UltimateVisuals.view = self

	var fighter_scene = preload("res://Systems/Battle/Visuals/FighterView.tscn")
	for id in battle.setup.fighters.size():
		var fighter_view = fighter_scene.instantiate()
		fighter_view.view = self
		fighter_view.id = id
		fighter_view.name = "FighterView" + str(id)
		add_child(fighter_view)
		fighter_views.append(fighter_view)
	for node in _get_refreshed():
		if node.has_method("refresh_battle_started"):
			node.refresh_battle_started(self)
	
	set_process(true)

func show_event(event: BattleEvent) -> void:
	moment.apply(event)
	match event.type:
		BattleEvent.Type.CLASH_WON: _on_clash_started(event)
		BattleEvent.Type.CAST: %AttackVisuals.on_cast(event)
		BattleEvent.Type.ULTIMATE_CAST: %UltimateVisuals.on_ultimate_cast(event)
		BattleEvent.Type.BATTLE_ENDED: battle_ended.emit(event.extra)

func _process(delta: float) -> void:
	debug.set_debug_text("FPS: " + str(Engine.get_frames_per_second()))
	debug.append_debug_text("Turn: " + str(moment.turn))
	for node in _get_refreshed():
		node.refresh(delta)

## the fighters and panels of this battle
func _get_refreshed() -> Array:
	return get_tree().get_nodes_in_group("refresh").filter(is_ancestor_of)

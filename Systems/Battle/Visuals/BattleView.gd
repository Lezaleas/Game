extends Node2D
class_name BattleView

## emitted when the player picks the creature to capture after winning
signal capture_requested(fighter_id: int)

var battle: Battle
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

func _on_clash_started(data: Dictionary) -> void:
	var clash_visual = clash_visuals_list[next_clash_index]
	clash_visual.start_clash(data)
	next_clash_index = (next_clash_index + 1) % clash_visuals_list.size()

func start_battle(_battle: Battle, _turn_timer: TurnTimer) -> void:
	battle = _battle
	turn_timer = _turn_timer
	battle.clash_started.connect(_on_clash_started)
	battle.cast.connect(%AttackVisuals.on_cast)
	battle.ultimate_cast.connect(%UltimateVisuals.on_ultimate_cast)
	%UltimateVisuals.view = self

	var fighter_scene = preload("res://Systems/Battle/Visuals/FighterView.tscn")
	for fighter_state in battle.state.fighters:
		var fighter_view = fighter_scene.instantiate()
		fighter_view.view = self
		fighter_view.id = fighter_state.id
		fighter_view.name = "FighterView" + str(fighter_state.id)
		add_child(fighter_view)
		fighter_state.view = fighter_view
	for node in _get_refreshed():
		if node.has_method("refresh_battle_started"):
			node.refresh_battle_started(self)
	
	set_process(true)

func _process(delta: float) -> void:
	debug.set_debug_text("FPS: " + str(Engine.get_frames_per_second()))
	debug.append_debug_text("Turn: " + str(battle.state.turn))
	for node in _get_refreshed():
		node.refresh(delta)

## the fighters and panels of this battle
func _get_refreshed() -> Array:
	return get_tree().get_nodes_in_group("refresh").filter(is_ancestor_of)

extends Button

var view: BattleView
var fighter_id: int

func setup(_view: BattleView, _fighter_id: int) -> void:
	view = _view
	fighter_id = _fighter_id
	view.battle_ended.connect(_on_battle_ended)
	pressed.connect(_on_pressed)
	
func _on_battle_ended(team_id: int) -> void:
	if fighter_id < Defines.TEAM_SIZE:
		queue_free()
	if team_id == 0:
		show()

func _on_pressed() -> void:
	view.capture_requested.emit(fighter_id)

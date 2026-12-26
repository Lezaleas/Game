extends CanvasLayer

var view: BattleView

@onready var label_blue = %LabelBlue
@onready var label_red = %LabelRed

const CLASH_BAR_SCENE = preload("res://Systems/Battle/Visuals/ClashBar.tscn")

func _ready() -> void:
	visible = false

func start_clash(data: Dictionary) -> void:
	var blue = data.blue as FighterState
	var red = data.red as FighterState
	
	# Setup UI
	label_blue.text = "%d" % data.blue_str
	label_red.text = "%d" % data.red_str
	visible = true
	
	var blue_view = _get_fighter_view(blue.id)
	var red_view = _get_fighter_view(red.id)
	
	if not blue_view or not red_view: return

	blue_view.play_clashing_animation()
	red_view.play_clashing_animation()
	
	if data.blue_str > data.red_str:
		_dash_winner(blue_view, red_view, 1)
	elif data.red_str > data.blue_str:
		_dash_winner(red_view, blue_view, -1)
	
	label_blue.position = blue_view.position + Defines.Visuals.CLASH_STRENGTH_OFFSET * Vector2(-1, 1)
	label_red.position = red_view.position + Defines.Visuals.CLASH_STRENGTH_OFFSET
	
	var bar = CLASH_BAR_SCENE.instantiate()
	add_child(bar)
	
	# Calculate vector between fighters
	var start_pos = blue_view.position + Vector2(Defines.Visuals.CLASH_BAR_GAP, 0)
	var end_pos = red_view.position - Vector2(Defines.Visuals.CLASH_BAR_GAP, 0)
	var diff = end_pos - start_pos
	
	# Setup bar dimensions and rotation
	bar.size = Vector2(diff.length(), Defines.Visuals.CLASH_BAR_HEIGHT)
	bar.pivot_offset = Vector2(0, Defines.Visuals.CLASH_BAR_HEIGHT / 2.0) # Pivot at vertical center left
	bar.rotation = diff.angle()
	bar.position = start_pos - bar.pivot_offset
	
	var total_str = data.blue_str + data.red_str
	bar.value = float(data.blue_str) / float(total_str) if total_str > 0 else 0.5
	
	# Wait - slightly longer than the DASH durations to ensure sequence completes
	await get_tree().create_timer(Defines.Visuals.CLASH_INFO_DURATION).timeout
	visible = false
	bar.queue_free()

func _get_fighter_view(id: int) -> FighterView:
	return view.battle.state.fighters[id].view

func _dash_winner(winner_view: FighterView, loser_view:FighterView, blue_won: int) -> void:
	view.turn_timer.pause_timer(true)
	for fighter in view.battle.state.fighters:
		fighter.view.lock_movement()
	var tween = create_tween()
	var orig_pos = winner_view.position
	var dash_to = loser_view.position
	winner_view.spawn_afterimages = true
	
	# Dash in
	tween.tween_property(winner_view, "position", dash_to,
		Defines.Visuals.CLASH_DASH_IN / view.turn_timer.anim_speed) \
		.set_trans(Tween.TRANS_BACK) \
		.set_ease(Tween.EASE_IN)
	
	await get_tree().create_timer(
	Defines.Visuals.CLASH_DASH_IN / view.turn_timer.anim_speed + Defines.Visuals.CLASH_HIT / view.turn_timer.anim_speed).timeout
	winner_view.spawn_afterimages = false
	if tween: tween.kill()
	tween = create_tween()
	
	# Return with elasticity
	tween.tween_property(winner_view, "position", orig_pos,
		Defines.Visuals.CLASH_DASH_OUT / view.turn_timer.anim_speed) \
		.set_trans(Tween.TRANS_SINE) \
		.set_ease(Tween.EASE_IN_OUT)
		
	await get_tree().create_timer(Defines.Visuals.CLASH_DASH_OUT / view.turn_timer.anim_speed).timeout
		
	for fighter in view.battle.state.fighters:
		fighter.view.unlock_movement()
	view.turn_timer.pause_timer(false)

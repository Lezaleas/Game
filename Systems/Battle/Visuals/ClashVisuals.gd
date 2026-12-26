extends CanvasLayer

var view: BattleView
var _bar: ProgressBar

@onready var label_blue = %LabelBlue
@onready var label_red = %LabelRed

const CLASH_BAR_SCENE = preload("res://Systems/Battle/Visuals/ClashBar.tscn")

func _ready() -> void:
	visible = false

## shows the strengths of a clash between both fighters
func show_clash(cue: BattleTimeline.Cue, timeline: BattleTimeline) -> void:
	var blue_won := BattleMoment.get_team(cue.event.source) == 0
	var blue := cue.event.source if blue_won else cue.event.target
	var red := cue.event.target if blue_won else cue.event.source
	var blue_strength := cue.event.amount if blue_won else cue.event.after
	var red_strength := cue.event.after if blue_won else cue.event.amount
	var blue_position := timeline.tracks[blue].get_position(cue.start)
	var red_position := timeline.tracks[red].get_position(cue.start)

	label_blue.text = "%d" % blue_strength
	label_red.text = "%d" % red_strength
	label_blue.position = blue_position + Defines.Visuals.CLASH_STRENGTH_OFFSET * Vector2(-1, 1)
	label_red.position = red_position + Defines.Visuals.CLASH_STRENGTH_OFFSET

	if not _bar:
		_bar = CLASH_BAR_SCENE.instantiate()
		add_child(_bar)
	var from := blue_position + Vector2(Defines.Visuals.CLASH_BAR_GAP, 0)
	var to := red_position - Vector2(Defines.Visuals.CLASH_BAR_GAP, 0)
	_bar.size = Vector2(from.distance_to(to), Defines.Visuals.CLASH_BAR_HEIGHT)
	_bar.pivot_offset = Vector2(0, Defines.Visuals.CLASH_BAR_HEIGHT / 2.0) # center of its left side
	_bar.rotation = (to - from).angle()
	_bar.position = from - _bar.pivot_offset
	var total := blue_strength + red_strength
	_bar.value = blue_strength / total if total > 0.0 else 0.5

func start_clash(event: BattleEvent) -> void:
	var blue_won := BattleMoment.get_team(event.source) == 0
	var blue_str := event.amount if blue_won else event.after
	var red_str := event.after if blue_won else event.amount

	# Setup UI
	label_blue.text = "%d" % blue_str
	label_red.text = "%d" % red_str
	visible = true
	
	var blue_view := view.fighter_views[event.source if blue_won else event.target]
	var red_view := view.fighter_views[event.target if blue_won else event.source]

	blue_view.play_clashing_animation()
	red_view.play_clashing_animation()
	
	if blue_str > red_str:
		_dash_winner(blue_view, red_view, 1)
	elif red_str > blue_str:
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
	
	var total_str := blue_str + red_str
	bar.value = blue_str / total_str if total_str > 0 else 0.5
	
	# Wait - slightly longer than the DASH durations to ensure sequence completes
	await get_tree().create_timer(Defines.Visuals.CLASH_INFO_DURATION).timeout
	visible = false
	bar.queue_free()

func _dash_winner(winner_view: FighterView, loser_view:FighterView, blue_won: int) -> void:
	view.turn_timer.pause_timer(true)
	for fighter in view.fighter_views:
		fighter.lock_movement()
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
		
	for fighter in view.fighter_views:
		fighter.unlock_movement()
	view.turn_timer.pause_timer(false)

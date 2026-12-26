extends CanvasLayer

## The strengths of a clash, and a bar between both fighters to compare them

@onready var label_blue: Label = %LabelBlue
@onready var label_red: Label = %LabelRed
@onready var bar: ProgressBar = %ClashBar

func show_clash(clash: BattleTimeline.Cue, timeline: BattleTimeline) -> void:
	# the event says the winner first, and here blue goes first
	var blue_won := BattleMoment.get_team(clash.event.source) == 0
	var blue := clash.event.source if blue_won else clash.event.target
	var red := clash.event.target if blue_won else clash.event.source
	var blue_strength := clash.event.amount if blue_won else clash.event.after
	var red_strength := clash.event.after if blue_won else clash.event.amount
	var blue_position := timeline.tracks[blue].get_position(clash.start)
	var red_position := timeline.tracks[red].get_position(clash.start)

	label_blue.text = "%d" % blue_strength
	label_red.text = "%d" % red_strength
	label_blue.position = blue_position + Defines.Visuals.CLASH_STRENGTH_OFFSET * Vector2(-1, 1)
	label_red.position = red_position + Defines.Visuals.CLASH_STRENGTH_OFFSET

	var from := blue_position + Vector2(Defines.Visuals.CLASH_BAR_GAP, 0)
	var to := red_position - Vector2(Defines.Visuals.CLASH_BAR_GAP, 0)
	bar.size = Vector2(from.distance_to(to), Defines.Visuals.CLASH_BAR_HEIGHT)
	bar.pivot_offset = Vector2(0, Defines.Visuals.CLASH_BAR_HEIGHT / 2.0) # center of its left side
	bar.rotation = (to - from).angle()
	bar.position = from - bar.pivot_offset
	var total := blue_strength + red_strength
	bar.value = blue_strength / total if total > 0.0 else 0.5

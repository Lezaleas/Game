extends Node2D

## Shows the name of an ultimate over the fighter who casts it

func _ready() -> void:
	EventBus.subscribe("battle_action_ultimate", self)

func on_battle_action_ultimate(caster: FighterState) -> void:
	if Situation.battle.simulation or not caster.view: return
	caster.view.play_magic_animation()

	var label := Label.new()
	label.text = caster.mana.ultimate.skill_name
	label.add_theme_font_size_override("font_size", Defines.Visuals.ULTIMATE_FONT_SIZE)
	label.add_theme_color_override("font_color", Defines.Visuals.ULTIMATE_COLOR)
	label.add_theme_color_override("font_outline_color", Defines.Visuals.ULTIMATE_OUTLINE_COLOR)
	label.add_theme_constant_override("outline_size", Defines.Visuals.ULTIMATE_OUTLINE)
	label.z_index = Defines.Visuals.ULTIMATE_LAYER
	add_child(label)
	label.position = caster.view.position - Vector2(label.get_minimum_size().x / 2.0, Defines.Visuals.ULTIMATE_HEIGHT)

	var tween := label.create_tween().set_speed_scale(Situation.anim_speed)
	tween.tween_property(label, "position:y", label.position.y - Defines.Visuals.ULTIMATE_RISE, Defines.Visuals.ULTIMATE_DURATION)
	tween.parallel().tween_property(label, "modulate:a", 0.0, Defines.Visuals.ULTIMATE_DURATION).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.queue_free)

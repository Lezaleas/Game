extends Node2D

## Shows the name of an ultimate over the fighter who casts it

const RISE := 70.0
const LIFETIME := 1.2
const COLOR := Color(1, 0.87, 0.45, 1)

func _ready() -> void:
	EventBus.subscribe("battle_action_ultimate", self)

func on_battle_action_ultimate(caster: FighterState) -> void:
	if Situation.battle.simulation or not caster.view: return
	caster.view.play_magic_animation()

	var label := Label.new()
	label.text = caster.mana.ultimate.skill_name
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", COLOR)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	label.z_index = 10
	add_child(label)
	label.position = caster.view.position - Vector2(label.get_minimum_size().x / 2.0, 80.0)

	var tween := label.create_tween().set_speed_scale(maxf(Situation.anim_speed, 0.01))
	tween.tween_property(label, "position:y", label.position.y - RISE, LIFETIME)
	tween.parallel().tween_property(label, "modulate:a", 0.0, LIFETIME).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.queue_free)

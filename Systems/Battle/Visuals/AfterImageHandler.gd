extends Node

@onready var sprite: AnimatedSprite2D = %Sprite
@onready var fighter: FighterView = $".."

var _timer := 0.0

func _process(delta):
	if not fighter.spawn_afterimages: return
	
	_timer += delta
	if _timer >= Defines.Visuals.AFTERIMAGE_INTERVAL/fighter.view.turn_timer.anim_speed:
		_timer = 0.0
		_spawn_afterimage()


func _spawn_afterimage():
	var ghost := Sprite2D.new()
	
	# Get current frame texture
	var texture := sprite.sprite_frames.get_frame_texture(
		sprite.animation,
		sprite.frame
	)
	
	ghost.texture = texture
	ghost.global_position = sprite.global_position
	ghost.scale = sprite.scale
	ghost.flip_h = sprite.flip_h
	
	# Visual setup
	ghost.modulate = Defines.Visuals.AFTERIMAGE_COLOR
	ghost.z_index = sprite.z_index - 1
	
	get_tree().current_scene.add_child(ghost)
	
	_fade_and_free(ghost)


func _fade_and_free(ghost: Sprite2D):
	var tween := create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, Defines.Visuals.AFTERIMAGE_DURATION/fighter.view.turn_timer.anim_speed)
	tween.tween_callback(ghost.queue_free)

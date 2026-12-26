extends Node2D
class_name FighterView

@onready var sprite: AnimatedSprite2D = %Sprite

## shows the fighter as it is at any time of the battle
func show_time(track: FighterTrack, time: float) -> void:
	var animation := track.get_animation(time, sprite.sprite_frames)
	position = track.get_position(time)
	sprite.animation = animation.name
	sprite.frame = _get_frame(animation)
	sprite.modulate = Color.WHITE.lerp(Defines.Visuals.HIT_COLOR, track.get_hit_flash(time))

## makes a picture look like the fighter at a time
func copy_to(image: Sprite2D, track: FighterTrack, time: float) -> void:
	var animation := track.get_animation(time, sprite.sprite_frames)
	image.texture = sprite.sprite_frames.get_frame_texture(animation.name, _get_frame(animation))
	image.position = track.get_position(time)
	image.scale = sprite.scale

func _get_frame(animation: Dictionary) -> int:
	var frames := sprite.sprite_frames
	var left: float = animation.elapsed * frames.get_animation_speed(animation.name)
	for frame in frames.get_frame_count(animation.name):
		left -= frames.get_frame_duration(animation.name, frame)
		if left < 0.0:
			return frame
	return frames.get_frame_count(animation.name) - 1

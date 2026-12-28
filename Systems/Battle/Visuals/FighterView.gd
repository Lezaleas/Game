extends Node2D
class_name FighterView

@onready var sprite: AnimatedSprite2D = %Sprite

var _rings: Array[Color] = [] # one for each buff that has it

## shows the fighter as it is at any time of the battle
func show_time(track: FighterTrack, time: float, buffs: Array[Buff]) -> void:
	var animation := track.get_animation(time, sprite.sprite_frames)
	position = track.get_position(time)
	sprite.animation = animation.name
	sprite.frame = _get_frame(animation)
	var tint := Color.WHITE
	var rings: Array[Color] = []
	for buff in buffs:
		tint *= buff.tint
		if buff.ring.a > 0.0:
			rings.append(buff.ring)
	sprite.modulate = tint.lerp(Defines.Visuals.HIT_COLOR, track.get_hit_flash(time))
	if rings != _rings:
		_rings = rings
		queue_redraw()

func _draw() -> void:
	for x in _rings.size():
		var radius: float = Defines.Visuals.BUFF_RING_RADIUS + x * Defines.Visuals.BUFF_RING_GAP
		draw_circle(Vector2.ZERO, radius, Color(_rings[x], _rings[x].a * Defines.Visuals.BUFF_RING_FILL))
		draw_circle(Vector2.ZERO, radius, _rings[x], false, Defines.Visuals.BUFF_RING_WIDTH, true)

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

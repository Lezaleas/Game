extends Node2D
class_name FighterView

@onready var sprite: AnimatedSprite2D = %Sprite
var view: BattleView
var id = 0 as int
var current_speed: float = 1.0
var hit_flash_tween: Tween
var move_tween: Tween
var last_x: float = 0.0
var lock_count: int = 0
var spawn_afterimages: = false

func _ready():
	if not view: return # BattleField tells it what to show
	add_to_group("refresh")
	view.turn_timer.speed_changed.connect(_on_speed_changed)
	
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

func refresh_battle_started(_view):
	sprite.sprite_frames = view.battle.setup.fighters[id].sprite
	self.position.y = Defines.Visuals.FIRST_ROW + id % Defines.TEAM_SIZE * Defines.Visuals.ROW_GAP
	self.position.x = view.moment.fighters[id].position_x
	last_x = position.x
	sprite.play("default")

func refresh(_delta):
	if not sprite.is_playing():
		sprite.play("default")
		
	if lock_count <= 0:
		var target_x = view.moment.fighters[id].position_x
		if target_x != last_x:
			last_x = target_x
			if move_tween: move_tween.kill()
			move_tween = create_tween()
			move_tween.set_speed_scale(current_speed)
			# Duration set to match roughly one turn or a quick slide.
			move_tween.tween_property(self, "position:x", target_x, Defines.TURN_DURATION)

func lock_movement() -> void:
	lock_count += 1

func unlock_movement() -> void:
	lock_count -= 1
	if lock_count <= 0:
		lock_count = 0
		# Force an update so it catches up immediately if position changed
		#refresh(0)

func play_magic_animation() -> void:
	AudioBus.play_sound("magic")
	if sprite.sprite_frames.has_animation("magic"):
		sprite.play("magic")
	else:
		push_warning("Animation 'magic' not found")

func play_damaged_animation() -> void:
	AudioBus.play_sound("damaged")
	if sprite.sprite_frames.has_animation("damaged"):
		sprite.play("damaged")
	else:
		push_warning("Animation 'damaged' not found")
	# Flash red for hit effect
	if hit_flash_tween: hit_flash_tween.kill()
	hit_flash_tween = create_tween()
	hit_flash_tween.set_speed_scale(current_speed)
	hit_flash_tween.tween_property(sprite, "modulate", Defines.Visuals.HIT_COLOR, Defines.Visuals.HIT_FADE)
	hit_flash_tween.tween_property(sprite, "modulate", Color.WHITE, Defines.Visuals.HIT_FADE)
	
func play_clashing_animation() -> void:
	if sprite.sprite_frames.has_animation("clashing"):
		sprite.play("clashing")
	else:
		push_warning("Animation 'clashing' not found")

func _on_speed_changed() -> void:
	current_speed = view.turn_timer.anim_speed
	sprite.speed_scale = current_speed
	if hit_flash_tween and hit_flash_tween.is_valid():
		hit_flash_tween.set_speed_scale(current_speed)
	if move_tween and move_tween.is_valid():
		move_tween.set_speed_scale(current_speed)

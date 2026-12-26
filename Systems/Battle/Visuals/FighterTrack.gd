extends RefCounted
class_name FighterTrack

## Where a fighter is drawn and what it's doing, at any time of a BattleTimeline. The times are in
## seconds at speed 1

var row: float # height on the screen
var start_x: float

# movements, sorted by time. They add up: one doesn't have to end before the next one starts
var _starts: PackedFloat64Array = []
var _durations: PackedFloat64Array = []
var _distances: PackedFloat64Array = []
var _totals: PackedFloat64Array = [] # where each one ends if all the ones before it are over
var _longest: float = 0.0
# runs to the loser of a clash and back
var _dash_starts: PackedFloat64Array = []
var _dash_paths: PackedVector2Array = []
# animations and hits
var _animation_starts: PackedFloat64Array = []
var _animations: PackedStringArray = []
var _hits: PackedFloat64Array = []

func add_movement(time: float, duration: float, distance: float) -> void:
	var place := _starts.bsearch(time, false)
	_starts.insert(place, time)
	_durations.insert(place, duration)
	_distances.insert(place, distance)
	_longest = maxf(_longest, duration)

func add_animation(time: float, animation: String) -> void:
	var place := _animation_starts.bsearch(time, false)
	_animation_starts.insert(place, time)
	_animations.insert(place, animation)

func add_hit(time: float) -> void:
	_hits.insert(_hits.bsearch(time, false), time)

## runs to a point and comes back. Dashes have to be added in order, after finish()
func add_dash(time: float, destination: Vector2) -> void:
	_dash_paths.append(destination - get_position(time))
	_dash_starts.append(time)

## call it after adding all the movements
func finish() -> void:
	var total := start_x
	_totals.clear()
	for distance in _distances:
		total += distance
		_totals.append(total)

func get_position(time: float) -> Vector2:
	return Vector2(_get_x(time), row) + get_dash(time)

func _get_x(time: float) -> float:
	var next := _starts.bsearch(time, false)
	# the ones that may not be over yet
	var x := 0.0
	while next > 0 and _starts[next - 1] > time - _longest:
		next -= 1
		x += _distances[next] * minf((time - _starts[next]) / _durations[next], 1.0)
	return x + (_totals[next - 1] if next > 0 else start_x)

## how far it is from its place because of a run
func get_dash(time: float) -> Vector2:
	var last := _dash_starts.bsearch(time, false) - 1
	if last < 0: return Vector2.ZERO
	var elapsed := time - _dash_starts[last]
	var path := _dash_paths[last]
	if elapsed < Defines.Visuals.CLASH_DASH_IN:
		return path * _ease(elapsed / Defines.Visuals.CLASH_DASH_IN, Tween.TRANS_BACK, Tween.EASE_IN)
	elapsed -= Defines.Visuals.CLASH_DASH_IN + Defines.Visuals.CLASH_HIT
	if elapsed < 0.0:
		return path
	if elapsed < Defines.Visuals.CLASH_DASH_OUT:
		return path * (1.0 - _ease(elapsed / Defines.Visuals.CLASH_DASH_OUT, Tween.TRANS_SINE, Tween.EASE_IN_OUT))
	return Vector2.ZERO

func _ease(weight: float, transition: Tween.TransitionType, easing: Tween.EaseType) -> float:
	return Tween.interpolate_value(0.0, 1.0, weight, 1.0, transition, easing)

## the animation, and for how long it has been playing
func get_animation(time: float, frames: SpriteFrames) -> Dictionary:
	var last := _animation_starts.bsearch(time, false) - 1
	var idle_since := 0.0
	if last >= 0:
		var length := _get_length(frames, _animations[last])
		if time - _animation_starts[last] < length:
			return {"name": _animations[last], "elapsed": time - _animation_starts[last]}
		idle_since = _animation_starts[last] + length
	return {"name": "default", "elapsed": fposmod(time - idle_since, _get_length(frames, "default"))}

static func _get_length(frames: SpriteFrames, animation: String) -> float:
	var length := 0.0
	if frames.has_animation(animation):
		for frame in frames.get_frame_count(animation):
			length += frames.get_frame_duration(animation, frame)
		length /= frames.get_animation_speed(animation)
	return length

## how red it is from the last hits, from 0 to 1
func get_hit_flash(time: float) -> float:
	var flash := 0.0
	var next := _hits.bsearch(time, false)
	while next > 0 and _hits[next - 1] > time - Defines.Visuals.HIT_FADE * 2.0:
		next -= 1
		flash = maxf(flash, 1.0 - absf((time - _hits[next]) / Defines.Visuals.HIT_FADE - 1.0))
	return flash

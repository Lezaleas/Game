extends Node
class_name BattlePlayer

## Plays the timeline of a battle. It has a clock, and everything on screen depends only on the time it
## says, so it can go to any moment, forwards or backwards. The times are in seconds at speed 1

signal finished # the end of the battle has been shown

@export var view: BattleView

var timeline: BattleTimeline
var moment: BattleMoment # what is on screen now
var time: float = 0.0
var speed: float = Defines.Visuals.BATTLE_SPEED
var playing := false
var _shown_events: int = 0
var _stop_at: float = INF # it stops by itself at this time

func start(_timeline: BattleTimeline) -> void:
	timeline = _timeline
	go_to(0.0)
	playing = true

func play(_speed: float) -> void:
	speed = _speed
	playing = true
	_stop_at = INF

func pause() -> void:
	playing = false

## plays until the next turn starts, and stops there
func play_turn() -> void:
	var next := timeline.turns.bsearch(time, false)
	_stop_at = timeline.turns[next] if next < timeline.turns.size() else timeline.duration
	playing = true

func is_over() -> bool:
	return time >= timeline.duration

func go_to(new_time: float) -> void:
	_show(maxf(new_time, 0.0))

func _process(delta: float) -> void:
	if not playing: return
	var before := time
	# it goes on after the end of the battle, so the fighters keep moving
	_show(minf(time + delta * speed, _stop_at))
	_play_sounds(before, time)
	if time >= _stop_at:
		pause()

func _show(new_time: float) -> void:
	var was_over := is_over() and moment != null
	var count := timeline.count_events(new_time)
	if moment and count >= _shown_events:
		timeline.advance(moment, _shown_events, count)
	else:
		moment = timeline.get_moment_after(count)
	_shown_events = count
	time = new_time
	view.show_time(self)
	if is_over() and not was_over:
		finished.emit()

## each sound only once, even if it's in this frame several times
func _play_sounds(from: float, to: float) -> void:
	var played := {}
	for x in range(timeline.sound_times.bsearch(from, false), timeline.sound_times.bsearch(to, false)):
		if not timeline.sounds[x] in played:
			played[timeline.sounds[x]] = true
			AudioBus.play_sound(timeline.sounds[x])

extends Node
class_name BattlePlayer

## Plays the timeline of a battle. It has a clock, and everything on screen depends only on the time it
## says, so it can go to any moment, forwards or backwards. The times are in seconds at speed 1

@export var view: BattleView

var timeline: BattleTimeline
var moment: BattleMoment # what is on screen now
var time: float = 0.0
var speed: float = Defines.Visuals.BATTLE_SPEED
var rewinding := false
var _playing := false
var _shown_events: int = 0
var _stop_at: float = INF # it stops by itself at this time

func start(_timeline: BattleTimeline, report: BattleReport) -> void:
	timeline = _timeline
	view.start(self, report)
	go_to(0.0)
	play()

func play(_speed: float = speed) -> void:
	speed = _speed
	_playing = true
	rewinding = false
	_stop_at = INF

func pause() -> void:
	_playing = false
	rewinding = false

## plays backwards until the start, at the same speed
func rewind() -> void:
	_playing = true
	rewinding = true
	_stop_at = INF

## what the play button does. At the end of the battle it starts again
func toggle() -> void:
	if is_playing():
		pause()
	else:
		if is_over():
			go_to(0.0)
		play()

## plays until the next turn starts, and stops there
func play_turn() -> void:
	play()
	var next := timeline.turns.bsearch(time, false)
	_stop_at = timeline.turns[next] if next < timeline.turns.size() else timeline.duration

## goes to the start of this turn, or of the one before if it's already there
func step_back() -> void:
	pause()
	go_to(timeline.turns[maxi(0, timeline.turns.bsearch(minf(time, timeline.duration)) - 1)])

func is_playing() -> bool:
	return _playing and not is_over()

func is_over() -> bool:
	return time >= timeline.duration

## some time after the battle ended, or when it's stopped there
func is_finished() -> bool:
	return is_over() and (not _playing or time >= timeline.duration + Defines.Visuals.SUMMARY_DELAY)

func go_to(new_time: float) -> void:
	_show(clampf(new_time, 0.0, timeline.duration))

func _process(delta: float) -> void:
	if not _playing: return
	if rewinding:
		go_to(minf(time, timeline.duration) - delta * speed)
		if time == 0.0:
			pause()
		return
	var before := time
	# it goes on after the end of the battle, so the fighters keep moving
	_show(minf(time + delta * speed, _stop_at))
	_play_sounds(before, time)
	if time >= _stop_at:
		pause()

func _show(new_time: float) -> void:
	var count := timeline.count_events(new_time)
	if moment and count >= _shown_events:
		timeline.advance(moment, _shown_events, count)
	else:
		moment = timeline.get_moment_after(count)
	_shown_events = count
	time = new_time
	view.show_time(self)

## each sound only once, even if it's in this frame several times
func _play_sounds(from: float, to: float) -> void:
	var played := {}
	for x in range(timeline.sound_times.bsearch(from, false), timeline.sound_times.bsearch(to, false)):
		if not timeline.sounds[x] in played:
			played[timeline.sounds[x]] = true
			AudioBus.play_sound(timeline.sounds[x])

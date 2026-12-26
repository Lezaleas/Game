extends RefCounted
class_name BattleTimeline

## Everything the screen shows of a battle, and when. BattleAnimator makes it from the log. It can be asked
## about any time in any order, and always gives the same answer. The times are in seconds at speed 1

## something that is on screen for a while: a projectile, a clash or the name of an ultimate
class Cue:
	var start: float
	var end: float
	var event: BattleEvent # projectiles have the hit, or the evasion, that they end in

## cues of the same kind, sorted by when they start
class CueList:
	var cues: Array[Cue] = []
	var _starts: PackedFloat64Array = []
	var _longest: float = 0.0

	func add(event: BattleEvent, start: float, end: float) -> void:
		var cue := Cue.new()
		cue.event = event
		cue.start = start
		cue.end = end
		var place := _starts.bsearch(start, false)
		_starts.insert(place, start)
		cues.insert(place, cue)
		_longest = maxf(_longest, end - start)

	## the ones on screen at a time. They stay for longer if you give an extra time
	func get_active(time: float, extra: float = 0.0) -> Array[Cue]:
		var active: Array[Cue] = []
		var next := _starts.bsearch(time, false)
		while next > 0 and _starts[next - 1] > time - _longest - extra:
			next -= 1
			if time < cues[next].end + extra:
				active.append(cues[next])
		return active

const SNAPSHOT_EVENTS = 500 # a moment is saved each time this many events are shown

var duration: float # when the battle ends
var times: PackedFloat64Array = [] # when each event of the log is shown, by id
var turns: PackedFloat64Array = [] # when each turn starts
var tracks: Array[FighterTrack] = []
var projectiles := CueList.new()
var clashes := CueList.new()
var ultimates := CueList.new()
var sound_times: PackedFloat64Array = []
var sounds: PackedStringArray = []

var _events: Array[BattleEvent]
var _order: PackedVector2Array = [] # the time and id of each event, sorted
var _snapshots: Array[BattleMoment] = []

func add_sound(time: float, sound: String) -> void:
	var place := sound_times.bsearch(time, false)
	sound_times.insert(place, time)
	sounds.insert(place, sound)

## call it after adding everything
func finish(log: BattleLog) -> void:
	_events = log.events
	for id in times.size():
		_order.append(Vector2(times[id], id))
	_order.sort()
	var moment := log.start.copy()
	for x in _order.size():
		if x % SNAPSHOT_EVENTS == 0:
			_snapshots.append(moment.copy())
		moment.apply(_events[int(_order[x].y)])

## what has been shown until a time
func get_moment(time: float) -> BattleMoment:
	return get_moment_after(count_events(time))

## how many events have been shown until a time
func count_events(time: float) -> int:
	return _order.bsearch(Vector2(time, INF), false)

func get_moment_after(count: int) -> BattleMoment:
	var snapshot := mini(count / SNAPSHOT_EVENTS, _snapshots.size() - 1)
	var moment := _snapshots[snapshot].copy()
	advance(moment, snapshot * SNAPSHOT_EVENTS, count)
	return moment

## takes a moment from one number of shown events to a higher one
func advance(moment: BattleMoment, from: int, to: int) -> void:
	for x in range(from, to):
		moment.apply(_events[int(_order[x].y)])

## the turn that is being shown, from 0
func get_turn(time: float) -> int:
	return maxi(0, turns.bsearch(time, false) - 1)

func get_projectile_position(cue: Cue, time: float) -> Vector2:
	var from := tracks[cue.event.source].get_position(cue.start)
	var to := tracks[cue.event.target].get_position(cue.end)
	return from.lerp(to, (time - cue.start) / (cue.end - cue.start))

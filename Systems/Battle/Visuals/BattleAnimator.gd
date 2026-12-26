extends RefCounted
class_name BattleAnimator

## Decides when and how each event of a battle is shown, and puts it all in a BattleTimeline. It only
## reads the log, so changing it can't change a battle.
##
## Fighters walk all the time, one turn after another. Only clashes stop them, and ultimates if they have
## a pause (see Defines.Visuals). An event is shown when what caused it reaches its target, never before.
##
## The rules let everyone walk the whole turn before a clash, so sometimes the fighters have already walked
## past each other. On screen both teams stop where they meet instead. They get to where the rules say the
## next time they move

var _battle: Battle
var _timeline := BattleTimeline.new()
var _now: float = 0.0
var _turn_end: float = 0.0
var _settled: float = 0.0 # when the attacks and pushes shown until now are over
var _places: PackedFloat64Array = [] # where each fighter is drawn when all it has done until now is over
var _places_before: PackedFloat64Array = [] # the same, when the turn or the last clash started
var _held: PackedFloat64Array = [] # from there to where the rules say it is

static func animate(battle: Battle) -> BattleTimeline:
	return BattleAnimator.new(battle)._animate()

func _init(battle: Battle) -> void:
	_battle = battle

func _animate() -> BattleTimeline:
	for id in _battle.setup.fighters.size():
		var track := FighterTrack.new()
		track.start_x = _battle.events.start.fighters[id].position_x
		track.row = Defines.Visuals.FIRST_ROW + id % Defines.TEAM_SIZE * Defines.Visuals.ROW_GAP
		_timeline.tracks.append(track)
		_places.append(track.start_x)
		_held.append(0.0)
	for event in _battle.events.events:
		var time := _get_time(event)
		_timeline.times.append(time)
		_show(event, time)
	for track in _timeline.tracks:
		track.finish()
	for clash in _timeline.clashes.cues: # the runs need to know where everyone is
		_show_run(clash)
	_timeline.duration = _now
	_timeline.finish(_battle.events)
	return _timeline

func _get_time(event: BattleEvent) -> float:
	if event.cause != BattleEvent.NONE:
		return _get_time_after(_battle.events.events[event.cause], event)
	match event.type:
		BattleEvent.Type.TURN_STARTED:
			_now = _turn_end
			_turn_end = _now + Defines.TURN_DURATION
			_timeline.turns.append(_now)
			_places_before = _places.duplicate()
		BattleEvent.Type.ULTIMATE_CAST:
			_now = _timeline.turns[-1] + Defines.Visuals.ULTIMATE_PAUSE
			_turn_end = _now + Defines.TURN_DURATION
			return _timeline.turns[-1]
		BattleEvent.Type.CLASH_STARTED:
			_stop_where_they_meet()
			_now = maxf(_turn_end, _settled) # everyone has to be in place
			_turn_end = _now + Defines.Visuals.CLASH_DURATION
		BattleEvent.Type.BATTLE_ENDED:
			_now = maxf(_turn_end, _settled)
	return _now

func _get_time_after(cause: BattleEvent, event: BattleEvent) -> float:
	var time := _timeline.times[cause.id]
	match cause.type:
		BattleEvent.Type.CAST:
			var is_result := event.type == BattleEvent.Type.HIT or event.type == BattleEvent.Type.EVADED
			var fighter := event.source if event.source != BattleEvent.NONE else event.target
			# what the caster does happens when it attacks, and the rest when the attack lands
			if is_result or fighter != cause.source:
				return time + Defines.Visuals.PROJECTILE_DURATION
		BattleEvent.Type.ULTIMATE_CAST:
			return time + Defines.Visuals.ULTIMATE_PAUSE
		BattleEvent.Type.CLASH_WON:
			if event.type == BattleEvent.Type.CLASH_EVADED or event.type == BattleEvent.Type.CLASH_CRITICAL:
				return time + Defines.Visuals.CLASH_DASH_IN
	return time

func _show(event: BattleEvent, time: float) -> void:
	match event.type:
		BattleEvent.Type.WALKED:
			_move(event.target, time, Defines.TURN_DURATION, event.amount)
		BattleEvent.Type.MOVED:
			_push(event.target, time, event.amount)
		BattleEvent.Type.CLASH_STARTED:
			_timeline.tracks[event.source].add_animation(time, "clashing")
			_timeline.tracks[event.target].add_animation(time, "clashing")
		BattleEvent.Type.CLASH_WON:
			_timeline.clashes.add(event, time, time + Defines.Visuals.CLASH_INFO_DURATION)
		BattleEvent.Type.CAST:
			_show_magic(event.source, time)
		BattleEvent.Type.HIT:
			var direction := 1.0 if BattleMoment.get_team(event.target) == 0 else -1.0
			_push(event.target, time, -direction * event.amount)
			_show_impact(event, time)
		BattleEvent.Type.EVADED:
			_show_impact(event, time)
		BattleEvent.Type.ULTIMATE_CAST:
			_show_magic(event.source, time)
			_timeline.ultimates.add(event, time, time + Defines.Visuals.ULTIMATE_DURATION)

func _push(fighter: int, time: float, distance: float) -> void:
	_move(fighter, time, Defines.Visuals.PUSH_DURATION, distance)
	_settled = maxf(_settled, time + Defines.Visuals.PUSH_DURATION)

## a fighter that was held back gets to its real place now. If it's pushed back, the push starts from there
func _move(fighter: int, time: float, duration: float, distance: float) -> void:
	var released := _held[fighter]
	if released * distance < 0.0:
		released = clampf(released, -absf(distance), absf(distance))
	_held[fighter] -= released
	_places[fighter] += distance + released
	_timeline.tracks[fighter].add_movement(time, duration, distance + released)

## makes the last steps before a clash shorter, so nobody walks past the place where both teams get in range
func _stop_where_they_meet() -> void:
	var reach: float = Defines.CLASH_ENGAGE_RANGE
	var blue := _get_front(0, _places)
	var red := _get_front(1, _places)
	if red - blue > reach or is_equal_approx(red - blue, reach):
		_places_before = _places.duplicate()
		return
	var blue_before := _get_front(0, _places_before)
	var red_before := _get_front(1, _places_before)
	# how much of the way they had walked when they got in range
	var weight := 0.0
	if red_before - blue_before > reach:
		weight = inverse_lerp(red_before - blue_before, red - blue, reach)
	var middle := (lerpf(blue_before, blue, weight) + lerpf(red_before, red, weight)) / 2.0
	for id in _places.size():
		var place := minf(_places[id], middle - reach / 2.0) if BattleMoment.get_team(id) == 0 \
			else maxf(_places[id], middle + reach / 2.0)
		if place != _places[id]:
			_timeline.tracks[id].add_movement(_turn_end - Defines.TURN_DURATION, Defines.TURN_DURATION, place - _places[id])
			_held[id] += _places[id] - place
			_places[id] = place
	_places_before = _places.duplicate()

## the place of the fighter of a team that is closest to the enemies
func _get_front(team: int, places: PackedFloat64Array) -> float:
	var front := -INF if team == 0 else INF
	for id in places.size():
		if BattleMoment.get_team(id) == team:
			front = maxf(front, places[id]) if team == 0 else minf(front, places[id])
	return front

## the winner of a clash runs to the loser. With the same strength both run, and they meet in the middle
func _show_run(clash: BattleTimeline.Cue) -> void:
	var winner := _timeline.tracks[clash.event.source]
	var loser := _timeline.tracks[clash.event.target]
	var from := winner.get_position(clash.start)
	var to := loser.get_position(clash.start)
	if clash.event.is_tie():
		var middle := (from + to) / 2.0
		var side := Vector2(Defines.Visuals.FIGHTER_SIZE.x / 2.0 * signf(from.x - to.x), 0.0)
		winner.add_dash(clash.start, middle + side)
		loser.add_dash(clash.start, middle - side)
	else:
		winner.add_dash(clash.start, to)

func _show_magic(fighter: int, time: float) -> void:
	_timeline.tracks[fighter].add_animation(time, "magic")
	_timeline.add_sound(time, "magic")

func _show_impact(event: BattleEvent, time: float) -> void:
	_timeline.projectiles.add(event, _timeline.times[event.cause], time)
	_timeline.tracks[event.target].add_animation(time, "damaged")
	_timeline.tracks[event.target].add_hit(time)
	_timeline.add_sound(time, "damaged")
	_settled = maxf(_settled, time)

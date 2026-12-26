extends RefCounted
class_name BattleAnimator

## Decides when and how each event of a battle is shown, and puts it all in a BattleTimeline. It only
## reads the log, so changing it can't change a battle.
##
## Fighters walk all the time, one turn after another. Only clashes stop them, and ultimates if they have
## a pause (see Defines.Visuals). An event is shown when what caused it reaches its target, never before

var _battle: Battle
var _timeline := BattleTimeline.new()
var _now: float = 0.0
var _turn_end: float = 0.0
var _settled: float = 0.0 # when the attacks and pushes shown until now are over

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
	for event in _battle.events.events:
		var time := _get_time(event)
		_timeline.times.append(time)
		_show(event, time)
	for track in _timeline.tracks:
		track.finish()
	for clash in _timeline.clashes.cues: # the runs need to know where everyone is
		var winner := _timeline.tracks[clash.event.source]
		winner.add_dash(clash.start, _timeline.tracks[clash.event.target].get_position(clash.start))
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
		BattleEvent.Type.ULTIMATE_CAST:
			_now = _timeline.turns[-1] + Defines.Visuals.ULTIMATE_PAUSE
			_turn_end = _now + Defines.TURN_DURATION
			return _timeline.turns[-1]
		BattleEvent.Type.CLASH_STARTED:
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
			_timeline.tracks[event.target].add_movement(time, Defines.TURN_DURATION, event.amount)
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
	_timeline.tracks[fighter].add_movement(time, Defines.Visuals.PUSH_DURATION, distance)
	_settled = maxf(_settled, time + Defines.Visuals.PUSH_DURATION)

func _show_magic(fighter: int, time: float) -> void:
	_timeline.tracks[fighter].add_animation(time, "magic")
	_timeline.add_sound(time, "magic")

func _show_impact(event: BattleEvent, time: float) -> void:
	_timeline.projectiles.add(event, _timeline.times[event.cause], time)
	_timeline.tracks[event.target].add_animation(time, "damaged")
	_timeline.tracks[event.target].add_hit(time)
	_timeline.add_sound(time, "damaged")
	_settled = maxf(_settled, time)

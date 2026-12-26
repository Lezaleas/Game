extends TestScene

## Checks when and where the screen shows each thing of the test battles, without a window:
##   godot --headless --path . res://Tests/TimelineTests.tscn

const INSTANT = 0.0000001 # of time. Some pushes are of 280000 pixels in 0.2 seconds, so it has to be tiny
const NEAR = 0.01 # of distance

var _problems: Dictionary[String, PackedStringArray] = {
	"Nothing is shown before what caused it": [],
	"Only clashes and ultimates stop the fighters": [],
	"Everyone is in place when a clash starts and when the battle ends": [],
	"Nobody walks past the enemies before a clash": [],
	"The winner of a clash runs to the loser, and both meet in the middle after a tie": [],
	"Projectiles start at the caster and end at the target": [],
	"Every attack, clash and ultimate is on screen": [],
	"Fighters never jump from one place to another": [],
	"Any moment is the same, coming from the start or from the end": [],
}

func run() -> void:
	for index in TestBattles.COUNT:
		var battle := Battle.new(TestBattles.get_setup(index))
		battle.simulator.simulate()
		var timeline := BattleAnimator.animate(battle)
		_check_causes(index, battle, timeline)
		_check_turns(index, battle, timeline)
		_check_places(index, battle, timeline)
		_check_cues(index, battle, timeline)
		_check_movement(index, timeline)
		if index % 10 == 0:
			_check_moments(index, battle, timeline)
	for title in _problems:
		check(title, _problems[title])

func _fail(title: String, index: int, problem: String) -> void:
	assert(title in _problems)
	_problems[title].append("battle %d: %s" % [index, problem])

func _check_causes(index: int, battle: Battle, timeline: BattleTimeline) -> void:
	for event in battle.events.events:
		if event.cause != BattleEvent.NONE and timeline.times[event.id] < timeline.times[event.cause]:
			_fail("Nothing is shown before what caused it", index, str(event))
	for cue in timeline.projectiles.cues:
		if not is_equal_approx(timeline.times[cue.event.id], cue.end):
			_fail("Nothing is shown before what caused it", index, "hit before it lands: %s" % cue.event)

func _check_turns(index: int, battle: Battle, timeline: BattleTimeline) -> void:
	var stops := {} # turns with something that can stop the fighters
	for event in battle.events.events:
		if event.type == BattleEvent.Type.CLASH_STARTED or event.type == BattleEvent.Type.ULTIMATE_CAST:
			stops[event.turn] = true
	for x in range(1, timeline.turns.size()):
		var length := timeline.turns[x] - timeline.turns[x - 1]
		var is_right := length >= Defines.TURN_DURATION - INSTANT if x in stops \
			else is_equal_approx(length, Defines.TURN_DURATION)
		if not is_right:
			_fail("Only clashes and ultimates stop the fighters", index, "turn %d lasts %.3f" % [x, length])

## compares where the fighters are drawn with where the log says they are. The ones that walked too far
## before a clash are held where both teams met until they walk again
func _check_places(index: int, battle: Battle, timeline: BattleTimeline) -> void:
	var moment := battle.events.start.copy()
	var held := {}
	for event in battle.events.events:
		if event.type == BattleEvent.Type.WALKED:
			held.erase(event.target)
		if event.type == BattleEvent.Type.CLASH_STARTED or event.type == BattleEvent.Type.BATTLE_ENDED:
			var drawn := timeline.tracks.map(func(track): return track.get_position(timeline.times[event.id]).x)
			var fronts := [drawn.slice(0, Defines.TEAM_SIZE).max(), drawn.slice(Defines.TEAM_SIZE).min()]
			if event.type == BattleEvent.Type.CLASH_STARTED and fronts[1] - fronts[0] < Defines.CLASH_ENGAGE_RANGE - NEAR:
				_fail("Nobody walks past the enemies before a clash", index, "%.2f and %.2f, %s" % [fronts[0], fronts[1], event])
			for x in moment.fighters.size():
				var team := BattleMoment.get_team(x)
				var missing: float = (moment.fighters[x].position_x - drawn[x]) * (1 if team == 0 else -1)
				# numbers this big have fewer decimals, and a fighter can end very far away
				if absf(missing) < maxf(NEAR, absf(drawn[x]) * 0.000001): continue
				if event.type == BattleEvent.Type.CLASH_STARTED and absf(drawn[x] - fronts[team]) < NEAR:
					held[x] = true
				if missing < 0.0 or not x in held:
					_fail("Everyone is in place when a clash starts and when the battle ends", index,
						"fighter %d is drawn at %.2f and is at %.2f, %s" % [x, drawn[x], moment.fighters[x].position_x, event])
		moment.apply(event)

func _check_cues(index: int, battle: Battle, timeline: BattleTimeline) -> void:
	var expected := {"projectiles": 0, "clashes": 0, "ultimates": 0}
	for event in battle.events.events:
		match event.type:
			BattleEvent.Type.HIT, BattleEvent.Type.EVADED: expected.projectiles += 1
			BattleEvent.Type.CLASH_WON: expected.clashes += 1
			BattleEvent.Type.ULTIMATE_CAST: expected.ultimates += 1
	for kind in expected:
		if timeline.get(kind).cues.size() != expected[kind]:
			_fail("Every attack, clash and ultimate is on screen", index,
				"%d %s instead of %d" % [timeline.get(kind).cues.size(), kind, expected[kind]])
	for cue in timeline.projectiles.cues:
		var middle := (cue.start + cue.end) / 2.0
		if not cue in timeline.projectiles.get_active(middle):
			_fail("Every attack, clash and ultimate is on screen", index, "projectile not drawn: %s" % cue.event)
		var from := timeline.tracks[cue.event.source].get_position(cue.start)
		var to := timeline.tracks[cue.event.target].get_position(cue.end)
		if timeline.get_projectile_position(cue, cue.start).distance_to(from) > NEAR \
				or timeline.get_projectile_position(cue, cue.end).distance_to(to) > NEAR:
			_fail("Projectiles start at the caster and end at the target", index, str(cue.event))

	for clash in timeline.clashes.cues:
		var paths := []
		for x in [clash.event.source, clash.event.target]:
			var track := timeline.tracks[x]
			paths.append(track.get_dash(clash.start + Defines.Visuals.CLASH_DASH_IN))
		var gap := timeline.tracks[clash.event.target].get_position(clash.start) \
			- timeline.tracks[clash.event.source].get_position(clash.start)
		var expected_paths := [gap, Vector2.ZERO]
		if clash.event.is_tie(): # they stop side by side
			var half := (gap - Vector2(Defines.Visuals.FIGHTER_SIZE.x * signf(gap.x), 0)) / 2.0
			expected_paths = [half, -half]
		if paths[0].distance_to(expected_paths[0]) > NEAR or paths[1].distance_to(expected_paths[1]) > NEAR:
			_fail("The winner of a clash runs to the loser, and both meet in the middle after a tie", index,
				"they run %s instead of %s, %s" % [paths, expected_paths, clash.event])

## an instant later, a fighter has to be in almost the same place
func _check_movement(index: int, timeline: BattleTimeline) -> void:
	for x in timeline.tracks.size():
		var time := 0.0
		while time < timeline.duration:
			var distance := timeline.tracks[x].get_position(time).distance_to(timeline.tracks[x].get_position(time + INSTANT))
			if distance > 1.0:
				_fail("Fighters never jump from one place to another", index, "fighter %d at %.2f moves %.1f" % [x, time, distance])
			time += 0.05

func _check_moments(index: int, battle: Battle, timeline: BattleTimeline) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = index
	var forward := battle.events.start.copy()
	var count := 0
	var time := 0.0
	while time < timeline.duration:
		time += rng.randf_range(0.0, 3.0)
		timeline.advance(forward, count, timeline.count_events(time))
		count = timeline.count_events(time)
		var jumped := timeline.get_moment(time)
		if str(forward.to_array()) != str(jumped.to_array()) or str(forward.stats.to_array()) != str(jumped.stats.to_array()):
			_fail("Any moment is the same, coming from the start or from the end", index, "at %.2f" % time)
	# the screen shows some things later than others, but at the end all the numbers are the ones of the log
	var from_log := battle.events.start.copy()
	for event in battle.events.events:
		from_log.apply(event)
	var difference := _find_difference(from_log.stats, forward.stats)
	if difference:
		_fail("Any moment is the same, coming from the start or from the end", index, difference)

func _find_difference(a: BattleStats, b: BattleStats) -> String:
	for x in a.fighters.size():
		if not _are_near(a.fighters[x].to_array(), b.fighters[x].to_array()):
			return "fighter %d ends with %s instead of %s" % [x, b.fighters[x].to_array(), a.fighters[x].to_array()]
	for id in a.skills:
		var totals := a.skills[id].totals
		for key in totals:
			if not _are_near([totals[key]], [b.skills[id].totals.get(key, INF)]):
				return "skill %d ends with %s instead of %s" % [id, b.skills[id].totals, totals]
	return ""

## the order changes how the decimals add up
func _are_near(a: Array, b: Array) -> bool:
	for x in a.size():
		if absf(a[x] - b[x]) > maxf(0.001, absf(a[x]) * 0.00001):
			return false
	return true

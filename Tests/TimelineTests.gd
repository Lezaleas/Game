extends TestScene

## Checks when and where the screen shows each thing of the test battles, without a window:
##   godot --headless --path . res://Tests/TimelineTests.tscn

const INSTANT = 0.0000001 # of time. Some pushes are of 280000 pixels in 0.2 seconds, so it has to be tiny
const NEAR = 0.01 # of distance

var _problems: Dictionary[String, PackedStringArray] = {
	"Nothing is shown before what caused it": [],
	"Only clashes and ultimates stop the fighters": [],
	"Everyone is in place when a clash starts and when the battle ends": [],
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

## compares where the fighters are drawn with where the log says they are
func _check_places(index: int, battle: Battle, timeline: BattleTimeline) -> void:
	var moment := battle.events.start.copy()
	for event in battle.events.events:
		if event.type == BattleEvent.Type.CLASH_STARTED or event.type == BattleEvent.Type.BATTLE_ENDED:
			for x in moment.fighters.size():
				var drawn := timeline.tracks[x].get_position(timeline.times[event.id]).x
				if absf(drawn - moment.fighters[x].position_x) > NEAR:
					_fail("Everyone is in place when a clash starts and when the battle ends", index,
						"fighter %d is drawn at %.2f and is at %.2f, %s" % [x, drawn, moment.fighters[x].position_x, event])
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
		if str(forward.to_array()) != str(timeline.get_moment(time).to_array()):
			_fail("Any moment is the same, coming from the start or from the end", index, "at %.2f" % time)

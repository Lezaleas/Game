extends Resource
class_name AdvantageTable

## How long it takes to win with each advantage. An advantage of 0.1 is a team that pushes 10% harder than
## an identical one. With it, how long a team takes to win says how big its advantage seems to be.
##
## Tools/AdvantageRun.tscn makes the table. Run it again after big changes to the balance

@export var advantages: Array[float] = [] # from the smallest one
## how long it takes to win with each of them, in seconds of battle time. A row for each stage
@export var seconds: Array[PackedFloat64Array] = []

## how fast the blue team wins, as battles per second. If it loses it's negative, so the average of many
## battles is 0 when both teams are equal. A battle that takes too long is a tie
static func measure(setup: BattleSetup) -> float:
	var battle := Battle.new(setup)
	battle.events.recording = false
	var won := battle.simulator.simulate(Defines.ADVANTAGE_TIME_LIMIT)
	if battle.state.turn >= Defines.seconds_to_turns(Defines.ADVANTAGE_TIME_LIMIT):
		return 0.0
	return (1.0 if won else -1.0) / (battle.state.turn * Defines.TURN_DURATION)

## how many times harder than the other team it pushes, for a team that wins at this speed on average.
## 1 is no advantage, and less than 1 means that the other team has it
func get_push(stage: int, speed: float) -> float:
	var row := seconds[stage]
	var low_speed := 0.0
	var low_push := 0.0 # as a logarithm, so twice as hard and half as hard are at the same distance from 1
	for x in advantages.size():
		var high_speed := 1.0 / row[x]
		var high_push := log(1.0 + advantages[x])
		if absf(speed) <= high_speed or x == advantages.size() - 1: # faster than the last one follows the same line
			return exp(signf(speed) * lerpf(low_push, high_push, inverse_lerp(low_speed, high_speed, absf(speed))))
		low_speed = high_speed
		low_push = high_push
	return 1.0

extends BattleHandler
class_name ManaHandler

## Runs the mana relay: decay, ultimates, and passing the turn to the next fighter

var _decay_per_turn: float
var _turn_limit: int

## gives every fighter their generator and ultimate
func setup() -> void:
	_decay_per_turn = Defines.MANA_DECAY[battle.setup.stage] * Defines.TURN_DURATION
	_turn_limit = Defines.seconds_to_turns(Defines.MANA_TIME_LIMIT)
	for fighter in battle.state.fighters:
		var data := battle.setup.fighters[fighter.id]
		fighter.mana.generator = battle.state.skills.add_skill(fighter, data.generator)
		fighter.mana.ultimate = battle.state.skills.add_skill(fighter, data.ultimate)

## called by generators. Does nothing unless it's the fighter's turn in the relay
func gain_mana(fighter: FighterState, amount: float) -> void:
	if fighter == fighter.parent.relay.get_active():
		fighter.mana.gain(maxf(0.0, amount))

func process_turn() -> void:
	var casters: Array[FighterState] = []
	for team in battle.state.teams:
		var caster := _process_team(team)
		if caster:
			casters.append(caster)
	# when both teams cast on the same turn, both relays move on before any mana is given or
	# any effect happens, so neither side gets an advantage
	var events := battle.events
	var cast_events: Array[int] = []
	for caster in casters:
		var ultimate := caster.mana.ultimate
		events.skill = ultimate.id
		cast_events.append(events.add(BattleEvent.Type.ULTIMATE_CAST, caster, null,
			Defines.seconds_to_turns(ultimate.cast_time), Defines.seconds_to_turns(ultimate.duration)))
		events.open(cast_events.back())
		_spend_mana(caster)
		events.close()
	for x in casters.size():
		var receiver := casters[x].get_enemy_team().relay.get_receiver()
		events.skill = casters[x].mana.ultimate.id
		events.open(cast_events[x])
		receiver.mana.gain_undecayable(Defines.MANA_GIVEN_TO_ENEMY)
		events.close()
	for x in casters.size():
		events.skill = casters[x].mana.ultimate.id
		events.open(cast_events[x])
		battle.ultimate_cast.emit(casters[x])
		casters[x].mana.ultimate.cast()
		events.close()
	events.skill = BattleEvent.NONE

## updates a team's relay and returns the fighter who has to cast this turn, if any
func _process_team(team: TeamState) -> FighterState:
	var relay := team.relay
	if relay.is_casting():
		relay.cast_turns_left -= 1
		if not relay.is_casting():
			relay.advance()
		return null

	var fighter := relay.get_active()
	if fighter.mana.is_full():
		return fighter
	fighter.mana.decay(_decay_per_turn)
	relay.turns_active += 1
	if relay.turns_active >= _turn_limit:
		battle.log_entry("%s ran out of time to cast" % fighter)
		relay.advance(true)
	return null

func _spend_mana(caster: FighterState) -> void:
	var relay := caster.parent.relay
	relay.get_next().mana.gain(caster.mana.spend())
	relay.cast_turns_left = Defines.seconds_to_turns(caster.mana.ultimate.cast_time)
	if not relay.is_casting():
		relay.advance()

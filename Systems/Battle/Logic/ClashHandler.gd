extends BattleHandler
class_name ClashHandler

var blue_clasher: FighterState
var red_clasher: FighterState
var tiebreaker: = true

func process_clash() -> void:
	while not state.finished and _engage_range_detect():
		_resolve_clash()

func _engage_range_detect():
	blue_clasher = state.teams[0].get_front_fighter()
	red_clasher = state.teams[1].get_front_fighter()
	if (red_clasher.position_x - blue_clasher.position_x) <= Defines.CLASH_ENGAGE_RANGE:
		blue_clasher.clashed = true
		red_clasher.clashed = true
		return true
	return false

func _resolve_clash() -> void:
	events.open(events.add(BattleEvent.Type.CLASH_STARTED, blue_clasher, red_clasher))
	_fight()
	events.close()

func _fight() -> void:
	#region Clash Start Event
	var clash_event = CmdClashStart.new(blue_clasher, red_clasher)
	clash_event = skills.resolve(clash_event)
	if clash_event.is_cancelled: return
	blue_clasher = clash_event.blue_clasher
	red_clasher = clash_event.red_clasher
	#endregion
	blue_clasher.clash_fought += 1
	red_clasher.clash_fought += 1
	var blue_strength: float = (blue_clasher.attributes[Defines.ATTRIBUTE.Pwr].current + clash_event.blue_strength_bonus) * blue_clasher.stamina
	var red_strength: float = (red_clasher.attributes[Defines.ATTRIBUTE.Pwr].current + clash_event.red_strength_bonus) * red_clasher.stamina
	_decide_winner(blue_strength, red_strength, clash_event.changes)

func _decide_winner(blue_strength: float, red_strength: float, changes: Array) -> void:
	var winner := _get_winner(blue_strength, red_strength)
	var loser := red_clasher if winner == blue_clasher else blue_clasher

	winner.clash_won += 1
	events.open(events.add(BattleEvent.Type.CLASH_WON, winner, loser,
		maxi(roundi(blue_strength), roundi(red_strength)), mini(roundi(blue_strength), roundi(red_strength))))
	_log_changes(winner, blue_strength, red_strength, changes)
	if roundi(blue_strength) == roundi(red_strength):
		tiebreaker = not tiebreaker
	_apply_victory(winner, loser)
	events.close()

## compares whole numbers, so a tiny difference in how the computer adds them up is still a tie
func _get_winner(blue_strength: float, red_strength: float) -> FighterState:
	if roundi(blue_strength) == roundi(red_strength):
		return blue_clasher if tiebreaker else red_clasher
	return blue_clasher if roundi(blue_strength) > roundi(red_strength) else red_clasher

## writes how much strength each skill gave, and if someone else would have won without it
func _log_changes(winner: FighterState, blue_strength: float, red_strength: float, changes: Array) -> void:
	var acting := events.skill
	for change: CmdEvent.Change in changes:
		var helped := blue_clasher if change.number == 0 else red_clasher
		var strength := change.amount * helped.stamina
		var winner_without := _get_winner(blue_strength - strength, red_strength) if helped == blue_clasher \
			else _get_winner(blue_strength, red_strength - strength)
		events.skill = change.skill
		events.add(BattleEvent.Type.STRENGTH_CHANGED, null, helped, strength, 0.0,
			int(helped == winner and winner_without != winner))
	events.skill = acting

func _apply_victory(winner: FighterState, loser: FighterState) -> void:
	winner.gain_stamina(-Defines.STAMINA_LOSS_VICTORY)

	#region Clash Evasion ------------------------------------
	var loser_eva = loser.attributes[Defines.ATTRIBUTE.Eva].current
	var winner_acc = winner.attributes[Defines.ATTRIBUTE.Acc].current
	var is_evaded: bool = rng.randf() < (loser_eva - winner_acc) / 100.0
	if skills.is_heard(Defines.CMD_EVENT_TYPE.ClashEvasion):
		var evasion_event = CmdClashEvasion.new(blue_clasher, red_clasher)
		evasion_event.is_evaded = is_evaded
		is_evaded = skills.resolve(evasion_event).is_evaded

	if is_evaded:
		events.add(BattleEvent.Type.CLASH_EVADED, winner, loser)
		winner.gain_stamina(-Defines.STAMINA_LOSS_VICTORY) # Lose double stamina
		return # Skip link attacks
	#endregion -----------------------------------------------
	
	#region Clash Crit ---------------------------------------
	var winner_crit = winner.attributes[Defines.ATTRIBUTE.Crit].current
	var loser_cdef = loser.attributes[Defines.ATTRIBUTE.Cdef].current
	var is_critical: bool = rng.randf() < (winner_crit - loser_cdef) / 100.0
	var critical_mult: float = Defines.CLASH_CRIT_MULT
	if skills.is_heard(Defines.CMD_EVENT_TYPE.ClashCrit):
		var crit_event = CmdClashCrit.new(blue_clasher, red_clasher)
		crit_event.is_critical = is_critical
		crit_event = skills.resolve(crit_event)
		is_critical = crit_event.is_critical
		critical_mult = crit_event.critical_mult

	var crit_mult = 1.0
	if is_critical:
		crit_mult = critical_mult
		events.add(BattleEvent.Type.CLASH_CRITICAL, winner, loser, crit_mult)
	#endregion -----------------------------------------------

	_cast_link_attacks(winner, loser, crit_mult)
			
		
func _cast_link_attacks(clash_winner: FighterState, defender: FighterState, crit_mult: float = 1.0):
	var damage_mult = 1.0 * crit_mult as float
	var attackers := clash_winner.get_allied_team().fighters.duplicate()
	attackers.erase(clash_winner)
	#region Clash Link Event
	var clash_link_event = CmdClashLink.new(clash_winner, attackers, defender, damage_mult)
	clash_link_event = skills.resolve(clash_link_event)
	if clash_link_event.is_cancelled: return
	attackers = clash_link_event.links
	defender = clash_link_event.loser
	damage_mult = clash_link_event.damage_mult
	#endregion
	var changes := [] # of CmdEvent.Change
	if crit_mult != 1.0:
		changes.append(CmdEvent.Change.new(BattleEvent.NONE, crit_mult - 1.0))
	changes.append_array(clash_link_event.changes)
	# if a skill changed who attacks, the attacks are its doing
	var acting := events.skill
	events.skill = clash_link_event.links_skill
	var attack_handler := battle.attack_handler
	for fighter in attackers:
		attack_handler.cast(fighter, 0, damage_mult, Defines.TARGETING_TYPE.Choose, defender, [], changes)
	events.skill = acting

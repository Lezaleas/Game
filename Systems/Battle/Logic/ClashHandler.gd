extends BattleHandler
class_name ClashHandler

var blue_clasher: FighterState
var red_clasher: FighterState
var tiebreaker: = true

func process_clash() -> void:
	while not battle.state.finished and _engage_range_detect():
		_resolve_clash()

func _engage_range_detect():
	blue_clasher = battle.state.teams[0].get_rightmost_fighter()
	red_clasher = battle.state.teams[1].get_leftmost_fighter()
	if (red_clasher.position_x - blue_clasher.position_x) <= Defines.CLASH_ENGAGE_RANGE:
		blue_clasher.clashed = true
		red_clasher.clashed = true
		return true
	return false

func _resolve_clash() -> void:
	battle.events.open(battle.events.add(BattleEvent.Type.CLASH_STARTED, blue_clasher, red_clasher))
	_fight()
	battle.events.close()

func _fight() -> void:
	#region Clash Start Event
	var clash_event = CmdClashStart.new(blue_clasher, red_clasher)
	clash_event = battle.resolve(clash_event)
	if clash_event.is_cancelled: return
	blue_clasher = clash_event.blue_clasher
	red_clasher = clash_event.red_clasher
	#endregion
	blue_clasher.clash_fought += 1
	red_clasher.clash_fought += 1
	var blue_strength: float = (blue_clasher.attributes[Defines.ATTRIBUTE.Pwr].current + clash_event.blue_strength_bonus) * blue_clasher.stamina
	var red_strength: float = (red_clasher.attributes[Defines.ATTRIBUTE.Pwr].current + clash_event.red_strength_bonus) * red_clasher.stamina
	_decide_winner(blue_strength, red_strength, clash_event.changes)

func _decide_winner(blue_strength: float, red_strength: float, changes: Array[CmdEvent.Change]) -> void:
	var winner := _get_winner(blue_strength, red_strength)
	var loser := red_clasher if winner == blue_clasher else blue_clasher

	winner.clash_won += 1
	battle.events.open(battle.events.add(BattleEvent.Type.CLASH_WON, winner, loser,
		maxi(roundi(blue_strength), roundi(red_strength)), mini(roundi(blue_strength), roundi(red_strength))))
	_log_changes(winner, blue_strength, red_strength, changes)
	if roundi(blue_strength) == roundi(red_strength):
		tiebreaker = not tiebreaker
	_apply_victory(winner, loser)
	battle.events.close()

## compares whole numbers, so a tiny difference in how the computer adds them up is still a tie
func _get_winner(blue_strength: float, red_strength: float) -> FighterState:
	if roundi(blue_strength) == roundi(red_strength):
		return blue_clasher if tiebreaker else red_clasher
	return blue_clasher if roundi(blue_strength) > roundi(red_strength) else red_clasher

## writes how much strength each skill gave, and if someone else would have won without it
func _log_changes(winner: FighterState, blue_strength: float, red_strength: float, changes: Array[CmdEvent.Change]) -> void:
	var acting := battle.events.skill
	for change in changes:
		var helped := blue_clasher if change.number == 0 else red_clasher
		var strength := change.amount * helped.stamina
		var winner_without := _get_winner(blue_strength - strength, red_strength) if helped == blue_clasher \
			else _get_winner(blue_strength, red_strength - strength)
		battle.events.skill = change.skill
		battle.events.add(BattleEvent.Type.STRENGTH_CHANGED, null, helped, strength, 0.0,
			int(helped == winner and winner_without != winner))
	battle.events.skill = acting

func _apply_victory(winner: FighterState, loser: FighterState) -> void:
	winner.gain_stamina(-Defines.STAMINA_LOSS_VICTORY)

	#region Clash Evasion ------------------------------------
	var evasion_event = CmdClashEvasion.new(blue_clasher, red_clasher)
	var loser_eva = loser.attributes[Defines.ATTRIBUTE.Eva].current
	var winner_acc = winner.attributes[Defines.ATTRIBUTE.Acc].current
	if battle.rng.randf() < (loser_eva - winner_acc) / 100.0:
		evasion_event.is_evaded = true
	
	evasion_event = battle.resolve(evasion_event)
	if evasion_event.is_evaded:
		battle.events.add(BattleEvent.Type.CLASH_EVADED, winner, loser)
		winner.gain_stamina(-Defines.STAMINA_LOSS_VICTORY) # Lose double stamina
		return # Skip link attacks
	#endregion -----------------------------------------------
	
	#region Clash Crit ---------------------------------------
	var crit_event = CmdClashCrit.new(blue_clasher, red_clasher)
	var winner_crit = winner.attributes[Defines.ATTRIBUTE.Crit].current
	var loser_cdef = loser.attributes[Defines.ATTRIBUTE.Cdef].current
	if battle.rng.randf() < (winner_crit - loser_cdef) / 100.0:
		crit_event.is_critical = true
	
	crit_event = battle.resolve(crit_event)
	var crit_mult = 1.0
	if crit_event.is_critical:
		crit_mult = crit_event.critical_mult
		battle.events.add(BattleEvent.Type.CLASH_CRITICAL, winner, loser, crit_mult)
	#endregion -----------------------------------------------

	_cast_link_attacks(winner, loser, crit_mult)
			
		
func _cast_link_attacks(clash_winner: FighterState, defender: FighterState, crit_mult: float = 1.0):
	var damage_mult = 1.0 * crit_mult as float
	var attackers = [] as Array[FighterState]
	for fighter in clash_winner.get_allied_team().fighters:
		if fighter == clash_winner: continue
		attackers.append(fighter)
	#region Clash Link Event
	var clash_link_event = CmdClashLink.new(clash_winner, attackers, defender, damage_mult)
	clash_link_event = battle.resolve(clash_link_event)
	if clash_link_event.is_cancelled: return
	attackers = clash_link_event.links
	defender = clash_link_event.loser
	damage_mult = clash_link_event.damage_mult
	#endregion
	var changes: Array[CmdEvent.Change] = []
	if crit_mult != 1.0:
		changes.append(CmdEvent.Change.new(BattleEvent.NONE, crit_mult - 1.0))
	changes.append_array(clash_link_event.changes)
	# if a skill changed who attacks, the attacks are its doing
	var acting := battle.events.skill
	battle.events.skill = clash_link_event.links_skill
	for fighter in attackers:
		battle.attack_handler.cast(fighter, 0, damage_mult, Defines.TARGETING_TYPE.Choose, defender, [], changes)
	battle.events.skill = acting

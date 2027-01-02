extends BattleHandler
class_name FighterLogic

func walk_forward(fighter: FighterState) -> void:
	if fighter.clashed: return
	var distance: float = fighter.attributes[Defines.ATTRIBUTE.Agi].current * fighter.direction * Defines.MOVE_SPEED
	var slow: float = Defines.FREEZE_SLOW if fighter.buffs.has(Defines.BUFF.Freeze) else 1.0
	#region Walk Event
	if skills.is_heard(Defines.CMD_EVENT_TYPE.Walk, fighter):
		var cmd_walk: CmdWalk = skills.resolve(CmdWalk.new(fighter, distance))
		if cmd_walk.is_cancelled: return
		events.open(fighter.walk(cmd_walk.distance / slow))
		events.add_changes(BattleEvent.Type.WALK_CHANGED, cmd_walk.changes, fighter, 1.0 / slow)
		events.close()
		return
	#endregion
	fighter.walk(distance / slow)

func process_turn(fighter: FighterState) -> void:
	if fighter.stamina < Defines.MAX_STAMINA and not fighter.buffs.has(Defines.BUFF.Poison):
		fighter.gain_stamina(Defines.STAMINA_GAIN_TURN)
	fighter.clashed = false

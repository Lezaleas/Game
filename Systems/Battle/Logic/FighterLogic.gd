extends BattleHandler
class_name FighterLogic

func walk_forward(fighter: FighterState) -> void:
	if fighter.clashed: return
	var distance = fighter.attributes[Defines.ATTRIBUTE.Agi].current * fighter.parent.direction * Defines.MOVE_SPEED as float
	#region Walk Event
	var cmd_walk = CmdWalk.new(fighter, distance)
	cmd_walk = battle.resolve(cmd_walk)
	if cmd_walk.is_cancelled: return
	distance = cmd_walk.distance
	#endregion
	var slow := 1.0
	if fighter.buffs.has(Defines.BUFF.Freeze):
		slow = Defines.FREEZE_SLOW
	battle.events.open(fighter.walk(distance / slow))
	battle.events.add_changes(BattleEvent.Type.WALK_CHANGED, cmd_walk.changes, fighter, 1.0 / slow)
	battle.events.close()

func process_turn(fighter: FighterState) -> void:
	if not fighter.buffs.has(Defines.BUFF.Poison):
		fighter.gain_stamina(Defines.STAMINA_GAIN_TURN)
	fighter.clashed = false

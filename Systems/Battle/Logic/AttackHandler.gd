extends BattleHandler
class_name AttackHandler

enum Tag { COUNTER }

## casts a magic attack from the caster to the targets in targetting type. target type choose allows
## a manual target, or a list of them, in the fifth argument. If skills changed the potency before the attack, the changes are
## needed too for the log
func cast(caster: FighterState, element: int, potency: float, target_type: Defines.TARGETING_TYPE, choose = null,
		tags: Array = [], potency_changes: Array[CmdEvent.Change] = []):
	var targets = _get_targets(caster, target_type, choose)
	if targets.size() == 1:
		targets = [battle.resolve(CmdAim.new(caster, targets[0])).target]
	battle.events.open(battle.events.add(BattleEvent.Type.CAST, caster,
		targets[0] if targets.size() == 1 else null, 0.0, 0.0, element))
	battle.resolve(CmdCast.new(caster, tags))
	for target in targets:
		_apply_magic_damage(caster, target, element, potency, tags, potency_changes)
	battle.events.close()

func _get_targets(caster: FighterState, target_type: Defines.TARGETING_TYPE, choose = null) -> Array:
	match target_type:
		Defines.TARGETING_TYPE.Choose:
			return choose if choose is Array else [choose]
		Defines.TARGETING_TYPE.Leader:
			return [caster.get_enemy_team().get_front_fighter()]
		Defines.TARGETING_TYPE.Enemies:
			return caster.get_enemy_team().fighters
		Defines.TARGETING_TYPE.Self:
			return [caster]
		Defines.TARGETING_TYPE.NextAlly:
			var next = caster.get_next_fighter() as FighterState
			return [next]
		Defines.TARGETING_TYPE.Allies:
			return caster.get_allied_team().fighters
		Defines.TARGETING_TYPE.Everyone:
			return battle.state.fighters
		Defines.TARGETING_TYPE.EveryoneButMe:
			var fighters = battle.state.fighters.duplicate() as Array[FighterState]
			fighters.erase(caster)
			return fighters
		_:
			push_error("Unhandled targeting type: %s" % target_type)
			return []

func _apply_magic_damage(attacker: FighterState, defender: FighterState, element: int, potency: float, tags: Array,
		potency_changes: Array[CmdEvent.Change]) -> void:
	var at_spi = attacker.attributes[Defines.ATTRIBUTE.Spi].current
	var df_wis = defender.attributes[Defines.ATTRIBUTE.Wis].current
	var force: float = Defines.ATTACK_MULT * at_spi / df_wis * _get_push_mult(attacker)
	var damage := force * potency
	var changes: Array[CmdEvent.Change] = []
	for change in potency_changes:
		changes.append(CmdEvent.Change.new(change.skill, change.amount * force))
	
	#region Attack Evasion ------------------------------------
	var evasion_event = CmdAttackEvasion.new(attacker, defender)
	var eva = defender.attributes[Defines.ATTRIBUTE.Eva].current
	var acc = attacker.attributes[Defines.ATTRIBUTE.Acc].current
	if battle.rng.randf() < (eva - acc) / 100.0:
		evasion_event.is_evaded = true
	
	evasion_event = battle.resolve(evasion_event)
	if evasion_event.is_evaded:
		battle.events.add(BattleEvent.Type.EVADED, attacker, defender)
		return
	#endregion -----------------------------------------------
	
	#region Attack Crit ---------------------------------------
	var crit_event = CmdAttackCrit.new(attacker, defender)
	var crit_chance = attacker.attributes[Defines.ATTRIBUTE.Crit].current
	var crit_def = defender.attributes[Defines.ATTRIBUTE.Cdef].current
	if battle.rng.randf() < (crit_chance - crit_def) / 100.0:
		crit_event.is_critical = true
	
	crit_event = battle.resolve(crit_event)
	if crit_event.is_critical:
		changes.append(CmdEvent.Change.new(BattleEvent.NONE, damage * (crit_event.critical_mult - 1.0)))
		damage *= crit_event.critical_mult
	#endregion -----------------------------------------------
	
	#region Attack Event ------------------------------------
	var attack_event = CmdAttack.new(attacker, defender, damage, tags)
	attack_event = battle.resolve(attack_event)
	if attack_event.is_cancelled: return
	damage = attack_event.damage
	changes.append_array(attack_event.changes)
	if damage < Defines.MIN_PUSH:
		changes.append(CmdEvent.Change.new(BattleEvent.NONE, Defines.MIN_PUSH - damage))
		damage = Defines.MIN_PUSH
	#endregion -----------------------------------------------
	
	_apply_push(attacker, defender, damage, potency, tags, crit_event.is_critical, changes)

## 1, except in the battles that measure something
func _get_push_mult(attacker: FighterState) -> float:
	var mult := 1.0
	if (battle.setup.push_advantage > 0.0) == (attacker.parent.direction == 1):
		mult += absf(battle.setup.push_advantage)
	if battle.setup.push_luck:
		mult *= 1.0 + battle.rng.randf_range(-battle.setup.push_luck, battle.setup.push_luck)
	return mult

func _apply_push(attacker: FighterState, defender: FighterState, damage: float, potency: float, tags: Array,
		critical: bool, changes: Array[CmdEvent.Change]) -> void:
	defender.position_x -= defender.parent.direction * damage
	attacker.dmg_del += damage
	defender.dmg_rec += damage
	battle.events.open(battle.events.add(BattleEvent.Type.HIT, attacker, defender,
		damage, defender.position_x, int(critical)))
	battle.events.add_changes(BattleEvent.Type.DAMAGE_CHANGED, changes, defender, 1.0, battle.events.skill)
	battle.resolve(CmdDealDmg.new(attacker, defender, damage, tags))
	battle.resolve(CmdReceiveDmg.new(defender, attacker, damage, potency, tags))
	battle.events.close()

extends UltimateSkill
class_name Manhunt

# mark an enemy to change who the team attacks, and attack the rest when it's pushed out of the screen

var marked: FighterState

func _on_cast() -> void:
	if _is_marking():
		marked.buffs.remove(Defines.BUFF.Mark)
	marked = owner.get_enemy_team().get_back_fighter()
	marked.apply_buff(Defines.BUFF.Mark, Defines.BUFF_TRIGGER, owner)

func Aim(command: CmdAim) -> CmdAim:
	if _is_marking() and command.caster.parent == owner.parent:
		command.target = marked
	return command

func ReceiveDmg(command: CmdReceiveDmg) -> CmdReceiveDmg:
	if command.fighter == marked and _is_marking() and marked.is_off_screen():
		marked.buffs.remove(Defines.BUFF.Mark)
		var others := marked.parent.fighters.filter(func(enemy): return enemy != marked)
		owner.battle.attack_handler.cast(owner, element, power, Defines.TARGETING_TYPE.Choose, others)
		entry("attacks the others because %s is out of the screen" % marked)
	return command

func _is_marking() -> bool:
	return marked and marked.buffs.has(Defines.BUFF.Mark, owner)

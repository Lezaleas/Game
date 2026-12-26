# PreciseSmithingModifier.gd
# Description: When Smithing pressure is high enough, increase Pwr perk roll weight.
# A concrete Modifier that increases Pwr perk focus/attributes roll weight
# when Smithing pressure reaches at least Defines.PRECISE_SMITHING_PRESSURE.
class_name PreciseSmithingModifier
extends Modifier

func _init() -> void:
	modifier_name = "Precise Smithing"
	desc = "When Smithing pressure is %d or greater, increase Power perk roll weight by %d." % [
		Defines.PRECISE_SMITHING_PRESSURE, Defines.PRECISE_SMITHING_BONUS]
	priority = 10 # Higher priority

func execute(hook: Defines.ModifierHook, context: GenerationContext) -> void:
	if hook != Defines.ModifierHook.BEFORE_PERK_ROLL:
		return
	
	var smithing = context.tags.get(Defines.PROG_TAG.Smithing, 0.0)
	if smithing >= Defines.PRECISE_SMITHING_PRESSURE:
		# Boost Power (Attribute Index 0) roll weight
		context.perk_weights[0] = context.perk_weights.get(0, 0.0) + Defines.PRECISE_SMITHING_BONUS

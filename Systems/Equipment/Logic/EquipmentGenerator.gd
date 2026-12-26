class_name EquipmentGenerator
extends Node

## Generates a new EquipmentState procedurally based on quality and type
static func generate_item(quality_budget: float, type: Defines.EQUIP_TYPE, get_skill:bool) -> EquipmentState:
	var item = EquipmentState.new()
	item.type = type
	if type < Defines.Visuals.EQUIP_ICONS.size():
		item.icon = Defines.Visuals.EQUIP_ICONS[type]

	# 1. Roll Weight (Weighted Bell Curve)
	item.weight = get_weighted_weight()
	
	# 2. Roll for Attribute Focus
	#var attr_idx = RunManager.run_rng.randi() % 4
	var attr_idx := type # hardcoded stats size
	
	# 3. Adjudicate Budget to that Attribute order
	item.attributes[attr_idx] = int(round(float(quality_budget * item.weight) / Defines.ITEM_NORMAL_WEIGHT))
	
	item.display_name = str(item.attributes[attr_idx]) + " - " + str(item.weight)
	
	if get_skill:
		var skill = RunManager.skill_pool.draw_skill()
		item.skill = skill
		item.display_name += " " + skill.skill_name
		
	item.weight = 0
	
	# 4. Roll for Skill
	"""if not tags.is_empty():
		var total_tag_pressure = 0.0
		for tag in tags:
			total_tag_pressure += tags[tag]
		
		var total_weight = max(100.0, total_tag_pressure)
		var roll = RunManager.run_rng.randf() * total_weight
		
		var current_sum = 0.0
		var selected_tag = -1
		for tag in tags:
			current_sum += tags[tag]
			if roll < current_sum:
				selected_tag = tag
				break
		
		if selected_tag != -1:
			var pool = RunManager.skill_pools.get(selected_tag, []) as Array[Skill]
			if pool and not pool.is_empty():
				var skill_idx = RunManager.run_rng.randi() % pool.size()
				item.skill = pool[skill_idx].duplicate()"""
				
			
	print("Generated Item: ", item.display_name, " Weight: ", item.weight, " Focus Index: ",
	attr_idx, " Attr Bonus: ", item.attributes[attr_idx],
	" Skill: ", item.skill.skill_name if item.skill else "None")
	return item

static func get_weighted_weight() -> int:
	var chances: = Defines.ITEM_WEIGHT_CHANCES

	var total_chance = 0
	for weight in chances: total_chance += chances[weight]

	var roll = RunManager.run_rng.randi() % total_chance
	var current_sum = 0
	for weight in chances:
		current_sum += chances[weight]
		if roll < current_sum:
			return weight
	return Defines.ITEM_NORMAL_WEIGHT # Fallback

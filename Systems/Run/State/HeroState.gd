extends Resource
class_name HeroState

## A fighter of the player, between battles. Its creature sets its stats, looks and mana pair. Its
## skills aren't stored here: SkillGrid works them out from the picks

@export var id: int # position in the team, and column of its creature on the skill grid
@export var critter: Critter
@export var picks: Array[int] = [-1,-1,-1,-1] # slot picked on each column of the skill grid, -1 is none
@export var item_skill: String = "" # skill in use when the items the fighter wears have several
@export var favorites: Array[String] = [] # skills the player marked as a reminder
@export var granted_skills: Array[Skill] = [] # skills that don't come from the skill grid
@export var passives: Array[Skill] = []
@export var attributes_bonus = [0,0,0,0, 0,0,0,0,0,0,0] # added to the stats of the creature. hardcoded stats size
@export var attributes_mult = [1,1,1,1, 1,1,1,1,1,1,1]
@export var equipment_slots: Array[EquipmentState] = [null,null,null,null]
@export var weight: int = 0

func equip(item: EquipmentState) -> void:
	if item.skill:
		item_skill = item.skill.skill_name
	_set_item(item.type, item)

func unequip(type: Defines.EQUIP_TYPE) -> void:
	_set_item(type, null)

func _set_item(type: Defines.EQUIP_TYPE, item: EquipmentState) -> void:
	var old_item := equipment_slots[type]
	if old_item:
		weight -= old_item.weight
	if item:
		weight += item.weight
	equipment_slots[type] = item
	SkillGrid.check_pick(self, id)

## returns the skills of the items the fighter wears, without repeating any
func get_item_skills() -> Array[Skill]:
	var skills: Dictionary[String, Skill] = {}
	for item in equipment_slots:
		if item and item.skill:
			skills[item.skill.skill_name] = item.skill
	return skills.values()

func get_equip_attributes() -> Array[int]:
	var result: Array[int] = []
	for x in range(Defines.ATTRIBUTE.size()):
		var sum: = 0
		for equipment in equipment_slots:
			if equipment:
				sum += equipment.attributes[x]
		result.append(sum)
	return result

## returns the stats of the fighter before adding its items
func get_base_attributes() -> Array[int]:
	var result: Array[int] = []
	for x in range(Defines.ATTRIBUTE.size()):
		result.append(critter.attributes[x] + attributes_bonus[x])
	return result

## returns the stats that the fighter takes to battle, with its items
func get_attributes() -> Array[int]:
	var result := get_base_attributes()
	var equipment := get_equip_attributes()
	for x in range(result.size()):
		result[x] += equipment[x]
	return result

func is_favorite(skill: Skill) -> bool:
	return skill.skill_name in favorites

func toggle_favorite(skill: Skill) -> void:
	if is_favorite(skill):
		favorites.erase(skill.skill_name)
	else:
		favorites.append(skill.skill_name)

func increase_attribute_base(amount:int, attribute:Defines.ATTRIBUTE) -> void:
	attributes_bonus[attribute] += amount
	
func increase_attribute_mult(amount:int, attribute:Defines.ATTRIBUTE) -> void:
	attributes_mult[attribute] += amount
	
func grant_skill(skill:Skill) -> void:
	granted_skills.append(skill)
	
func remove_skill(skill:Skill) -> void:
	granted_skills.erase(skill)
	
func grant_passive(passive:Skill) -> void:
	passive.show_to_player = false
	passives.append(passive)
	
func _to_string() -> String:
	return ("Hero State: " + str(id))

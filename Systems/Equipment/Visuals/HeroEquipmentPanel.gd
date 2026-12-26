extends Panel
class_name HeroEquipmentPanel

@onready var equipment_grid: EquipmentGrid = %EquipmentGrid
@export var hero: HeroState

func _ready() -> void:
	update()

func update() -> void:
	if hero:
		%HeroName.text = "Hero " + str(hero.id)
		%WeightLabel.text = "Weight: " + str(hero.weight) + " / " + str(Defines.MAX_WEIGHT)
		equipment_grid.populate(hero.equipment_slots, Defines.EQUIP_TYPE.size())
	else:
		%HeroName.text = "None"

extends Resource
class_name EquipmentState

@export var num_id: int = 0
@export var display_name: String = "Shortsword"
@export var icon: Texture2D = Defines.Visuals.ITEM_ICON
@export var attributes: Array[int] = [0,0,0,0, 0,0,0,0,0,0,0]
@export var weight: int = Defines.ITEM_WEIGHT
@export var skill: Skill
@export var type: Defines.EQUIP_TYPE

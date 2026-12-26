extends PanelContainer

signal enemy_hovered(enemy_data: EnemyData)

var level_data: LevelData

@onready var level_name_label: Label = $VBoxContainer/LevelName
@onready var slots = [
	$VBoxContainer/Slots/EnemySlot0,
	$VBoxContainer/Slots/EnemySlot1,
	$VBoxContainer/Slots/EnemySlot2,
	$VBoxContainer/Slots/EnemySlot3
]

@onready var sum_label: RichTextLabel = $VBoxContainer/Slots/SumPanel/Margin/VBox/SumLabel

func _ready() -> void:
	for i in range(slots.size()):
		var slot = slots[i]
		slot.slot_index = i
		slot.hovered.connect(_on_slot_hovered)
		if slot.has_signal("slot_changed"):
			slot.slot_changed.connect(_update_sums)

func setup(data: LevelData, path: String) -> void:
	level_data = data
	level_name_label.text = path.get_file().get_basename()
	
	if level_data:
		slots[0].set_enemy(level_data.enemy0)
		slots[1].set_enemy(level_data.enemy1)
		slots[2].set_enemy(level_data.enemy2)
		slots[3].set_enemy(level_data.enemy3)
	
	_update_sums()

func _update_sums() -> void:
	var sums: Array[int] = [0, 0, 0, 0]
	for slot in slots:
		if slot.enemy_data:
			var grades = EnemyGrades.get_grades(slot.enemy_data)
			for i in range(sums.size()):
				sums[i] += grades[i]
	
	sum_label.text = "[center]%s[/center]" % EnemyGrades.get_text(sums, " ")

func _on_slot_hovered(data: EnemyData) -> void:
	enemy_hovered.emit(data)

func save_to_data() -> void:
	if level_data:
		level_data.enemy0 = slots[0].enemy_data
		level_data.enemy1 = slots[1].enemy_data
		level_data.enemy2 = slots[2].enemy_data
		level_data.enemy3 = slots[3].enemy_data

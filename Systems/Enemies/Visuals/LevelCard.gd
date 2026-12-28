extends PanelContainer
class_name LevelCard

## One of the levels that the player can choose in this round: its enemies, and how strong they are
## next to the team of the player

const ENEMY_ROW = preload("res://Systems/Enemies/Visuals/EnemyRow.tscn")

signal selected(level: LevelData)
signal hovered(enemy: EnemyData)

var level: LevelData

func _ready() -> void:
	%FightButton.pressed.connect(func(): selected.emit(level))

func display(_level: LevelData) -> void:
	level = _level
	%NameLabel.text = level.id
	%LossesLabel.visible = level.losses > 0
	%LossesLabel.text = "Lost once" if level.losses == 1 else "Lost %d times" % level.losses
	for enemy in level.get_enemies():
		var row: EnemyRow = ENEMY_ROW.instantiate()
		%Enemies.add_child(row)
		row.display(enemy)
		row.hovered.connect(hovered.emit)
	_compare_teams()

## the attributes that both teams would start the battle with, items included
func _compare_teams() -> void:
	var fighters := BattleSetup.from_level(level, RunManager.heroes, RunManager.run_seed, 0).fighters
	for x in Defines.MAIN_ATTRIBUTES.size():
		var attribute: Defines.ATTRIBUTE = Defines.MAIN_ATTRIBUTES[x]
		var totals := [0.0, 0.0]
		for y in fighters.size():
			totals[y / Defines.TEAM_SIZE] += fighters[y].attributes_base[attribute]
		var row: TeamRow = %Attributes.get_child(x)
		row.start(Defines.Visuals.ATTRIBUTE_NAMES[attribute], "%d" % totals[0], "%d" % totals[1],
			totals[0] / maxf(totals[0] + totals[1], 1.0))

func show_enemy(enemy: EnemyData) -> void:
	for row: EnemyRow in %Enemies.get_children():
		row.set_shown(row.enemy == enemy)

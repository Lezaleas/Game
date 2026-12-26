extends MarginContainer
class_name FighterPanel

signal capture_pressed

var fighter: FighterSetup
@export var id: int = 0
## shows the numbers of the battle instead of the attributes, the mana and the skills
var show_numbers := false:
	set(value):
		show_numbers = value
		%Numbers.visible = value
		%NumbersButton.set_pressed_no_signal(value)
		for page in [bars_panel, mana_panel, skills_panel]:
			page.visible = not value
		if _moment:
			%Numbers.show_moment(_moment)
var _moment: BattleMoment # the one on screen


# Top section — portrait node found by path after ready (instanced sub-scene)
var portrait_sprite: AnimatedSprite2D
@onready var name_label: Label = %Label

# Middle bars (Pwr, Spi, Wis, Agi)
@onready var bar_pwr: Control = %Control
@onready var bar_spi: Control = %Control2
@onready var bar_wis: Control = %Control3
@onready var bar_agi: Control = %Control4
@onready var bars_panel: Control = $VBox/PanelContainer

# Mana section
@onready var mana_panel: Control = %ManaPanel
@onready var mana_bar: Control = %ManaBar
@onready var mana_pair_label: Label = %ManaPairLabel

# Bottom skill labels (StatLabel instances)
@onready var skills_panel: Control = $VBox/PanelContainer3
@onready var skill_label_0: PanelContainer = %SmallPanel
@onready var skill_label_1: PanelContainer = %SmallPanel2
@onready var skill_label_2: PanelContainer = %SmallPanel3
@onready var skill_label_3: PanelContainer = %SmallPanel4

func _ready() -> void:
	%CaptureButton.pressed.connect(capture_pressed.emit)
	%NumbersButton.toggled.connect(func(pressed: bool): show_numbers = pressed)
	# The portrait is inside the FighterPortraitDeluxe instanced sub-scene
	var portrait_panel = get_node_or_null("VBox/PanelContainer2/Content/HBoxContainer/SmallPanel")
	if portrait_panel:
		portrait_sprite = portrait_panel.get_node_or_null("SmallPanel/Content/PanelContainer/AnimatedSprite2D")
	if not portrait_sprite:
		push_warning("FighterPanel %d: portrait_sprite not found" % id)

func start(report: BattleReport, info: InfoBox) -> void:
	fighter = report.setup.fighters[id]
	_display()
	%Numbers.start(id, report, info)
	# so the panel is as tall as before when it changes to the numbers
	%Numbers.custom_minimum_size.y = %VBox.get_theme_constant("separation") * 2 + bars_panel.get_combined_minimum_size().y \
		+ mana_panel.get_combined_minimum_size().y + skills_panel.get_combined_minimum_size().y
	info.add(%NumbersButton, func(): return "Show %s\nTab does it for everyone" % (
		"the attributes and skills" if show_numbers else "the numbers of this fighter in the battle"))
	info.add(%PanelContainer2, func(): return report.describe_fighter(id, _moment))
	info.add(mana_panel, func(): return report.describe_mana(id, _moment))
	var bars := [bar_pwr, bar_spi, bar_wis, bar_agi]
	for attribute in bars.size():
		info.add(bars[attribute], func(): return report.describe_attribute(id, attribute, _moment))
	var skill_panels := [skill_label_0, skill_label_1, skill_label_2, skill_label_3]
	var shown := 0
	for place in fighter.skills.size():
		if fighter.skills[place].show_to_player and shown < skill_panels.size():
			var skill := report.setup.get_skill_id(id, place)
			info.add(skill_panels[shown], func(): return report.describe_skill(id, skill, _moment))
			shown += 1

func _display() -> void:
	if not fighter:
		push_warning("FighterPanel %d: fighter is null" % id)
		return

	# --- Portrait ---
	if fighter.sprite and portrait_sprite:
		portrait_sprite.sprite_frames = fighter.sprite
		var anim_names = fighter.sprite.get_animation_names()
		if not anim_names.is_empty():
			portrait_sprite.animation = anim_names[0]
			portrait_sprite.frame = 0
			portrait_sprite.stop()

	# --- Fighter Name ---
	if name_label:
		name_label.text = fighter.creature_id

	# --- Generator and ultimate ---
	var generator := fighter.generator
	var ultimate := fighter.ultimate
	mana_pair_label.text = "%s > %s" % [generator.skill_name, ultimate.skill_name]

	# --- Skill Labels ---
	var visible_skills: Array[Skill] = []
	for skill in fighter.skills:
		if skill and skill.show_to_player:
			visible_skills.append(skill)

	var skill_panels = [skill_label_0, skill_label_1, skill_label_2, skill_label_3]
	for i in range(skill_panels.size()):
		var panel = skill_panels[i]
		if not panel:
			continue
		var lbl: Label = panel.get_node_or_null("Content/MarginContainer/HBoxContainer/Label")
		if not lbl:
			continue
		if i < visible_skills.size():
			lbl.text = visible_skills[i].skill_name
		else:
			lbl.text = ""

## what changes during the battle
func show_moment(moment: BattleMoment) -> void:
	_moment = moment
	%Numbers.show_moment(moment)
	var shown := moment.fighters[id]
	var is_active := id in moment.active
	mana_bar.fill_ratio = (shown.mana + shown.undecayable_mana) / Defines.MANA_ULTIMATE_COST
	mana_pair_label.modulate = Defines.Visuals.MANA_ACTIVE if is_active else Defines.Visuals.MANA_WAITING

	# Stat bars (Pwr, Spi, Wis, Agi = indices 0-3)
	var bars = [bar_pwr, bar_spi, bar_wis, bar_agi]
	for i in range(bars.size()):
		bars[i].fill_ratio = clamp(shown.attributes[i] / Defines.Visuals.STAT_BAR_MAX, 0.0, 1.0)

## only enemies can be captured
func show_capture(can_capture: bool) -> void:
	%CaptureButton.visible = can_capture and id >= Defines.TEAM_SIZE

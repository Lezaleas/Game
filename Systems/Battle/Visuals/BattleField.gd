extends Node2D
class_name BattleField

## Draws the fighters, their attacks, the clashes and the names of the ultimates at any time of a timeline.
## Nothing here moves by itself: every frame everything is put where it has to be at that time

const FIGHTER_SCENE = preload("res://Systems/Battle/Visuals/FighterView.tscn")
const PROJECTILE = preload("res://Assets/Sprites/Common/projectile.tres")
const CLASH_SCENE = preload("res://Systems/Battle/Visuals/ClashVisuals.tscn")

var _timeline: BattleTimeline
var _setup: BattleSetup
# one layer for each kind of thing, from back to front. Their nodes are kept to use them again, and the
# ones that aren't needed are hidden
@onready var _afterimages := _add_layer()
@onready var _projectiles := _add_layer()
@onready var _fighters := _add_layer()
@onready var _clashes := _add_layer()
@onready var _ultimates := _add_layer()

func _add_layer() -> Node2D:
	var layer := Node2D.new()
	add_child(layer)
	return layer

func start(timeline: BattleTimeline, setup: BattleSetup) -> void:
	_timeline = timeline
	_setup = setup
	for id in setup.fighters.size():
		var fighter: FighterView = FIGHTER_SCENE.instantiate()
		fighter.name = "Fighter%d" % id
		_fighters.add_child(fighter)
		fighter.sprite.sprite_frames = setup.fighters[id].sprite

func show_time(time: float, speed: float, moment: BattleMoment) -> void:
	for id in _timeline.tracks.size():
		_fighters.get_child(id).show_time(_timeline.tracks[id], time, Buff.get_all(moment.fighters[id].buffs))
	_show_projectiles(time)
	_show_clashes(time, speed)
	_show_ultimates(time)

## the fighter drawn at a point of the screen, or -1
func get_fighter_at(point: Vector2) -> int:
	point = to_local(point)
	var size: Vector2 = Defines.Visuals.FIGHTER_SIZE
	for id in range(_fighters.get_child_count() - 1, -1, -1): # the last ones are drawn over the others
		if Rect2(_fighters.get_child(id).position - size / 2.0, size).has_point(point):
			return id
	return -1

func _show_projectiles(time: float) -> void:
	var active := _timeline.projectiles.get_active(time)
	_prepare(_projectiles, active.size(), _new_projectile)
	for x in active.size():
		_projectiles.get_child(x).position = _timeline.get_projectile_position(active[x], time)

func _new_projectile() -> Sprite2D:
	var projectile := Sprite2D.new()
	projectile.texture = PROJECTILE
	return projectile

func _show_clashes(time: float, speed: float) -> void:
	# the strengths can be read for the same time when the battle goes faster
	var extra := Defines.Visuals.CLASH_INFO_DURATION * maxf(speed - 1.0, 0.0)
	var active := _timeline.clashes.get_active(time, extra)
	_prepare(_clashes, active.size(), CLASH_SCENE.instantiate)
	for x in active.size():
		_clashes.get_child(x).show_clash(active[x], _timeline)
	_show_afterimages(time)

## the fighters that run in a clash leave copies of themselves behind
func _show_afterimages(time: float) -> void:
	var count := 0
	var run := Defines.Visuals.CLASH_DASH_IN + Defines.Visuals.CLASH_HIT
	for clash in _timeline.clashes.get_active(time, run + Defines.Visuals.AFTERIMAGE_DURATION):
		for x in range(1, floori(run / Defines.Visuals.AFTERIMAGE_INTERVAL) + 1):
			var start := clash.start + x * Defines.Visuals.AFTERIMAGE_INTERVAL
			var fade := (time - start) / Defines.Visuals.AFTERIMAGE_DURATION
			if fade < 0.0 or fade >= 1.0: continue
			for runner in [clash.event.source, clash.event.target] if clash.event.is_tie() else [clash.event.source]:
				count += 1
				_prepare(_afterimages, count, _new_afterimage)
				var image: Sprite2D = _afterimages.get_child(count - 1)
				_fighters.get_child(runner).copy_to(image, _timeline.tracks[runner], start)
				image.modulate.a = Defines.Visuals.AFTERIMAGE_COLOR.a * (1.0 - fade)
	_prepare(_afterimages, count, _new_afterimage)

func _new_afterimage() -> Sprite2D:
	var image := Sprite2D.new()
	image.modulate = Defines.Visuals.AFTERIMAGE_COLOR
	return image

func _show_ultimates(time: float) -> void:
	var active := _timeline.ultimates.get_active(time)
	_prepare(_ultimates, active.size(), _new_ultimate_name)
	for x in active.size():
		var label: Label = _ultimates.get_child(x)
		var progress := (time - active[x].start) / (active[x].end - active[x].start)
		var caster := active[x].event.source
		label.text = _setup.fighters[caster].ultimate.skill_name
		label.size = Vector2.ZERO # fits the text
		label.position = _timeline.tracks[caster].get_position(active[x].start) - Vector2(
			label.get_minimum_size().x / 2.0, Defines.Visuals.ULTIMATE_HEIGHT + Defines.Visuals.ULTIMATE_RISE * progress)
		label.modulate.a = 1.0 - progress

func _new_ultimate_name() -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", Defines.Visuals.ULTIMATE_FONT_SIZE)
	label.add_theme_color_override("font_color", Defines.Visuals.ULTIMATE_COLOR)
	label.add_theme_color_override("font_outline_color", Defines.Visuals.ULTIMATE_OUTLINE_COLOR)
	label.add_theme_constant_override("outline_size", Defines.Visuals.ULTIMATE_OUTLINE)
	return label

## shows this many nodes of a layer and hides the rest, making the ones that are missing
func _prepare(layer: Node2D, count: int, make: Callable) -> void:
	while layer.get_child_count() < count:
		layer.add_child(make.call())
	for x in layer.get_child_count():
		layer.get_child(x).visible = x < count

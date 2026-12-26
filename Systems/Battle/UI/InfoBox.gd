extends PanelContainer
class_name InfoBox

## Shows information about what is under the mouse. It's like a tooltip, but it's written again every
## frame, so it changes while the battle goes on

var mouse: Vector2 # where it is on the screen
var _field: BattleField
var _describe_fighter: Callable
var _sources: Dictionary[Control, Callable] = {} # each one gives the text of its control

func start(field: BattleField, describe_fighter: Callable) -> void:
	_field = field
	_describe_fighter = describe_fighter

## shows the text that describe gives while the mouse is over a control
func add(control: Control, describe: Callable) -> void:
	_sources[control] = describe

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		mouse = event.position

func _process(_delta: float) -> void:
	var info := _get_info()
	visible = info != ""
	if not visible: return
	# as wide as the text, up to a limit
	var font_size: int = %Text.get_theme_font_size("font_size")
	var width: float = %Text.get_theme_font("font").get_multiline_string_size(info, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	%Text.custom_minimum_size.x = minf(ceilf(width) + 1.0, Defines.Visuals.INFO_WIDTH)
	%Text.text = info
	reset_size()
	# next to the mouse, on the side where it fits
	var screen := get_viewport_rect().size
	position = mouse + Defines.Visuals.INFO_OFFSET
	if position.x + size.x > screen.x:
		position.x = mouse.x - size.x - Defines.Visuals.INFO_OFFSET.x
	if position.y + size.y > screen.y:
		position.y = maxf(mouse.y - size.y - Defines.Visuals.INFO_OFFSET.y, 0.0)

func _get_info() -> String:
	var control := get_viewport().gui_get_hovered_control()
	while control and not control in _sources:
		control = control.get_parent_control()
	if control:
		return _sources[control].call()
	var fighter := _field.get_fighter_at(mouse) if _field else -1
	return _describe_fighter.call(fighter) if fighter >= 0 else ""

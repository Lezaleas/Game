extends ReusableButton
class_name GameMenuButton

## The button that opens a small menu over it, with the settings, saving, loading and quitting. Picking an
## option or clicking anywhere else closes it

func _ready() -> void:
	super()
	for option: ReusableButton in %OptionList.get_children():
		option.pressed.connect(%Options.hide)

func _on_pressed() -> void:
	%Options.visible = not %Options.visible

func _input(event: InputEvent) -> void:
	if not %Options.visible: return
	if event.is_action_pressed("ui_cancel"):
		%Options.hide()
	elif event is InputEventMouseButton and event.pressed:
		var is_inside: bool = [self, %Options].any(func(control): return control.get_global_rect().has_point(event.position))
		if not is_inside:
			%Options.hide()

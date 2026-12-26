@tool
extends Button
class_name ControlButton

## A button with a symbol: one of the controls of the battle, or three bars for its numbers

enum Symbol {RESTART, REWIND, STEP_BACK, PLAY, PAUSE, STEP, END, NUMBERS}

# the shapes of each symbol, in a square of size 1
const BAR_LEFT = [Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, 1), Vector2(0, 1)]
const BAR_RIGHT = [Vector2(0.8, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0.8, 1)]
const SHAPES = {
	Symbol.RESTART: [BAR_LEFT, [Vector2(1, 0), Vector2(1, 1), Vector2(0.25, 0.5)]],
	Symbol.REWIND: [[Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0, 0.5)], [Vector2(1, 0), Vector2(1, 1), Vector2(0.5, 0.5)]],
	Symbol.STEP_BACK: [[Vector2(0.7, 0), Vector2(0.7, 1), Vector2(0, 0.5)],
		[Vector2(0.8, 0), Vector2(0.9, 0), Vector2(0.9, 1), Vector2(0.8, 1)]],
	Symbol.PLAY: [[Vector2(0.1, 0), Vector2(1, 0.5), Vector2(0.1, 1)]],
	Symbol.PAUSE: [[Vector2(0.1, 0), Vector2(0.4, 0), Vector2(0.4, 1), Vector2(0.1, 1)],
		[Vector2(0.6, 0), Vector2(0.9, 0), Vector2(0.9, 1), Vector2(0.6, 1)]],
	Symbol.STEP: [[Vector2(0.1, 0), Vector2(0.2, 0), Vector2(0.2, 1), Vector2(0.1, 1)],
		[Vector2(0.3, 0), Vector2(1, 0.5), Vector2(0.3, 1)]],
	Symbol.END: [[Vector2(0, 0), Vector2(0.75, 0.5), Vector2(0, 1)], BAR_RIGHT],
	Symbol.NUMBERS: [[Vector2(0, 0.5), Vector2(0.25, 0.5), Vector2(0.25, 1), Vector2(0, 1)],
		[Vector2(0.375, 0), Vector2(0.625, 0), Vector2(0.625, 1), Vector2(0.375, 1)],
		[Vector2(0.75, 0.3), Vector2(1, 0.3), Vector2(1, 1), Vector2(0.75, 1)]],
}

@export var symbol: Symbol:
	set(value):
		if symbol != value:
			symbol = value
			queue_redraw()

func _draw() -> void:
	var side: float = Defines.Visuals.CONTROL_SYMBOL_SIZE
	var corner := (size - Vector2(side, side)) / 2.0
	for shape in SHAPES[symbol]:
		draw_colored_polygon(PackedVector2Array(shape.map(func(point): return corner + point * side)),
			get_theme_color("font_pressed_color" if button_pressed else "font_color"))

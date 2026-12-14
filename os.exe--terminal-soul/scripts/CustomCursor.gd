extends CanvasLayer

var cursor_node: Node2D

func _init() -> void:
	layer = 200

func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	cursor_node = SaturnCursorVisual.new()
	add_child(cursor_node)

class SaturnCursorVisual extends Node2D:
	var is_hovering: bool = false
	var current_scale: float = 1.0
	var target_scale: float = 1.0

	func _process(delta: float) -> void:
		global_position = get_global_mouse_position()
		
		var hovered = get_viewport().gui_get_hovered_control()
		is_hovering = (hovered is Button)
		
		target_scale = 1.5 if is_hovering else 1.0
		current_scale = lerp(current_scale, target_scale, delta * 18.0)
		
		queue_redraw()

	func _draw() -> void:
		var r = 7.0 * current_scale
		
		draw_circle(Vector2.ZERO, 1.5, Color(1, 1, 1, 0.95))
		
		draw_arc(Vector2.ZERO, r, 0, TAU, 32, Color(0.85, 0.85, 0.85, 0.85), 1.0, true)
		
		if is_hovering:
			draw_arc(Vector2.ZERO, r + 2.5, 0, TAU, 32, Color(1, 0.2, 0.2, 0.7), 1.0, true)

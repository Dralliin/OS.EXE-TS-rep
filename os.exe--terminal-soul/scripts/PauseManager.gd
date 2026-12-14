extends Node

var pause_menu_instance: Control = null
var custom_font: Font

const ALLOWED_PAUSE_SCENES = [
	"res://scenes/os.tscn",  
	"res://scenes/chess_game_scene.tscn", 
	"res://scenes/file_maze.tscn",  
	"res://scenes/os_defense_level.tscn",
	"res://scenes/archive.tscn",  
	"res://scenes/CoreCorpSystemMap.tscn" 
]

func _ready() -> void:
	_load_font()

func _load_font() -> void:
	var font_path = "res://fonts/PixelFont.ttf"
	if ResourceLoader.exists(font_path):
		custom_font = load(font_path)
	else:
		var sys_font = SystemFont.new()
		sys_font.font_names = PackedStringArray(["Courier New", "Consolas", "Monospace"])
		custom_font = sys_font

func _style_control(node: Control, font_size: int = 14, color: Color = Color(1, 1, 1)) -> void:
	if custom_font:
		node.add_theme_font_override("font", custom_font)
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		if not _can_pause_current_scene():
			return
		_toggle_pause()

func _can_pause_current_scene() -> bool:
	var current_scene = get_tree().current_scene
	if not current_scene:
		return false
	
	var scene_path = current_scene.scene_file_path
	return scene_path in ALLOWED_PAUSE_SCENES

func _toggle_pause() -> void:
	if pause_menu_instance and is_instance_valid(pause_menu_instance):
		_close_pause()
	else:
		_open_pause()

func _open_pause() -> void:
	get_tree().paused = true
	
	_set_all_audio_paused(true)
	
	var layer = CanvasLayer.new()
	layer.layer = 128
	layer.name = "GlobalPauseLayer"
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(layer)
	
	pause_menu_instance = Control.new()
	pause_menu_instance.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(pause_menu_instance)
	
	var dim_rect = ColorRect.new()
	dim_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim_rect.color = Color(0, 0, 0, 0.82)
	pause_menu_instance.add_child(dim_rect)
	
	var panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(500, 240)
	panel.offset_left = -250
	panel.offset_right = 250
	panel.offset_top = -120
	panel.offset_bottom = 120
	pause_menu_instance.add_child(panel)
	
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.04, 0.04, 0.04, 0.98)
	panel_style.border_width_left = 1
	panel_style.border_width_top = 1
	panel_style.border_width_right = 1
	panel_style.border_width_bottom = 1
	panel_style.border_color = Color(0.6, 0.15, 0.15, 0.9)
	panel_style.corner_radius_top_left = 8
	panel_style.corner_radius_top_right = 8
	panel_style.corner_radius_bottom_left = 8
	panel_style.corner_radius_bottom_right = 8
	panel_style.content_margin_left = 24
	panel_style.content_margin_right = 24
	panel_style.content_margin_top = 18
	panel_style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", panel_style)
	
	var vbox = VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)
	
	var title = Label.new()
	title.text = ">> OPERATOR OVERRIDE // SYSTEM PAUSED <<"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_control(title, 14, Color(0.9, 0.15, 0.15, 1))
	vbox.add_child(title)
	
	var sub_title = Label.new()
	sub_title.text = "Execution halted. Core state suspended."
	sub_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_control(sub_title, 11, Color(0.5, 0.5, 0.5, 1))
	vbox.add_child(sub_title)
	
	var separator = HSeparator.new()
	vbox.add_child(separator)
	
	var resume_btn = Button.new()
	resume_btn.text = "[ RESUME PROCESS EXECUTION ]"
	resume_btn.flat = true
	resume_btn.focus_mode = Control.FOCUS_NONE
	_style_control(resume_btn, 15, Color(0.9, 0.9, 0.9, 1))
	resume_btn.mouse_entered.connect(func(): _style_control(resume_btn, 13, Color(1, 0.9, 0.2, 1)))
	resume_btn.mouse_exited.connect(func(): _style_control(resume_btn, 13, Color(0.9, 0.9, 0.9, 1)))
	resume_btn.pressed.connect(_close_pause)
	vbox.add_child(resume_btn)
	
	var menu_btn = Button.new()
	menu_btn.text = "[ ABORT SESSION -> MAIN MENU ]"
	menu_btn.flat = true
	menu_btn.focus_mode = Control.FOCUS_NONE
	_style_control(menu_btn, 13, Color(0.65, 0.65, 0.65, 1))
	menu_btn.mouse_entered.connect(func(): _style_control(menu_btn, 13, Color(1, 0.25, 0.25, 1)))
	menu_btn.mouse_exited.connect(func(): _style_control(menu_btn, 13, Color(0.65, 0.65, 0.65, 1)))
	menu_btn.pressed.connect(func():
		get_tree().paused = false
		if pause_menu_instance and is_instance_valid(pause_menu_instance):
			pause_menu_instance.get_parent().queue_free()
			pause_menu_instance = null
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	vbox.add_child(menu_btn)

func _close_pause() -> void:
	_set_all_audio_paused(false)
	
	if pause_menu_instance and is_instance_valid(pause_menu_instance):
		pause_menu_instance.get_parent().queue_free()
		pause_menu_instance = null
	get_tree().paused = false

func _set_all_audio_paused(is_paused: bool) -> void:
	for node in get_tree().root.get_children():
		_recursive_pause_audio(node, is_paused)
		
func _recursive_pause_audio(node: Node, is_paused: bool) -> void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D:
		if node.playing:
			node.stream_paused = is_paused
	for child in node.get_children():
		_recursive_pause_audio(child, is_paused)

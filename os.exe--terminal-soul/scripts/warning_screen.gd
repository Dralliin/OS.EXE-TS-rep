extends Control

@onready var warning_text = $WarningText

const MAIN_MENU_PATH = "res://scenes/main_menu.tscn" 

var can_skip: bool = false
var is_transitioning: bool = false
var active_tween: Tween

func _ready() -> void:
	warning_text.text = "[center][color=red]WARNING / CONTENT ADVISORY[/color]\n\n" \
		+ "This game contains flashing lights, visual distortions, " \
		+ "and intense psychological themes.\n\n" \
		+ "It may not be suitable for individuals with photosensitive epilepsy " \
		+ "or anxiety conditions.\n\n" \
		+ "[color=gray]Player discretion is advised.[/color][/center]"
	
	warning_text.visible_ratio = 1.0 
	warning_text.modulate.a = 0.0
	
	_run_fnaf_style_warning()

func _run_fnaf_style_warning() -> void:
	active_tween = create_tween()
	active_tween.tween_property(warning_text, "modulate:a", 1.0, 0.6)
	active_tween.tween_callback(func(): can_skip = true)
	active_tween.tween_interval(8.0)
	active_tween.tween_property(warning_text, "modulate:a", 0.0, 0.8)
	active_tween.finished.connect(_on_warning_finished)

func _unhandled_input(event: InputEvent) -> void:
	if not can_skip or is_transitioning:
		return
		
	if (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
		_skip_warning()

func _skip_warning() -> void:
	is_transitioning = true
	if active_tween and active_tween.is_running():
		active_tween.kill()
		
	var skip_tween = create_tween()
	skip_tween.tween_property(warning_text, "modulate:a", 0.0, 0.3)
	skip_tween.finished.connect(_on_warning_finished)

func _on_warning_finished() -> void:
	if is_transitioning and active_tween and active_tween.is_running():
		return
		
	is_transitioning = true
	if ResourceLoader.exists(MAIN_MENU_PATH):
		get_tree().change_scene_to_file(MAIN_MENU_PATH)
	else:
		print("SYSTEM_LOG: Main Menu scene not found!")

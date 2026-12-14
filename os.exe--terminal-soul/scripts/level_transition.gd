extends Control

@export var next_scene_path: String = "res://scenes/file_maze.tscn"
@export var text_speed: float = 0.03

var rich_label: RichTextLabel
var timer: Timer
var is_typing_finished: bool = false
var formatted_full_text: String = ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var bg = ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.03, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	
	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 80)
	margin.add_theme_constant_override("margin_right", 80)
	margin.add_theme_constant_override("margin_top", 60)
	margin.add_theme_constant_override("margin_bottom", 60)
	add_child(margin)
	
	rich_label = RichTextLabel.new()
	rich_label.bbcode_enabled = true
	rich_label.fit_content = false
	rich_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rich_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rich_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var font_path = "res://fonts/VT323-Regular.ttf"
	if ResourceLoader.exists(font_path):
		var custom_font = load(font_path)
		rich_label.add_theme_font_override("normal_font", custom_font)
		rich_label.add_theme_font_size_override("normal_font_size", 28)
	else:
		rich_label.add_theme_font_size_override("normal_font_size", 26)
	
	margin.add_child(rich_label)
	
	formatted_full_text = "[center]\n\n"
	formatted_full_text += "[color=#00FF66][wave amp=20 freq=3]SYSTEM:[/wave] [shake rate=15 level=7]CRITICAL_WARNING:[/shake] Unidentified Process Initialized.[/color]\n\n\n"
	formatted_full_text += "[color=#FF3366][shake rate=20 level=8]VIRUS:[/shake][/color] [color=#E0E0E0]Not bad for a first attempt... But you do realize you're not playing by your own rules, right?\n\nEvery move you make on this grid grants me access to another memory sector.\n\nLet's see if you can hold control when the system starts fighting back.[/color]\n\n\n"
	formatted_full_text += "[color=#888888][wave amp=10 freq=5][ Press Space or Click to continue ][/wave][/color]"
	formatted_full_text += "[/center]"
	
	rich_label.text = formatted_full_text
	rich_label.visible_characters = 0
	
	timer = Timer.new()
	timer.wait_time = text_speed
	timer.timeout.connect(_on_timer_timeout)
	add_child(timer)
	timer.start()

func _on_timer_timeout() -> void:
	if rich_label.visible_characters < rich_label.get_total_character_count():
		rich_label.visible_characters += 1
	else:
		timer.stop()
		is_typing_finished = true

func _input(event: InputEvent) -> void:
	if event.is_pressed():
		if not is_typing_finished:
			timer.stop()
			rich_label.visible_characters = rich_label.get_total_character_count()
			is_typing_finished = true
		else:
			go_to_next_level()

func go_to_next_level() -> void:
	get_tree().change_scene_to_file(next_scene_path)
